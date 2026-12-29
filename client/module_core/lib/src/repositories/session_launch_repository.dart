import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/storage/session_launch_storage.dart";
import "../errors/remote_failure_reason.dart";
import "../foundation/models/composer/new_session_submission_snapshot.dart";
import "../foundation/models/composer/prompt_send_failure.dart";
import "../foundation/models/composer/queued_session_submission.dart";
import "../foundation/models/session_launch/launch_follow_up.dart";
import "../foundation/models/session_launch/session_launch.dart";
import "../foundation/models/session_launch/session_launch_composer.dart";
import "../foundation/models/session_launch/session_launch_handoff.dart";
import "../foundation/models/session_launch/session_launch_outcome.dart";

/// The sole publisher of session launches.
///
/// There is no `complete`: after every transition the entry is kept only while
/// it still owes something — a session while pending, the handoff while a
/// first message is held, delivery while a follow-up is queued, sending or
/// failed — and removed the moment it owes nothing.
@lazySingleton
class SessionLaunchRepository({required final SessionLaunchStorage _storage}) {
  final StreamController<SessionLaunchOutcome> _outcomes = StreamController<SessionLaunchOutcome>.broadcast();

  /// Every launch a transition produced, including one it then removed, so a
  /// watcher sees the last follow-ups an entry held before it went.
  final StreamController<SessionLaunch> _changes = StreamController<SessionLaunch>.broadcast();

  final BehaviorSubject<List<SessionLaunch>> _launches = BehaviorSubject.seeded(const []);

  /// Sessions whose launch follow-ups wait for a stop to be decided; see
  /// [holdFollowUps].
  final Set<String> _heldSessionIds = <String>{};

  /// How each launch's creation ended, published once per launch.
  Stream<SessionLaunchOutcome> get outcomes => _outcomes.stream;

  /// Every launch held, now and after every transition. The snapshot that
  /// [promote] produces still holds the launch with its session, whatever
  /// removes it next, so a list drawing its launching row can tell which
  /// session took that row's place.
  ValueStream<List<SessionLaunch>> get launches => _launches.stream;

  /// The follow-ups of the launch that created [sessionId], now and after
  /// every change; empty when there is none. Watch only after [takeHandoff]:
  /// from then on an accepted follow-up appears in exactly one emission, for
  /// the watching session screen to park, whereas before it the handoff still
  /// holds accepted ones and every emission repeats them.
  Stream<List<LaunchFollowUp>> watchForSession({required String sessionId}) => Rx.defer(
    () => _changes.stream
        .where((launch) => _sessionOf(launch: launch)?.id == sessionId)
        .map((launch) => launch.followUps)
        .startWith(_launchFor(sessionId: sessionId)?.followUps ?? const []),
  );

  /// The follow-ups of [launchId] after every change, for the composing route
  /// that queues them.
  Stream<List<LaunchFollowUp>> watchFollowUps({required String launchId}) =>
      _changes.stream.where((launch) => launch.launchId == launchId).map((launch) => launch.followUps);

  /// Drops every launch without an outcome, so a reply that lands later finds
  /// nothing to settle.
  void clearAll() {
    for (final launch in [..._storage.readAll()]) {
      _storage.clear(launchId: launch.launchId);
    }
    _publishLaunches();
  }

  void start({
    required String launchId,
    required String projectId,
    required String pluginId,
    required String? bridgeId,
    required DateTime startedAt,
    required String? projectName,
    required NewSessionSubmissionSnapshot submission,
  }) {
    _put(
      launch: SessionLaunch.pending(
        launchId: launchId,
        projectId: projectId,
        pluginId: pluginId,
        bridgeId: bridgeId,
        startedAt: startedAt,
        followUpIds: const {},
        followUps: const [],
        title: switch (submission.plainText?.trim()) {
          final String text when text.isNotEmpty => text.split("\n").first.trim(),
          _ => null,
        },
        projectName: projectName,
        submission: submission,
      ),
    );
  }

  /// Queues a message sent after the first one, behind any already queued.
  void addFollowUp({required String launchId, required QueuedSessionSubmission submission}) {
    final launch = _storage.read(launchId: launchId);
    if (launch == null) return;
    _put(
      launch: launch.copyWith(
        followUpIds: {...launch.followUpIds, submission.promptId},
        followUps: [
          ...launch.followUps,
          LaunchFollowUp.queued(submission: submission, since: DateTime.now()),
        ],
      ),
    );
  }

