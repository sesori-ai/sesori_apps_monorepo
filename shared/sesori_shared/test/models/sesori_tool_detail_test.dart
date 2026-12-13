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
      sesoriDetail: SesoriToolDetail.messageAgent(
        truncated: false,
        agentId: "a1",
        agentName: "SEO",
        preview: "Revert it.",
        workItem: null,
      ),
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

  test("a message's handed-over work item and cut survive the wire", () {
    const detail = SesoriToolDetail.messageAgent(
      truncated: true,
      agentId: "a1",
      agentName: "SEO",
      preview: "Fix the titles.",
      workItem: SesoriWorkItemRef(id: "w1", name: "Pricing titles"),
    );

    expect(SesoriToolDetail.fromJson(detail.toJson()), detail);
  });

  test("a message from a bridge that sends no work item decodes without one", () {
    expect(
      SesoriToolDetail.fromJson({
        "kind": "messageAgent",
        "agentId": "a1",
        "agentName": "SEO",
        "preview": "Hi.",
        "truncated": false,
      }),
      const SesoriToolDetail.messageAgent(
        truncated: false,
        agentId: "a1",
        agentName: "SEO",
        preview: "Hi.",
        workItem: null,
      ),
    );
  });

  test("a message without a work item writes no work item key", () {
    const detail = SesoriToolDetail.messageAgent(
      truncated: false,
      agentId: "a1",
      agentName: "SEO",
      preview: "Hi.",
      workItem: null,
    );

    expect(detail.toJson().containsKey("workItem"), isFalse);
  });

  test("copyWith keeps truncated when omitted and clears it when set false", () {
    const detail = SesoriToolDetailMessageAgent(
      agentId: "a1",
      agentName: "SEO",
      preview: "Fix the",
      workItem: null,
      truncated: true,
    );

    expect(detail.copyWith(preview: "Fix").truncated, isTrue);
    expect(detail.copyWith(truncated: false).truncated, isFalse);
  });
}
