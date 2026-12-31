import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("an issue report waits apart, approvals on top, and the rest among the user's work", () {
    const report = SesoriInboxIssueReport(
      excerpt: null,
      versions: IssueReportVersions(bridgeVersion: "2.0.1", harness: "claude", harnessVersion: null, os: "macOS"),
    );
    const notification = SesoriInboxTodoNotification(kind: SesoriNotificationKind.requested, reason: "Asked");
    const approval = SesoriInboxApproval.secretRun(
      command: "make release",
      folder: "/fixture",
      secretId: "s1",
      secretTitle: "Fixture token",
      form: PageSecretForm.key,
      retention: PageSecretRetention.ephemeral,
      sessionId: "ses",
      sessionTitle: "Release",
      reason: null,
      timeOffer: null,
    );
    expect(
      [
        for (final kind in <SesoriInboxTodoKind>[const SesoriInboxTodoOrdinary(), report, notification, approval])
          InboxTodoPlacement.of(kind: kind),
      ],
      [
        InboxTodoPlacement.usersWork,
        InboxTodoPlacement.bugReport,
        InboxTodoPlacement.usersWork,
        InboxTodoPlacement.approval,
      ],
    );
  });
}
