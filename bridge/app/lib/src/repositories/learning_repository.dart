import "dart:convert";
import "dart:io" show PathNotFoundException;

import "package:path/path.dart" as p;

import "../api/filesystem_api.dart";
import "models/sesori_agent.dart";

/// What the orchestrator and agents of each profile learn, kept as files in
/// the profile's learning folder. For now that is each one's instructions:
/// `instructions/orchestrator.md` for the profile's orchestrator, so they
/// outlive the session it runs in, and `instructions/<agentId>.md` for an
/// agent.
class LearningRepository({
  required final FilesystemApi _files,

  /// The learning folder of a profile: `sesoriProfileLearningDirectory`
  /// outside tests.
  required final String Function({required String profileId}) _directoryOf,
}) {
  /// The most one instructions file holds, in UTF-8 bytes.
  static const int maxInstructionsBytes = 4096;

  /// Whether [text] fits in one instructions file.
  static bool instructionsFit({required String text}) => utf8.encode(text).length <= maxInstructionsBytes;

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
    final path = _instructionsPath(member: member);
    final temporary = "$path.tmp";
    await _files.createOwnerOnlyDirectory(path: p.dirname(path));
    await _files.writeOwnerOnlyFile(path: temporary, bytes: bytes);
    await _files.renameFile(from: temporary, to: path);
  }

  String _instructionsPath({required SesoriAgent member}) {
    final fileName = switch (member.role) {
      SesoriAgentRole.orchestrator => "orchestrator",
      SesoriAgentRole.agent => member.id,
    };
    return p.join(_directoryOf(profileId: member.profileId), "instructions", "$fileName.md");
  }
}
