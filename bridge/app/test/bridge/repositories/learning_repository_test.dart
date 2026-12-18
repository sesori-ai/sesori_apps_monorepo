import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/learning_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_shared/sesori_shared.dart";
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
    sessionNumber: 1,
    pluginId: "fake",
    pause: null,
    retiredAt: null,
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

  group("skills", () {
    SesoriSkill skill({required String id, int createdAt = 1, String text = "Check Search Console first."}) =>
        SesoriSkill(
          id: id,
          name: 'Check "Search Console": first',
          description: "Before any ranking report.",
          audience: const SesoriSkillAudience.agents(agentIds: ["agent-1", "agent-2"]),
          learnedByAgentId: "agent-1",
          createdAt: createdAt,
          text: text,
        );

    test("writes SKILL.md with YAML frontmatter and reads it back", () async {
      final written = skill(id: "check-search-console", text: "# Steps\n\n---\n\n1. Open it.\n");

      await learning.writeSkill(profileId: "profile-1", skill: written);

      expect(await learning.readSkill(profileId: "profile-1", skillId: "check-search-console"), written);
      expect(await learning.readSkill(profileId: "profile-2", skillId: "check-search-console"), isNull);
      final file = File(p.join(root.path, "profile-1", "skills", "check-search-console", "SKILL.md"));
      expect(file.readAsStringSync(), startsWith('---\nname: "Check \\"Search Console\\": first"\n'));
      expect(Directory(file.parent.path).listSync(), hasLength(1), reason: "the temporary file is gone");
    });

    test(
      "reads frontmatter written by hand and skips a file that does not parse or lists no agent for an agent skill",
      () async {
        final folder = Directory(p.join(root.path, "profile-1", "skills"));
        Directory(p.join(folder.path, "by-hand")).createSync(recursive: true);
        File(p.join(folder.path, "by-hand", "SKILL.md")).writeAsStringSync(
          "---\nname: By hand\ndescription: Written in an editor\nscope: everyone\ncreatedAt: 5\n---\nBody\n",
        );
        Directory(p.join(folder.path, "broken")).createSync();
        File(p.join(folder.path, "broken", "SKILL.md")).writeAsStringSync("no frontmatter");
        Directory(p.join(folder.path, "no-agents")).createSync();
        File(p.join(folder.path, "no-agents", "SKILL.md")).writeAsStringSync(
          "---\nname: x\ndescription: x\nscope: agent\ncreatedAt: 1\n---\nx",
        );
        await learning.writeSkill(
          profileId: "profile-1",
          skill: skill(id: "written", createdAt: 9),
        );

        final skills = await learning.skillsOfProfile(profileId: "profile-1");

        expect([for (final skill in skills) skill.id], ["by-hand", "written"]);
        expect(skills.first.audience, const SesoriSkillAudience.everyone(returnToAgentIds: []));
        expect(skills.first.learnedByAgentId, isNull);
        expect(skills.first.text, "Body\n");
        expect(await learning.skillsOfProfile(profileId: "profile-2"), isEmpty);
      },
    );

    test("never reads or writes outside the skills folder", () async {
      File(p.join(root.path, "profile-1", "SKILL.md"))
        ..createSync(recursive: true)
        ..writeAsStringSync("---\nname: x\ndescription: x\nscope: everyone\ncreatedAt: 1\n---\nx");

      expect(await learning.readSkill(profileId: "profile-1", skillId: ".."), isNull);
      expect(await learning.readSkill(profileId: "profile-1", skillId: "../x"), isNull);
      expect(await learning.readSkill(profileId: "..", skillId: "skills"), isNull);
      expect(await learning.skillsOfProfile(profileId: "../profile-1"), isEmpty);
      await expectLater(
        learning.writeSkill(
          profileId: "profile-1",
          skill: skill(id: "../x"),
        ),
        throwsArgumentError,
      );
      await expectLater(
        learning.writeSkill(
          profileId: "../profile-2",
          skill: skill(id: "x"),
        ),
        throwsArgumentError,
      );
    });

    test("records each seed per profile, and never outside the profile's folder", () async {
      expect(learning.skillSeeded(profileId: "profile-1", skill: SeededSkill.prFormat), isFalse);
      await learning.markSkillSeeded(profileId: "profile-1", skill: SeededSkill.prFormat);
      expect(learning.skillSeeded(profileId: "profile-1", skill: SeededSkill.prFormat), isTrue);
      expect(learning.skillSeeded(profileId: "profile-1", skill: SeededSkill.preferences), isFalse);
      expect(learning.skillSeeded(profileId: "profile-2", skill: SeededSkill.prFormat), isFalse);
      expect(File(p.join(root.path, "profile-1", "pr-format-skill-seeded")).existsSync(), isTrue);

      expect(learning.skillSeeded(profileId: "../profile-1", skill: SeededSkill.prFormat), isFalse);
      await expectLater(
        learning.markSkillSeeded(profileId: "../profile-2", skill: SeededSkill.preferences),
        throwsArgumentError,
      );
    });

    test("skips a SKILL.md it cannot read and refuses an agent skill without agents", () async {
      Directory(p.join(root.path, "profile-1", "skills", "folder", "SKILL.md")).createSync(recursive: true);
      await learning.writeSkill(
        profileId: "profile-1",
        skill: skill(id: "written"),
      );

      expect([for (final skill in await learning.skillsOfProfile(profileId: "profile-1")) skill.id], ["written"]);
      await expectLater(
        learning.writeSkill(
          profileId: "profile-1",
          skill: skill(id: "lonely").copyWith(audience: const SesoriSkillAudience.agents(agentIds: [])),
        ),
        throwsArgumentError,
      );
    });

    test("refuses to write a skill over 8 KB", () async {
      await learning.writeSkill(
        profileId: "profile-1",
        skill: skill(id: "full", text: "a" * 8192),
      );

      await expectLater(
        learning.writeSkill(
          profileId: "profile-1",
          skill: skill(id: "full", text: "a" * 8193),
        ),
        throwsArgumentError,
      );
      expect((await learning.readSkill(profileId: "profile-1", skillId: "full"))?.text, "a" * 8192);
    });

    test("reads a text edited by hand past 8 KB cut at a character", () async {
      File(p.join(root.path, "profile-1", "skills", "long", "SKILL.md"))
        ..createSync(recursive: true)
        ..writeAsStringSync("---\nname: x\ndescription: x\nscope: everyone\ncreatedAt: 1\n---\n\na${"é" * 5000}");

      expect((await learning.readSkill(profileId: "profile-1", skillId: "long"))?.text, "a${"é" * 4095}");
    });

    test("names a new skill after its name, numbered when taken", () async {
      expect(
        learning.newSkillId(profileId: "profile-1", name: "Check Search Console, then Bing!"),
        "check-search-console-then-bing",
      );
      expect(learning.newSkillId(profileId: "profile-1", name: "✓✓"), "skill");
      expect(learning.newSkillId(profileId: "profile-1", name: "a" * 100), "a" * 44);

      await learning.writeSkill(
        profileId: "profile-1",
        skill: skill(id: "release-checklist"),
      );
      await learning.writeSkill(
        profileId: "profile-1",
        skill: skill(id: "release-checklist-2"),
      );

      expect(learning.newSkillId(profileId: "profile-1", name: "Release checklist"), "release-checklist-3");
      expect(learning.newSkillId(profileId: "profile-2", name: "Release checklist"), "release-checklist");
    });
  });
}
