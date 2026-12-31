import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a prompt page position a bridge doesn't know is refused", () {
    expect(
      () => SessionPromptPageRequest.fromJson(const {
        "sessionId": "s",
        "limit": 5,
        "position": {"kind": "later"},
      }),
      throwsA(anything),
    );
  });

  test("a message window position a bridge doesn't know is refused", () {
    expect(
      () => SessionMessageWindowRequest.fromJson(const {
        "sessionId": "s",
        "limit": 5,
        "position": {"kind": "later"},
        "attachmentDelivery": "storedReference",
        "toolOutputDelivery": "onExpand",
      }),
      throwsA(anything),
    );
  });

  test("a page's missing cursors stay readable", () {
    const response = SessionPromptPageResponse(entries: [], olderCursor: null, newerCursor: null, total: 0);
    expect(SessionPromptPageResponse.fromJson(response.toJson()), response);
  });
}
