import "dart:convert";

import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  group("OmnioServerMessage.parse", () {
    // One sample per type the Omnio WebSocket API documents, as Soniox sends it.
    final samples = <String, Matcher>{
      '{"type":"interaction_ready","interaction_id":"i-1","input_format":"pcm_s16le","input_sample_rate":16000, '
          '"input_num_channels":1,"output_sample_rate":48000,"output_format":"pcm_s16le"}': isA<OmnioInteractionReady>()
          .having((message) => message.interactionId, "interactionId", "i-1"),
      '{"type":"interaction_ended","reason":"client_stop","message":null}': isA<OmnioInteractionEnded>()
          .having((message) => message.reason, "reason", OmnioEndReason.clientStop)
          .having((message) => message.message, "message", isNull),
      '{"type":"error","error_code":401,"error_type":"unauthenticated","error_message":"Invalid API key.", '
          '"more_info":"https://soniox.com/docs","request_id":"r-1"}': isA<OmnioError>().having(
        (message) => message.errorType,
        "errorType",
        "unauthenticated",
      ),
      '{"type":"message_rejected","reason":"invalid_message","message":"bad","message_type":"state"}':
          isA<OmnioMessageRejected>().having((message) => message.messageType, "messageType", "state"),
      '{"type":"user_hearing","final":"Can I move my","nonfinal":" cleaning to"}': isA<OmnioUserHearing>(),
      '{"type":"user_input","text":"What did we decide?","typed":false}': isA<OmnioUserInput>()
          .having((message) => message.text, "text", "What did we decide?")
          .having((message) => message.typed, "typed", isFalse),
      '{"type":"event_recorded","source":"system","content":"Build finished."}': isA<OmnioEventRecorded>(),
      '{"type":"user_text_rejected","reason":"rate_limited","message":"slow down"}': isA<OmnioUserTextRejected>(),
      '{"type":"event_rejected","reason":"events_disabled","message":"off"}': isA<OmnioEventRejected>(),
      '{"type":"state_rejected","reason":"too_long","name":"conversation_summary","message":"long"}':
          isA<OmnioStateRejected>().having((message) => message.name, "name", "conversation_summary"),
      '{"type":"agent_output_start","output_index":4}': isA<OmnioAgentOutputStart>().having(
        (message) => message.outputIndex,
        "outputIndex",
        4,
      ),
      '{"type":"agent_output_text","output_index":4,"text":"Thursday "}': isA<OmnioAgentOutputText>().having(
        (message) => message.text,
        "text",
        "Thursday ",
      ),
      '{"type":"agent_output_audio","output_index":4,"audio":"","timestamps":null}': isA<OmnioAgentOutputAudio>(),
      '{"type":"agent_output_text_end","output_index":4,"text":"Thursday works."}': isA<OmnioAgentOutputTextEnd>()
          .having((message) => message.text, "text", "Thursday works."),
      '{"type":"agent_output_end","output_index":4}': isA<OmnioAgentOutputEnd>(),
      '{"type":"agent_output_cancel","output_index":4,"cause":"user"}': isA<OmnioAgentOutputCancel>().having(
        (message) => message.cause,
        "cause",
        OmnioOutputCancelCause.user,
      ),
      '{"type":"agent_output_heard","output_index":4,"text":"Thursday"}': isA<OmnioAgentOutputHeard>().having(
        (message) => message.text,
        "text",
        "Thursday",
      ),
      '{"type":"playback_position","output_index":4,"played_s":1.75,"done":false}': isA<OmnioPlaybackPosition>().having(
        (message) => message.playedS,
        "playedS",
        1.75,
      ),
      '{"type":"tool_start","call_id":"c-1","name":"ask_orchestrator","arguments":"{}"}': isA<OmnioToolStart>(),
      r'{"type":"tool_call","call_id":"c-1","name":"ask_orchestrator","arguments":"{\"message\":\"hi\"}"}':
          isA<OmnioToolCall>()
              .having((message) => message.callId, "callId", "c-1")
              .having((message) => message.arguments, "arguments", '{"message":"hi"}'),
      '{"type":"tool_pending","call_id":"c-1"}': isA<OmnioToolPending>(),
      '{"type":"tool_cancel","call_id":"c-1"}': isA<OmnioToolCancel>(),
      '{"type":"tool_result","call_id":"c-1","status":"error","output":"not available"}': isA<OmnioToolOutcome>()
          .having((message) => message.status, "status", "error"),
      '{"type":"ice_restart","reason":"turn_draining"}': isA<OmnioIceRestart>(),
    };

    for (final MapEntry(key: text, value: matcher) in samples.entries) {
      test("parses ${(jsonDecode(text) as Map<String, Object?>)["type"]}", () {
        expect(OmnioServerMessage.parse(text: text), matcher);
      });
    }

    test("a type Soniox added later is unknown, and keeps its type", () {
      expect(
        OmnioServerMessage.parse(text: '{"type":"agent_mood","mood":"cheerful"}'),
        isA<OmnioUnknownMessage>().having((message) => message.$type, "type", "agent_mood"),
      );
    });

    test("an end reason or cancel cause Soniox added later is unknown", () {
      expect(
        OmnioServerMessage.parse(text: '{"type":"interaction_ended","reason":"new_reason","message":"x"}'),
        isA<OmnioInteractionEnded>().having((message) => message.reason, "reason", OmnioEndReason.unknown),
      );
      expect(
        OmnioServerMessage.parse(text: '{"type":"agent_output_cancel","output_index":1,"cause":"new_cause"}'),
        isA<OmnioAgentOutputCancel>().having((message) => message.cause, "cause", OmnioOutputCancelCause.unknown),
      );
    });

    test("text that is not a JSON object, or a known type missing a field, is malformed", () {
      expect(() => OmnioServerMessage.parse(text: "not json"), throwsFormatException);
      expect(() => OmnioServerMessage.parse(text: "[1, 2]"), throwsFormatException);
      expect(() => OmnioServerMessage.parse(text: '{"type":"tool_call","call_id":"c-1"}'), throwsFormatException);
    });
  });

  group("OmnioClientMessage", () {
    test("a tool result and a tool error both go out as tool_result", () {
      expect(const OmnioClientMessage.toolResult(callId: "c-1", result: "done").toJson(), {
        "type": "tool_result",
        "call_id": "c-1",
        "result": "done",
      });
      expect(const OmnioClientMessage.toolError(callId: "c-1", error: "not available").toJson(), {
        "type": "tool_result",
        "call_id": "c-1",
        "error": "not available",
      });
    });

    test("stop", () {
      expect(const OmnioClientMessage.stop().toJson(), {"type": "stop"});
    });

    test("state and a system event", () {
      expect(const OmnioClientMessage.state(name: "conversation_summary", content: "We shipped.").toJson(), {
        "type": "state",
        "name": "conversation_summary",
        "content": "We shipped.",
      });
      expect(
        const OmnioClientMessage.event(source: OmnioEventSource.system, content: "Orchestrator replied: done").toJson(),
        {"type": "event", "source": "system", "content": "Orchestrator replied: done"},
      );
    });
  });

  group("tools", () {
    test("known tool names, and anything else as unknown", () {
      expect(OmnioToolName.parse(name: "get_conversation_summary"), OmnioToolName.getConversationSummary);
      expect(OmnioToolName.parse(name: "ask_orchestrator"), OmnioToolName.askOrchestrator);
      expect(OmnioToolName.parse(name: "book_flight"), OmnioToolName.unknown);
    });

    test("ask_orchestrator arguments", () {
      expect(OmnioAskOrchestratorArguments.parse(text: '{"message":"Run the tests"}').message, "Run the tests");
      expect(() => OmnioAskOrchestratorArguments.parse(text: "{}"), throwsFormatException);
      expect(() => OmnioAskOrchestratorArguments.parse(text: "not json"), throwsFormatException);
    });
  });
}
