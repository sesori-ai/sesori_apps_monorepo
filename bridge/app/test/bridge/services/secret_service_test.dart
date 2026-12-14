import "dart:async";
import "dart:math";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge/src/repositories/secret_repository.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";
import "../../helpers/test_database.dart";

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
  late AppDatabase database;
  late SecretRepository repository;
  late SecretService secrets;

  setUp(() {
    database = createTestDatabase();
    addTearDown(database.close);
    repository = buildTestSecretRepository(database: database);
    secrets = SecretService(secrets: repository, random: Random(0));
  });

  String secretIdOf(PageAnswer answer) => switch (answer.value) {
    PageSecretProvided(:final secretId) => secretId,
    _ => fail("Not a secret marker: ${answer.questionId}"),
  };

  test("swaps each secret for its id and keeps the value, title and receivers", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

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
    expect(key?.retention, PageSecretRetention.ephemeral);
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
      late final List<PageAnswer> kept;
      unawaited(
        secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"}).then((answers) => kept = answers),
      );
      async.flushMicrotasks();

      async.elapse(EphemeralSecretRepository.lifetime - const Duration(minutes: 1));
      expect(repository.find(id: secretIdOf(kept[0])), isNotNull);

      async.elapse(const Duration(minutes: 1));
      expect(repository.find(id: secretIdOf(kept[0])), isNull);
      expect(repository.find(id: secretIdOf(kept[1])), isNull);
    });
  });

  test("discard drops the secrets of a submit that did not settle", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    await secrets.discard(answers: kept);

    expect(repository.find(id: secretIdOf(kept[0])), isNull);
    expect(repository.find(id: secretIdOf(kept[1])), isNull);
  });

  test("dispose drops every ephemeral secret", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    repository.dispose();

    expect(repository.find(id: secretIdOf(kept[0])), isNull);
  });

  group("persistent", () {
    late FakeOsSecretStorageApi storage;

    final persistentPage = PendingPage(
      id: "page-2",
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
            _question(
              id: "login",
              kind: const PageQuestionKind.secret(
                form: PageSecretForm.usernamePassword,
                retention: PageSecretRetention.persistent,
              ),
            ),
          ],
        ),
      ],
    );

    setUp(() async {
      storage = FakeOsSecretStorageApi(available: true);
      repository = SecretRepository(
        ephemeral: EphemeralSecretRepository(),
        persistent: await PersistentSecretRepository.load(
          storage: storage,
          dao: PersistentSecretDao(database: database),
        ),
      );
      addTearDown(repository.dispose);
      secrets = SecretService(secrets: repository, random: Random(0));
    });

    test("a persistent secret goes to the secret store, an ephemeral one stays in memory", () async {
      final kept = await secrets.intake(
        page: persistentPage,
        answers: _answers.take(2).toList(),
        receiverSessionIds: {"ses-1"},
      );

      expect(repository.find(id: secretIdOf(kept[1]))?.retention, PageSecretRetention.persistent);
      expect(storage.values.keys, [secretIdOf(kept[1])]);
      expect(repository.find(id: secretIdOf(kept[0]))?.retention, PageSecretRetention.ephemeral);
    });

    test("a secret the store refuses drops the ones kept before it", () async {
      storage.available = false;
      repository = SecretRepository(
        ephemeral: EphemeralSecretRepository(),
        persistent: await PersistentSecretRepository.load(
          storage: storage,
          dao: PersistentSecretDao(database: database),
        ),
      );
      secrets = SecretService(secrets: repository, random: Random(0));

      await expectLater(
        secrets.intake(page: persistentPage, answers: _answers.take(2).toList(), receiverSessionIds: {"ses-1"}),
        throwsStateError,
      );

      expect(repository.all(), isEmpty);
    });
  });
}
