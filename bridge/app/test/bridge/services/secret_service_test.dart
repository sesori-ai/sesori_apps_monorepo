import "dart:async";

import "package:clock/clock.dart";
import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/secret_permission.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";
import "../../helpers/test_database.dart";

const _fakeKey = "sk-FAKE-7f3a9c-DO-NOT-LEAK";

PageQuestion _question({required String id, required PageQuestionKind kind}) =>
    PageQuestion(id: id, title: "Question $id", body: null, images: const [], kind: kind, isRequired: false);

const _ephemeralKey = PageQuestionKind.secret(
  name: null,
  note: null,
  form: PageSecretForm.key,
  retention: PageSecretRetention.ephemeral,
);
const _ephemeralLogin = PageQuestionKind.secret(
  name: null,
  note: null,
  form: PageSecretForm.usernamePassword,
  retention: PageSecretRetention.ephemeral,
);

final _page = _pageOf(
  questions: [
    _question(id: "key", kind: _ephemeralKey),
    _question(id: "login", kind: _ephemeralLogin),
    _question(id: "name", kind: const PageQuestionKind.text()),
  ],
);

PendingPage _pageOf({required List<PageQuestion> questions}) => PendingPage(
  id: "page-1",
  sessionId: "ses-1",
  displaySessionId: null,
  title: "Keys",
  intro: null,
  sections: [PageSection(heading: null, body: null, images: const [], questions: questions)],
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
  late SecretService secrets;

  setUp(() async {
    database = createTestDatabase();
    addTearDown(database.close);
    secrets = await loadTestSecretService(database: database);
  });

  String secretIdOf(PageAnswer answer) => switch (answer.value) {
    PageSecretProvided(:final secretId) => secretId,
    _ => fail("Not a secret marker: ${answer.questionId}"),
  };

  test("a secret is kept under its own name and note, or under the question's title without a name", () async {
    PageQuestionKind kind({required String? name, required String? note}) => PageQuestionKind.secret(
      form: PageSecretForm.key,
      retention: PageSecretRetention.ephemeral,
      name: name,
      note: note,
    );
    final page = _pageOf(
      questions: [
        _question(
          id: "named",
          kind: kind(name: "Gmail app password: acme", note: "Mail clean-up"),
        ),
        _question(id: "old", kind: kind(name: null, note: null)),
      ],
    );

    await secrets.intake(
      page: page,
      answers: const [
        PageAnswer(
          questionId: "named",
          value: PageSecretKeyAnswer(key: "a"),
          note: null,
        ),
        PageAnswer(
          questionId: "old",
          value: PageSecretKeyAnswer(key: "b"),
          note: null,
        ),
      ],
      receiverSessionIds: {"ses-1"},
    );

    expect(
      secrets.all().map((secret) => (secret.title, secret.note)),
      unorderedEquals([("Gmail app password: acme", "Mail clean-up"), ("Question old", null)]),
    );
  });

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

    final key = secrets.find(id: secretIdOf(kept[0]));
    expect(key?.value, isA<SecretKeyValue>().having((value) => value.key, "key", _fakeKey));
    expect(key?.value.form, PageSecretForm.key);
    expect(key?.title, "Question key");
    expect(key?.retention, PageSecretRetention.ephemeral);
    expect(key?.receiverSessionIds, {"ses-1"});

    expect(
      secrets.find(id: secretIdOf(kept[1]))?.value,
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
      expect(secrets.find(id: secretIdOf(kept[0])), isNotNull);

      async.elapse(const Duration(minutes: 1));
      expect(secrets.find(id: secretIdOf(kept[0])), isNull);
      expect(secrets.find(id: secretIdOf(kept[1])), isNull);
    });
  });

  test("discard drops the secrets of a submit that did not settle", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    await secrets.discard(answers: kept);

    expect(secrets.find(id: secretIdOf(kept[0])), isNull);
    expect(secrets.find(id: secretIdOf(kept[1])), isNull);
  });

  test("dispose drops every ephemeral secret", () async {
    final kept = await secrets.intake(page: _page, answers: _answers, receiverSessionIds: {"ses-1"});

    secrets.dispose();

    expect(secrets.find(id: secretIdOf(kept[0])), isNull);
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
                name: null,
                note: null,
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
      secrets = await loadTestSecretService(database: database, storage: storage);
      addTearDown(secrets.dispose);
    });

    test("a persistent secret goes to the secret store, an ephemeral one stays in memory", () async {
      final kept = await secrets.intake(
        page: persistentPage,
        answers: _answers.take(2).toList(),
        receiverSessionIds: {"ses-1"},
      );

      expect(secrets.find(id: secretIdOf(kept[1]))?.retention, PageSecretRetention.persistent);
      expect(storage.values.keys, [secretIdOf(kept[1])]);
      expect(secrets.find(id: secretIdOf(kept[0]))?.retention, PageSecretRetention.ephemeral);
    });

    test("a secret the store refuses drops the ones kept before it", () async {
      storage.available = false;
      secrets = await loadTestSecretService(database: database, storage: storage);

      await expectLater(
        secrets.intake(page: persistentPage, answers: _answers.take(2).toList(), receiverSessionIds: {"ses-1"}),
        throwsA(isA<SecretNotKeptException>()),
      );

      expect(secrets.all(), isEmpty);
    });

    test("summaries list the secrets newest first, with metadata only", () async {
      final seeded = await loadTestSecrets(database: database, storage: storage);
      addTearDown(seeded.service.dispose);
      await seeded.save(
        secret: StoredSecret(
          note: null,
          id: "old",
          value: const SecretKeyValue(key: "sk-live-1"),
          title: "API key",
          retention: PageSecretRetention.ephemeral,
          receiverSessionIds: {"ses-a"},
          receivedAt: DateTime.utc(2026),
          permission: const SecretAlwaysAllowed(),
          formerNames: const {},
          lastUsedAt: DateTime.utc(2026, 1, 1, 2),
        ),
      );
      await seeded.save(
        secret: StoredSecret(
          note: null,
          id: "new",
          value: const SecretLoginValue(username: "ana", password: "hunter2"),
          title: "Staging login",
          retention: PageSecretRetention.persistent,
          receiverSessionIds: {"ses-b"},
          receivedAt: DateTime.utc(2026, 1, 1, 1),
          permission: const SecretAsks(times: {}),
          formerNames: const {},
          lastUsedAt: null,
        ),
      );

      final summaries = seeded.service.summaries(
        users: {
          "old": [_agent(id: "agent-a", name: "Builder")],
        },
      );

      expect(summaries, [
        SesoriSecretSummary(
          note: null,
          id: "new",
          title: "Staging login",
          form: PageSecretForm.usernamePassword,
          retention: PageSecretRetention.persistent,
          askedBy: null,
          usableBy: const [],
          receivedAt: DateTime.utc(2026, 1, 1, 1).millisecondsSinceEpoch,
          expiresAt: null,
          lastUsedAt: null,
          alwaysAllowed: false,
          permission: const SesoriSecretPermission.ask(endedAt: null),
        ),
        SesoriSecretSummary(
          note: null,
          id: "old",
          title: "API key",
          form: PageSecretForm.key,
          retention: PageSecretRetention.ephemeral,
          askedBy: "Builder",
          usableBy: const ["Builder"],
          receivedAt: DateTime.utc(2026).millisecondsSinceEpoch,
          expiresAt: DateTime.utc(2026, 1, 2).millisecondsSinceEpoch,
          lastUsedAt: DateTime.utc(2026, 1, 1, 2).millisecondsSinceEpoch,
          alwaysAllowed: true,
          permission: const SesoriSecretPermission.always(),
        ),
      ]);
      expect(summaries.map((summary) => summary.toJson().toString()).join(), isNot(contains("hunter2")));
      expect(storage.values.keys, ["new"]);
    });

    test("a locked secret is found by its title, only for the sessions it was given to", () async {
      final first = await loadTestSecrets(database: database, storage: storage);
      await first.save(
        secret: StoredSecret(
          note: null,
          id: "key",
          value: const SecretKeyValue(key: "sk"),
          title: "GitHub token",
          retention: PageSecretRetention.persistent,
          receiverSessionIds: {"ses-a"},
          receivedAt: DateTime.utc(2026),
          permission: const SecretAsks(times: {}),
          formerNames: const {},
          lastUsedAt: null,
        ),
      );
      first.service.dispose();
      storage.available = false;

      final next = await loadTestSecretService(database: database, storage: storage);
      addTearDown(next.dispose);

      expect(next.canPersist, isFalse);
      expect(next.find(id: "key"), isNull);
      expect(next.findLocked(id: "key")?.title, "GitHub token");
      expect(next.findLockedTitled(title: "GitHub token", sessionId: "ses-a")?.id, "key");
      expect(next.findLockedTitled(title: "GitHub token", sessionId: "ses-b"), isNull);
    });

    group("allowed for a time", () {
      final start = DateTime.utc(2026, 5, 4, 10);
      late DateTime now;
      late TestSecrets seeded;

      Future<void> save({required String id, required PageSecretRetention retention}) => seeded.save(
        secret: StoredSecret(
          note: null,
          id: id,
          value: const SecretKeyValue(key: _fakeKey),
          title: "Shop key",
          retention: retention,
          receiverSessionIds: {"ses-a", "ses-b"},
          receivedAt: start.subtract(const Duration(hours: 20)),
          permission: const SecretAsks(times: {}),
          formerNames: const {},
          lastUsedAt: null,
        ),
      );

      Future<T> at<T>({required DateTime time, required Future<T> Function() action}) async {
        now = time;
        return await withClock(Clock(() => now), action);
      }

      Future<void> allow({required String id, required Set<String> agentIds, required Duration duration}) => at(
        time: start,
        action: () => seeded.service.allowForTime(id: id, agentIds: agentIds, duration: duration, keepsAlways: false),
      );

      Future<bool> runs({required String agentId, required DateTime time, String id = "key"}) => at(
        time: time,
        action: () => seeded.service.runsWithoutAsking(id: id, agentId: agentId),
      );

      setUp(() async {
        seeded = await loadTestSecrets(database: database, storage: storage);
        addTearDown(seeded.service.dispose);
        await save(id: "key", retention: PageSecretRetention.persistent);
      });

      test("covers only that secret and agent, and ends by itself", () async {
        await save(id: "other", retention: PageSecretRetention.persistent);
        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 2));

        expect(await runs(agentId: "a", time: start), isTrue);
        expect(await runs(agentId: "b", time: start), isFalse);
        expect(await runs(agentId: "a", time: start, id: "other"), isFalse);
        expect(await runs(agentId: "a", time: start.add(const Duration(minutes: 119))), isTrue);
        expect(await runs(agentId: "a", time: start.add(const Duration(hours: 2))), isFalse);
      });

      test("once seen as over, it stays over after the clock moves back", () async {
        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 2));

        expect(await runs(agentId: "a", time: start.add(const Duration(days: 1))), isFalse);
        expect(await runs(agentId: "a", time: start.add(const Duration(hours: 1))), isFalse);
      });

      test("ends when the clock moves back before it began or before the secret's last use", () async {
        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 9));
        expect(await runs(agentId: "a", time: start.subtract(const Duration(seconds: 30))), isTrue);
        expect(await runs(agentId: "a", time: start.subtract(const Duration(minutes: 2))), isFalse);
        expect(await runs(agentId: "a", time: start), isFalse);

        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 9));
        await seeded.service.markUsed(id: "key", at: start.add(const Duration(hours: 8)));
        expect(await runs(agentId: "a", time: start.add(const Duration(hours: 1))), isFalse);
      });

      test("survives a restart until its end, and follows the agent to a new session", () async {
        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 2));
        await seeded.service.moveReceiver(from: "ses-a", to: "ses-c");

        seeded = await loadTestSecrets(database: database, storage: storage);
        addTearDown(seeded.service.dispose);

        expect(await runs(agentId: "a", time: start.add(const Duration(hours: 1))), isTrue);
        expect(await runs(agentId: "a", time: start.add(const Duration(hours: 3))), isFalse);
      });

      test("is cut to the life of a secret deleted after a day", () async {
        await save(id: "day", retention: PageSecretRetention.ephemeral);
        await allow(id: "day", agentIds: {"a"}, duration: const Duration(days: 7));

        expect(seeded.service.find(id: "day")?.permission, _until(start.add(const Duration(hours: 4))));
      });

      test("a second agent's time leaves the first one's, and asking each time ends both for good", () async {
        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 1));
        await allow(id: "key", agentIds: {"b"}, duration: const Duration(hours: 2));
        expect(await runs(agentId: "a", time: start), isTrue);
        expect(await runs(agentId: "b", time: start), isTrue);

        await seeded.service.setAlwaysAllowed(id: "key", alwaysAllowed: false);
        seeded = await loadTestSecrets(database: database, storage: storage);
        addTearDown(seeded.service.dispose);
        expect(await runs(agentId: "a", time: start), isFalse);
        expect(await runs(agentId: "b", time: start), isFalse);
      });

      test("a time takes the place of always allow", () async {
        await seeded.service.setAlwaysAllowed(id: "key", alwaysAllowed: true);
        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 1));

        expect(await runs(agentId: "a", time: start), isTrue);
        expect(await runs(agentId: "b", time: start), isFalse);
        expect(await runs(agentId: "a", time: start.add(const Duration(hours: 1))), isFalse);
      });

      for (final revokeFirst in [true, false]) {
        test("a revoke ${revokeFirst ? "just before" : "just after"} an over time is marked stays, "
            "though another agent's time runs", () async {
          await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 1));
          await allow(id: "key", agentIds: {"b"}, duration: const Duration(hours: 9));

          await at(
            time: start.add(const Duration(hours: 2)),
            action: () {
              Future<void> revoke() => seeded.service.setAlwaysAllowed(id: "key", alwaysAllowed: false);
              Future<void> mark() => seeded.service.endOverTimes(id: "key");
              return Future.wait(revokeFirst ? [revoke(), mark()] : [mark(), revoke()]);
            },
          );

          expect(await runs(agentId: "b", time: start.add(const Duration(hours: 2))), isFalse);
          seeded = await loadTestSecrets(database: database, storage: storage);
          addTearDown(seeded.service.dispose);
          expect(await runs(agentId: "b", time: start.add(const Duration(hours: 2))), isFalse);
        });
      }

      test("times given to two agents at once both hold", () async {
        await Future.wait([
          allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 1)),
          allow(id: "key", agentIds: {"b"}, duration: const Duration(hours: 1)),
        ]);
        expect(await runs(agentId: "a", time: start), isTrue);
        expect(await runs(agentId: "b", time: start), isTrue);
      });

      test("asks when the permission can't be read", () async {
        await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 1));
        await database.customStatement("UPDATE persistent_secrets SET time_permissions_json = '{\"byAgentId\": 1}'");
        seeded = await loadTestSecrets(database: database, storage: storage);
        addTearDown(seeded.service.dispose);
        expect(await runs(agentId: "a", time: start), isFalse);
      });

      group("while the database refuses writes", () {
        Future<void> refuseWrites() => database.customStatement(
          "CREATE TRIGGER fail BEFORE UPDATE ON persistent_secrets BEGIN SELECT RAISE(ABORT, 'disk full'); END",
        );

        test("a revoke fails and changes nothing, before and after a restart", () async {
          for (final alwaysAllowed in [true, false]) {
            await database.customStatement("DROP TRIGGER IF EXISTS fail");
            if (alwaysAllowed) {
              await seeded.service.setAlwaysAllowed(id: "key", alwaysAllowed: true);
            } else {
              await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 1));
            }
            await refuseWrites();

            await expectLater(
              seeded.service.setAlwaysAllowed(id: "key", alwaysAllowed: false),
              throwsA(anything),
            );
            expect(await runs(agentId: "a", time: start), isTrue);
            final restarted = await loadTestSecrets(database: database, storage: storage);
            addTearDown(restarted.service.dispose);
            for (final service in [seeded.service, restarted.service]) {
              expect(
                service
                    .summaries(
                      users: {
                        "key": [_agent(id: "a", name: "Orders")],
                      },
                    )
                    .single
                    .permission,
                alwaysAllowed ? isA<SesoriSecretAlwaysAllowed>() : isA<SesoriSecretAllowedForTime>(),
              );
            }
          }
        });

        test("a time that is over still runs nothing", () async {
          await allow(id: "key", agentIds: {"a"}, duration: const Duration(hours: 1));
          await refuseWrites();
          expect(await runs(agentId: "a", time: start.add(const Duration(hours: 2))), isFalse);
        });
      });
    });
  });
}

Matcher _until(DateTime end) => isA<SecretAsks>().having(
  (permission) => [for (final time in permission.times.values) time.until],
  "ends",
  [end.millisecondsSinceEpoch],
);

SesoriAgent _agent({required String id, required String name}) => SesoriAgent(
  id: id,
  profileId: "profile-1",
  role: SesoriAgentRole.agent,
  name: name,
  label: null,
  sessionId: "ses-$id",
  sessionNumber: 1,
  pluginId: "codex",
  pause: null,
  createdAt: DateTime.utc(2026),
  retiredAt: null,
);
