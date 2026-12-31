import "package:opencode_plugin/src/v2/models/openapi/session_message_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_message_tool_state.g.dart";
import "package:opencode_plugin/src/v2/models/v2_agent_names.dart";
import "package:opencode_plugin/src/v2/repositories/v2_message_mapper.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show maxTranscriptImageBytes;
import "package:test/test.dart";

const mapper = V2MessageMapper();
const names = V2AgentNames(namesById: {"build": "Build", "explore": "Explore"});

Map<String, dynamic> assistant({required List<Object> content}) => <String, dynamic>{
  "type": "assistant",
  "id": "message",
  "agent": "build",
  "model": <String, dynamic>{"providerID": "fixture", "id": "model", "variant": "high"},
  "time": <String, int>{"created": 1, "completed": 2},
  "content": content,
};

Map<String, dynamic> image() => <String, dynamic>{
  "type": "file",
  "mime": "image/png",
  "uri": "data:image/png;base64,AQID",
  "name": "fixture.png",
};

PluginMessageWithParts mapped({required Map<String, dynamic> json}) =>
    mapper.mapMessage(sessionId: "session", message: SessionMessageInfo.fromJson(json), agentNames: names) ??
    fail("expected a mapped message");

void main() {
  test("numbers text and reasoning per kind, as live events do, and keeps native tool IDs", () {
    final result = mapped(
      json: assistant(
        content: <Object>[
          <String, dynamic>{"type": "text", "text": "Fixture"},
          <String, dynamic>{"type": "future-content"},
          <String, dynamic>{"type": "reasoning", "text": "Reasoning"},
          <String, dynamic>{
            "type": "tool",
            "id": "tool-1",
            "name": "bash",
            "time": <String, int>{"created": 1},
            "state": <String, dynamic>{
              "status": "completed",
              "input": <String, dynamic>{"command": "printf fixture"},
              "metadata": <String, dynamic>{"title": "Fixture command"},
              "content": <Object>[
                <String, dynamic>{"type": "text", "text": "x" * 600},
              ],
            },
          },
        ],
      ),
    );
    expect(result.parts.map((part) => part.id), <String>["message:text:0", "message:reasoning:0", "tool-1"]);
    final info = result.info as PluginMessageAssistant;
    expect(info.sender, PluginMessageSender.agent);
    expect(info.agent, "Build");
    expect(info.variant, "high");
    expect((info.time ?? fail("expected a message time")).completed, 2);
    final tool = result.parts.last.asTool;
    expect(tool.state.title, "Fixture command");
    expect(tool.state.shellCommand, "printf fixture");
    expect((tool.state.output ?? fail("expected tool output")).length, maxToolOutputLength);
  });

  test("truncates tool output by Unicode scalar without splitting surrogate pairs", () {
    final prefix = "x" * (maxToolOutputLength - 1);
    for (final (text, expected) in [
      ("$prefix🌈!", "$prefix🌈"),
      ("🌈" * (maxToolOutputLength + 1), "🌈" * maxToolOutputLength),
    ]) {
      final result = mapper.mapToolState(
        toolName: "read",
        state: SessionMessageToolState.fromJson(<String, dynamic>{
          "status": "completed",
          "input": const <String, dynamic>{},
          "content": <Object>[
            <String, dynamic>{"type": "text", "text": text},
          ],
        }),
      );
      expect(result.output, expected);
      expect((result.output ?? fail("expected tool output")).runes.length, maxToolOutputLength);
    }
  });

  test("retains retry metadata without shifting content identities", () {
    for (final count in [1, 2]) {
      final result = mapped(
        json: <String, dynamic>{
          ...assistant(
            content: <Object>[
              for (var i = 0; i < count; i++) <String, dynamic>{"type": "text", "text": "Fixture"},
            ],
          ),
          "time": <String, int>{"created": 1},
          "retry": <String, dynamic>{
            "attempt": 2,
            "at": 3,
            "error": <String, dynamic>{"type": "fixture", "message": "Retry fixture"},
          },
        },
      );
      expect(result.parts.take(count).map((part) => part.id), [for (var i = 0; i < count; i++) "message:text:$i"]);
      final retry = result.parts.last as PluginMessagePartRetry;
      expect(retry.id, "message:retry");
      expect(retry.attempt, 2);
      expect(retry.retryError, "Retry fixture");
    }
  });

  test("projects agent switches as system-authored display names", () {
    final result = mapped(
      json: const <String, dynamic>{
        "type": "agent-switched",
        "id": "switch",
        "agent": "explore",
        "previous": "build",
        "time": <String, int>{"created": 42},
      },
    );
    final info = result.info as PluginMessageAssistant;
    expect(info.sender, PluginMessageSender.system);
    expect(info.agent, isNull);
    expect((info.time ?? fail("expected a message time")).completed, 42);
    expect(result.parts.single.id, "switch:0");
    expect(result.parts.single.agentName, "Explore");
  });

  test("maps streaming, running and failed tool states without parsing partial JSON", () {
    for (final (raw, expected) in <(Map<String, dynamic>, PluginToolStatus)>[
      (<String, dynamic>{"status": "streaming", "input": '{"command":'}, PluginToolStatus.pending),
      (
        <String, dynamic>{"status": "running", "input": <String, dynamic>{}, "metadata": <String, dynamic>{}},
        PluginToolStatus.running,
      ),
      (
        <String, dynamic>{
          "status": "error",
          "input": <String, dynamic>{},
          "error": <String, dynamic>{"type": "fixture", "message": "Exact failure"},
        },
        PluginToolStatus.error,
      ),
    ]) {
      final result = mapper.mapToolState(toolName: "bash", state: SessionMessageToolState.fromJson(raw));
      expect(result.status, expected);
      if (expected == PluginToolStatus.error) expect(result.error, "Exact failure");
    }
  });

  test("marks direct and code-mode calls to Sesori's MCP tools", () {
    var count = 0;
    Map<String, dynamic> tool({required String name, required Map<String, dynamic> metadata}) => <String, dynamic>{
      "type": "tool",
      "id": "tool-${count++}",
      "name": name,
      "time": <String, int>{"created": 1},
      "state": <String, dynamic>{"status": "running", "input": <String, dynamic>{}, "metadata": metadata},
    };
    Map<String, dynamic> calls(List<String> tools) => <String, dynamic>{
      "toolCalls": [
        for (final name in tools) <String, dynamic>{"tool": name},
      ],
    };

    final result = mapped(
      json: assistant(
        content: <Object>[
          tool(name: "sesori_bridge_send_page", metadata: const <String, dynamic>{}),
          tool(name: "execute", metadata: calls(["sesori_bridge.message_agent", "sesori_bridge.message_agent"])),
          tool(name: "execute", metadata: calls(["sesori_bridge.message_agent", "sesori_bridge.send_page"])),
          tool(name: "execute", metadata: calls(["sesori_bridge.send_page", "github.search"])),
          tool(name: "execute", metadata: const <String, dynamic>{}),
          tool(name: "github_search", metadata: const <String, dynamic>{}),
        ],
      ),
    );

    expect(result.parts.map((part) => part.sesoriTool), ["send_page", "message_agent", null, null, null, null]);
  });

  test("only recognized shell tools expose command input as shell commands", () {
    final state = SessionMessageToolState.fromJson(const <String, dynamic>{
      "status": "running",
      "input": <String, dynamic>{"command": "fixture command"},
      "metadata": <String, dynamic>{"title": "Native task"},
    });
    for (final (name, expected) in const <(String, String?)>[
      ("bash", "fixture command"),
      ("shell", "fixture command"),
      ("mcp-command", null),
    ]) {
      final result = mapper.mapToolState(toolName: name, state: state);
      expect(result.shellCommand, expected);
      expect(result.title, "Native task");
    }
  });

  test("retains assistant failures and system-authored synthetic messages", () {
    final failed =
        mapped(
              json: <String, dynamic>{
                ...assistant(content: const []),
                "error": <String, dynamic>{"type": "provider", "message": "Exact provider failure"},
              },
            ).info
            as PluginMessageError;
    expect(failed.errorMessage, "Exact provider failure");
    expect(failed.agent, "Build");
    expect(failed.kind, PluginErrorKind.failure);
    final stopped =
        mapped(
              json: <String, dynamic>{
                ...assistant(content: const []),
                "error": <String, dynamic>{"type": "aborted", "message": "Step interrupted"},
              },
            ).info
            as PluginMessageError;
    expect(stopped.kind, PluginErrorKind.stopped);
    expect(stopped.errorMessage, "Step interrupted");
    final synthetic = mapped(
      json: const <String, dynamic>{
        "type": "synthetic",
        "id": "synthetic",
        "time": <String, int>{"created": 1},
        "text": "Fixture context",
        "description": "Fixture display summary",
      },
    );
    expect((synthetic.info as PluginMessageAssistant).sender, PluginMessageSender.system);
    expect(synthetic.parts.single.text, "Fixture display summary");
  });

  for (final (toolError, expected) in const [
    ("The user declined this tool call", PluginErrorKind.permissionRefused),
    ("Tool execution interrupted", PluginErrorKind.stopped),
  ]) {
    test("an aborted turn whose tool ended with '$toolError' is ${expected.name}", () {
      final message = mapped(
        json: <String, dynamic>{
          ...assistant(
            content: [
              <String, dynamic>{
                "type": "tool",
                "id": "call-1",
                "name": "shell",
                "time": <String, int>{"created": 1},
                "state": <String, dynamic>{
                  "status": "error",
                  "input": <String, dynamic>{"command": "echo fixture"},
                  "error": <String, dynamic>{"type": "aborted", "message": toolError},
                },
              },
            ],
          ),
          "error": <String, dynamic>{"type": "aborted", "message": "Step interrupted"},
        },
      );
      expect(message.info, isA<PluginMessageError>().having((info) => info.kind, "kind", expected));
    });
  }

  group("a background sub-agent report", () {
    Map<String, dynamic> report({
      required String text,
      required Map<String, dynamic> metadata,
    }) => <String, dynamic>{
      "type": "synthetic",
      "id": "report",
      "time": <String, int>{"created": 7},
      "text": text,
      "description": "probe child",
      "metadata": metadata,
    };

    Map<String, dynamic> metadata({required String state}) => <String, dynamic>{
      "source": "subagent",
      "childID": "ses_child",
      "agent": "General",
      "state": state,
    };

    String envelope({required String state, required String body}) =>
        '<background-result kind="subagent" sessionID="ses_child" state="$state" description="probe child">\n'
        '$body\n</background-result>';

    PluginMessagePartSubtask subtask({required Map<String, dynamic> json}) =>
        mapped(json: json).parts.single as PluginMessagePartSubtask;

    test("is a finished sub-agent step that opens the child and keeps its answer", () {
      final result = mapped(
        json: report(
          text: envelope(state: "completed", body: "CHILD-DONE"),
          metadata: metadata(state: "completed"),
        ),
      );
      final info = result.info as PluginMessageAssistant;
      expect(info.sender, PluginMessageSender.system);
      expect((info.time ?? fail("expected a message time")).completed, 7);
      final part = result.parts.single as PluginMessagePartSubtask;
      expect(part.id, "report:0");
      expect(part.description, "probe child");
      expect(part.agent, "General");
      expect(part.childSessionID, "ses_child");
      final state = part.taskState ?? fail("expected a task state");
      expect(state.status, PluginToolStatus.completed);
      expect(state.output, "CHILD-DONE");
      expect(state.error, isNull);
    });

    test("names the agent by its display name when the report gives its ID", () {
      final part = subtask(
        json: report(
          text: envelope(state: "completed", body: "Done"),
          metadata: {
            ...metadata(state: "completed"),
            "agent": "explore",
          },
        ),
      );
      expect(part.agent, "Explore");
    });

    test("maps each state, keeping a failure's message as its error", () {
      for (final (state, status) in const [
        ("error", PluginToolStatus.error),
        ("cancelled", PluginToolStatus.cancelled),
        ("paused", PluginToolStatus.unknown),
      ]) {
        final taskState =
            subtask(
              json: report(
                text: envelope(state: state, body: "Child body"),
                metadata: metadata(state: state),
              ),
            ).taskState ??
            fail("expected a task state");
        expect(taskState.status, status);
        expect(taskState.output, status == PluginToolStatus.error ? isNull : "Child body");
        expect(taskState.error, status == PluginToolStatus.error ? "Child body" : isNull);
      }
    });

    test("reads the body of an envelope with escaped attributes and a multi-line answer", () {
      final part = subtask(
        json: report(
          text:
              '<background-result kind="subagent" sessionID="ses_child" state="completed" '
              'description="say &quot;hi&quot; &gt; 2">\n'
              "Line one\n\nLine two\n</background-result>",
          metadata: metadata(state: "completed"),
        ),
      );
      expect((part.taskState ?? fail("expected a task state")).output, "Line one\n\nLine two");
    });

    test("reads the body when an unescaped description contains a closing quote and bracket", () {
      final part = subtask(
        json: report(
          text:
              '<background-result kind="subagent" sessionID="ses_child" state="completed" description="rename "a">b"">\n'
              "Renamed\n</background-result>",
          metadata: metadata(state: "completed"),
        ),
      );
      expect((part.taskState ?? fail("expected a task state")).output, "Renamed");
    });

    test("reads the body of a report from OpenCode before 2.4, tagged <subagent>", () {
      final part = subtask(
        json: report(
          text: '<subagent sessionID="ses_child" state="completed" description="probe child">\nCHILD-DONE\n</subagent>',
          metadata: metadata(state: "completed"),
        ),
      );
      expect((part.taskState ?? fail("expected a task state")).output, "CHILD-DONE");
    });

    test("keeps the still-running list a report appends to its answer", () {
      const body = "Answer\n\nBackground work still running:\n- shell (sh_1): sleep 5";
      final part = subtask(
        json: report(
          text: envelope(state: "running", body: body),
          metadata: metadata(state: "completed"),
        ),
      );
      expect((part.taskState ?? fail("expected a task state")).output, body);
    });

    test("shows the whole text when the envelope does not parse", () {
      final part = subtask(
        json: report(
          text: "Child answer without an envelope",
          metadata: metadata(state: "completed"),
        ),
      );
      expect((part.taskState ?? fail("expected a task state")).output, "Child answer without an envelope");
    });

    test("stays a plain message when it names no agent", () {
      final result = mapped(
        json: report(
          text: envelope(state: "completed", body: "CHILD-DONE"),
          metadata: {...metadata(state: "completed")}..remove("agent"),
        ),
      );
      expect(result.parts.single.text, "probe child");
    });
  });

  test("maps each compaction status onto one quiet row that keeps its ID", () {
    PluginMessageWithParts compact({required String status, required String reason, required String summary}) => mapped(
      json: <String, dynamic>{
        "type": "compaction",
        "id": "compaction",
        "time": <String, int>{"created": 7},
        "status": status,
        "reason": reason,
        "summary": summary,
        "recent": "Fixture recent context",
        if (status == "failed") "error": <String, dynamic>{"type": "fixture", "message": "Fixture failure"},
      },
    );
    PluginCompactionState state(PluginMessageWithParts message) =>
        (message.parts.single as PluginMessagePartCompaction).compactionState;

    for (final status in ["running", "completed", "failed"]) {
      final message = compact(status: status, reason: "manual", summary: "Fixture");
      expect(message.parts.single.id, "compaction:0");
      expect((message.info as PluginMessageAssistant).sender, PluginMessageSender.agent);
      expect(message.info.time?.created, 7);
      expect(message.info.time?.completed, status == "running" ? isNull : 7);
    }
    expect(
      state(compact(status: "running", reason: "auto", summary: "")),
      const PluginCompactionState.running(summary: null),
    );
    expect(
      state(compact(status: "running", reason: "auto", summary: "Fixture")),
      const PluginCompactionState.running(summary: "Fixture"),
    );
    expect(
      state(compact(status: "failed", reason: "auto", summary: "Fixture")),
      const PluginCompactionState.failed(reason: null),
    );
    for (final (reason, trigger) in [
      ("auto", PluginCompactionTrigger.auto),
      ("manual", PluginCompactionTrigger.manual),
      ("future", null),
    ]) {
      expect(
        state(compact(status: "completed", reason: reason, summary: "Fixture")),
        PluginCompactionState.completed(summary: "Fixture", freedTokens: null, trigger: trigger),
      );
    }
  });

  test("maps shell outcomes and never treats an unknown exit as success", () {
    for (final (status, exit, expected) in <(String, Object?, PluginToolStatus)>[
      ("running", null, PluginToolStatus.running),
      ("exited", 0, PluginToolStatus.completed),
      ("exited", 2, PluginToolStatus.error),
      ("exited", null, PluginToolStatus.unknown),
      ("killed", null, PluginToolStatus.cancelled),
      ("timeout", null, PluginToolStatus.error),
    ]) {
      final result = mapped(
        json: <String, dynamic>{
          "type": "shell",
          "id": "shell-message",
          "shellID": "shell-id",
          "time": <String, int>{"created": 1},
          "command": "printf fixture",
          "status": status,
          "exit": exit,
        },
      );
      expect(result.parts.single.asTool.state.status, expected);
      expect((result.info as PluginMessageAssistant).sender, PluginMessageSender.system);
    }
  });

  test("a shell call whose command exited with an error shows as failed, with its output", () {
    for (final (name, metadata, expected) in <(String, Map<String, dynamic>, PluginToolStatus)>[
      ("shell", {"exit": 0}, PluginToolStatus.completed),
      ("shell", {"exit": 3}, PluginToolStatus.error),
      ("shell", {"status": "running"}, PluginToolStatus.completed),
      ("fixture_tool", {"exit": 3}, PluginToolStatus.completed),
    ]) {
      final result = mapped(
        json: assistant(
          content: <Object>[
            <String, dynamic>{
              "type": "tool",
              "id": "tool-1",
              "name": name,
              "time": <String, int>{"created": 1},
              "state": <String, dynamic>{
                "status": "completed",
                "input": <String, dynamic>{"command": "sh check.sh"},
                "metadata": metadata,
                "content": <Object>[
                  <String, dynamic>{"type": "text", "text": "Fixture output"},
                ],
              },
            },
          ],
        ),
      );
      final state = result.parts.single.asTool.state;
      expect(state.status, expected, reason: "$name $metadata");
      expect(state.output, "Fixture output");
      expect(state.error, isNull);
    }
  });

  test("preserves user attachment order and bounds inline image candidates", () {
    final result = mapped(
      json: <String, dynamic>{
        "type": "user",
        "id": "user",
        "text": "Fixture",
        "time": <String, int>{"created": 1},
        "files": <Object>[
          for (var i = 0; i < 5; i++)
            <String, dynamic>{
              "data": "AQID",
              "mime": "image/png",
              "name": "/fixture/image-$i.png",
              "source": <String, dynamic>{"type": "inline"},
            },
        ],
        "agents": <Object>[
          <String, dynamic>{"name": "explore"},
        ],
      },
    );
    expect(result.info, isA<PluginMessageUser>());
    expect(result.parts.map((part) => part.id), <String>[
      "user:0",
      "user:1",
      "user:2",
      "user:3",
      "user:4",
      "user:5",
      "user:6",
    ]);
    expect(result.parts[1].attachment, isA<PluginMessageAttachmentInlineImage>());
    expect((result.parts[1].attachment as PluginMessageAttachmentInlineImage).filename, "image-0.png");
    expect(result.parts[5].attachment, isA<PluginMessageAttachmentMetadata>());
    expect(result.parts.last.agentName, "Explore");
  });

  test("shows a skill run from the command picker as the command the user typed", () {
    Map<String, dynamic> user({required String text, required Map<String, dynamic>? mention}) => <String, dynamic>{
      "type": "user",
      "id": "user",
      "text": text,
      "time": <String, int>{"created": 1},
      "skills": <Object>[
        <String, dynamic>{"id": "fixture-greeter", "name": "Fixture greeter", "mention": ?mention},
      ],
    };

    expect(mapped(json: user(text: "hello", mention: null)).parts.single.text, "/fixture-greeter hello");
    expect(mapped(json: user(text: "", mention: null)).parts.single.text, "/fixture-greeter");
    expect(
      mapped(
        json: user(
          text: "use @fixture-greeter",
          mention: <String, dynamic>{"start": 4, "end": 20, "text": "@fixture-greeter"},
        ),
      ).parts.single.text,
      "use @fixture-greeter",
    );
  });

  test("names a skill run from the command picker as its invocation", () {
    PluginCommandInvocation? invocation({required String text, required List<Object> skills}) => switch (mapped(
      json: <String, dynamic>{
        "type": "user",
        "id": "user",
        "text": text,
        "time": <String, int>{"created": 1},
        "skills": skills,
      },
    ).info) {
      PluginMessageUser(:final invocation) => invocation,
      _ => fail("expected a user message"),
    };
    const skill = <String, dynamic>{"id": "fixture-greeter", "name": "Fixture greeter"};

    expect(
      invocation(text: "hello", skills: [skill]),
      const PluginCommandInvocation(name: "fixture-greeter", source: PluginCommandSource.skill, arguments: "hello"),
    );
    expect(invocation(text: "", skills: [skill])?.arguments, isNull);
    expect(
      invocation(
        text: "use @fixture-greeter",
        skills: [
          {
            ...skill,
            "mention": <String, dynamic>{"start": 4, "end": 20, "text": "@fixture-greeter"},
          },
        ],
      ),
      isNull,
    );
    expect(invocation(text: "plain", skills: []), isNull);
  });

  test("bounds standalone tool images and excludes local or credentialed URLs", () {
    final result = mapper.mapToolState(
      toolName: "bash",
      state: SessionMessageToolState.fromJson(<String, dynamic>{
        "status": "completed",
        "input": const <String, dynamic>{"command": 42},
        "metadata": const <String, dynamic>{"title": <Object>[]},
        "content": <Object>[
          const <String, dynamic>{"type": "file", "mime": "image/png", "uri": "https://fixture.invalid/image.png"},
          for (var i = 0; i < 5; i++) image(),
          const <String, dynamic>{"type": "file", "mime": "image/png", "uri": "file:///fixture/private.png"},
          const <String, dynamic>{
            "type": "file",
            "mime": "image/png",
            "uri": "https://user:password@fixture.invalid/image.png",
          },
        ],
      }),
    );
    expect(result.attachments.first, isA<PluginMessageAttachmentRemoteUrl>());
    expect(result.attachments.skip(1).take(3), everyElement(isA<PluginMessageAttachmentInlineImage>()));
    expect((result.attachments[1] as PluginMessageAttachmentInlineImage).base64, "AQID");
    expect(result.attachments.skip(4), everyElement(isA<PluginMessageAttachmentMetadata>()));
    expect(result.shellCommand, isNull);
    expect(result.title, isNull);
  });

  test("shares the image count budget across multiple tool parts", () {
    final result = mapped(
      json: assistant(
        content: <Object>[
          for (var i = 0; i < 2; i++)
            <String, dynamic>{
              "type": "tool",
              "id": "tool-$i",
              "name": "read",
              "time": <String, int>{"created": 1},
              "state": <String, dynamic>{
                "status": "completed",
                "input": <String, dynamic>{},
                "content": <Object>[image(), image(), image()],
              },
            },
        ],
      ),
    );
    final attachments = result.parts.expand((part) => part.asTool.state.attachments).toList();
    expect(attachments.whereType<PluginMessageAttachmentInlineImage>(), hasLength(4));
    expect(attachments.whereType<PluginMessageAttachmentMetadata>(), hasLength(2));
  });

  test("enforces decoded byte limits and degrades malformed image data", () {
    PluginMessageWithParts userImages({required String data, required int count}) => mapped(
      json: <String, dynamic>{
        "type": "user",
        "id": "images",
        "text": "Fixture",
        "time": <String, int>{"created": 1},
        "files": <Object>[
          for (var i = 0; i < count; i++)
            <String, dynamic>{
              "mime": "image/png",
              "data": data,
              "source": <String, dynamic>{"type": "inline"},
            },
        ],
      },
    );
    final combined = userImages(data: "AAAA" * (18 * 1024 * 1024 ~/ 3), count: 3);
    expect(combined.parts[1].attachment, isA<PluginMessageAttachmentInlineImage>());
    expect(combined.parts[2].attachment, isA<PluginMessageAttachmentInlineImage>());
    expect(combined.parts[3].attachment, isA<PluginMessageAttachmentMetadata>());
    final oversized = userImages(data: "AAAA" * (maxTranscriptImageBytes ~/ 3 + 1), count: 1);
    expect(oversized.parts[1].attachment, isA<PluginMessageAttachmentMetadata>());
    expect(
      userImages(data: "malformed fixture!", count: 1).parts[1].attachment,
      isA<PluginMessageAttachmentMetadata>(),
    );
  });

  test("omits unsupported messages rather than inventing attribution", () {
    expect(
      mapper.mapMessage(
        sessionId: "session",
        message: SessionMessageInfo.fromJson(const <String, dynamic>{"type": "future"}),
        agentNames: names,
      ),
      isNull,
    );
  });
}
