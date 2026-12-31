import "dart:async";
import "dart:collection";

import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:sesori_tool_pr_monitor/src/api/models/gh_pull_request_dto.dart";
import "package:sesori_tool_pr_monitor/src/models/pull_request_target.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_linked_work.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_merge_outcome.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_snapshot.dart";
import "package:sesori_tool_pr_monitor/src/repositories/pull_request_action_repository.dart";
import "package:sesori_tool_pr_monitor/src/repositories/pull_request_linked_work_repository.dart";
import "package:sesori_tool_pr_monitor/src/repositories/pull_request_snapshot_repository.dart";

/// Answers each fetch with the next queued snapshot or error, or the last
/// snapshot again once the queue is empty.
class FakeSnapshots() implements PullRequestSnapshotRepository {
  final Queue<Object> _next = Queue<Object>();
  final List<PullRequestTarget> fetches = [];
  List<String>? lastReplyLogins;
  List<String>? lastRequiredReviewers;
  List<String>? lastIgnoredChecks;
  Object? _last;

  /// The targets of each [fetchProbes], and whether each fetch had a probe.
  final List<List<PullRequestTarget>> probed = [];
  final List<bool> fetchedWithProbe = [];

  /// Runs while a probe is under way; may throw.
  Future<void> Function()? onProbe;
  final List<PullRequestTarget> forgotten = [];

  @override
  Future<Map<String, PullRequestProbe>> fetchProbes({required List<PullRequestTarget> targets}) async {
    probed.add(targets);
    await onProbe?.call();
    return {for (final target in targets) target.registryKey: probe};
  }

  static const PullRequestProbe probe = (
    checks: GhPullRequestChecksDto(
      mergeable: GhMergeableStateDto.mergeable,
      commits: GhCommitConnectionDto(nodes: []),
    ),
    rest: "{}",
  );

  @override
  void forget({required PullRequestTarget target}) => forgotten.add(target);

  void enqueue(Object snapshotOrError) => _next.add(snapshotOrError);

  /// Drops what is queued, so [snapshotOrError] is the next answer.
  void replaceQueued(Object snapshotOrError) => _next
    ..clear()
    ..add(snapshotOrError);

  @override
  Future<PullRequestSnapshot> fetchSnapshot({
    required PullRequestTarget target,
    required String selfLogin,
    required List<String> replyLogins,
    required List<String> requiredReviewers,
    required List<String> ignoredChecks,
    required DateTime polledAt,
    required PullRequestProbe? probe,
  }) async {
    fetches.add(target);
    fetchedWithProbe.add(probe != null);
    lastReplyLogins = replyLogins;
    lastRequiredReviewers = requiredReviewers;
    lastIgnoredChecks = ignoredChecks;
    final answer = _next.isEmpty ? _last : _last = _next.removeFirst();
    return switch (answer) {
      final PullRequestSnapshot snapshot => snapshot.copyWith(polledAt: polledAt),
      final Object error => throw error,
      null => throw StateError("no snapshot queued"),
    };
  }
}

/// Records each GitHub write; label changes throw [labelFailure] while set.
class FakeActions() implements PullRequestActionRepository {
  final List<String> calls = [];
  Exception? labelFailure;
  PullRequestMergeOutcome mergeOutcome = const PullRequestMerged(labelError: null);

  /// What [removeReadyLabel] answers.
  bool carriesReadyLabel = true;

  /// Thrown by [selfLogin] while set.
  Exception? selfLoginFailure;

  /// What [headSha] answers, and what it throws while set.
  String liveHeadSha = "head-1";
  Exception? headFailure;

  @override
  Future<String> headSha({required PullRequestTarget target}) async {
    if (headFailure case final failure?) throw failure;
    return liveHeadSha;
  }

  @override
  Future<String> selfLogin() async {
    if (selfLoginFailure case final failure?) throw failure;
    return "owner";
  }

  @override
  Future<void> addReadyLabel({required PullRequestTarget target}) async {
    calls.add("add label");
    if (labelFailure case final failure?) throw failure;
  }

  @override
  Future<bool> removeReadyLabel({required PullRequestTarget target}) async {
    calls.add("remove label");
    if (labelFailure case final failure?) throw failure;
    return carriesReadyLabel;
  }

  @override
  Future<PullRequestMergeOutcome> squashMerge({
    required PullRequestTarget target,
    required String headSha,
    required String title,
  }) async {
    calls.add("merge $headSha");
    return mergeOutcome;
  }

  @override
  Future<String> reply({
    required PullRequestTarget target,
    required String? threadId,
    required String body,
    required List<String> tokenCommand,
  }) async {
    calls.add(
      "reply ${threadId ?? "comment"}: $body${tokenCommand.isEmpty ? "" : " (token: ${tokenCommand.join(" ")})"}",
    );
    return "https://github.com/sesori/example/pull/42#reply";
  }
}

class MemoryStore() implements SesoriToolStore {
  /// By session id, then key.
  final Map<String, Map<String, Map<String, Object?>>> sessionRecords = {};

  @override
  Future<Map<String, Object?>?> getSessionRecord({required String sessionId, required String key}) async =>
      sessionRecords[sessionId]?[key];

  @override
  Future<void> putSessionRecord({
    required String sessionId,
    required String key,
    required Map<String, Object?> value,
  }) async => (sessionRecords[sessionId] ??= {})[key] = value;

  @override
  Future<bool> deleteSessionRecord({required String sessionId, required String key}) async =>
      sessionRecords[sessionId]?.remove(key) != null;

  @override
  Future<Map<String, Map<String, Object?>>> listRecordsOfSession({required String sessionId}) async => {
    ...?sessionRecords[sessionId],
  };

