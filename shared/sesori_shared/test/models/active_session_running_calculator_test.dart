import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const calculator = ActiveSessionRunningCalculator();

  ActiveSession session({
    bool mainAgentRunning = false,
    bool awaitingInput = false,
    List<String> childSessionIds = const [],
    bool isRetrying = false,
    List<ActiveSessionBackgroundCommand> backgroundCommands = const [],
  }) => ActiveSession(
    sending: null,
    id: "s",
    mainAgentRunning: mainAgentRunning,
    awaitingInput: awaitingInput,
    childSessionIds: childSessionIds,
    isRetrying: isRetrying,
    lastUserActivityAt: null,
    updatedAt: null,
    backgroundCommands: backgroundCommands,
  );

  const command = ActiveSessionBackgroundCommand(id: "b", command: "sleep 60", startedAt: null, stoppable: true);

  test("a session runs while its main agent works", () {
    expect(calculator.isRunning(session: session(mainAgentRunning: true)), isTrue);
  });

  test("a session runs while it waits to retry", () {
    expect(calculator.isRunning(session: session(isRetrying: true)), isTrue);
  });

  test("a session runs while a child task is active", () {
    expect(calculator.isRunning(session: session(childSessionIds: ["c"])), isTrue);
  });

  test("an idle session, or one only awaiting input, does not run", () {
    expect(calculator.isRunning(session: session()), isFalse);
    expect(calculator.isRunning(session: session(awaitingInput: true)), isFalse);
  });

  test("a background command alone does not make a session run, but keeps it working", () {
    final onlyCommand = session(backgroundCommands: [command]);
    expect(calculator.isRunning(session: onlyCommand), isFalse);
    expect(calculator.hasWork(session: onlyCommand), isTrue);
  });

  test("a session works while it runs, and rests when nothing runs", () {
    expect(calculator.hasWork(session: session(mainAgentRunning: true)), isTrue);
    expect(calculator.hasWork(session: session(awaitingInput: true)), isFalse);
  });

  test("decodes a summary without background commands as having none", () {
    final decoded = ActiveSession.fromJson({"id": "s", "lastUserActivityAt": null, "updatedAt": null});
    expect(decoded.backgroundCommands, isEmpty);
  });

  test("round-trips background commands", () {
    final original = session(backgroundCommands: [command]);
    expect(ActiveSession.fromJson(original.toJson()), original);
  });
}
