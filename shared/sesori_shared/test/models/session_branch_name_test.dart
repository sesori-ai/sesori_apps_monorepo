import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("Session.branchName", () {
    test("deserializes to null when missing from JSON", () {
      final session = Session.fromJson({
        "id": "ses_1",
        "projectID": "proj_1",
        "directory": "/tmp",
        "parentID": null,
        "title": null,
        "time": null,
      });

      expect(session.branchName, isNull);
    });

    test("deserializes the branch when present", () {
      final session = Session.fromJson({
        "id": "ses_1",
        "projectID": "proj_1",
        "directory": "/tmp",
        "parentID": null,
        "title": null,
        "time": null,
        "branchName": "sesori/add-search",
        "hasWorktree": true,
      });

      expect(session.branchName, "sesori/add-search");
    });

    test("serializes branchName to JSON", () {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: "sesori/add-search",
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
      expect(json["branchName"], "sesori/add-search");
    });
  });
}
