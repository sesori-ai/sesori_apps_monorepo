import "dart:io";

import "package:sesori_bridge/src/api/database/daos/persistent_secret_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/ephemeral_secret_repository.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/persistent_secret_repository.dart";
import "package:sesori_bridge/src/repositories/secret_repository.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/pages/page_draft_arguments_mapper.dart";
import "package:sesori_bridge/src/services/page_draft_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/agent_page_test_support.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/test_database.dart";

PageDraft _draft({required String title, required PageSecretRetention retention}) => PageDraft(
  title: "Deploy",
  intro: null,
  sections: [
    PageSectionDraft(
      heading: null,
      body: null,
      images: const [],
      questions: [
        PageQuestionDraft(
          id: "token",
          title: title,
          body: null,
          images: const [],
          kind: PageSecretDraft(form: PageSecretForm.key, retention: retention),
          isRequired: true,
        ),
      ],
    ),
  ],
);

void main() {
  late AppDatabase database;
  late FakeOsSecretStorageApi storage;

  Future<PageDraftService> load() async => buildTestPageDraftService(
    imagesRoot: Directory.systemTemp.path,
    secrets: SecretRepository(
      ephemeral: EphemeralSecretRepository(),
      persistent: await PersistentSecretRepository.load(
        storage: storage,
        dao: PersistentSecretDao(database: database),
      ),
    ),
  );

  setUp(() {
    database = createTestDatabase();
    addTearDown(database.close);
    storage = FakeOsSecretStorageApi(available: true);
  });

  test("a computer whose secret store opens files a persistent secret question", () async {
    final drafts = await load();

    final result = await drafts.compose(
      sessionId: "ses-a",
      draft: _draft(title: "GitHub token", retention: PageSecretRetention.persistent),
    );

    expect(result, isA<PageComposed>());
  });

  test("asking again for a saved secret whose store is locked is refused, never filed", () async {
    final saved = await PersistentSecretRepository.load(
      storage: storage,
      dao: PersistentSecretDao(database: database),
    );
    await saved.save(
      secret: StoredSecret(
        id: "sec-1",
        value: const SecretKeyValue(key: "sk"),
        title: "GitHub token",
        retention: PageSecretRetention.persistent,
        receiverSessionIds: {"ses-a"},
        receivedAt: DateTime.utc(2026),
        alwaysAllowed: false,
        lastUsedAt: null,
      ),
    );
    storage.available = false;
    final drafts = await load();

    for (final retention in [PageSecretRetention.persistent, PageSecretRetention.ephemeral]) {
      final problem = switch (await drafts.compose(
        sessionId: "ses-a",
        draft: _draft(title: "GitHub token", retention: retention),
      )) {
        final PageDraftProblem problem => problem,
        PageComposed() => fail("A saved secret was asked for again"),
      };
      expect(
        problem,
        isA<PageSecretSavedButLocked>().having((p) => p.secretTitle, "secretTitle", "GitHub token"),
      );
      expect(
        const PageDraftArgumentsMapper().problemText(problem: problem),
        "Question token asks again for a saved secret: “GitHub token” is saved but this computer's secret store "
        "is locked right now; try after the next normal login.",
      );
    }
    // Another session never received it, so it may ask, for an ephemeral one.
    expect(
      await drafts.compose(
        sessionId: "ses-b",
        draft: _draft(title: "GitHub token", retention: PageSecretRetention.ephemeral),
      ),
      isA<PageComposed>(),
    );
    expect(storage.values.keys, ["sec-1"]);
  });
}