  /// Marks the next follow-up of a created launch as sending and returns it
  /// with its session and the launch's plugin. Null while the session does not
  /// exist yet, while its
  /// follow-ups are held, when nothing is queued, or while the one ahead is
  /// still sending or failed.
  ({String sessionId, String pluginId, String? bridgeId, QueuedSessionSubmission submission})? beginFollowUp({
    required String launchId,
  }) {
    final launch = _storage.read(launchId: launchId);
    if (launch == null) return null;
    final session = _sessionOf(launch: launch);
    if (session == null || _heldSessionIds.contains(session.id)) return null;
    final index = launch.followUps.indexWhere((followUp) => followUp is! AcceptedLaunchFollowUp);
    if (index < 0) return null;
    if (launch.followUps[index] case QueuedLaunchFollowUp(:final submission, :final since)) {
      _replaceFollowUp(
        launch: launch,
        index: index,
        followUp: LaunchFollowUp.sending(submission: submission, since: since),
      );
      return (sessionId: session.id, pluginId: launch.pluginId, bridgeId: launch.bridgeId, submission: submission);
    }
    return null;
  }

  /// Records the bridge's acceptance. While the handoff is owed, the accepted
  /// follow-up goes with it; after that it goes to whichever session screen is
  /// watching and leaves the launch.
  void followUpAccepted({required String launchId, required String promptId}) {
    final launch = _storage.read(launchId: launchId);
    if (launch == null) return;
    final index = _indexOf(launch: launch, promptId: promptId);
    if (index < 0) return;
    final sending = launch.followUps[index];
    if (sending is! SendingLaunchFollowUp) return;
    final accepted = LaunchFollowUp.accepted(submission: sending.submission, since: sending.since);
    if (launch is CreatedSessionLaunch) {
      _replaceFollowUp(launch: launch, index: index, followUp: accepted);
      return;
    }
    final followUps = [...launch.followUps];
    _changes.add(launch.copyWith(followUps: followUps..[index] = accepted));
    _put(launch: launch.copyWith(followUps: [...followUps]..removeAt(index)));
  }

  /// Returns whether the failure was recorded; a follow-up the bridge settled
  /// meanwhile is gone and did not fail.
  bool followUpFailed({required String launchId, required String promptId, required PromptSendFailure failure}) {
    final launch = _storage.read(launchId: launchId);
    if (launch == null) return false;
    final index = _indexOf(launch: launch, promptId: promptId);
    if (index < 0) return false;
    _replaceFollowUp(
      launch: launch,
      index: index,
      followUp: LaunchFollowUp.failed(submission: launch.followUps[index].submission, failure: failure),
    );
    return true;
  }

  /// Puts a failed follow-up back in its place as queued, unchanged, so its
  /// resend carries the same promptId. Returns its launch, or null when no
  /// launch holds it as failed.
  String? retryFollowUp({required String promptId}) {
    for (final launch in _storage.readAll().toList()) {
      final index = _indexOf(launch: launch, promptId: promptId);
      if (index < 0) continue;
      if (launch.followUps[index] case FailedLaunchFollowUp(:final submission)) {
        _replaceFollowUp(
          launch: launch,
          index: index,
          followUp: LaunchFollowUp.queued(submission: submission, since: DateTime.now()),
        );
        return launch.launchId;
      }
    }
    return null;
  }

  /// Removes a queued or failed follow-up. Returns its launch, or null when
  /// no launch holds it unsent.
  String? cancelFollowUp({required String promptId}) {
    for (final launch in _storage.readAll().toList()) {
      final index = _indexOf(launch: launch, promptId: promptId);
      if (index < 0) continue;
      if (launch.followUps[index] case QueuedLaunchFollowUp() || FailedLaunchFollowUp()) {
        _put(launch: launch.copyWith(followUps: [...launch.followUps]..removeAt(index)));
        return launch.launchId;
      }
    }
    return null;
  }

  /// Drops a follow-up the bridge has terminally accounted for, in whatever
  /// state it is in, so its send outcome arriving later changes nothing.
  /// Returns its launch, or null when no launch holds it.
  String? settleFollowUp({required String promptId}) {
    for (final launch in _storage.readAll().toList()) {
      final index = _indexOf(launch: launch, promptId: promptId);
      if (index < 0) continue;
      _put(launch: launch.copyWith(followUps: [...launch.followUps]..removeAt(index)));
      return launch.launchId;
    }
    return null;
  }

