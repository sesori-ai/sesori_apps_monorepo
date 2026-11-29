import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _harnessWireValues = [
  (AnalyticsHarness.opencode, "opencode"),
  (AnalyticsHarness.codex, "codex"),
  (AnalyticsHarness.githubCopilot, "github_copilot"),
  (AnalyticsHarness.cursor, "cursor"),
  (AnalyticsHarness.claudeCode, "claude_code"),
  (AnalyticsHarness.hermesAgent, "hermes_agent"),
  (AnalyticsHarness.pi, "pi"),
  (AnalyticsHarness.ohMyPi, "oh_my_pi"),
  (AnalyticsHarness.deepseek, "deepseek"),
  (AnalyticsHarness.grokBuild, "grok_build"),
  (AnalyticsHarness.antigravity, "antigravity"),
  (AnalyticsHarness.other, "other"),
];

void main() {
  group("ProductAnalyticsEvent wire contract", () {
    final cases = <(ProductAnalyticsEvent, String, Map<String, String>)>[
      (
        const ProductAnalyticsEvent.analyticsSchemaReady(),
        "analytics_schema_ready",
        const {},
      ),
      (
        const ProductAnalyticsEvent.analyticsActivationReady(),
        "analytics_activation_ready",
        const {"activation_schema_version": "1"},
      ),
      (
        const ProductAnalyticsEvent.projectInventoryLoaded(
          inventoryState: AnalyticsInventoryState.nonEmpty,
        ),
        "project_inventory_loaded",
        const {"inventory_state": "non_empty"},
      ),
      (
        const ProductAnalyticsEvent.sessionActivityViewed(
          activityState: AnalyticsActivityState.empty,
        ),
        "session_activity_viewed",
        const {"activity_state": "empty"},
      ),
      for (final (harness, wireValue) in _harnessWireValues) ...[
        (
          ProductAnalyticsEvent.sessionMessageSent(submission: const AnalyticsSubmission.command(), harness: harness),
          "session_message_sent",
          {"submission_kind": "command", "input_mode": "typed", "harness": wireValue},
        ),
        (
          ProductAnalyticsEvent.sessionCreatedWithMessage(
            submission: const AnalyticsSubmission.text(inputMode: AnalyticsInputMode.voiceAssisted),
            workspaceKind: AnalyticsWorkspaceKind.dedicatedWorktree,
            harness: harness,
          ),
          "session_created_with_message",
          {
            "submission_kind": "text",
            "input_mode": "voice_assisted",
            "workspace_kind": "dedicated_worktree",
            "harness": wireValue,
          },
        ),
      ],
      (
        const ProductAnalyticsEvent.sessionCreationFailed(
          failureReason: AnalyticsSessionCreationFailureReason.networkDown,
          workspaceKind: AnalyticsWorkspaceKind.project,
        ),
        "session_creation_failed",
        const {"failure_reason": "network_down", "workspace_kind": "project"},
      ),
      (
        const ProductAnalyticsEvent.sessionCreationFailed(
          failureReason: AnalyticsSessionCreationFailureReason.unknown,
          workspaceKind: AnalyticsWorkspaceKind.noProject,
        ),
        "session_creation_failed",
        const {"failure_reason": "unknown", "workspace_kind": "no_project"},
      ),
      (
        const ProductAnalyticsEvent.voiceTranscriptionCompleted(
          finish: AnalyticsVoiceFinish.sent,
          mode: AnalyticsVoiceMode.live,
        ),
        "voice_transcription_completed",
        const {"finish": "sent", "mode": "live"},
      ),
      (
        const ProductAnalyticsEvent.voiceTranscriptionCompleted(
          finish: AnalyticsVoiceFinish.edited,
          mode: AnalyticsVoiceMode.afterRecording,
        ),
        "voice_transcription_completed",
        const {"finish": "edited", "mode": "after_recording"},
      ),
      (
        const ProductAnalyticsEvent.voiceTranscriptionCompleted(
          finish: AnalyticsVoiceFinish.cutOff,
          mode: AnalyticsVoiceMode.afterRecording,
        ),
        "voice_transcription_completed",
        const {"finish": "cut_off", "mode": "after_recording"},
      ),
      (
        const ProductAnalyticsEvent.sessionQuestionAnswered(),
        "session_question_answered",
        const {},
      ),
      (
        const ProductAnalyticsEvent.sessionQuestionRejected(),
        "session_question_rejected",
        const {},
      ),
      (
        const ProductAnalyticsEvent.sessionPermissionAnswered(
          decision: AnalyticsPermissionDecision.always,
        ),
        "session_permission_answered",
        const {"decision": "always"},
      ),
      (
        const ProductAnalyticsEvent.sessionAbortSucceeded(),
        "session_abort_succeeded",
        const {},
      ),
      (
        const ProductAnalyticsEvent.harnessInstallFinished(
          outcome: AnalyticsHarnessInstallOutcome.completed,
        ),
        "harness_install_finished",
        const {"outcome": "completed"},
      ),
      (
        const ProductAnalyticsEvent.harnessInstallFinished(
          outcome: AnalyticsHarnessInstallOutcome.failed,
        ),
        "harness_install_finished",
        const {"outcome": "failed"},
      ),
      (
        const ProductAnalyticsEvent.sessionDiffViewed(
          changeState: AnalyticsChangeState.nonEmpty,
        ),
        "session_diff_viewed",
        const {"change_state": "non_empty"},
      ),
      for (final (fileCount, wireValue) in [
        (AnalyticsFileCountBucket.one, "1"),
        (AnalyticsFileCountBucket.twoToFour, "2_4"),
        (AnalyticsFileCountBucket.fivePlus, "5_plus"),
      ])
        (
          ProductAnalyticsEvent.promptFilesSent(fileCount: fileCount, source: AnalyticsFileSource.picker),
          "prompt_files_sent",
          {"file_count": wireValue, "source": "picker"},
        ),
      for (final (source, wireValue) in [
        (AnalyticsFileSource.picker, "picker"),
        (AnalyticsFileSource.drop, "drop"),
        (AnalyticsFileSource.paste, "paste"),
        (AnalyticsFileSource.mixed, "mixed"),
      ])
        (
          ProductAnalyticsEvent.promptFilesSent(fileCount: AnalyticsFileCountBucket.one, source: source),
          "prompt_files_sent",
          {"file_count": "1", "source": wireValue},
        ),
      for (final (entry, wireValue) in [
        (AnalyticsPromptsEntry.sessionBar, "session_bar"),
        (AnalyticsPromptsEntry.pinch, "pinch"),
      ])
        (
          ProductAnalyticsEvent.transcriptPromptsOpened(entry: entry),
          "transcript_prompts_opened",
          {"entry": wireValue},
        ),
      for (final (answer, wireValue) in [
        (AnalyticsFeedbackAnswer.loveReviewRequested, "love_review_requested"),
        (AnalyticsFeedbackAnswer.loveNoReview, "love_no_review"),
        (AnalyticsFeedbackAnswer.couldBeBetter, "could_be_better"),
        (AnalyticsFeedbackAnswer.dismissed, "dismissed"),
      ])
        (
          ProductAnalyticsEvent.feedbackPromptAnswered(answer: answer, source: AnalyticsFeedbackSource.automatic),
          "feedback_prompt_answered",
          {"answer": wireValue, "source": "automatic"},
        ),
      for (final (input, wireValue) in [
        (AnalyticsFeedbackInput.typed, "typed"),
        (AnalyticsFeedbackInput.voiceAssisted, "voice_assisted"),
        (AnalyticsFeedbackInput.issuesOnly, "issues_only"),
        (AnalyticsFeedbackInput.empty, "empty"),
      ])
        (
          ProductAnalyticsEvent.privateFeedbackSent(input: input, source: AnalyticsFeedbackSource.settings),
          "private_feedback_sent",
          {"input": wireValue, "source": "settings"},
        ),
      (
        const ProductAnalyticsEvent.needHelpMenuOpened(surface: OnboardingSurface.connectSetup),
        "onboarding_need_help_opened",
        const {"surface": "connect_setup"},
      ),
      (
        const ProductAnalyticsEvent.supportLinkOpened(
          channel: SupportChannel.discord,
          surface: OnboardingSurface.bridgeOffline,
        ),
        "onboarding_support_link_opened",
        const {"channel": "discord", "surface": "bridge_offline"},
      ),
      (
        const ProductAnalyticsEvent.whyBridgeOpened(surface: OnboardingSurface.bridgeOffline),
        "onboarding_why_bridge_opened",
        const {"surface": "bridge_offline"},
      ),
      (
        const ProductAnalyticsEvent.installCommandCopied(
          method: BridgeInstallMethod.powershell,
          os: BridgeInstallOs.windows,
          surface: OnboardingSurface.connectSetup,
        ),
        "bridge_install_command_copied",
        const {"method": "powershell", "os": "windows", "surface": "connect_setup"},
      ),
      (
        const ProductAnalyticsEvent.installCommandShared(
          method: BridgeInstallMethod.bun,
          os: BridgeInstallOs.unix,
          surface: OnboardingSurface.bridgeOffline,
        ),
        "bridge_install_command_shared",
        const {"method": "bun", "os": "unix", "surface": "bridge_offline"},
      ),
      (
        const ProductAnalyticsEvent.runCommandCopied(surface: OnboardingSurface.connectSetup),
        "bridge_run_command_copied",
        const {"surface": "connect_setup"},
      ),
      (
        const ProductAnalyticsEvent.runCommandShared(surface: OnboardingSurface.bridgeOffline),
        "bridge_run_command_shared",
        const {"surface": "bridge_offline"},
      ),
      (
        const ProductAnalyticsEvent.desktopLinkCopied(surface: OnboardingSurface.connectSetup),
        "desktop_link_copied",
        const {"surface": "connect_setup"},
      ),
      (
        const ProductAnalyticsEvent.desktopLinkShared(surface: OnboardingSurface.connectSetup),
        "desktop_link_shared",
        const {"surface": "connect_setup"},
      ),
      (
        const ProductAnalyticsEvent.screenViewed(screen: AnalyticsScreen.sessionDetail),
        "product_screen_viewed",
        const {"screen": "session_detail"},
      ),
      for (final (source, wireValue) in [
        (ComputerSwitchSource.menu, "menu"),
        (ComputerSwitchSource.offlineScreen, "offline_screen"),
        (ComputerSwitchSource.settings, "settings"),
        (ComputerSwitchSource.alert, "alert"),
        (ComputerSwitchSource.notification, "notification"),
        (ComputerSwitchSource.computersPage, "computers_page"),
        (ComputerSwitchSource.commandPalette, "command_palette"),
      ])
        (
          ProductAnalyticsEvent.computerSwitched(source: source, targetOnline: true),
          "computer_switched",
          {"source": wireValue, "target_online": "true"},
        ),
      (
        const ProductAnalyticsEvent.computerSwitched(source: ComputerSwitchSource.menu, targetOnline: false),
        "computer_switched",
        const {"source": "menu", "target_online": "false"},
      ),
      for (final (action, wireValue) in [
        (ComputerManageAction.renamed, "renamed"),
        (ComputerManageAction.removed, "removed"),
      ])
        (
          ProductAnalyticsEvent.computerManaged(action: action),
          "computer_managed",
          {"action": wireValue},
        ),
      for (final pinned in [true, false])
        (ProductAnalyticsEvent.sessionPinChanged(pinned: pinned), "session_pin_changed", {"pinned": "$pinned"}),
      for (final (surface, wireValue) in [
        (FounderCallSurface.computerConnectedSheet, "computer_connected_sheet"),
        (FounderCallSurface.settings, "settings"),
      ]) ...[
        (ProductAnalyticsEvent.founderCallShown(surface: surface), "founder_call_shown", {"surface": wireValue}),
        (
          ProductAnalyticsEvent.founderCallLinkOpened(surface: surface),
          "founder_call_link_opened",
          {"surface": wireValue},
        ),
        (ProductAnalyticsEvent.founderCallDeclined(surface: surface), "founder_call_declined", {"surface": wireValue}),
      ],
      for (final (outcome, wireValue) in [
        (AnalyticsSideQuestionOutcome.answered, "answered"),
        (AnalyticsSideQuestionOutcome.noAnswer, "no_answer"),
        (AnalyticsSideQuestionOutcome.unavailable, "unavailable"),
        (AnalyticsSideQuestionOutcome.failed, "failed"),
      ])
        (
          ProductAnalyticsEvent.sideQuestionAsked(harness: AnalyticsHarness.claudeCode, outcome: outcome),
          "side_question_asked",
          {"harness": "claude_code", "outcome": wireValue},
        ),
      (
        const ProductAnalyticsEvent.scheduledTaskSaved(
          action: AnalyticsScheduledTaskAction.created,
          repeat: AnalyticsScheduledTaskRepeat.everyHours,
          runMode: AnalyticsScheduledTaskRunMode.newSession,
          approvalMode: AnalyticsScheduledTaskApprovalMode.ask,
          missedRunPolicy: AnalyticsScheduledTaskMissedRunPolicy.waitForNext,
          autoCompact: null,
        ),
        "scheduled_task_saved",
        {
          "action": "created",
          "repeat_kind": "every_hours",
          "run_mode": "new_session",
          "approval_mode": "ask",
          "missed_run_policy": "wait_for_next",
        },
      ),
      (
        const ProductAnalyticsEvent.scheduledTaskSaved(
          action: AnalyticsScheduledTaskAction.edited,
          repeat: AnalyticsScheduledTaskRepeat.weekdays,
          runMode: AnalyticsScheduledTaskRunMode.sameSession,
          approvalMode: AnalyticsScheduledTaskApprovalMode.approveAll,
          missedRunPolicy: AnalyticsScheduledTaskMissedRunPolicy.runWhenBack,
          autoCompact: true,
        ),
        "scheduled_task_saved",
        {
          "action": "edited",
          "repeat_kind": "weekdays",
          "run_mode": "same_session",
          "approval_mode": "approve_all",
          "missed_run_policy": "run_when_back",
          "auto_compact": "true",
        },
      ),
      for (final (outcome, wireValue) in [
        (AnalyticsMessageEditOutcome.succeeded, "succeeded"),
        (AnalyticsMessageEditOutcome.refusedBusy, "refused_busy"),
        (AnalyticsMessageEditOutcome.branchPointUnavailable, "branch_point_unavailable"),
        (AnalyticsMessageEditOutcome.refused, "refused"),
        (AnalyticsMessageEditOutcome.failed, "failed"),
      ])
        (
          ProductAnalyticsEvent.sessionMessageEdited(harness: AnalyticsHarness.codex, outcome: outcome),
          "session_message_edited",
          {"harness": "codex", "outcome": wireValue},
        ),
      // Only the source's harness and the outcome: no session, title or summary.
      for (final (outcome, wireValue) in [
        (AnalyticsSessionSendOutcome.sent, "sent"),
        (AnalyticsSessionSendOutcome.refusedBusy, "refused_busy"),
        (AnalyticsSessionSendOutcome.refusedOther, "refused_other"),
        (AnalyticsSessionSendOutcome.failed, "failed"),
        (AnalyticsSessionSendOutcome.unsupported, "unsupported"),
        (AnalyticsSessionSendOutcome.unconfirmed, "unconfirmed"),
      ])
        (
          ProductAnalyticsEvent.sessionSentToSession(harness: AnalyticsHarness.claudeCode, outcome: outcome),
          "session_sent_to_session",
          {"harness": "claude_code", "outcome": wireValue},
        ),
      for (final (outcome, wireValue) in [
        (AnalyticsSessionForkOutcome.succeeded, "succeeded"),
        (AnalyticsSessionForkOutcome.branchPointUnavailable, "branch_point_unavailable"),
        (AnalyticsSessionForkOutcome.refused, "refused"),
        (AnalyticsSessionForkOutcome.failed, "failed"),
      ])
        (
          ProductAnalyticsEvent.sessionForked(harness: AnalyticsHarness.codex, outcome: outcome),
          "session_forked",
          {"harness": "codex", "outcome": wireValue},
        ),
      for (final (bucket, wireValue) in [
        (AnalyticsQuestionCountBucket.none, "0"),
        (AnalyticsQuestionCountBucket.one, "1"),
        (AnalyticsQuestionCountBucket.twoToFive, "2_5"),
        (AnalyticsQuestionCountBucket.sixPlus, "6_plus"),
      ])
        (
          ProductAnalyticsEvent.questionPageFinished(
            outcome: AnalyticsQuestionPageOutcome.answered,
            questionCount: bucket,
            hasImages: false,
          ),
          "question_page_finished",
          {"outcome": "answered", "question_count": wireValue, "has_images": "false"},
        ),
      const (
        ProductAnalyticsEvent.questionPageFinished(
          outcome: AnalyticsQuestionPageOutcome.dismissed,
          questionCount: AnalyticsQuestionCountBucket.one,
          hasImages: true,
        ),
        "question_page_finished",
        {"outcome": "dismissed", "question_count": "1", "has_images": "true"},
      ),
      for (final (timing, wireValue) in [
        (DesktopRestartTiming.now, "now"),
        (DesktopRestartTiming.whenIdle, "when_idle"),
      ])
        (
          ProductAnalyticsEvent.desktopRestartRequested(timing: AnalyticsDesktopRestartTiming.of(timing: timing)),
          "desktop_restart_requested",
          {"timing": wireValue},
        ),
    ];

    for (final (event, expectedName, expectedParameters) in cases) {
      test(expectedName, () {
        expect(event.wireName, expectedName);
        expect(event.parameters, expectedParameters);
        expect(event.wireName.length, lessThanOrEqualTo(40));
      });
    }
  });

  group("AnalyticsHarness", () {
    test("pins a wire value for every member", () {
      expect(_harnessWireValues.map((pair) => pair.$1), unorderedEquals(AnalyticsHarness.values));
      for (final (harness, wireValue) in _harnessWireValues) {
        expect(harness.wireValue, wireValue);
      }
    });

    test("maps every built-in plugin ID to its own harness", () {
      final mapped = {for (final harness in Harness.values) AnalyticsHarness.fromPluginId(pluginId: harness.name)};
      expect(mapped, hasLength(Harness.values.length));
      expect(mapped, isNot(contains(AnalyticsHarness.other)));
      expect(AnalyticsHarness.fromPluginId(pluginId: Harness.claude.name), AnalyticsHarness.claudeCode);
      expect(AnalyticsHarness.fromPluginId(pluginId: Harness.copilot.name), AnalyticsHarness.githubCopilot);
    });

    test("reports an unknown plugin ID as other without its raw value", () {
      final harness = AnalyticsHarness.fromPluginId(pluginId: "private-fork-plugin");
      expect(harness, AnalyticsHarness.other);
      final event = ProductAnalyticsEvent.sessionMessageSent(
        submission: const AnalyticsSubmission.command(),
        harness: harness,
      );
      expect(event.parameters["harness"], "other");
      expect(event.parameters.values, isNot(contains("private-fork-plugin")));
    });
  });

  test("installation events stay account-less and use only bounded parameters", () {
    const started = InstallationAnalyticsEvent.loginAttemptStarted(provider: AnalyticsLoginProvider.github);
    const completed = InstallationAnalyticsEvent.loginAttemptCompleted(provider: AnalyticsLoginProvider.apple);
    const signedUp = InstallationAnalyticsEvent.accountCreated(method: AnalyticsLoginProvider.google);
    const loggedIn = InstallationAnalyticsEvent.accountLogin(method: AnalyticsLoginProvider.email);
    const failed = InstallationAnalyticsEvent.loginAttemptFailed(
      provider: AnalyticsLoginProvider.email,
      failureKind: AnalyticsLoginFailureKind.timeout,
    );

    expect(started.wireName, "login_attempt_started");
    expect(started.parameters, {"provider": "github"});
    expect(completed.wireName, "login_attempt_completed");
    expect(completed.parameters, {"provider": "apple"});
    expect(signedUp.wireName, "sign_up");
    expect(signedUp.parameters, {"method": "google"});
    expect(loggedIn.wireName, "login");
    expect(loggedIn.parameters, {"method": "email"});
    expect(failed.wireName, "login_attempt_failed");
    expect(failed.parameters, {"provider": "email", "failure_kind": "timeout"});
    for (final event in [started, completed, signedUp, loggedIn, failed]) {
      expect(event.wireName.length, lessThanOrEqualTo(40));
      expect(event.parameters, isNot(contains("user_key")));
      expect(event.parameters, isNot(contains("attempt_id")));
    }
  });

  test("envelope normalizes occurrence time to UTC without changing the instant", () {
    final local = DateTime.parse("2026-07-29T12:30:00+03:00");

    final envelope = ProductAnalyticsEnvelope(
      event: const ProductAnalyticsEvent.analyticsSchemaReady(),
      occurredAtUtc: local,
    );

    expect(envelope.occurredAtUtc.isUtc, isTrue);
    expect(envelope.occurredAtUtc.microsecondsSinceEpoch, local.microsecondsSinceEpoch);
  });
  test("a one-off task's saved event leaves out the missed-run policy it ignores", () {
    const definition = ScheduledTaskDefinition(
      name: "Release check",
      prompt: ScheduledTaskPrompt.text(text: "Check the release"),
      projectId: "fixture-project",
      pluginId: "fixture",
      agent: null,
      model: null,
      variant: null,
      fastMode: false,
      dedicatedWorktree: false,
      schedule: TaskSchedule.once(at: TaskLocalDateTime(year: 2026, month: 11, day: 17, hour: 9, minute: 0)),
      timeZone: "UTC",
      missedRunPolicy: TaskMissedRunPolicy.waitForNext,
      runMode: TaskRunMode.newSession(),
      approvalMode: TaskApprovalMode.ask,
    );

    final once = ScheduledTaskSavedEvent.of(action: AnalyticsScheduledTaskAction.created, definition: definition);
    final daily = ScheduledTaskSavedEvent.of(
      action: AnalyticsScheduledTaskAction.created,
      definition: definition.copyWith(schedule: const TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0))),
    );

    expect(once?.parameters, {
      "action": "created",
      "repeat_kind": "once",
      "run_mode": "new_session",
      "approval_mode": "ask",
    });
    expect(daily?.parameters["missed_run_policy"], "wait_for_next");
  });
}
