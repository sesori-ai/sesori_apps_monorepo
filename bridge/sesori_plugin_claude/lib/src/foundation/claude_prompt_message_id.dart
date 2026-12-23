final RegExp _promptIdPattern = RegExp(r"^prm_([0-9a-f]{32})$");

/// The uuid of the stdin frame that carries the prompt [promptId]. The CLI
/// records the message under it, so a later bridge can find it there.
///
/// Null for an id that isn't the 16 random bytes Sesori makes.
String? claudePromptMessageId({required String promptId}) {
  final hex = _promptIdPattern.firstMatch(promptId)?.group(1);
  return hex == null ? null : claudeMessageUuid(hex: hex);
}

/// The 32 [hex] digits as a random (version 4) UUID.
String claudeMessageUuid({required String hex}) {
  final variant = (int.parse(hex[16], radix: 16) & 0x3 | 0x8).toRadixString(16);
  return "${hex.substring(0, 8)}-${hex.substring(8, 12)}-4${hex.substring(13, 16)}-"
      "$variant${hex.substring(17, 20)}-${hex.substring(20)}";
}
