import "dart:async";
import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/stored_secret.dart";
import "../repositories/secret_store.dart";

/// Takes the secrets users give on secret questions and keeps them.
///
/// A submit's secret answers come here before anything stores, logs or
/// relays the answers: each value goes into a store and the answer becomes a
/// [PageSecretProvided] that names it. Ephemeral secrets stay in memory and
/// are dropped [ephemeralLifetime] after the user gave them; persistent ones
/// stay until the user deletes them.
class SecretService({
  required final SecretStore _persistent,
  required final MemorySecretStore _ephemeral,
  required final Random _random,
}) {
  static const Duration ephemeralLifetime = Duration(days: 1);
  static const String _idPrefix = "sec_";
  static const int _idBytes = 16;

  final Map<String, Timer> _expiries = <String, Timer>{};

  /// [answers] with each secret swapped for the id it is now kept under.
  /// Only [receiverSessionIds], the sessions the answer notice goes to, may
  /// use the secrets. Call this only after the answers were validated
  /// against [page], so each secret answers a secret question of its form.
  Future<List<PageAnswer>> intake({
    required PendingPage page,
    required List<PageAnswer> answers,
    required Set<String> receiverSessionIds,
  }) async {
    final questions = {
      for (final section in page.sections)
        for (final question in section.questions) question.id: question,
    };
    return [
      for (final answer in answers)
        switch ((questions[answer.questionId], answer.value)) {
          (
            PageQuestion(:final title, kind: PageSecretInput(:final retention)),
            final PageSecretKeyAnswer secret,
          ) =>
            await _keep(
              answer: answer,
              secret: StoredSecret(
                id: _newId(),
                value: SecretKeyValue(key: secret.key),
                retention: retention,
                title: title,
                receiverSessionIds: receiverSessionIds,
                receivedAt: clock.now(),
              ),
            ),
          (
            PageQuestion(:final title, kind: PageSecretInput(:final retention)),
            final PageSecretLoginAnswer secret,
          ) =>
            await _keep(
              answer: answer,
              secret: StoredSecret(
                id: _newId(),
                value: SecretLoginValue(username: secret.username, password: secret.password),
                retention: retention,
                title: title,
                receiverSessionIds: receiverSessionIds,
                receivedAt: clock.now(),
              ),
            ),
          _ => answer,
        },
    ];
  }

  /// Drops the secrets [answers] name, for a submit that [intake] took but
  /// that did not settle its page.
  Future<void> discard({required List<PageAnswer> answers}) async {
    for (final answer in answers) {
      if (answer.value case PageSecretProvided(:final secretId)) await _delete(id: secretId);
    }
  }

  /// Whether this computer can keep a persistent secret. When it can't,
  /// pages may ask only for ephemeral ones.
  bool get canPersist => _persistent.canPersist;

  /// The secret kept under [id], if any.
  Future<StoredSecret?> find({required String id}) async =>
      await _ephemeral.find(id: id) ?? await _persistent.find(id: id);

  /// Drops every ephemeral secret and stops their expiry timers.
  void dispose() {
    for (final timer in _expiries.values) {
      timer.cancel();
    }
    _expiries.clear();
    _ephemeral.clear();
  }

  Future<PageAnswer> _keep({required PageAnswer answer, required StoredSecret secret}) async {
    switch (secret.retention) {
      case PageSecretRetention.persistent:
        await _persistent.save(secret: secret);
      // A retention this build doesn't know gets the shorter life.
      case PageSecretRetention.ephemeral || PageSecretRetention.unknown:
        await _ephemeral.save(secret: secret);
        _expiries[secret.id] = Timer(ephemeralLifetime, () => unawaited(_delete(id: secret.id)));
    }
    return PageAnswer(
      questionId: answer.questionId,
      value: PageSecretProvided(secretId: secret.id),
      note: answer.note,
    );
  }

  Future<void> _delete({required String id}) async {
    _expiries.remove(id)?.cancel();
    await _ephemeral.delete(id: id);
    await _persistent.delete(id: id);
  }

  String _newId() {
    final bytes = List<int>.generate(_idBytes, (_) => _random.nextInt(256));
    return "$_idPrefix${base64Url.encode(bytes).replaceAll("=", "")}";
  }
}
