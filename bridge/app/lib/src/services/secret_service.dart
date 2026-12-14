import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/stored_secret.dart";
import "../repositories/secret_repository.dart";

/// Takes the secrets users give on secret questions.
///
/// A submit's secret answers come here before anything stores, logs or
/// relays the answers: each value goes into [SecretRepository], kept for its
/// question's retention, and the answer becomes a [PageSecretProvided] that
/// names it.
class SecretService({required final SecretRepository _secrets, required final Random _random}) {
  static const String _idPrefix = "sec_";
  static const int _idBytes = 16;

  /// [answers] with each secret swapped for the id it is now kept under.
  /// Only [receiverSessionIds], the sessions the answer notice goes to, may
  /// use the secrets. Call this only after the answers were validated
  /// against [page], so each secret answers a secret question of its form.
  /// When a secret can't be kept, the ones before it are dropped and the
  /// error is rethrown.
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
            await _secrets.save(secret: secret);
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
      if (answer.value case PageSecretProvided(:final secretId)) await _secrets.delete(id: secretId);
    }
  }

  String _newId() {
    final bytes = List<int>.generate(_idBytes, (_) => _random.nextInt(256));
    return "$_idPrefix${base64Url.encode(bytes).replaceAll("=", "")}";
  }
}
