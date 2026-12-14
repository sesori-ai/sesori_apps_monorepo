import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/ephemeral_secret_repository.dart";
import "../repositories/models/stored_secret.dart";
import "../repositories/persistent_secret_repository.dart";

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
  required final Random _random,
}) {
  static const String _idPrefix = "sec_";
  static const int _idBytes = 16;

  /// Whether pages may ask for persistent secrets on this start.
  bool get canPersist => _persistent.available;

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
          _ => null,
        };
        switch ((questions[answer.questionId], value)) {
          case (PageQuestion(:final title, kind: PageSecretInput(:final retention)), final SecretValue value):
            final secret = StoredSecret(
              id: _newId(),
              value: value,
              title: title,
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

  /// A persistent secret [sessionId] received on a question titled [title],
  /// kept but unusable on this start; asking for it again would make the
  /// user enter it twice.
  LockedSecret? findLockedTitled({required String title, required String sessionId}) => _persistent
      .locked()
      .where((secret) => secret.title == title && secret.receiverSessionIds.contains(sessionId))
      .firstOrNull;

  List<StoredSecret> all() => [..._ephemeral.all(), ..._persistent.all()];

  /// Replaces the kept secret of [secret]'s id. Does nothing once that
  /// secret is gone.
  Future<void> update({required StoredSecret secret}) => switch (secret.retention) {
    PageSecretRetention.persistent => _persistent.update(secret: secret),
    PageSecretRetention.ephemeral || PageSecretRetention.unknown => _ephemeral.update(secret: secret),
  };

  /// Does nothing when no usable secret of [id] is kept.
  Future<void> delete({required String id}) async {
    await _ephemeral.delete(id: id);
    await _persistent.delete(id: id);
  }

  /// Every usable secret, newest first, as Settings › Secrets lists it: no
  /// value, only what the user needs to recognise it. [askedBy] holds the
  /// name of each secret's asker by secret id.
  List<SesoriSecretSummary> summaries({required Map<String, String?> askedBy}) => [
    for (final secret in all()..sort((a, b) => b.receivedAt.compareTo(a.receivedAt)))
      SesoriSecretSummary(
        id: secret.id,
        title: secret.title,
        form: secret.value.form,
        retention: secret.retention,
        askedBy: askedBy[secret.id],
        receivedAt: secret.receivedAt.millisecondsSinceEpoch,
        expiresAt: switch (secret.retention) {
          PageSecretRetention.persistent => null,
          PageSecretRetention.ephemeral || PageSecretRetention.unknown =>
            secret.receivedAt.add(EphemeralSecretRepository.lifetime).millisecondsSinceEpoch,
        },
        lastUsedAt: secret.lastUsedAt?.millisecondsSinceEpoch,
        alwaysAllowed: secret.alwaysAllowed,
      ),
  ];

  /// Drops the ephemeral secrets; persistent ones stay in their store.
  void dispose() => _ephemeral.dispose();

  String _newId() {
    final bytes = List<int>.generate(_idBytes, (_) => _random.nextInt(256));
    return "$_idPrefix${base64Url.encode(bytes).replaceAll("=", "")}";
  }
}
