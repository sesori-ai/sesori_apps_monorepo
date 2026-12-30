import "dart:math";

final Random _promptIdRandom = Random.secure();

/// Client-generated prompt identity, mirroring the bridge's `prm_` shape. It
/// survives retries of the same submission, so a send whose response was lost
/// re-lands on the bridge as an idempotent no-op.
String generatePromptId() {
  final buffer = StringBuffer("prm_");
  for (var index = 0; index < 16; index++) {
    buffer.write(_promptIdRandom.nextInt(256).toRadixString(16).padLeft(2, "0"));
  }
  return buffer.toString();
}

final RegExp _promptIdPattern = RegExp(r"^prm_([0-9a-f]{32})$");

/// The id a message the bridge accepted and then lost goes out under again. The
/// bridge answers a repeated id without running it, so it needs another one,
/// and every device that retries the same message arrives at the same one, so
/// that it still runs once.
String resentPromptId({required String promptId}) {
  final hex = _promptIdPattern.firstMatch(promptId)?.group(1);
  if (hex == null) return generatePromptId();
  final next = (BigInt.parse(hex, radix: 16) + BigInt.one).toUnsigned(128);
  return "prm_${next.toRadixString(16).padLeft(32, "0")}";
}

/// Whether [seen] is the message [promptId], or that message sent again under
/// ids of [resentPromptId], from whichever device.
bool isSameOrResent({required String seen, required String promptId}) {
  if (seen == promptId) return true;
  final seenHex = _promptIdPattern.firstMatch(seen)?.group(1);
  final hex = _promptIdPattern.firstMatch(promptId)?.group(1);
  if (seenHex == null || hex == null) return false;
  // Ids are random, so two this close are one message. Nobody resends one more often.
  final resends = (BigInt.parse(seenHex, radix: 16) - BigInt.parse(hex, radix: 16)).toUnsigned(128);
  return resends < BigInt.from(1000);
}