  @override
  Future<List<SesoriToolSessionRecord>> listSessionRecords() async => [
    for (final MapEntry(key: sessionId, value: records) in sessionRecords.entries)
      for (final MapEntry(:key, :value) in records.entries)
        SesoriToolSessionRecord(sessionId: sessionId, key: key, value: value),
  ];

  /// The group's bridge records, by key.
  final Map<String, Map<String, Object?>> records = {};

  @override
  Future<Map<String, Object?>?> getRecord({required String key}) async => records[key];

  @override
  Future<void> putRecord({required String key, required Map<String, Object?> value}) async => records[key] = value;

  @override
  Future<bool> deleteRecord({required String key}) => throw UnimplementedError();

  @override
  Future<Map<String, Map<String, Object?>>> listRecords() => throw UnimplementedError();
}

class SentNotice({
  required final String sessionId,
  required final String summary,
  required final String guidance,
  required final bool failed,
  required final String? waitingAs,
  required final SesoriToolNoticeTiming timing,
}) {
  @override
  String toString() => "$sessionId: $summary";
}

/// An Allow request shown to the user; [answer] answers it.
class AskedApproval({
  required final String sessionId,
  required final String title,
  required final String body,
  required final Completer<SesoriToolApprovalOutcome> answer,
  final String? command,
});

/// Delivers each notice at once, running its claim, unless [hold] is set:
/// then the notice waits until [release]. Shows each Allow request in
/// [asked], unless [approvesEverything].
class FakeHost({required final MemoryStore records}) implements SesoriToolHost {
  final Map<String, SesoriToolSession> knownSessions = {};
  final List<SentNotice> sent = [];
  final List<SesoriToolNoticeOutcome> outcomes = [];
  bool hold = false;
  bool approvesEverything = false;
  final List<AskedApproval> asked = [];
  SesoriToolNoticeOutcome? forcedOutcome;
  final List<void Function()> _held = [];

  bool enabled = true;

  /// Sessions served while the group is off, as Sesori's own sessions are.
  final Set<String> alwaysServed = {};

  @override
  bool serves({required String sessionId}) => enabled || alwaysServed.contains(sessionId);

  final StreamController<bool> _enabledChanges = StreamController<bool>.broadcast(sync: true);

  @override
  Stream<bool> get enabledChanges => _enabledChanges.stream;

  final StreamController<({String from, String to})> sessionMovesController = StreamController.broadcast(sync: true);

  @override
  Stream<({String from, String to})> get sessionMoves => sessionMovesController.stream;

  /// Turns the group on or off as the user does, telling listeners.
  void toggle({required bool enabled}) {
    this.enabled = enabled;
    _enabledChanges.add(enabled);
  }

  void addSession({required String sessionId, String? rootSessionId}) => knownSessions[sessionId] = SesoriToolSession(
    rootSessionId: rootSessionId ?? sessionId,
    workingDirectory: "/repo",
    ended: false,
  );

  /// Runs every held notice's claim and send.
  void release() {
    final held = [..._held];
    _held.clear();
    for (final send in held) {
      send();
    }
  }

  @override
  Future<SesoriToolNoticeOutcome> deliverNotice({
    required String sessionId,
    required String summary,
    required String guidance,
    required bool failed,
    required String? waitingAs,
    required SesoriToolNoticeTiming timing,
    required Future<bool> Function()? claim,
  }) {
    final done = Completer<SesoriToolNoticeOutcome>();
    Future<void> send() async {
      final forced = forcedOutcome;
      // A forced drop models a send that fails after its claim ran.
      if (forced == SesoriToolNoticeOutcome.dropped && claim != null) await claim();
      final outcome =
          forced ?? (claim == null || await claim() ? SesoriToolNoticeOutcome.sent : SesoriToolNoticeOutcome.claimLost);
      if (outcome == SesoriToolNoticeOutcome.sent) {
        sent.add(
          SentNotice(
            sessionId: sessionId,
            summary: summary,
            guidance: guidance,
            failed: failed,
            waitingAs: waitingAs,
            timing: timing,
          ),
        );
      }
      outcomes.add(outcome);
      done.complete(outcome);
    }

    if (hold) {
      _held.add(() => unawaited(send()));
    } else {
      unawaited(send());
    }
    return done.future;
  }

  @override
  Future<Map<String, SesoriToolSession>> sessions({required Set<String> sessionIds}) async => {
    for (final id in sessionIds) id: ?knownSessions[id],
  };

  @override
  Future<SesoriToolApproval> requestApproval({
    required String sessionId,
    required String title,
    required String body,
  }) async {
    if (approvesEverything) return const SesoriToolApprovalAllowed();
    final answer = Completer<SesoriToolApprovalOutcome>();
    asked.add(AskedApproval(sessionId: sessionId, title: title, body: body, answer: answer));
    return SesoriToolApprovalShown(answer: answer.future);
  }

  @override
  Future<SesoriToolApproval> requestReplyTokenApproval({
    required String sessionId,
    required String title,
    required String body,
    required String command,
  }) async {
    if (approvesEverything) return const SesoriToolApprovalAllowed();
    final answer = Completer<SesoriToolApprovalOutcome>();
    asked.add(AskedApproval(sessionId: sessionId, title: title, body: body, answer: answer, command: command));
    return SesoriToolApprovalShown(answer: answer.future);
  }

  @override
  SesoriToolStore get store => records;
}

/// Answers every PR with [linkedWork].
class FakeLinkedWork() implements PullRequestLinkedWorkRepository {
  List<PullRequestLinkedWork> linkedWork = const [];

  @override
  Future<List<PullRequestLinkedWork>> openWorkLinking({required PullRequestTarget target}) async => linkedWork;
}
