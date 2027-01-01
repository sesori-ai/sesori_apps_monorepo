import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  test("names server and tool, then each argument in full", () {
    expect(
      approvalToolCallLines(
        server: "notes",
        tool: "delete_note",
        arguments: {
          "note": "Keep *this*\nid: 2",
          "count": 2,
          "api_token": "made-up",
          "auth": {"password": "made-up", "user": "me"},
        },
      ),
      [
        "notes: delete_note",
        "note: Keep *this*\n  id: 2",
        "count: 2",
        "api_token: [REDACTED]",
        'auth: {\n    "password": "[REDACTED]",\n    "user": "me"\n  }',
      ],
    );
  });

  test("a line break in a name can't pass for an argument", () {
    expect(approvalToolCallLines(server: "notes", tool: "read\nid: 1", arguments: const {"a\nid": 2}), [
      "notes: read\n  id: 1",
      "a\n  id: 2",
    ]);
  });

  test("names the tool alone without a server", () {
    expect(approvalToolCallLines(server: null, tool: "delete_note", arguments: const {}), ["delete_note"]);
  });
}
