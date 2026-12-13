import "dart:convert";
import "dart:io" show FileSystemEntityType, PathNotFoundException;

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart"
    show
        SesoriSkill,
        SesoriSkillAudience,
        SesoriSkillAudienceAgents,
        SesoriSkillAudienceEveryone,
        SesoriSkillAudienceSesori,
        SesoriSkillAudienceUnknown;
import "package:yaml/yaml.dart";

import "../api/filesystem_api.dart";
import "models/sesori_agent.dart";
import "models/skill_frontmatter.dart";

/// What the orchestrator and agents of each profile learn, kept as files in
/// the profile's learning folder:
///
/// - each one's instructions: `instructions/orchestrator.md` for the
///   profile's orchestrator, so they outlive the session it runs in, and
///   `instructions/<agentId>.md` for an agent;
/// - the profile's skills, each in `skills/<skillId>/SKILL.md`: YAML
///   frontmatter ([SkillFrontmatter]), then the skill in Markdown;
/// - one marker file per [SeededSkill] the profile was given, such as
///   `pr-format-skill-seeded`.
class LearningRepository({
  required final FilesystemApi _files,

  /// The learning folder of a profile: `sesoriProfileLearningDirectory`
  /// outside tests.
  required final String Function({required String profileId}) _directoryOf,
}) {
  /// The most one instructions file holds, in UTF-8 bytes.
  static const int maxInstructionsBytes = 4096;

  /// The most one skill's text holds, in UTF-8 bytes.
  static const int maxSkillBytes = 8192;

  /// Room for a skill's frontmatter beside its text, when reading.
  static const int _maxFrontmatterBytes = 4096;

  static const String _skillFileName = "SKILL.md";
  static const String _frontmatterFence = "---";
  static const int _maxSkillIdLength = 48;

  /// Skill ids and profile ids alike: names a folder, never a path.
  static final RegExp _folderNamePattern = RegExp(r"^[a-z0-9]+(?:-[a-z0-9]+)*$");
  static final RegExp _fencePattern = RegExp(r"^---[ \t]*$", multiLine: true);

  /// Whether [text] fits in one instructions file.
  static bool instructionsFit({required String text}) => utf8.encode(text).length <= maxInstructionsBytes;

  /// Whether [text] fits in one skill.
  static bool skillFits({required String text}) => utf8.encode(text).length <= maxSkillBytes;

  /// Whether [value] has the shape of a skill id, so it names a folder
  /// inside the skills folder and nothing outside it.
  static bool isSkillId({required String value}) =>
      value.length <= _maxSkillIdLength && _folderNamePattern.hasMatch(value);

  /// [member]'s instructions, or null when it has none yet. A file edited by
  /// hand past the cap reads as its first [maxInstructionsBytes] bytes.
  Future<String?> readInstructions({required SesoriAgent member}) async {
    try {
      final bytes = _files.readFilePrefix(
        path: _instructionsPath(member: member),
        maxBytes: maxInstructionsBytes,
      );
      return utf8.decode(bytes.take(maxInstructionsBytes).toList(), allowMalformed: true);
    } on PathNotFoundException {
      return null;
    }
  }

  /// Replaces [member]'s instructions with [text], which must fit
  /// ([instructionsFit]). The new file replaces the old one whole, so an
  /// interrupted write never leaves a partial brief.
  Future<void> writeInstructions({required SesoriAgent member, required String text}) async {
    final bytes = utf8.encode(text);
    if (bytes.length > maxInstructionsBytes) {
      throw ArgumentError.value(bytes.length, "text", "Instructions are over $maxInstructionsBytes bytes");
    }
    await _replaceFile(
      path: _instructionsPath(member: member),
      bytes: bytes,
    );
  }

  /// Moves the agent [agent]'s instructions file to [toProfileId]'s learning
  /// folder, when it has one.
  Future<void> moveInstructions({required SesoriAgent agent, required String toProfileId}) async {
    final from = _instructionsPath(member: agent);
    if (_files.entityType(path: from) == FileSystemEntityType.notFound) return;
    final to = _instructionsFile(profileId: toProfileId, fileName: agent.id);
    await _files.createOwnerOnlyDirectory(path: p.dirname(to));
    await _files.renameFile(from: from, to: to);
  }

  /// Every skill of [profileId], oldest first. A skill whose file does not
  /// parse is left out, and logged.
  Future<List<SesoriSkill>> skillsOfProfile({required String profileId}) async {
    if (!_folderNamePattern.hasMatch(profileId)) return [];
    final List<String> names;
    try {
      names = _files.listEntryNames(path: _skillsDirectory(profileId: profileId));
    } on PathNotFoundException {
      return [];
    }
    final skills = [
      for (final name in names)
        if (isSkillId(value: name)) ?await readSkill(profileId: profileId, skillId: name),
    ];
    return skills..sort((a, b) {
      final byAge = a.createdAt.compareTo(b.createdAt);
      return byAge != 0 ? byAge : a.id.compareTo(b.id);
    });
  }

  /// How many skills [profileId] has, from its skill folders alone: a count
  /// that runs on every listing of the profiles reads no file, so a skill
  /// whose file does not parse still counts.
  int countSkills({required String profileId}) {
    if (!_folderNamePattern.hasMatch(profileId)) return 0;
    try {
      return _files
          .listEntryNames(path: _skillsDirectory(profileId: profileId))
          .where((name) => isSkillId(value: name))
          .length;
    } on PathNotFoundException {
      return 0;
    }
  }

  /// The skill [skillId] of [profileId], or null when there is none or its
  /// file cannot be read or does not parse, which is logged. A text edited
  /// by hand past the cap reads cut short.
  Future<SesoriSkill?> readSkill({required String profileId, required String skillId}) async {
    if (!isSkillId(value: skillId) || !_folderNamePattern.hasMatch(profileId)) return null;
    final path = _skillPath(profileId: profileId, skillId: skillId);
    try {
      final bytes = _files.readFilePrefix(path: path, maxBytes: maxSkillBytes + _maxFrontmatterBytes);
      return _parseSkill(skillId: skillId, content: utf8.decode(bytes, allowMalformed: true));
    } on PathNotFoundException {
      return null;
    } on Object catch (error, stackTrace) {
      Log.w("Skipping the skill file $path, which cannot be read or does not parse", error, stackTrace);
      return null;
    }
  }

  /// Stores [skill] in [profileId], replacing the one of its id whole.
  Future<void> writeSkill({required String profileId, required SesoriSkill skill}) async {
    if (!isSkillId(value: skill.id)) throw ArgumentError.value(skill.id, "skill.id", "Not a skill id");
    final textBytes = utf8.encode(skill.text).length;
    if (textBytes > maxSkillBytes) {
      throw ArgumentError.value(textBytes, "skill.text", "The skill is over $maxSkillBytes bytes");
    }
    final (scope, agents) = switch (skill.audience) {
      SesoriSkillAudienceEveryone(:final returnToAgentIds) => (SkillScope.everyone, returnToAgentIds),
      SesoriSkillAudienceSesori() => (SkillScope.sesori, const <String>[]),
      SesoriSkillAudienceAgents(:final agentIds) when agentIds.isEmpty => throw ArgumentError.value(
        agentIds,
        "skill.audience",
        "An agent skill needs an agent",
      ),
      SesoriSkillAudienceAgents(:final agentIds) => (SkillScope.agent, agentIds),
      SesoriSkillAudienceUnknown() => throw ArgumentError.value(skill.audience, "skill.audience", "Not storable"),
    };
    final frontmatter = SkillFrontmatter(
      name: skill.name,
      description: skill.description,
      scope: scope,
      agents: agents,
      learnedBy: skill.learnedByAgentId,
      createdAt: skill.createdAt,
    );
    // JSON is YAML, and quoting every value keeps any name a plain string.
    final content = [
      _frontmatterFence,
      for (final MapEntry(:key, :value) in frontmatter.toJson().entries) "$key: ${jsonEncode(value)}",
      _frontmatterFence,
      "",
      skill.text,
    ].join("\n");
    await _replaceFile(
      path: _skillPath(profileId: profileId, skillId: skill.id),
      bytes: utf8.encode(content),
    );
  }

  /// Whether [profileId] has a written SKILL.md for [skillId], parsing or
  /// not. A folder holding only an interrupted write's leftovers has none.
  bool skillFileExists({required String profileId, required String skillId}) =>
      _files.entityType(
        path: _skillPath(profileId: profileId, skillId: skillId),
      ) ==
      FileSystemEntityType.file;

  /// Whether [profileId] has a skill folder named [skillId], parsing or not.
  bool skillIdTaken({required String profileId, required String skillId}) => _files.directoryExists(
    path: _skillDirectory(profileId: profileId, skillId: skillId),
  );

  /// Deletes the skill [skillId] of [profileId], folder and all.
  Future<void> deleteSkill({required String profileId, required String skillId}) async {
    if (!isSkillId(value: skillId)) throw ArgumentError.value(skillId, "skillId", "Not a skill id");
    await _files.deleteDirectoryRecursivelyAsync(
      path: _skillDirectory(profileId: profileId, skillId: skillId),
    );
  }

  /// Whether [profileId] was given [skill], which it keeps even once the
  /// skill is edited or deleted.
  bool skillSeeded({required String profileId, required SeededSkill skill}) =>
      _folderNamePattern.hasMatch(profileId) &&
      _files.entityType(
            path: _seededPath(profileId: profileId, skill: skill),
          ) !=
          FileSystemEntityType.notFound;

  /// Records that [profileId] was given [skill].
  Future<void> markSkillSeeded({required String profileId, required SeededSkill skill}) async {
    await _replaceFile(
      path: _seededPath(profileId: profileId, skill: skill),
      bytes: const [],
    );
  }

  /// An id for a new skill of [profileId] named [name], unused in it: [name]
  /// in lowercase words joined by hyphens, numbered when taken.
  String newSkillId({required String profileId, required String name}) {
    final words = name.toLowerCase().split(RegExp("[^a-z0-9]+")).where((word) => word.isNotEmpty);
    var base = words.isEmpty ? "skill" : words.join("-");
    // Room for a number after it.
    if (base.length > _maxSkillIdLength - 4) {
      base = base.substring(0, _maxSkillIdLength - 4).replaceAll(RegExp(r"-+$"), "");
    }
    var id = base;
    for (
      var number = 2;
      _files.directoryExists(
        path: _skillDirectory(profileId: profileId, skillId: id),
      );
      number++
    ) {
      id = "$base-$number";
    }
    return id;
  }

  SesoriSkill _parseSkill({required String skillId, required String content}) {
    final normalized = content.replaceAll("\r\n", "\n");
    final fences = _fencePattern.allMatches(normalized).take(2).toList();
    if (fences.length < 2 || fences.first.start != 0) throw const FormatException("No frontmatter");
    final yaml = loadYaml(normalized.substring(fences.first.end, fences.last.start));
    if (yaml is! Map) throw const FormatException("The frontmatter is not a map");
    final frontmatter = SkillFrontmatter.fromJson(Map<String, dynamic>.from(yaml));
    // The end of the closing fence's line, then the blank line after it.
    var body = normalized.substring(fences.last.end);
    for (var i = 0; i < 2 && body.startsWith("\n"); i++) {
      body = body.substring(1);
    }
    return SesoriSkill(
      id: skillId,
      name: frontmatter.name,
      description: frontmatter.description,
      audience: switch (frontmatter.scope) {
        SkillScope.everyone => SesoriSkillAudience.everyone(returnToAgentIds: frontmatter.agents),
        SkillScope.sesori => const SesoriSkillAudience.sesori(),
        SkillScope.agent when frontmatter.agents.isEmpty => throw const FormatException(
          "An agent skill lists no agent",
        ),
        SkillScope.agent => SesoriSkillAudience.agents(agentIds: frontmatter.agents),
      },
      learnedByAgentId: frontmatter.learnedBy,
      createdAt: frontmatter.createdAt,
      text: _cut(text: body),
    );
  }

  /// [text] cut to its first [maxSkillBytes] bytes, at a character boundary.
  static String _cut({required String text}) {
    final bytes = utf8.encode(text);
    if (bytes.length <= maxSkillBytes) return text;
    var end = maxSkillBytes;
    // A UTF-8 continuation byte starts with the bits 10.
    while (bytes[end] & 0xC0 == 0x80) {
      end--;
    }
    return utf8.decode(bytes.sublist(0, end));
  }

  /// Writes [bytes] beside [path], then moves them over it, so an
  /// interrupted write never leaves a partial file.
  Future<void> _replaceFile({required String path, required List<int> bytes}) async {
    final temporary = "$path.tmp";
    await _files.createOwnerOnlyDirectory(path: p.dirname(path));
    await _files.writeOwnerOnlyFile(path: temporary, bytes: bytes);
    await _files.renameFile(from: temporary, to: path);
  }

  String _instructionsPath({required SesoriAgent member}) => _instructionsFile(
    profileId: member.profileId,
    fileName: switch (member.role) {
      SesoriAgentRole.orchestrator => "orchestrator",
      SesoriAgentRole.agent => member.id,
    },
  );

  String _instructionsFile({required String profileId, required String fileName}) =>
      p.join(_directoryOf(profileId: profileId), "instructions", "$fileName.md");

  String _seededPath({required String profileId, required SeededSkill skill}) {
    if (!_folderNamePattern.hasMatch(profileId)) throw ArgumentError.value(profileId, "profileId", "Not a profile id");
    return p.join(_directoryOf(profileId: profileId), skill.markerFileName);
  }

  String _skillsDirectory({required String profileId}) {
    if (!_folderNamePattern.hasMatch(profileId)) throw ArgumentError.value(profileId, "profileId", "Not a profile id");
    return p.join(_directoryOf(profileId: profileId), "skills");
  }

  String _skillDirectory({required String profileId, required String skillId}) =>
      p.join(_skillsDirectory(profileId: profileId), skillId);

  String _skillPath({required String profileId, required String skillId}) =>
      p.join(_skillDirectory(profileId: profileId, skillId: skillId), _skillFileName);
}

/// A skill Sesori gives every profile once, and the file in the profile's
/// learning folder that records it was given.
enum SeededSkill({required final String markerFileName}) {
  prFormat(markerFileName: "pr-format-skill-seeded"),
  preferences(markerFileName: "sesori-preferences-skill-seeded"),
}
