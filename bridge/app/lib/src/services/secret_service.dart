import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/ephemeral_secret_repository.dart";
import "../repositories/models/stored_secret.dart";

/// Takes the secrets users give on secret questions.
///
/// A submit's secret answers come here before anything stores, logs or
/// relays the answers: each value goes into [EphemeralSecretRepository] and
/// the answer becomes a [PageSecretProvided] that names it. Pages may ask
/// only for ephemeral secrets until the bridge has an OS secret store.
class SecretService({required final EphemeralSecretRepository _secrets, required final Random _random}) {
  static const String _idPrefix = "sec_";
  static const int _idBytes = 16;

  /// [answers] with each secret swapped for the id it is now kept under.
  /// Only [receiverSessionIds], the sessions the answer notice goes to, may
  /// use the secrets. Call this only after the answers were validated
  /// against [page], so each secret answers a secret question of its form.
  List<PageAnswer> intake({
    required PendingPage page,
    required List<PageAnswer> answers,
    required Set<String> receiverSessionIds,
  }) {
    final questions = {
      for (final section in page.sections)
        for (final question in section.questions) question.id: question,
    };
    PageAnswer keep({required PageAnswer answer, required String title, required SecretValue value}) {
      final secret = StoredSecret(
        id: _newId(),
        value: value,
        title: title,
        receiverSessionIds: receiverSessionIds,
        receivedAt: clock.now(),
        alwaysAllowed: false,
        lastUsedAt: null,
      );
      _secrets.save(secret: secret);
      return PageAnswer(
        questionId: answer.questionId,
        value: PageSecretProvided(secretId: secret.id),
        note: answer.note,
      );
    }

    return [
      for (final answer in answers)
        switch ((questions[answer.questionId], answer.value)) {
          (PageQuestion(:final title, kind: PageSecretInput()), PageSecretKeyAnswer(:final key)) => keep(
            answer: answer,
            title: title,
            value: SecretKeyValue(key: key),
          ),
          (
            PageQuestion(:final title, kind: PageSecretInput()),
            PageSecretLoginAnswer(:final username, :final password),
          ) =>
            keep(
              answer: answer,
              title: title,
              value: SecretLoginValue(username: username, password: password),
            ),
          _ => answer,
        },
    ];
  }

  /// Drops the secrets [answers] name, for a submit that [intake] took but
  /// that did not settle its page.
  void discard({required List<PageAnswer> answers}) {
    for (final answer in answers) {
      if (answer.value case PageSecretProvided(:final secretId)) _secrets.delete(id: secretId);
    }
  }

  String _newId() {
    final bytes = List<int>.generate(_idBytes, (_) => _random.nextInt(256));
    return "$_idPrefix${base64Url.encode(bytes).replaceAll("=", "")}";
  }
}