  /// Keeps any further follow-up of the launch that created [sessionId] from
  /// starting to send while a stop of that session is decided. One already
  /// sending finishes. Ended by [resumeFollowUps] or [withdrawFollowUps].
  void holdFollowUps({required String sessionId}) => _heldSessionIds.add(sessionId);

  /// Ends the hold on [sessionId]'s follow-ups after a refused stop. Returns
  /// the launch holding them, for delivery to go on, or null when none does.
  String? resumeFollowUps({required String sessionId}) {
    _heldSessionIds.remove(sessionId);
    return _launchFor(sessionId: sessionId)?.launchId;
  }

  /// Ends the hold on [sessionId]'s follow-ups after a stop by removing every
  /// one the bridge has not accepted and that is not still sending, so none
  /// sends afterwards, and returns them oldest first. One still sending stays,
  /// as the bridge may yet accept it; its promptId comes back in
  /// `sendingPromptIds` so the caller can follow how its send ends.
  ({List<QueuedSessionSubmission> withdrawn, Set<String> sendingPromptIds}) withdrawFollowUps({
    required String sessionId,
  }) {
    _heldSessionIds.remove(sessionId);
    final launch = _launchFor(sessionId: sessionId);
    if (launch == null) return (withdrawn: const [], sendingPromptIds: const {});
    final withdrawn = [
      for (final followUp in launch.followUps)
        if (followUp is QueuedLaunchFollowUp || followUp is FailedLaunchFollowUp) followUp.submission,
    ];
    final sendingPromptIds = {
      for (final followUp in launch.followUps)
        if (followUp is SendingLaunchFollowUp) followUp.submission.promptId,
    };
    if (withdrawn.isNotEmpty) {
      _put(
        launch: launch.copyWith(
          followUps: [
            for (final followUp in launch.followUps)
              if (followUp is AcceptedLaunchFollowUp || followUp is SendingLaunchFollowUp) followUp,
          ],
        ),
      );
    }
    return (withdrawn: withdrawn, sendingPromptIds: sendingPromptIds);
  }

  /// Records the session the bridge created. A launch whose payload was
  /// already released goes straight to reconciling, which owes only its
  /// follow-ups.
  void promote({required String launchId, required Session session}) {
    switch (_storage.read(launchId: launchId)) {
      case PendingSessionLaunch(
        :final projectId,
        :final pluginId,
        :final bridgeId,
        :final startedAt,
        :final followUpIds,
        :final followUps,
        :final submission,
      ):
        _put(
          launch: SessionLaunch.created(
            launchId: launchId,
            projectId: projectId,
            pluginId: pluginId,
            bridgeId: bridgeId,
            startedAt: startedAt,
            followUpIds: followUpIds,
            followUps: followUps,
            session: session,
            submission: submission,
            composer: null,
          ),
        );
      case ReleasedPendingSessionLaunch(
        :final projectId,
        :final pluginId,
        :final bridgeId,
        :final startedAt,
        :final followUpIds,
        :final followUps,
      ):
        _put(
          launch: SessionLaunch.reconciling(
            launchId: launchId,
            projectId: projectId,
            pluginId: pluginId,
            bridgeId: bridgeId,
            startedAt: startedAt,
            followUpIds: followUpIds,
            followUps: followUps,
            session: session,
          ),
        );
      case CreatedSessionLaunch() || ReconcilingSessionLaunch() || null:
        return;
    }
    _outcomes.add(SessionLaunchOutcome.succeeded(launchId: launchId, session: session));
  }

  /// Ends a launch whose creation failed. The failure goes to the composer
  /// when it still holds the payload, and otherwise to whoever reports
  /// failures after the user has left.
  void fail({required String launchId, required RemoteFailureReason reason}) {
    final outcome = switch (_storage.read(launchId: launchId)) {
      PendingSessionLaunch(:final followUps) => SessionLaunchOutcome.failedWhileComposing(
        launchId: launchId,
        reason: reason,
        followUps: [for (final followUp in followUps) followUp.submission],
      ),
      ReleasedPendingSessionLaunch(:final projectId, :final projectName) => SessionLaunchOutcome.failedAfterLeaving(
        launchId: launchId,
        projectId: projectId,
        projectName: projectName,
        reason: reason,
      ),
      CreatedSessionLaunch() || ReconcilingSessionLaunch() || null => null,
    };
    if (outcome == null) return;
    _storage.clear(launchId: launchId);
    _publishLaunches();
    _outcomes.add(outcome);
  }

