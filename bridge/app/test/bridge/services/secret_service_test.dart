import "dart:async";
import "dart:math";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/secret_store.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _fakeKey = "sk-FAKE-7f3a9c-DO-NOT-LEAK";

PageQuestion _question({required String id, required PageQuestionKind kind}) =>
    PageQuestion(id: id, title: "Question $id", body: null, images: const [], kind: kind, isRequired: false);

const _ephemeralKey = PageQuestionKind.secret(form: PageSecretForm.key, retention: PageSecretRetention.ephemeral);
const _persistentLogin = PageQuestionKind.secret(
  form: PageSecretForm.usernamePassword,
  retention: PageSecretRetention.persistent,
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
        _question(id: "login", kind: _persistentLogin),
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
  late SecretService secrets;

  setUp(() {
    secrets = SecretService(persistent: MemorySecretStore(), ephemeral: MemorySecretStore(), random: Random(0));
  });

  /// Runs [future] to completion inside [async].
  T settle<T>(FakeAsync async, Future<T> future) {
    late T value;
    unawaited(future.then((result) => value = result));
    async.flushMicrotasks();
    return value;
  }

  String secretIdOf(PageAnswer answer) => switch (answer.value) {
    PageSecretProvided(:final secretId) => secretId,
    _ => fail("Not a secret marker: ${answer.questionId}"),
  };

  test("swaps each secret for its id and keeps the value, form, retention and receivers", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    expect(kept.map((answer) => answer.value), [
      isA<PageSecretProvided>(),
      isA<PageSecretProvided>(),
      _answers[2].value,
    ]);
    expect(secretIdOf(kept[0]), startsWith("sec_"));
    expect(secretIdOf(kept[0]), isNot(secretIdOf(kept[1])));
    expect(kept.map((answer) => answer.toJson().toString()).join(), isNot(contains(_fakeKey)));

    final key = await secrets.find(id: secretIdOf(kept[0]));
    expect(key?.value, isA<SecretKeyValue>().having((value) => value.key, "key", _fakeKey));
    expect(key?.value.form, PageSecretForm.key);
    expect(key?.retention, PageSecretRetention.ephemeral);
    expect(key?.title, "Question key");
    expect(key?.receiverSessionIds, {"ses-1"});

    final login = await secrets.find(id: secretIdOf(kept[1]));
    expect(
      login?.value,
      isA<SecretLoginValue>()
          .having((value) => value.username, "username", "octocat")
          .having((value) => value.password, "password", _fakeKey),
    );
    expect(login?.retention, PageSecretRetention.persistent);
  });

  test("drops an ephemeral secret a day after the user gave it, and keeps a persistent one", () {
    fakeAsync((async) {
      final kept = settle(async, secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"}));

      async.elapse(SecretService.ephemeralLifetime - const Duration(minutes: 1));
      expect(settle(async, secrets.find(id: secretIdOf(kept[0]))), isNotNull);

      async.elapse(const Duration(minutes: 1));
      expect(settle(async, secrets.find(id: secretIdOf(kept[0]))), isNull);
      expect(settle(async, secrets.find(id: secretIdOf(kept[1]))), isNotNull);
    });
  });

  test("discard drops the secrets of a submit that did not settle", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    await secrets.discard(answers: kept);

    expect(await secrets.find(id: secretIdOf(kept[0])), isNull);
    expect(await secrets.find(id: secretIdOf(kept[1])), isNull);
  });

  test("dispose drops every ephemeral secret", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    secrets.dispose();

    expect(await secrets.find(id: secretIdOf(kept[0])), isNull);
  });
}
