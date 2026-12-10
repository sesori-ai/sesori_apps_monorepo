import "package:sesori_dart_core/src/services/models/sesori_agent_activity.dart";
import "package:sesori_dart_core/src/services/models/session_activity_info.dart";
import "package:test/test.dart";

SessionActivityInfo _info({required bool isRunning, required bool awaitingInput}) => SessionActivityInfo(
  mainAgentRunning: isRunning,
  awaitingInput: awaitingInput,
  backgroundTaskCount: 2,
  isRunning: isRunning,
  lastUserActivityAt: null,
  updatedAt: null,
  sending: null,
);

Map<String, Map<String, SessionActivityInfo>> _activity(SessionActivityInfo? info) => {
  "project": {"agent-session": ?info},
};

void main() {
  group("activityOf", () {
    test("an absent session is idle", () {
      expect(_activity(null).activityOf(sessionId: "agent-session"), const SesoriAgentActivity.idle());
    });

    test("a running session is working with its background tasks", () {
      expect(
        _activity(_info(isRunning: true, awaitingInput: false)).activityOf(sessionId: "agent-session"),
        const SesoriAgentActivity.working(backgroundTasks: 2),
      );
    });

    // #879: an agent blocked on a permission it was not granted must not read
    // as plain "working" forever.
    test("a session awaiting input is awaiting input, not working", () {
      expect(
        _activity(_info(isRunning: true, awaitingInput: true)).activityOf(sessionId: "agent-session"),
        const SesoriAgentActivity.awaitingInput(),
      );
      expect(
        _activity(_info(isRunning: false, awaitingInput: true)).activityOf(sessionId: "agent-session"),
        const SesoriAgentActivity.awaitingInput(),
      );
    });
  });

  group("endsTurnOf", () {
    test("a turn waiting for input that goes idle has ended", () {
      expect(
        _activity(null).endsTurnOf(
          previous: _activity(_info(isRunning: true, awaitingInput: true)),
          sessionIds: ["agent-session"],
        ),
        isTrue,
      );
    });

    test("a working turn that starts waiting for input has not ended", () {
      expect(
        _activity(_info(isRunning: true, awaitingInput: true)).endsTurnOf(
          previous: _activity(_info(isRunning: true, awaitingInput: false)),
          sessionIds: ["agent-session"],
        ),
        isFalse,
      );
    });
  });
}