  /// Adds the composing route's composer to the handoff of a created launch,
  /// before the session screen takes it. Returns whether it was added: a
  /// session screen opened before the session existed may have taken the
  /// handoff already.
  bool handOverComposer({required String launchId, required SessionLaunchComposer composer}) {
    if (_storage.read(launchId: launchId) case final CreatedSessionLaunch launch) {
      _put(launch: launch.copyWith(composer: composer));
      return true;
    }
    return false;
  }

  /// Hands the first message of the created launch for [sessionId] to the
  /// session screen, once, with the follow-ups accepted so far. Null for any
  /// other session, or while the launch is still pending.
  SessionLaunchHandoff? takeHandoff({required String sessionId}) {
    final launch = _storage
        .readAll()
        .whereType<CreatedSessionLaunch>()
        .where((launch) => launch.session.id == sessionId)
        .firstOrNull;
    if (launch == null) return null;
    _put(launch: _reconciling(launch: launch));
    return SessionLaunchHandoff(
      submission: launch.submission,
      pluginId: launch.pluginId,
      startedAt: launch.startedAt,
      followUpIds: launch.followUpIds,
      acceptedFollowUps: launch.followUps.whereType<AcceptedLaunchFollowUp>().toList(),
      composer: launch.composer,
    );
  }

  /// Discards the handoff because the composing route will not pass it on.
  /// Defined on a pending launch too: leaving mid-create drops the payload at
  /// once, and the later [promote] finds nothing to hand over.
  void releaseHandoff({required String launchId}) {
    switch (_storage.read(launchId: launchId)) {
      case PendingSessionLaunch(
        :final projectId,
        :final pluginId,
        :final bridgeId,
        :final startedAt,
        :final followUpIds,
        :final followUps,
        :final title,
        :final projectName,
      ):
        _put(
          launch: SessionLaunch.pendingReleased(
            launchId: launchId,
            projectId: projectId,
            pluginId: pluginId,
            bridgeId: bridgeId,
            startedAt: startedAt,
            followUpIds: followUpIds,
            followUps: followUps,
            title: title,
            projectName: projectName,
          ),
        );
      case final CreatedSessionLaunch launch:
        _put(launch: _reconciling(launch: launch));
      case ReleasedPendingSessionLaunch() || ReconcilingSessionLaunch() || null:
        break;
    }
  }

  /// A created launch without its handoff. Accepted follow-ups leave with the
  /// handoff: the taker parks them, and after a release nothing ever drew them.
  static ReconcilingSessionLaunch _reconciling({required CreatedSessionLaunch launch}) => ReconcilingSessionLaunch(
    launchId: launch.launchId,
    projectId: launch.projectId,
    pluginId: launch.pluginId,
    bridgeId: launch.bridgeId,
    startedAt: launch.startedAt,
    followUpIds: launch.followUpIds,
    followUps: [
      for (final followUp in launch.followUps)
        if (followUp is! AcceptedLaunchFollowUp) followUp,
    ],
    session: launch.session,
  );

  static Session? _sessionOf({required SessionLaunch launch}) => switch (launch) {
    CreatedSessionLaunch(:final session) || ReconcilingSessionLaunch(:final session) => session,
    PendingSessionLaunch() || ReleasedPendingSessionLaunch() => null,
  };

  SessionLaunch? _launchFor({required String sessionId}) =>
      _storage.readAll().where((launch) => _sessionOf(launch: launch)?.id == sessionId).firstOrNull;

  static int _indexOf({required SessionLaunch launch, required String promptId}) =>
      launch.followUps.indexWhere((followUp) => followUp.submission.promptId == promptId);

  void _replaceFollowUp({required SessionLaunch launch, required int index, required LaunchFollowUp followUp}) {
    _put(launch: launch.copyWith(followUps: [...launch.followUps]..[index] = followUp));
  }

  void _put({required SessionLaunch launch}) {
    final owesSomething = switch (launch) {
      PendingSessionLaunch() || ReleasedPendingSessionLaunch() || CreatedSessionLaunch() => true,
      ReconcilingSessionLaunch(:final followUps) => followUps.isNotEmpty,
    };
    _storage.write(launch: launch);
    if (!owesSomething) {
      // Lists take the session a launch became from a snapshot, so the last
      // one it appears in names it before it goes.
      _publishLaunches();
      _storage.clear(launchId: launch.launchId);
    }
    _publishLaunches();
    _changes.add(launch);
  }

  void _publishLaunches() => _launches.add(List.unmodifiable(_storage.readAll()));
}
