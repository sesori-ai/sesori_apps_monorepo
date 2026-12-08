import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a tool part carries its Sesori detail over the wire", () {
    const part = MessagePart.tool(
      id: "t1",
      sessionID: "s1",
      messageID: "m1",
      tool: "mcp__sesori_bridge__message_agent",
      state: ToolState(status: ToolStatus.completed, title: null, shellCommand: null, output: null, error: null),
      sesoriTool: "message_agent",
      sesoriDetail: SesoriToolDetail.messageAgent(agentId: "a1", agentName: "SEO", preview: "Revert it."),
    );

    expect(MessagePart.fromJson(part.toJson()), part);
  });

  test("a part from a bridge that reads no detail has none", () {
    final json = const MessagePart.tool(
      id: "t1",
      sessionID: "s1",
      messageID: "m1",
      tool: "bash",
      state: ToolState(status: ToolStatus.completed, title: null, shellCommand: null, output: null, error: null),
      sesoriTool: null,
      sesoriDetail: null,
    ).toJson()..remove("sesoriDetail");

    expect(MessagePart.fromJson(json), isA<MessagePartTool>().having((p) => p.sesoriDetail, "sesoriDetail", isNull));
  });

  test("a kind this build does not know decodes as unknown", () {
    expect(SesoriToolDetail.fromJson({"kind": "fromANewerBridge", "x": 1}), const SesoriToolDetail.unknown());
  });
}
