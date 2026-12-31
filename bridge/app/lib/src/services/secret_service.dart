import "dart:async";
import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/ephemeral_secret_repository.dart";
import "../repositories/mappers/stored_secret_mapper.dart";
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

  /// Whether pages may ask for persistent secrets on this start.
  bool get canPersist => _persistent.available;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires after a secret came, went or changed, last use included, but not
  /// when one expires: [expired] tells that.
  Stream<void> get changes => _changes.stream;

  /// The id of each ephemeral secret as it expires.
  Stream<String> get expired => _ephemeral.expired;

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
      alwaysAllowed: false,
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
  /// or a name another secret of the same profile has, usable or locked, told
  /// apart by neither case, spacing nor an emoji's invisible parts.
  Future<SecretLabelProblem?> labelProblem({
    required String? id,
    required String title,
    required String? note,
    required String sessionId,
  }) async {
    final problem = secretLabelProblem(name: title, note: note, maxNoteLength: maxAgentSecretNoteLength);
    if (problem != null) return problem;
    String plain(String name) =>
        name.replaceAll(RegExp("[\u200D\uFE0F]"), "").trim().toLowerCase().replaceAll(RegExp(r"\s+"), " ");
    final receivers = {
      for (final secret in all())
        if (secret.id != id && plain(secret.title) == plain(title)) ...secret.receiverSessionIds,
      for (final secret in _persistent.locked())
        if (secret.id != id && plain(secret.title) == plain(title)) ...secret.receiverSessionIds,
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

  /// Sets whether runs with the secret [id] go ahead without asking. Only
  /// that is written. Does nothing once it is gone.
  Future<void> setAlwaysAllowed({required String id, required bool alwaysAllowed}) async {
    await _ephemeral.setAlwaysAllowed(id: id, alwaysAllowed: alwaysAllowed);
    await _persistent.setAlwaysAllowed(id: id, alwaysAllowed: alwaysAllowed);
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
  /// value, only what the user needs to recognise it. [askedBy] holds the
  /// name of each secret's asker by secret id.
  List<SesoriSecretSummary> summaries({required Map<String, String?> askedBy}) => [
    for (final secret in all()..sort((a, b) => b.receivedAt.compareTo(a.receivedAt)))
      secret.toSummary(askedBy: askedBy[secret.id]),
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
