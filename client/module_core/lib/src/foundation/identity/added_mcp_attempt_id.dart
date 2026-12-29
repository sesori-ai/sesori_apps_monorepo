import "dart:math";

final Random _attemptIdRandom = Random.secure();

/// The id of one try to add an MCP server, under which it can be stopped.
String generateAddedMcpAttemptId() => [
  "mcp_add_",
  for (var index = 0; index < 16; index++) _attemptIdRandom.nextInt(256).toRadixString(16).padLeft(2, "0"),
].join();
