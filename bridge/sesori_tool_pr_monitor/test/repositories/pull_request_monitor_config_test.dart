import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_monitor_config.dart";
import "package:test/test.dart";

void main() {
  test("settings saved before reply logins existed count the Sesori Bot's replies", () {
    final saved = PullRequestMonitorConfig.defaults.toJson()..remove("replyLogins");

    expect(PullRequestMonitorConfig.fromJson(saved).replyLogins, ["sesori-bot[bot]"]);
  });

  test("settings saved before required reviewers existed wait for the Sesori Bot's approval", () {
    final saved = PullRequestMonitorConfig.defaults.toJson()..remove("requiredReviewers");

    expect(PullRequestMonitorConfig.fromJson(saved).requiredReviewers, ["sesori-bot[bot]"]);
  });

  test("saved reply logins and required reviewers round-trip, an empty list included", () {
    for (final logins in [
      <String>[],
      ["octocat", "review-app[bot]"],
    ]) {
      final config = PullRequestMonitorConfig.defaults.copyWith(replyLogins: logins, requiredReviewers: logins);

      expect(PullRequestMonitorConfig.fromJson(config.toJson()), config);
    }
  });
}
