import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_monitor_config.dart";
import "package:sesori_tool_pr_monitor/src/services/models/pull_request_config_change.dart";
import "package:sesori_tool_pr_monitor/src/services/pull_request_config_description_builder.dart";
import "package:test/test.dart";

void main() {
  const builder = PullRequestConfigDescriptionBuilder();
  final withOverride = PullRequestMonitorConfig.defaults.copyWith(repositoryAutoMerge: {"sesori/example": false});

  test("the Allow card names the scope it turns auto-merge on for", () {
    expect(
      builder.approvalBody(change: const PullRequestGlobalAutoMerge(enabled: true), config: withOverride),
      "Turn auto-merge on by default for **every repository**?\n\n"
      "A PR an agent then watches without choosing auto-merge is squash-merged, titled with only the PR title, as "
      "soon as the agent marks it ready, without waiting for human review. Repositories with their own setting keep "
      "it. PRs already watched keep their choice.",
    );
    expect(
      builder.approvalBody(
        change: const PullRequestRepositoryAutoMerge(repositoryKey: "sesori/other", enabled: true),
        config: PullRequestMonitorConfig.defaults,
      ),
      startsWith("Turn auto-merge on by default for **sesori/other**?\n\nA PR an agent"),
    );
  });

  test("the reply token card shows every argument as it runs, with no Markdown in it", () {
    expect(
      builder.replyTokenApprovalBody(command: ["mint token", "--x=`rm`", "a\nb"]),
      startsWith(
        "Let the PR monitor run this command to get the GitHub token it posts PR replies with?\n\n"
        '```\n["mint token","--x=\\u0060rm\\u0060","a\\nb"]\n```\n\n',
      ),
    );
  });

  test("the reply token card says the token stays out of the chat", () {
    expect(
      builder.replyTokenApprovalBody(command: ["mint"]),
      endsWith("The token it prints is used for the reply and never shown in the chat."),
    );
  });

  test("the reply token command reads as one shell line with nothing hidden", () {
    expect(
      builder.replyTokenCommandDisplay(command: ["/usr/local/bin/mint-token.sh", "--owner", "{owner}", "--id=12"]),
      "/usr/local/bin/mint-token.sh --owner {owner} --id=12",
    );
    expect(
      builder.replyTokenCommandDisplay(command: ["~/bin/mint-token.sh"]),
      "'~/bin/mint-token.sh'",
      reason: "no shell expands ~",
    );
    expect(builder.replyTokenCommandDisplay(command: ["mint token", "it's", ""]), r"'mint token' 'it'\''s' ''");
    expect(
      builder.replyTokenCommandDisplay(command: ["a\nb", "ok\u202Egnp.exe", "x\u200By"]),
      r"'a\u{a}b' 'ok\u{202e}gnp.exe' 'x\u{200b}y'",
    );
  });

  test("the settings line lists repository settings and reminders that are off", () {
    expect(
      builder.settingsText(config: withOverride.copyWith(autoMerge: true, idleReminderMinutes: null)),
      "Auto-merge by default: on (sesori/example: off). Reports wait for 2 min of quiet, running CI holds them for "
      "up to 30 min, and idle reminders are off. Replies starting with <!-- sesori-reply --> count as answers from "
      "the local GitHub account, sesori-bot[bot]. Replies post as the local GitHub account. Readiness waits for no reviewer's approval by default. Ignored checks: cla.",
    );
    expect(
      builder.settingsText(
        config: PullRequestMonitorConfig.defaults.copyWith(
          replyLogins: ["a[bot]", "octocat"],
          requiredReviewers: ["sesori-bot[bot]"],
          ignoredChecks: [],
        ),
      ),
      endsWith(
        "Replies starting with <!-- sesori-reply --> count as answers from the local GitHub account, a[bot], octocat. "
        "Replies post as the local GitHub account. "
        "Readiness waits by default for approval of the head commit from sesori-bot[bot]. No checks are ignored.",
      ),
    );
  });
}
