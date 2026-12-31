import "dart:async";
import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/ephemeral_secret_repository.dart";
import "../repositories/mappers/stored_secret_mapper.dart";
import "../repositories/models/secret_permission.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/stored_secret.dart";
import "../repositories/persistent_secret_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "secret_label.dart";

/// The secrets users give on secret questions, each kept by the store of its
/// retention: ephemeral ones in memory, persistent ones in the operating
/// system's secret store.
///
/// A submit's secret answers come here before anything stores, logs or
/// relays the answers: each value is kept for its question's retention, and
/// the answer becomes a [PageSecretProvided] that names it.
class SecretService({
  required final EphemeralSecretRepository _ephemeral,
  required final PersistentSecretRepository _persistent,
  required final SesoriAgentRepository _agents,
  required final Random _random,
}) {
  static const String _idPrefix = "sec_";
  static const int _idBytes = 16;

  /// How far the clock may step back, as when it is set by the network,
  /// before time permissions end.
  static const Duration _clockTolerance = Duration(minutes: 1);

  /// Whether pages may ask for persistent secrets on this start.
  bool get canPersist => _persistent.available;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires after a secret came, went or changed, last use included, but not
  /// when one expires: [expired] tells that.
  Stream<void> get changes => _changes.stream;

  /// The id of each ephemeral secret as it expires.
  Stream<String> get expired => _ephemeral.expired;

  /// How many secrets are kept in memory only, so a restart drops them.
  int get memoryOnlyCount => _ephemeral.all().length;

  /// [answers] with each secret swapped for the id it is now kept under.
  /// Only [receiverSessionIds], the sessions the answer notice goes to, may
  /// use the secrets. Call this only after the answers were validated
  /// against [page], so each secret answers a secret question of its form.
  /// When a secret can't be kept, the ones before it are dropped and the
  /// error is rethrown: [SecretNotKeptException] for a persistent secret the
  /// secret store did not take.
  Future<List<PageAnswer>> intake({
    required PendingPage page,
    required List<PageAnswer> answers,
    required Set<String> receiverSessionIds,
  }) async {
    final questions = {
      for (final section in page.sections)
        for (final question in section.questions) question.id: question,
    };
    final kept = <PageAnswer>[];
    try {
      for (final answer in answers) {
        final value = switch (answer.value) {
          PageSecretKeyAnswer(:final key) => SecretKeyValue(key: key),
          PageSecretLoginAnswer(:final username, :final password) => SecretLoginValue(
            username: username,
            password: password,
          ),
          null ||
          PageAnswerUnknown() ||
          PageChoiceAnswer() ||
          PageChoicesAnswer() ||
          PageTextAnswer() ||
          PageSecretProvided() => null,
        };
        switch ((questions[answer.questionId], value)) {
          case (
            PageQuestion(:final title, kind: PageSecretInput(:final retention, :final name, :final note)),
            final SecretValue value,
          ):
            final secret = await keep(
              value: value,
              title: name ?? title,
              note: note,
              retention: retention,
              receiverSessionIds: receiverSessionIds,
            );
            kept.add(
              PageAnswer(
                questionId: answer.questionId,
                value: PageSecretProvided(secretId: secret.id),
                note: answer.note,
              ),
            );
          case _:
            kept.add(answer);
        }
      }
    } on Object {
      await discard(answers: kept);
      rethrow;
    }
    return kept;
  }

  /// Keeps [value] as a new secret named [title] with [note], in the store of its
  /// [retention], for [receiverSessionIds] only, and returns it. Throws
  /// [SecretNotKeptException] for a persistent secret the secret store did
  /// not take.
  Future<StoredSecret> keep({
    required SecretValue value,
    required String title,
    required String? note,
    required PageSecretRetention retention,
    required Set<String> receiverSessionIds,
  }) async {
    final secret = StoredSecret(
      id: _newId(),
      value: value,
      title: title,
      note: note,
      retention: retention,
      receiverSessionIds: receiverSessionIds,
      receivedAt: clock.now(),
      permission: const SecretAsks(times: {}),
      formerNames: const {},
      lastUsedAt: null,
    );
    switch (retention) {
      case PageSecretRetention.persistent:
        await _persistent.save(secret: secret);
      case PageSecretRetention.ephemeral || PageSecretRetention.unknown:
        await _ephemeral.save(secret: secret);
    }
    _changed();
    return secret;
  }

  /// Drops the secrets [answers] name, for a submit that [intake] took but
  /// that did not settle its page.
  Future<void> discard({required List<PageAnswer> answers}) async {
    for (final answer in answers) {
      if (answer.value case PageSecretProvided(:final secretId)) await delete(id: secretId);
    }
  }

  StoredSecret? find({required String id}) => _ephemeral.find(id: id) ?? _persistent.find(id: id);

  /// The persistent secret [id] when it is kept but its store did not open
  /// on this start.
  LockedSecret? findLocked({required String id}) => _persistent.findLocked(id: id);

  /// A persistent secret named [title] that [sessionId] received,
  /// kept but unusable on this start; asking for it again would make the
  /// user enter it twice.
  LockedSecret? findLockedTitled({required String title, required String sessionId}) => _persistent
      .locked()
      .where((secret) => secret.title == title && secret.receiverSessionIds.contains(sessionId))
      .firstOrNull;

  List<StoredSecret> all() => [..._ephemeral.all(), ..._persistent.all()];

  /// Records that the secret [id] ran at [at]. Only that is written, so a
  /// permission change saved meanwhile stays. Does nothing once it is gone.
  Future<void> markUsed({required String id, required DateTime at}) async {
    await _ephemeral.markUsed(id: id, at: at);
    await _persistent.markUsed(id: id, at: at);
    _changed();
  }

  /// Names the secret [id] [title] and sets its [note]. Does nothing once it
  /// is gone.
  Future<void> setLabel({required String id, required String title, required String? note}) async {
    _ephemeral.setLabel(id: id, title: title, note: note);
    await _persistent.setLabel(id: id, title: title, note: note);
    _changed();
  }

  /// What is wrong with [title] or [note] for the secret [id], null for a new
  /// one, when the session [sessionId] picks them: as [secretLabelProblem]
  /// with an agent's note limit,
  /// or a name another secret of the same profile has or had, usable or
  /// locked, compared as [comparableSecretName].
  Future<SecretLabelProblem?> labelProblem({
    required String? id,
    required String title,
    required String? note,
    required String sessionId,
  }) async {
    final problem = secretLabelProblem(name: title, note: note, maxNoteLength: maxAgentSecretNoteLength);
    if (problem != null) return problem;
    final wanted = comparableSecretName(name: title);
    bool taken({required String title, required Set<String> formerNames}) =>
        comparableSecretName(name: title) == wanted || formerNames.contains(wanted);
    final receivers = {
      for (final secret in all())
        if (secret.id != id && taken(title: secret.title, formerNames: secret.formerNames))
          ...secret.receiverSessionIds,
      for (final secret in _persistent.locked())
        if (secret.id != id && taken(title: secret.title, formerNames: secret.formerNames))
          ...secret.receiverSessionIds,
    };
    if (receivers.isEmpty) return null;
    final asker = await _agents.agentForSession(sessionId: sessionId);
    for (final receiver in receivers) {
      if (receiver == sessionId) return SecretLabelProblem.nameTaken;
      final agent = await _agents.agentForSession(sessionId: receiver);
      if (agent != null && agent.profileId == asker?.profileId) return SecretLabelProblem.nameTaken;
    }
    return null;
  }

  /// The persistent secrets kept but unusable on this start.
  Iterable<LockedSecret> locked() => _persistent.locked();

  /// Whether a command of the agent [agentId], which received the secret
  /// [id], may run with it now without asking the user.
  Future<bool> runsWithoutAsking({required String id, required String agentId}) async {
    await endOverTimes(id: id);
    return isAllowedNow(id: id, agentId: agentId);
  }

  /// [runsWithoutAsking] with nothing awaited, for a last look right before a
  /// start. It does not keep that a time is over; [endOverTimes] does.
  bool isAllowedNow({required String id, required String agentId}) {
    final secret = find(id: id);
    return switch (secret?.permission) {
      null => false,
      SecretAlwaysAllowed() => true,
      SecretAsks(:final times) => switch (times[agentId]) {
        null => false,
        // Asked again here, as the end may not have been saved.
        final time => time.endedAt == null && !_isOver(time: time, lastUsedAt: secret?.lastUsedAt),
      },
    };
  }

  /// Marks the time permissions of the secret [id] that are over as ended, so
  /// a clock moved back later starts none again. A failed write is logged, as
  /// an over time runs nothing either way.
  Future<void> endOverTimes({required String id}) async {
    final secret = find(id: id);
    if (secret == null) return;
    bool endsNow({required SecretTimePermission time}) =>
        time.endedAt == null && _isOver(time: time, lastUsedAt: secret.lastUsedAt);
    if (!_timesOf(permission: secret.permission).values.any((time) => endsNow(time: time))) return;
    final now = clock.now().millisecondsSinceEpoch;
    try {
      await _changePermission(
        id: id,
        change: ({required current}) => switch (current) {
          SecretAlwaysAllowed() => current,
          SecretAsks(:final times) => SecretAsks(
            times: {
              for (final MapEntry(key: agentId, value: time) in times.entries)
                agentId: endsNow(time: time) ? time.copyWith(endedAt: min(now, time.until)) : time,
            },
          ),
        },
      );
      Log.i("A time permission for secret $id ended");
    } on Object catch (error, stackTrace) {
      Log.w("Storing that a time permission of secret $id ended failed", error, stackTrace);
    }
  }

  static Map<String, SecretTimePermission> _timesOf({required SecretPermission permission}) => switch (permission) {
    SecretAlwaysAllowed() => const {},
    SecretAsks(:final times) => times,
  };

  /// Whether the computer's clock says [time] is over: past its end, or so far
  /// before its start or the secret's last use, [lastUsedAt], that the clock
  /// moved back and the time left can't be told.
  static bool _isOver({required SecretTimePermission time, required DateTime? lastUsedAt}) {
    final now = clock.now().millisecondsSinceEpoch;
    final latest = now + _clockTolerance.inMilliseconds;
    return now >= time.until ||
        time.from > latest ||
        (lastUsedAt != null && lastUsedAt.millisecondsSinceEpoch > latest);
  }

  /// Lets the agents [agentIds] use the secret [id] without asking for
  /// [duration] from now, or until the secret is deleted if that comes first.
  /// Other agents keep the time they have. An Always allow stays when
  /// [keepsAlways], and otherwise ends. Does nothing once it is gone.
  Future<void> allowForTime({
    required String id,
    required Set<String> agentIds,
    required Duration duration,
    required bool keepsAlways,
  }) async {
    final secret = find(id: id);
    if (secret == null) return;
    final now = clock.now();
    final wanted = now.add(duration);
    final until = switch (secret.expiresAt) {
      final expiresAt? when expiresAt.isBefore(wanted) => expiresAt,
      _ => wanted,
    };
    final time = SecretTimePermission(
      from: now.millisecondsSinceEpoch,
      until: until.millisecondsSinceEpoch,
      endedAt: null,
    );
    await _changePermission(
      id: id,
      change: ({required current}) => keepsAlways && current is SecretAlwaysAllowed
          ? current
          : SecretAsks(
              times: {
                ..._timesOf(permission: current),
                for (final agentId in agentIds) agentId: time,
              },
            ),
    );
  }

  /// Always allows runs with the secret [id], or asks for each again, which
  /// also ends every time permission. Does nothing once it is gone.
  Future<void> setAlwaysAllowed({required String id, required bool alwaysAllowed}) => _changePermission(
    id: id,
    change: ({required current}) => alwaysAllowed ? const SecretAlwaysAllowed() : const SecretAsks(times: {}),
  );

  Future<void> _changePermission({
    required String id,
    required SecretPermission Function({required SecretPermission current}) change,
  }) async {
    _ephemeral.changePermission(id: id, change: change);
    await _persistent.changePermission(id: id, change: change);
    _changed();
  }

  /// Gives every persistent secret the session [from] received to the
  /// session [to] instead, as when an agent moves to a new session. It
  /// writes only the database, so it may run in the move's transaction: once
  /// that commits, [publishReceiverMove] finishes the move.
  Future<void> moveReceiver({required String from, required String to}) => _persistent.moveReceiver(from: from, to: to);

  /// Finishes the move [moveReceiver] stored, in memory, with the ephemeral
  /// secrets too: they follow the agent, as its session lives on in the new
  /// one.
  void publishReceiverMove({required String from, required String to}) {
    _ephemeral.moveReceiver(from: from, to: to);
    _persistent.publishReceiverMove(from: from, to: to);
  }

  /// Does nothing when no usable secret of [id] is kept.
  Future<void> delete({required String id}) async {
    await _ephemeral.delete(id: id);
    await _persistent.delete(id: id);
    _changed();
  }

  /// Every usable secret, newest first, as Settings › Secrets lists it: no
  /// value, only what the user needs to recognise it. [users] holds the agents
  /// that may use each secret by its id, the one that asked for it first.
  List<SesoriSecretSummary> summaries({required Map<String, List<SesoriAgent>> users}) => [
    for (final secret in all()..sort((a, b) => b.receivedAt.compareTo(a.receivedAt)))
      secret.toSummary(users: users[secret.id] ?? const []),
  ];

  /// Drops the ephemeral secrets; persistent ones stay in their store.
  void dispose() {
    unawaited(_changes.close());
    _ephemeral.dispose();
  }

  void _changed() {
    if (!_changes.isClosed) _changes.add(null);
  }

  String _newId() {
    final bytes = List<int>.generate(_idBytes, (_) => _random.nextInt(256));
    return "$_idPrefix${base64Url.encode(bytes).replaceAll("=", "")}";
  }
}
