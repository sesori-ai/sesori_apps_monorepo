import "dart:math";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _fakeKey = "sk-FAKE-7f3a9c-DO-NOT-LEAK";

PageQuestion _question({required String id, required PageQuestionKind kind}) =>
    PageQuestion(id: id, title: "Question $id", body: null, images: const [], kind: kind, isRequired: false);

const _ephemeralKey = PageQuestionKind.secret(form: PageSecretForm.key, retention: PageSecretRetention.ephemeral);
const _ephemeralLogin = PageQuestionKind.secret(
  form: PageSecretForm.usernamePassword,
  retention: PageSecretRetention.ephemeral,
);

final _page = PendingPage(
  id: "page-1",
  sessionId: "ses-1",
  displaySessionId: null,
  title: "Keys",
  intro: null,
  sections: [
    PageSection(
      heading: null,
      body: null,
      images: const [],
      questions: [
        _question(id: "key", kind: _ephemeralKey),
        _question(id: "login", kind: _ephemeralLogin),
        _question(id: "name", kind: const PageQuestionKind.text()),
      ],
    ),
  ],
);

const _answers = [
  PageAnswer(
    questionId: "key",
    value: PageAnswerValue.secretKey(key: _fakeKey),
    note: null,
  ),
  PageAnswer(
    questionId: "login",
    value: PageAnswerValue.secretLogin(username: "octocat", password: _fakeKey),
    note: null,
  ),
  PageAnswer(
    questionId: "name",
    value: PageAnswerValue.text(text: "Ada"),
    note: null,
  ),
];

void main() {
  late EphemeralSecretRepository repository;
  late SecretService secrets;

  setUp(() {
    repository = EphemeralSecretRepository();
    secrets = SecretService(secrets: repository, random: Random(0));
  });

  String secretIdOf(PageAnswer answer) => switch (answer.value) {
    PageSecretProvided(:final secretId) => secretId,
    _ => fail("Not a secret marker: ${answer.questionId}"),
  };

  test("swaps each secret for its id and keeps the value, title and receivers", () {
    final kept = secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    expect(kept.map((answer) => answer.value), [
      isA<PageSecretProvided>(),
      isA<PageSecretProvided>(),
      _answers[2].value,
    ]);
    expect(secretIdOf(kept[0]), startsWith("sec_"));
    expect(secretIdOf(kept[0]), isNot(secretIdOf(kept[1])));
    expect(kept.map((answer) => answer.toJson().toString()).join(), isNot(contains(_fakeKey)));

    final key = repository.find(id: secretIdOf(kept[0]));
    expect(key?.value, isA<SecretKeyValue>().having((value) => value.key, "key", _fakeKey));
    expect(key?.value.form, PageSecretForm.key);
    expect(key?.title, "Question key");
    expect(key?.receiverSessionIds, {"ses-1"});

    expect(
      repository.find(id: secretIdOf(kept[1]))?.value,
      isA<SecretLoginValue>()
          .having((value) => value.username, "username", "octocat")
          .having((value) => value.password, "password", _fakeKey),
    );
  });

  test("drops a secret a day after the user gave it", () {
    fakeAsync((async) {
      final kept = secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

      async.elapse(EphemeralSecretRepository.lifetime - const Duration(minutes: 1));
      expect(repository.find(id: secretIdOf(kept[0])), isNotNull);

      async.elapse(const Duration(minutes: 1));
      expect(repository.find(id: secretIdOf(kept[0])), isNull);
      expect(repository.find(id: secretIdOf(kept[1])), isNull);
    });
  });

  test("discard drops the secrets of a submit that did not settle", () {
    final kept = secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    secrets.discard(answers: kept);

    expect(repository.find(id: secretIdOf(kept[0])), isNull);
    expect(repository.find(id: secretIdOf(kept[1])), isNull);
  });

  test("dispose drops every secret", () {
    final kept = secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    repository.dispose();

    expect(repository.find(id: secretIdOf(kept[0])), isNull);
  });
}
