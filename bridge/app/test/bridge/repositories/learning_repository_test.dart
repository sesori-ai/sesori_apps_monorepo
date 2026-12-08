import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/learning_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:test/test.dart";

void main() {
  late Directory root;
  late LearningRepository learning;

  SesoriAgent member({required String id, required SesoriAgentRole role, required String profileId}) => SesoriAgent(
    id: id,
    profileId: profileId,
    role: role,
    name: id,
    label: null,
    sessionId: "session-$id",
    pluginId: "fake",
    pause: null,
    createdAt: DateTime.utc(2026, 12),
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync("learning_repository_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    learning = LearningRepository(
      files: const FilesystemApi(),
      directoryOf: ({required profileId}) => p.join(root.path, profileId),
    );
  });

  test("has no instructions until they are written, then reads them back", () async {
    final agent = member(id: "agent-1", role: SesoriAgentRole.agent, profileId: "profile-1");

    expect(await learning.readInstructions(member: agent), isNull);

    await learning.writeInstructions(member: agent, text: "Keep the SEO pages current. ✓");
    expect(await learning.readInstructions(member: agent), "Keep the SEO pages current. ✓");

    await learning.writeInstructions(member: agent, text: "Shorter.");
    expect(await learning.readInstructions(member: agent), "Shorter.");
    // Replaced whole, through a file that is gone afterwards.
    expect(
      Directory(p.join(root.path, "profile-1", "instructions")).listSync().map((entry) => p.basename(entry.path)),
      [
        "agent-1.md",
      ],
    );
  });

  test("keeps the orchestrator's instructions by profile, whichever session runs it", () async {
    final first = member(id: "agent-1", role: SesoriAgentRole.orchestrator, profileId: "profile-1");
    final recreated = member(id: "agent-2", role: SesoriAgentRole.orchestrator, profileId: "profile-1");
    final otherProfile = member(id: "agent-3", role: SesoriAgentRole.orchestrator, profileId: "profile-2");

    await learning.writeInstructions(member: first, text: "Be brief.");

    expect(await learning.readInstructions(member: recreated), "Be brief.");
    expect(await learning.readInstructions(member: otherProfile), isNull);
    expect(File(p.join(root.path, "profile-1", "instructions", "orchestrator.md")).existsSync(), isTrue);
  });

  test("only the owner can open the instructions", () async {
    final agent = member(id: "agent-1", role: SesoriAgentRole.agent, profileId: "profile-1");

    await learning.writeInstructions(member: agent, text: "Private.");

    final folder = p.join(root.path, "profile-1", "instructions");
    expect(File(p.join(folder, "agent-1.md")).statSync().mode & 0x1FF, 0x180);
    expect(Directory(folder).statSync().mode & 0x1FF, 0x1C0);
  }, testOn: "!windows");

  test("refuses to write instructions over 4 KB, keeping the old ones", () async {
    final agent = member(id: "agent-1", role: SesoriAgentRole.agent, profileId: "profile-1");
    await learning.writeInstructions(member: agent, text: "Kept.");

    await expectLater(learning.writeInstructions(member: agent, text: "a" * 4097), throwsArgumentError);
    expect(await learning.readInstructions(member: agent), "Kept.");
  });

  test("reads a file edited past 4 KB as its first 4 KB", () async {
    final agent = member(id: "agent-1", role: SesoriAgentRole.agent, profileId: "profile-1");
    await learning.writeInstructions(member: agent, text: "Kept.");
    File(p.join(root.path, "profile-1", "instructions", "agent-1.md")).writeAsStringSync("a" * 5000);

    expect(await learning.readInstructions(member: agent), "a" * 4096);
  });

  test("instructions fit in 4 KB of UTF-8", () {
    expect(LearningRepository.instructionsFit(text: "a" * 4096), isTrue);
    expect(LearningRepository.instructionsFit(text: "a" * 4097), isFalse);
    // Two bytes each.
    expect(LearningRepository.instructionsFit(text: "é" * 2049), isFalse);
  });
}
