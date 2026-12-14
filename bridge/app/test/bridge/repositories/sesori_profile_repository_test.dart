import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:test/test.dart";

import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  // A local time with microseconds, which the database keeps as UTC milliseconds.
  final now = DateTime(2026, 12, 8, 9, 0, 0, 123, 456);
  final stored = DateTime.fromMillisecondsSinceEpoch(now.millisecondsSinceEpoch, isUtc: true);

  Future<SesoriProfileRepository> load() => SesoriProfileRepository.load(
    dao: SesoriProfileDao(database: db),
    clock: Clock.fixed(now),
  );

  setUp(() {
    db = createTestDatabase();
    addTearDown(db.close);
  });

  test("has no profiles until one is created, and keeps that across a reload", () async {
    final profiles = await load();
    expect(profiles.hasProfiles, isFalse);

    final main = await profiles.createProfile(
      name: "Main",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    );

    expect(profiles.hasProfiles, isTrue);
    expect((await load()).hasProfiles, isTrue);
    expect(main.id, startsWith("profile-"));
    expect(main.createdAt, stored);
    expect(main.archivedAt, isNull);
  });

  test("lists every profile oldest first with what it was created with", () async {
    final profiles = await load();
    final main = await profiles.createProfile(
      name: "Main",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    );
    final work = await profiles.createProfile(name: "Work", orchestratorPluginId: "codex", orchestratorAccountId: null);

    final listed = await (await load()).listProfiles();

    expect([for (final profile in listed) profile.id]..sort(), [main.id, work.id]..sort());
    expect(
      [
        for (final profile in listed)
          (profile.name, profile.orchestratorPluginId, profile.createdAt, profile.archivedAt),
      ],
      unorderedEquals([("Main", "claude", stored, null), ("Work", "codex", stored, null)]),
    );
  });
}
