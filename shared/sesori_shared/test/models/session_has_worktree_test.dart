import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("Session.hasWorktree", () {
    test("defaults to false when missing from JSON", () {
      final session = Session.fromJson({
        "id": "ses_1",
        "projectID": "proj_1",
        "directory": "/tmp",
        "parentID": null,
        "title": null,
        "time": null,
        "summary": null,
      });

      expect(session.hasWorktree, isFalse);
    });

    test("deserializes as true when present", () {
      final session = Session.fromJson({
        "id": "ses_1",
        "projectID": "proj_1",
        "directory": "/tmp",
        "parentID": null,
        "title": null,
        "time": null,
        "summary": null,
        "hasWorktree": true,
      });

      expect(session.hasWorktree, isTrue);
    });

    test("serializes hasWorktree to JSON", () {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: "ses_1",
        pluginId: legacyMissingPluginId,
        projectID: "proj_1",
        directory: "/tmp",
        parentID: null,
        title: null,
        time: null,
        promptDefaults: null,
        lastUserActivityAt: null,
        hasWorktree: true,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );

      final json = session.toJson();
      expect(json["hasWorktree"], isTrue);
    });
  });

  group("CleanupIssue.sharedWorktree", () {
    test("deserializes from JSON", () {
      final issue = CleanupIssue.fromJson({"type": "shared_worktree"});
      expect(issue, isA<CleanupIssueSharedWorktree>());
    });

    test("serializes to JSON", () {
      const issue = CleanupIssue.sharedWorktree();
      final json = issue.toJson();
      expect(json["type"], "shared_worktree");
    });
  });

  group("CleanupIssue.commitsOnNoBranch", () {
    test("round-trips through the commits_on_no_branch wire type", () {
      const issue = CleanupIssue.commitsOnNoBranch();
      expect(issue.toJson(), {"type": "commits_on_no_branch"});
      expect(CleanupIssue.fromJson({"type": "commits_on_no_branch"}), isA<CleanupIssueCommitsOnNoBranch>());
    });
  });
}
