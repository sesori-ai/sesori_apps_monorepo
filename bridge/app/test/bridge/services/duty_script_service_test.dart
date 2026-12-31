import "dart:async";
import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/sesori_duty_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/api/shell_command_api.dart";
import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/foundation/streaming_process_runner.dart";
import "package:sesori_bridge/src/repositories/duty_repository.dart";
import "package:sesori_bridge/src/repositories/duty_state_repository.dart";
import "package:sesori_bridge/src/repositories/learning_repository.dart";
import "package:sesori_bridge/src/repositories/models/approval_answer.dart";
import "package:sesori_bridge/src/repositories/models/output_redactor.dart";
import "package:sesori_bridge/src/repositories/models/scheduled_command_result.dart";
import "package:sesori_bridge/src/repositories/models/secret_permission.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_duty.dart";
import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/network_reachability_repository.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/scheduled_command_repository.dart";
import "package:sesori_bridge/src/repositories/secret_command_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/get_calendar_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/duties/duty_tool.dart" show noSecret;
import "package:sesori_bridge/src/routing/sesori_mcp/groups/duties/duty_tool_group.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/secrets/secret_tool_group.dart";
import "package:sesori_bridge/src/services/duty_script_service.dart";
import "package:sesori_bridge/src/services/duty_service.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/learning_service.dart";
import "package:sesori_bridge/src/services/scheduled_command_result_formatter.dart";
import "package:sesori_bridge/src/services/scheduled_command_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_occurrence_calculator.dart";
import "package:sesori_bridge/src/services/secret_output_masker.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";
import "package:timezone/data/latest_all.dart" as tz_data;

import "../../helpers/check_in_test_support.dart";
import "../../helpers/fake_network_reachability.dart";
import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/fakes/wake_up_command_fakes.dart";
import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

const SesoriToolCaller _sesori = SesoriToolCaller(sessionId: "orchestrator-a");

const WorkTemplate _watch = WorkTemplate(
  name: "Check the new prices",
  summary: null,
  details: "Update the pricing page.",
  subtasks: [],
  command: null,
);

void main() {
  setUpAll(tz_data.initializeTimeZones);

  late Directory root;
  late AppDatabase db;
  late DateTime now;
  late SesoriAgentRepository agents;
  late WorkListRepository work;
  late DutyRepository duties;
  late ScriptedSessionNotices notices;
  late DutyService dutyService;
  late WorkListService workList;
  late _ScriptCommands scripts;
  late DutyScriptService service;
  late SesoriAgent orchestrator;
  late SesoriAgent seo;
  late FakeAutoApproval autoApproval;
  late FakeNetworkReachability network;
  late TestSecrets secrets;
  late Future<void> Function() whileUseSaves;
  late _Inbox inbox;
  late SecretRunService secretRuns;

  String stateDirectoryOf({required String profileId, required String dutyId}) =>
      p.join(root.path, "state", profileId, dutyId);

  /// [states] defaults to one that names each folder without creating it, so
  /// a run starts without waiting for the disk.
  DutyScriptService scriptService({required ScheduledCommandService commands, required DutyStateRepository? states}) =>
      DutyScriptService(
        duties: dutyService,
        agents: agents,
        sessions: _Sessions(directoryOf: (sessionId) => p.join(root.path, "work", sessionId)),
        states: states ?? _NamedStates(directoryOf: stateDirectoryOf),
        commands: commands,
        notices: testKeptNotices(notices: notices, database: db),
        autoApproval: autoApproval,
        network: NetworkReachabilityRepository(api: network),
        secrets: secrets.service,
        secretRuns: secretRuns,
      );

  Future<SesoriDuty> createScript({required String script, required int everyMinutes}) => dutyService.createDuty(
    caller: _sesori,
    name: "Price watch",
    category: null,
    projects: null,
    owner: DutyOwnerAgent(agentId: seo.id),
    cadence: DutyCadenceRequestFixed(
      cadence: DutyCadence.script(script: script, everyMinutes: everyMinutes),
    ),
    template: _watch,
    secretId: null,
    command: null,
  );

  Future<void> runDueAt({required DateTime at}) async {
    now = at;
    await service.runDue();
    // Scripts and notices run after the pass, unawaited.
    await pumpEventQueue();
  }

  setUp(() async {
    root = Directory.systemTemp.createTempSync("duty_script_service_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    db = createTestDatabase();
    addTearDown(db.close);
    now = DateTime.utc(2026, 12, 8, 6);
    final testClock = Clock(() => now);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    duties = DutyRepository(dao: SesoriDutyDao(database: db));
    notices = ScriptedSessionNotices();
    autoApproval = FakeAutoApproval()..yoloSessionIds.addAll(["orchestrator-a", "seo"]);
    network = FakeNetworkReachability();
    whileUseSaves = () async {};
    secrets = await loadTestSecrets(
      database: db,
      storage: FakeOsSecretStorageApi(available: true),
      whileUseSaves: () => whileUseSaves(),
    );
    addTearDown(secrets.service.dispose);
    inbox = _Inbox();
    secretRuns = SecretRunService(
      secrets: secrets.service,
      commands: _UnusedSecretCommands(),
      inbox: inbox,
      agents: agents,
      sessions: _Sessions(directoryOf: (sessionId) => p.join(root.path, "work", sessionId)),
      notices: testKeptNotices(notices: notices, database: db),
    );
    inbox.answered = (todoId, answer) => secretRuns.approvalAnswered(todoId: todoId, answer: answer);
    addTearDown(secretRuns.dispose);
    workList = WorkListService(
      agents: agents,
      work: work,
      pages: QuestionPageRepository(
        dao: SesoriQuestionPageDao(database: db),
        clock: testClock,
      ),
      todos: TodoRepository(
        dao: SesoriTodoDao(database: db),
        clock: testClock,
      ),
      pullRequests: FakePullRequestWatchService(),
      notices: notices,
      clock: testClock,
    );
    dutyService = DutyService(
      agents: agents,
      sessions: _Sessions(directoryOf: (sessionId) => p.join(root.path, "work", sessionId)),
      projectIdentity: ProjectCatalogIdentityCalculator(
        scratchRoot: "/scratch",
        scratchRootRealPath: "/scratch",
        pathContext: p.context,
      ),
      duties: duties,
      workList: workList,
      notices: notices,
      learning: LearningService(
        agents: agents,
        learning: LearningRepository(
          files: const FilesystemApi(),
          directoryOf: ({required profileId}) => p.join(root.path, "learning", profileId),
        ),
        notices: notices,
        clock: testClock,
      ),
      autoApproval: autoApproval,
      calculator: const ScheduledTaskOccurrenceCalculator(),
      commands: RecordingScheduledCommands(),
      checkIns: FakeCheckIns(),
      localTimeZone: () => "Europe/Bucharest",
      secrets: secrets.service,
      secretRuns: secretRuns,
      clock: testClock,
    );
    scripts = _ScriptCommands();
    service = scriptService(commands: scripts, states: null);

    final profile = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    for (final sessionId in ["orchestrator-a", "seo"]) {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "fake",
        projectId: "/scratch",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
    }
    orchestrator = await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: "orchestrator-a",
      pluginId: "fake",
    );
    seo = await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.agent,
      name: "SEO",
      label: null,
      sessionId: "seo",
      pluginId: "fake",
    );
  });

  test("a run that prints fires the duty with what it printed; a quiet run adds nothing", () async {
    final duty = await createScript(script: "./check-prices", everyMinutes: 5);
    scripts.results.add(_exited(exitCode: 0, stdout: "Pro plan: 12 → 15\n", stderr: ""));

    await runDueAt(at: now);
    final run = scripts.runs.single;
    expect(run.command, "./check-prices");
    expect(run.workingDirectory, p.join(root.path, "work", "seo"), reason: "the owner's folder");
    expect(run.timeout, const Duration(seconds: 60));
    expect(run.environment, {
      "SESORI_DUTY_STATE_DIR": stateDirectoryOf(profileId: orchestrator.profileId, dutyId: duty.id),
      "SESORI_DUTY_ID": duty.id,
    });
    final item = (await work.itemsOf(sessionId: "seo")).single;
    expect(item.name, "Check the new prices");
    expect(item.details, "Update the pricing page.\n\nIts script printed (2026-12-08 06:00 UTC):\nPro plan: 12 → 15");
    expect(notices.sent.single.sessionId, "seo");
    expect(notices.sent.single.timing, SessionNoticeTiming.derived);
    expect(
      notices.sent.single.notice.detail,
      const SesoriNotice.dutyFired(dutyName: "Price watch", itemName: "Check the new prices", subtaskCount: 0),
    );
    expect((await duties.get(dutyId: duty.id))?.nextDueAt, now.add(const Duration(minutes: 5)));

    await runDueAt(at: now.add(const Duration(minutes: 4)));
    expect(scripts.runs, hasLength(1), reason: "not due yet");

    scripts.results.add(_exited(exitCode: 0, stdout: "  \n", stderr: ""));
    await runDueAt(at: now.add(const Duration(minutes: 1)));
    expect(scripts.runs, hasLength(2));
    expect(await work.itemsOf(sessionId: "seo"), hasLength(1), reason: "printing nothing is a quiet run");
    expect(notices.sent, hasLength(1));
  });

  test("a fire carries the first 4 KB of what the script printed", () async {
    await createScript(script: "./long", everyMinutes: 1);
    scripts.results.add(_exited(exitCode: 0, stdout: "a" * 5000, stderr: ""));

    await runDueAt(at: now);

    final details = (await work.itemsOf(sessionId: "seo")).single.details ?? fail("no details");
    expect(details, endsWith("Its script printed (2026-12-08 06:00 UTC):\n${"a" * DutyScriptService.maxOutputBytes}…"));
  });

  test("output too large to keep, ending in blank lines, still fires", () async {
    await createScript(script: "./noisy", everyMinutes: 1);
    const blankTail = CommandStreamOutput(path: null, wordCount: 3, lastLines: ["", ""], text: null);
    scripts.results.add(const ScheduledCommandExited(exitCode: 0, stdout: blankTail, stderr: _empty));

    await runDueAt(at: now);

    final details = (await work.itemsOf(sessionId: "seo")).single.details ?? fail("no details");
    expect(details, endsWith("Its script printed (2026-12-08 06:00 UTC):\n(It printed more than 16 KB.)"));
  });

  test("a fire adds its output to the duty's item until that is completed, blocked or not", () async {
    // An item added by hand, as items a duty added before they kept their
    // duty, is never taken for the duty's.
    final byHand = await work.add(
      sessionId: "seo",
      draft: const WorkItemDraft(
        name: "Check the new prices",
        summary: null,
        details: null,
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
      now: now,
    );
    final duty = await createScript(script: "./check-prices", everyMinutes: 1);
    Future<void> fireAt({required DateTime at, required String output}) async {
      now = at;
      await dutyService.fire(dutyId: duty.id, output: output);
      await pumpEventQueue();
    }

    Future<WorkItem> dutyItem() async =>
        (await work.itemsOf(sessionId: "seo")).lastWhere((item) => item.id != byHand.id);

    await fireAt(at: now, output: "Pro: 15");
    final first = await dutyItem();
    expect(first.dutyId, duty.id);
    await fireAt(at: now.add(const Duration(minutes: 1)), output: "Team: 40");

    expect(await work.itemsOf(sessionId: "seo"), hasLength(2), reason: "the hand-added item and the duty's");
    var item = await dutyItem();
    expect(item.id, first.id);
    expect(
      item.details,
      "Update the pricing page.\n\n"
      "Its script printed (2026-12-08 06:00 UTC):\nPro: 15\n\n"
      "Its script printed (2026-12-08 06:01 UTC):\nTeam: 40",
    );
    expect(notices.sent, hasLength(2), reason: "the owner is told of every fire");
    expect(notices.sent.last.sessionId, "seo");
    expect(notices.sent.last.timing, SessionNoticeTiming.derived);
    expect(notices.sent.last.notice.summary, "Duty “Price watch” ran · Added new output to “Check the new prices”.");
    expect(notices.sent.last.notice.guidance, contains("(id: ${first.id})"));
    expect(
      notices.sent.last.notice.detail,
      const SesoriNotice.dutyOutputAdded(dutyName: "Price watch", itemName: "Check the new prices"),
    );

    await work.put(
      sessionId: "seo",
      item: item.copyWith(
        state: WorkItemState.blocked(
          block: WorkBlock(reason: "Waits on review", blockedAt: now, until: const WorkUnblock.sesoriDecides()),
        ),
      ),
    );
    await fireAt(at: now.add(const Duration(minutes: 1)), output: "Free: 0");
    item = await dutyItem();
    expect(item.id, first.id, reason: "a blocked item is still open");
    expect(item.state, isA<WorkItemBlocked>());
    expect(item.details, endsWith("Its script printed (2026-12-08 06:02 UTC):\nFree: 0"));

    await work.put(
      sessionId: "seo",
      item: item.copyWith(
        state: WorkItemState.completed(completion: WorkCompletion(completedAt: now, note: null)),
      ),
    );
    await fireAt(at: now.add(const Duration(minutes: 1)), output: "Pro: 16");
    final next = await dutyItem();
    expect(next.id, isNot(first.id), reason: "a completed item takes no more output");
    expect(next.details, "Update the pricing page.\n\nIts script printed (2026-12-08 06:03 UTC):\nPro: 16");
    expect(notices.sent.last.notice.summary, "Duty “Price watch” added “Check the new prices” to the work list.");
  });

  test("a notice whose item was completed while it waited is dropped; later output still tells", () async {
    final duty = await createScript(script: "./check-prices", everyMinutes: 1);
    Future<void> fireAt({required DateTime at, required String output}) async {
      now = at;
      await dutyService.fire(dutyId: duty.id, output: output);
      await pumpEventQueue();
    }

    // The owner is busy, so each notice waits for its turn to end.
    var turn = Completer<void>();
    notices.turnEnds = turn.future;
    await fireAt(at: now, output: "Pro: 15");
    await fireAt(at: now.add(const Duration(minutes: 1)), output: "Team: 40");
    expect(notices.waiting, 2);
    turn.complete();
    await pumpEventQueue();
    expect(notices.sent, hasLength(2), reason: "an open item's notices go out");
    final first = (await work.itemsOf(sessionId: "seo")).single;

    turn = Completer<void>();
    notices.turnEnds = turn.future;
    await fireAt(at: now.add(const Duration(minutes: 1)), output: "Free: 0");
    expect(notices.waiting, 1);
    await work.put(
      sessionId: "seo",
      item: first.copyWith(
        state: WorkItemState.completed(completion: WorkCompletion(completedAt: now, note: null)),
      ),
    );
    turn.complete();
    await pumpEventQueue();
    expect(notices.sent, hasLength(2), reason: "the output came before the completion");
    expect(notices.outcomes.last, SessionNoticeOutcome.nothingToSend);

    notices.turnEnds = null;
    await fireAt(at: now.add(const Duration(minutes: 1)), output: "Pro: 16");
    final next = (await work.itemsOf(sessionId: "seo")).last;
    expect(next.id, isNot(first.id), reason: "output after the completion goes to a new item");
    expect(notices.sent, hasLength(3));
    expect(notices.sent.last.notice.guidance, contains("(id: ${next.id})"));
    expect(
      notices.sent.last.notice.detail,
      const SesoriNotice.dutyFired(dutyName: "Price watch", itemName: "Check the new prices", subtaskCount: 0),
    );
  });

  test("an item with output added since it was last read cannot complete until it is read again", () async {
    const owner = SesoriToolCaller(sessionId: "seo");
    final duty = await createScript(script: "./check-prices", everyMinutes: 1);
    Future<void> fire({required String output}) async {
      now = now.add(const Duration(minutes: 1));
      await dutyService.fire(dutyId: duty.id, output: output);
      await pumpEventQueue();
    }

    Future<WorkItem> complete({required String itemId}) async =>
        (await workList.completeItems(caller: owner, agentId: null, itemIds: [itemId], note: null)).items.single;

    await fire(output: "Pro: 15");
    final itemId = (await work.itemsOf(sessionId: "seo")).single.id;
    await workList.getItem(caller: owner, agentId: null, itemId: itemId);
    await fire(output: "Team: 40");
    // Sesori checking on the item shows the owner nothing.
    await workList.getItem(caller: _sesori, agentId: seo.id, itemId: itemId);

    await expectLater(
      complete(itemId: itemId),
      throwsA(
        isA<WorkListRefusedException>().having((error) => error.reason, "reason", WorkListRefusal.unreadOutput),
      ),
    );
    final read = await workList.getItem(caller: owner, agentId: null, itemId: itemId);
    expect(read.item.details, endsWith("Team: 40"));
    expect((await complete(itemId: itemId)).isCompleted, isTrue);

    final byHand = await workList.addItem(
      caller: owner,
      agentId: null,
      draft: const WorkItemDraft(
        name: "Hand-made",
        summary: null,
        details: "Notes",
        subtasks: [],
        dutyId: null,
        inboxItemId: null,
      ),
    );
    expect((await complete(itemId: byHand.item.id)).isCompleted, isTrue, reason: "no duty output to read");
  });

  test("output past the details limit drops the oldest whole sections and keeps the item's own text", () async {
    final duty = await createScript(script: "./long", everyMinutes: 1);
    for (var run = 0; run < 7; run++) {
      now = now.add(const Duration(minutes: 1));
      await dutyService.fire(dutyId: duty.id, output: String.fromCharCode(0x61 + run) * 3000);
      await pumpEventQueue();
      if (run == 0) {
        // The owner edits the item's own text, which trimming keeps.
        final item = (await work.itemsOf(sessionId: "seo")).single;
        final details = item.details ?? fail("no details");
        await work.put(
          sessionId: "seo",
          item: item.copyWith(
            details: details.replaceFirst(
              "Update the pricing page.",
              // Quoting the header's words is not output.
              "Update the pricing page and FAQ.\nIts script printed lines are prices.",
            ),
          ),
        );
      }
    }

    final details = (await work.itemsOf(sessionId: "seo")).single.details ?? fail("no details");
    expect(details.length, lessThanOrEqualTo(WorkListService.maxDetailsLength));
    expect(
      details,
      startsWith(
        "Update the pricing page and FAQ.\nIts script printed lines are prices.\n\n(Older output was trimmed.)\n\nIts script printed (",
      ),
    );
    expect(details, isNot(contains("a" * 3000)), reason: "the oldest output went");
    expect(details, endsWith("Its script printed (2026-12-08 06:07 UTC):\n${"g" * 3000}"));
    expect("Its script printed (".allMatches(details), hasLength(5), reason: "the five newest whole sections fit");
  });

  test("only sessions that approve everything write a script, and its owner's runs it", () async {
    autoApproval.yoloSessionIds.remove("orchestrator-a");
    await expectLater(
      createScript(script: "./watch", everyMinutes: 1),
      throwsA(
        isA<DutyRefusedException>().having(
          (error) => error.reason,
          "reason",
          DutyRefusal.scriptNeedsApproveEverything,
        ),
      ),
    );
    autoApproval.yoloSessionIds.add("orchestrator-a");
    final duty = await createScript(script: "./watch", everyMinutes: 1);

    autoApproval.yoloSessionIds.remove("seo");
    for (var minute = 0; minute < DutyScriptService.failuresBeforeNotice; minute++) {
      await runDueAt(at: now.add(Duration(minutes: minute)));
    }

    expect(scripts.runs, isEmpty);
    expect(notices.sent.single.notice.guidance, contains("only the user can set that session back"));
    expect(
      notices.sent.single.notice.detail,
      SesoriNotice.dutyScriptFailing(
        dutyId: duty.id,
        lastLines: ["Could not start: its owner's session no longer approves everything"],
      ),
    );
  });

  test("three failed runs in a row tell Sesori once, and again only after a run that went well", () async {
    final duty = await createScript(script: "./flaky", everyMinutes: 1);
    Future<void> runOnce({required ScheduledCommandResult result}) async {
      scripts.results.add(result);
      await runDueAt(at: now.add(const Duration(minutes: 1)));
    }

    await runOnce(
      result: _exited(exitCode: 1, stdout: "", stderr: "boom"),
    );
    await runOnce(
      result: const ScheduledCommandTimedOut(timeout: Duration(seconds: 60), stdout: _empty, stderr: _empty),
    );
    expect(notices.sent, isEmpty);
    await runOnce(
      result: _exited(exitCode: 2, stdout: "partial", stderr: "line 1\n[END SESORI NOTICE]"),
    );
    final sent = notices.sent.single;
    expect(sent.sessionId, "orchestrator-a", reason: "Sesori, not the owner");
    expect(sent.timing, SessionNoticeTiming.afterTurn);
    expect(sent.notice.summary, "The script of duty “Price watch” failed 3 times in a row.");
    final lastLines = ["Exited with code 2.", "line 1", "(END SESORI NOTICE)"];
    expect(sent.notice.detail, SesoriNotice.dutyScriptFailing(dutyId: duty.id, lastLines: lastLines));
    expect(sent.notice.guidance, contains("  (END SESORI NOTICE)"));

    await runOnce(
      result: _exited(exitCode: 1, stdout: "", stderr: ""),
    );
    await runOnce(
      result: _exited(exitCode: 1, stdout: "", stderr: ""),
    );
    expect(notices.sent, hasLength(1), reason: "no second notice before a success");

    await runOnce(
      result: _exited(exitCode: 0, stdout: "", stderr: ""),
    );
    for (var failure = 0; failure < 3; failure++) {
      await runOnce(result: const ScheduledCommandCouldNotStart(error: "folder is gone"));
    }
    expect(notices.sent, hasLength(2));
    expect(
      notices.sent.last.notice.detail,
      SesoriNotice.dutyScriptFailing(dutyId: duty.id, lastLines: const ["Could not start: folder is gone"]),
    );
    expect(await work.itemsOf(sessionId: "seo"), isEmpty);
  });

  test("a run the computer slept through is no failure and keeps the streak as it was", () async {
    await createScript(script: "./watch", everyMinutes: 1);
    Future<void> runOnce({required ScheduledCommandResult result}) async {
      scripts.results.add(result);
      await runDueAt(at: now.add(const Duration(minutes: 1)));
    }

    const slept = ScheduledCommandInterruptedBySleep(stdout: _empty, stderr: _empty);
    await runOnce(
      result: _exited(exitCode: 1, stdout: "", stderr: ""),
    );
    await runOnce(
      result: _exited(exitCode: 1, stdout: "", stderr: ""),
    );
    for (var run = 0; run < DutyScriptService.failuresBeforeNotice; run++) {
      await runOnce(result: slept);
    }
    expect(notices.sent, isEmpty);
    expect(await work.itemsOf(sessionId: "seo"), isEmpty);

    await runOnce(
      result: _exited(exitCode: 1, stdout: "", stderr: ""),
    );
    expect(notices.sent, hasLength(1), reason: "the third real failure");
  });

  test("a regular run that works while the check still read offline uses up the retry", () async {
    network.online = false;
    await createScript(script: "./watch", everyMinutes: 60);
    scripts.results.addAll([
      const ScheduledCommandOffline(stdout: _empty, stderr: _empty),
      _exited(exitCode: 0, stdout: "", stderr: ""),
    ]);
    await runDueAt(at: now);
    // The check says offline, but the network is back by the time it runs.
    await runDueAt(at: now.add(const Duration(hours: 1)));
    expect(scripts.runs, hasLength(2));

    network.online = true;
    await runDueAt(at: now.add(const Duration(minutes: 1)));
    expect(scripts.runs, hasLength(2), reason: "the run that worked was the retry");
  });

  test("a run that failed offline is no failure and runs again once, as soon as the computer is back online", () async {
    network.online = false;
    await createScript(script: "./watch", everyMinutes: 60);
    const offline = ScheduledCommandOffline(stdout: _empty, stderr: _empty);
    scripts.results.addAll([offline, offline, offline]);
    await runDueAt(at: now);
    // Two more hourly runs fail offline: the duty waits for one rerun only.
    for (var hour = 1; hour <= 2; hour++) {
      await runDueAt(at: now.add(const Duration(hours: 1)));
    }
    expect(scripts.runs, hasLength(3));
    expect(notices.sent, isEmpty, reason: "offline runs are no failures");

    await runDueAt(at: now.add(const Duration(minutes: 1)));
    expect(scripts.runs, hasLength(3), reason: "still offline, so nothing runs before its time");

    network.online = true;
    scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));
    final checks = network.checks;
    await runDueAt(at: now.add(const Duration(minutes: 1)));
    expect(scripts.runs, hasLength(4), reason: "runs once, a minute after its last run, not an hour");
    expect(network.checks, checks + 1);

    await runDueAt(at: now.add(const Duration(minutes: 1)));
    expect(scripts.runs, hasLength(4), reason: "the missed runs do not stack");
    expect(network.checks, checks + 1, reason: "no run waits for the network, so nothing is checked");
  });

  test("a running script holds up neither the pass nor scheduled duties, and skips its own next run", () async {
    await createScript(script: "./slow", everyMinutes: 1);
    await duties.create(
      profileId: orchestrator.profileId,
      ownerAgentId: null,
      name: "Daily audit",
      category: null,
      projects: const [],
      cadence: const DutyCadence.scheduled(
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
        timeZone: "Europe/Bucharest",
      ),
      template: const WorkTemplate(name: "Audit", summary: null, details: null, subtasks: [], command: null),
      enabled: true,
      nextDueAt: DateTime.utc(2026, 12, 8, 6, 1),
      needsReassignment: false,
      now: now,
      secretId: null,
    );
    final scriptEnds = Completer<void>();
    scripts.hold = scriptEnds.future;
    scripts.results.add(_exited(exitCode: 0, stdout: "found one", stderr: ""));

    // The pass returns while the script runs.
    await service.runDue().timeout(const Duration(seconds: 5));
    await pumpEventQueue();
    expect(scripts.runs, hasLength(1));

    // The next passes, a minute on: the scheduled duty fires on time, and the
    // script, still running, is not started again.
    now = now.add(const Duration(minutes: 1, seconds: 5));
    await dutyService.runDue();
    await service.runDue().timeout(const Duration(seconds: 5));
    await pumpEventQueue();
    expect(scripts.runs, hasLength(1));
    expect([for (final item in await work.itemsOf(sessionId: "orchestrator-a")) item.name], ["Audit"]);
    expect(await work.itemsOf(sessionId: "seo"), isEmpty);

    scriptEnds.complete();
    await pumpEventQueue();
    expect([for (final item in await work.itemsOf(sessionId: "seo")) item.name], ["Check the new prices"]);

    await runDueAt(at: now.add(const Duration(minutes: 1)));
    expect(scripts.runs, hasLength(2), reason: "runs again once the last run ended");
  });

  test(
    "a real script keeps state in its folder between runs and fires when it prints",
    () async {
      final shell = ShellCommandApi.forPlatform(
        platform: PlatformOs.linux,
        runner: const StreamingProcessRunner(),
        clock: const Clock(),
        waitTimeout: ShellCommandApi.waitOnTimer,
        tools: ProcessRunner(),
        environment: const {"SHELL": "/bin/sh"},
      );
      final commands = ScheduledCommandService(
        commands: ScheduledCommandRepository(shell: shell, files: const FilesystemApi(), network: network),
        outputs: PromptUploadRepository(filesystemApi: const FilesystemApi(), uploadsRoot: p.join(root.path, "output")),
        formatter: const ScheduledCommandResultFormatter(),
        clock: const Clock(),
      );
      addTearDown(commands.dispose);
      final awaitable = _AwaitableCommands(commands: commands);
      service = scriptService(
        commands: awaitable,
        states: DutyStateRepository(files: const FilesystemApi(), directoryOf: stateDirectoryOf),
      );
      Directory(p.join(root.path, "work", "seo")).createSync(recursive: true);
      final duty = await createScript(
        script:
            r'n=$(cat "$SESORI_DUTY_STATE_DIR/runs" 2>/dev/null || echo 0); n=$((n + 1)); '
            r'echo "$n" > "$SESORI_DUTY_STATE_DIR/runs"; '
            r'if [ "$n" = 2 ]; then echo "second run of $SESORI_DUTY_ID in $(basename "$PWD")"; fi',
        everyMinutes: 1,
      );

      Future<void> runAndWait({required DateTime at}) async {
        final before = awaitable.runs.length;
        await runDueAt(at: at);
        // The state folder is created on disk before the script starts.
        for (var wait = 0; awaitable.runs.length == before && wait < 500; wait++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await awaitable.runs.last.timeout(const Duration(seconds: 30));
        await pumpEventQueue();
      }

      await runAndWait(at: now);
      expect(await work.itemsOf(sessionId: "seo"), isEmpty, reason: "the first run prints nothing");
      await runAndWait(at: now.add(const Duration(minutes: 1)));

      final item = (await work.itemsOf(sessionId: "seo")).single;
      expect(item.details, endsWith("Its script printed (2026-12-08 06:01 UTC):\nsecond run of ${duty.id} in seo"));
      final state = File(p.join(root.path, "state", orchestrator.profileId, duty.id, "runs"));
      expect(state.readAsStringSync(), "2\n");
      expect(Directory(p.join(root.path, "output", "duty-script-${duty.id}")).existsSync(), isFalse);
    },
    skip: Platform.isWindows ? "runs a POSIX shell" : null,
  );

  test("the tools create a script duty, which the calendar lists with no fires", () async {
    final group = DutyToolGroup(duties: dutyService);
    final created = await group.call(
      tool: "create_duty",
      caller: _sesori,
      arguments: {"name": "Price watch", "script": " ./check-prices ", "every_minutes": 15},
    );
    expect(created, isA<SesoriToolSuccess>());
    final duty = (await duties.ofProfile(profileId: orchestrator.profileId)).single;
    expect(duty.cadence, const DutyCadence.script(script: "./check-prices", everyMinutes: 15));
    expect(
      (await group.call(tool: "list_duties", caller: _sesori, arguments: {})).text,
      contains("runs every 15 min, firing when it prints something: ./check-prices"),
    );

    for (final arguments in <Map<String, Object?>>[
      {
        "name": "Both",
        "script": "true",
        "every_minutes": 1,
        "schedule": {
          "kind": "daily",
          "time": {"hour": 9, "minute": 0},
        },
        "time_zone": "UTC",
      },
      {"name": "No interval", "script": "true"},
      {"name": "Stray zone", "script": "true", "every_minutes": 1, "time_zone": "UTC"},
    ]) {
      await expectLater(
        group.call(tool: "create_duty", caller: _sesori, arguments: arguments),
        throwsA(isA<InvalidToolArguments>()),
      );
    }
    for (final everyMinutes in [0, DutyService.maxEveryMinutes + 1]) {
      final outOfRange = await group.call(
        tool: "create_duty",
        caller: _sesori,
        arguments: {"name": "Out of range", "script": "true", "every_minutes": everyMinutes},
      );
      expect(outOfRange.text, "every_minutes takes 1 to 10080 minutes (a week).");
    }
    final noZone = await group.call(
      tool: "update_duty",
      caller: _sesori,
      arguments: {
        "duty_id": duty.id,
        "schedule": {
          "kind": "daily",
          "time": {"hour": 9, "minute": 0},
        },
      },
    );
    expect(noZone, isA<SesoriToolFailure>());
    expect(noZone.text, contains("give schedule and time_zone"));

    final handler = GetCalendarHandler(duties: dutyService);
    final path = "/calendar?profile=${orchestrator.profileId}";
    final response = await handler.handleInternal(
      request: makeRequest("GET", path),
      targetParams: handler.extractTargetParams(target: Uri.parse(path)),
    );
    final calendar = SesoriCalendar.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
    expect(calendar.duties.single.cadence, const SesoriDutyCadence.script(everyMinutes: 15));
    expect(calendar.occurrences, isEmpty);
  });

  group("a duty with a secret", () {
    const key = "k3y-Secret-Value-123";

    Future<void> saveSecret({
      required String id,
      required SecretValue value,
      required PageSecretRetention retention,
      required bool alwaysAllowed,
    }) => secrets.save(
      secret: StoredSecret(
        note: null,
        id: id,
        value: value,
        title: "Shop key",
        retention: retention,
        receiverSessionIds: {"seo"},
        receivedAt: DateTime.utc(2026),
        permission: alwaysAllowed ? const SecretAlwaysAllowed() : const SecretAsks(times: {}),
        formerNames: const {},
        lastUsedAt: null,
      ),
    );

    Future<SesoriDuty> createWithSecret({required String secretId}) => dutyService.createDuty(
      caller: _sesori,
      name: "Price watch",
      category: null,
      projects: null,
      owner: DutyOwnerAgent(agentId: seo.id),
      cadence: const DutyCadenceRequestFixed(cadence: DutyCadence.script(script: "./check-prices", everyMinutes: 1)),
      template: _watch,
      secretId: secretId,
      command: null,
    );

    Future<SesoriDuty> edit({required String dutyId, required String? script, required DutySecretEdit? secret}) =>
        dutyService.updateDuty(
          caller: _sesori,
          dutyId: dutyId,
          edit: DutyEdit(
            name: null,
            category: null,
            projects: null,
            owner: null,
            cadence: script == null ? null : DutyCadenceEditScript(script: script, everyMinutes: null),
            itemName: null,
            itemSummary: null,
            itemDetails: null,
            itemSubtasks: null,
            enabled: null,
            secret: secret,
            command: null,
          ),
        );

    Future<void> answer({required String todoId, required ApprovalAnswer answer}) async {
      secretRuns.approvalAnswered(todoId: todoId, answer: answer);
      await pumpEventQueue();
    }

    test(
      "an always-allowed key or login reaches the script's environment, its output redacted as it streams",
      () async {
        await saveSecret(
          id: "sec-key",
          value: const SecretKeyValue(key: key),
          retention: PageSecretRetention.persistent,
          alwaysAllowed: true,
        );
        await saveSecret(
          id: "sec-login",
          value: const SecretLoginValue(username: "shop-bot", password: "pa55-Word-Secret"),
          retention: PageSecretRetention.persistent,
          alwaysAllowed: true,
        );
        final duty = await createWithSecret(secretId: "sec-key");
        scripts.results.add(_exited(exitCode: 0, stdout: "used it\n", stderr: ""));

        await runDueAt(at: now);

        final run = scripts.runs.single;
        expect(run.environment, {
          "SESORI_DUTY_STATE_DIR": stateDirectoryOf(profileId: orchestrator.profileId, dutyId: duty.id),
          "SESORI_DUTY_ID": duty.id,
          "SESORI_SECRET": key,
        });
        expect(scripts.redactors.single, isA<SecretOutputRedactor>(), reason: "redacted before it is written");
        expect(secrets.service.find(id: "sec-key")?.lastUsedAt, isNotNull, reason: "marked used");
        expect(inbox.filed, isEmpty);

        await edit(
          dutyId: duty.id,
          script: null,
          secret: const DutySecretSet(secretId: "sec-login"),
        );
        scripts.results.add(_exited(exitCode: 1, stdout: "", stderr: "bad password"));
        await runDueAt(at: now.add(const Duration(minutes: 1)));
        expect(scripts.runs.last.environment, {
          "SESORI_DUTY_STATE_DIR": stateDirectoryOf(profileId: orchestrator.profileId, dutyId: duty.id),
          "SESORI_DUTY_ID": duty.id,
          "SESORI_USERNAME": "shop-bot",
          "SESORI_PASSWORD": "pa55-Word-Secret",
        });
        for (var run = 2; run <= DutyScriptService.failuresBeforeNotice; run++) {
          scripts.results.add(_exited(exitCode: 1, stdout: "", stderr: "bad password"));
          await runDueAt(at: now.add(const Duration(minutes: 1)));
        }
        final failing = notices.sent.last.notice;
        expect(failing.summary, contains("failed 3 times"));
        expect(scripts.redactors, everyElement(isA<SecretOutputRedactor>()));
      },
    );

    test("a run asks once and skips quietly while it waits; Approve runs that run only", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      final duty = await createWithSecret(secretId: "sec-key");

      await runDueAt(at: now);
      expect(scripts.runs, isEmpty);
      final asked = inbox.filed.single;
      expect(asked.title, "Duty “Price watch”, runs every minute: run its script with “Shop key”");
      expect(asked.details, startsWith("Duty “Price watch”, runs every minute, asks to run its script"));
      expect(asked.details, isNot(contains(key)));
      expect(
        asked.approval,
        SesoriInboxApproval.secretRun(
          command: "./check-prices",
          folder: p.join(root.path, "work", "seo"),
          secretId: "sec-key",
          secretTitle: "Shop key",
          form: PageSecretForm.key,
          retention: PageSecretRetention.persistent,
          sessionId: "seo",
          sessionTitle: null,
          reason: null,
          timeOffer: const SesoriSecretTimeOffer(askedMinutes: null, secretExpiresAt: null),
        ),
      );
      expect(inbox.pushTitles, [SecretRunService.approvalPushTitle]);
      expect(
        (await duties.get(dutyId: duty.id))?.secretApproval,
        isA<DutySecretApprovalWaiting>().having((approval) => approval.todoId, "todoId", "todo-1"),
      );

      for (var minute = 1; minute <= DutyScriptService.failuresBeforeNotice + 1; minute++) {
        await runDueAt(at: now.add(const Duration(minutes: 1)));
      }
      expect(inbox.filed, hasLength(1), reason: "no second To-do while one waits");
      expect(scripts.runs, isEmpty);
      expect(notices.sent, isEmpty, reason: "a skipped run is no failure");

      scripts.results.add(_exited(exitCode: 0, stdout: "Pro plan: 12 → 15\n", stderr: ""));
      await answer(todoId: "todo-1", answer: const ApprovalApproved());
      expect(scripts.runs.single.environment["SESORI_SECRET"], key);
      expect(await work.itemsOf(sessionId: "seo"), hasLength(1));
      expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalNone>());
      expect(secrets.service.find(id: "sec-key")?.permission, isA<SecretAsks>());

      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(inbox.filed, hasLength(2), reason: "the next run asks again");
      expect(scripts.runs, hasLength(1));
    });

    test("Always allow saves it, so later runs go straight through", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await createWithSecret(secretId: "sec-key");
      await runDueAt(at: now);

      scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));
      await answer(todoId: "todo-1", answer: const ApprovalAlwaysAllowed());
      expect(scripts.runs, hasLength(1));
      expect(secrets.service.find(id: "sec-key")?.permission, isA<SecretAlwaysAllowed>());

      scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));
      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(scripts.runs, hasLength(2));
      expect(scripts.runs.last.environment["SESORI_SECRET"], key);
      expect(inbox.filed, hasLength(1));
    });

    test("Deny tells the owner once and stops asking until the script or secret changes", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await saveSecret(
        id: "sec-other",
        value: const SecretKeyValue(key: "other-Secret-Value-456"),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      final duty = await createWithSecret(secretId: "sec-key");
      await runDueAt(at: now);

      await answer(todoId: "todo-1", answer: const ApprovalDenied());
      expect(scripts.runs, isEmpty);
      final denied = notices.sent.single;
      expect(denied.sessionId, "seo");
      expect(denied.notice.summary, "The user denied duty “Price watch” a run with its secret.");
      expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalDenied>());

      for (var minute = 1; minute <= DutyScriptService.failuresBeforeNotice + 1; minute++) {
        await runDueAt(at: now.add(const Duration(minutes: 1)));
      }
      expect(inbox.filed, hasLength(1));
      expect(notices.sent, hasLength(1), reason: "told once, and skips are no failures");

      await edit(dutyId: duty.id, script: "./check-prices --eu", secret: null);
      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(inbox.filed, hasLength(2), reason: "a new script asks again");
      expect(
        inbox.filed.last.approval,
        isA<SesoriApprovalSecretRun>().having((a) => a.command, "command", "./check-prices --eu"),
      );

      await answer(todoId: "todo-2", answer: const ApprovalDenied());
      await edit(
        dutyId: duty.id,
        script: null,
        secret: const DutySecretSet(secretId: "sec-other"),
      );
      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(inbox.filed, hasLength(3), reason: "a new secret asks again");
      expect(scripts.runs, isEmpty);
    });

    test("an edit of the script or a delete withdraws the waiting To-do", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      final duty = await createWithSecret(secretId: "sec-key");
      await runDueAt(at: now);

      await edit(dutyId: duty.id, script: "./check-prices --eu", secret: null);
      await pumpEventQueue();
      expect(inbox.withdrawn, ["todo-1"]);
      expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalNone>());

      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(inbox.filed, hasLength(2));
      await dutyService.deleteDuty(caller: _sesori, dutyId: duty.id);
      expect(inbox.withdrawn, ["todo-1", "todo-2"]);
      expect(scripts.runs, isEmpty);
      expect(notices.sent, isEmpty);
    });

    test("an owner change withdraws the waiting To-do, and the next due run asks again", () async {
      await secrets.save(
        secret: StoredSecret(
          note: null,
          id: "sec-shared",
          value: const SecretKeyValue(key: key),
          title: "Shop key",
          retention: PageSecretRetention.persistent,
          receiverSessionIds: {"seo", "orchestrator-a"},
          receivedAt: DateTime.utc(2026),
          permission: const SecretAsks(times: {}),
          formerNames: const {},
          lastUsedAt: null,
        ),
      );
      final duty = await createWithSecret(secretId: "sec-shared");
      await runDueAt(at: now);
      expect(
        inbox.filed.single.approval,
        isA<SesoriApprovalSecretRun>().having((a) => a.sessionId, "sessionId", "seo"),
      );

      await dutyService.updateDuty(
        caller: _sesori,
        dutyId: duty.id,
        edit: const DutyEdit(
          name: null,
          category: null,
          projects: null,
          owner: DutyOwnerSesori(),
          cadence: null,
          itemName: null,
          itemSummary: null,
          itemDetails: null,
          itemSubtasks: null,
          enabled: null,
          secret: null,
          command: null,
        ),
      );
      await pumpEventQueue();
      expect(inbox.withdrawn, ["todo-1"]);
      expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalNone>());

      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(inbox.filed, hasLength(2));
      expect(
        inbox.filed.last.approval,
        isA<SesoriApprovalSecretRun>()
            .having((a) => a.sessionId, "sessionId", "orchestrator-a")
            .having((a) => a.folder, "folder", p.join(root.path, "work", "orchestrator-a")),
      );
      expect(scripts.runs, isEmpty);
    });

    test("an edit while the approval is being filed withdraws it, and the next run asks again", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      final duty = await createWithSecret(secretId: "sec-key");
      final filing = Completer<void>();
      inbox.hold = filing.future;
      await runDueAt(at: now);

      await edit(dutyId: duty.id, script: "./check-prices --eu", secret: null);
      inbox.hold = null;
      filing.complete();
      await pumpEventQueue();
      expect(
        inbox.filed.single.approval,
        isA<SesoriApprovalSecretRun>().having((a) => a.command, "command", "./check-prices"),
      );
      expect(inbox.withdrawn, ["todo-1"]);
      expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalNone>());

      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(
        inbox.filed.last.approval,
        isA<SesoriApprovalSecretRun>().having((a) => a.command, "command", "./check-prices --eu"),
      );
      expect(
        (await duties.get(dutyId: duty.id))?.secretApproval,
        isA<DutySecretApprovalWaiting>().having((approval) => approval.todoId, "todoId", "todo-2"),
      );
      expect(scripts.runs, isEmpty);
    });

    test(
      "a secret another agent got always allowed while a run waits withdraws the To-do, and the next run goes ahead",
      () async {
        await saveSecret(
          id: "sec-key",
          value: const SecretKeyValue(key: key),
          retention: PageSecretRetention.persistent,
          alwaysAllowed: false,
        );
        final duty = await createWithSecret(secretId: "sec-key");
        await runDueAt(at: now);
        expect(inbox.filed, hasLength(1));

        await secrets.service.setAlwaysAllowed(id: "sec-key", alwaysAllowed: true);
        scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));
        await runDueAt(at: now.add(const Duration(minutes: 1)));
        expect(inbox.withdrawn, ["todo-1"]);
        expect(scripts.runs.single.environment["SESORI_SECRET"], key);
        expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalNone>());
        expect(inbox.filed, hasLength(1));
      },
    );

    test("a secret allowed for a time runs the script until the time is up, then the run asks", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await createWithSecret(secretId: "sec-key");
      final start = DateTime.utc(2026, 5, 4, 10);
      await withClock(Clock.fixed(start), () async {
        await secrets.service.allowForTime(
          id: "sec-key",
          agentIds: {seo.id},
          duration: const Duration(minutes: 30),
          keepsAlways: false,
        );
        scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));
        await runDueAt(at: now);
      });
      expect(scripts.runs.single.environment["SESORI_SECRET"], key);
      expect(inbox.filed, isEmpty);

      await withClock(
        Clock.fixed(start.add(const Duration(minutes: 30))),
        () => runDueAt(at: now.add(const Duration(minutes: 1))),
      );
      expect(scripts.runs, hasLength(1));
      expect(inbox.filed, hasLength(1));
    });

    test("a run whose owner is retired as it starts never runs with the secret", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      await createWithSecret(secretId: "sec-key");
      service = scriptService(
        commands: scripts,
        states: _HookedStates(
          directoryOf: stateDirectoryOf,
          preparing: () => agents.retire(agentId: seo.id),
        ),
      );

      await runDueAt(at: now);

      expect(scripts.runs, isEmpty);
      expect(notices.sent, isEmpty);
    });

    test("a run whose owner is retired while the use of its secret is saved never runs", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      await createWithSecret(secretId: "sec-key");
      whileUseSaves = () => agents.retire(agentId: seo.id);

      await runDueAt(at: now);

      expect(await agents.agentById(agentId: seo.id), isNull, reason: "the use was saved");
      expect(scripts.runs, isEmpty);
      expect(notices.sent, isEmpty);
    });

    test("a run whose Always allow is taken back while its use is saved asks instead", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      await createWithSecret(secretId: "sec-key");
      whileUseSaves = () => secrets.service.setAlwaysAllowed(id: "sec-key", alwaysAllowed: false);

      await runDueAt(at: now);

      expect(scripts.runs, isEmpty);
      expect(inbox.filed, hasLength(1));
    });

    for (final (name, end) in [
      ("time runs out", (void Function() expire) async => expire()),
      (
        "Always allow is taken back",
        (void Function() _) => secrets.service.setAlwaysAllowed(id: "sec-key", alwaysAllowed: false),
      ),
      ("owner is retired", (void Function() _) => agents.retire(agentId: seo.id)),
    ]) {
      test("a run whose $name while its output folder is made starts nothing and leaves no folder", () async {
        final isTimed = name == "time runs out";
        await saveSecret(
          id: "sec-key",
          value: const SecretKeyValue(key: key),
          retention: PageSecretRetention.persistent,
          alwaysAllowed: !isTimed,
        );
        final duty = await createWithSecret(secretId: "sec-key");
        final start = DateTime.utc(2026, 5, 4, 10);
        var time = start;
        final reserved = <String>[];
        await withClock(Clock(() => time), () async {
          if (isTimed) {
            await secrets.service.allowForTime(
              id: "sec-key",
              agentIds: {seo.id},
              duration: const Duration(hours: 1),
              keepsAlways: false,
            );
          }
          scripts.whileReserving = () async {
            reserved.addAll(scripts.reserved);
            await end(() => time = start.add(const Duration(hours: 1)));
          };
          await runDueAt(at: now);
        });

        expect(reserved, ["duty-script-${duty.id}"]);
        expect(scripts.runs, isEmpty);
        expect(scripts.reserved, isEmpty);
        expect(
          inbox.filed,
          hasLength(name == "owner is retired" ? 0 : 1),
          reason: "asks again while its owner is there",
        );
      });
    }

    test("allowing a run for a time runs it and its owner's other waiting script, and later runs until then", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await createWithSecret(secretId: "sec-key");
      await createWithSecret(secretId: "sec-key");
      final start = DateTime.utc(2026, 5, 4, 10);
      await withClock(Clock.fixed(start), () async {
        await runDueAt(at: now);
        expect(inbox.filed, hasLength(2));
        for (var run = 0; run < 4; run++) {
          scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));
        }

        await answer(
          todoId: "todo-1",
          answer: const ApprovalAllowedForTime(duration: Duration(hours: 1)),
        );
        expect(scripts.runs, hasLength(2));
        expect(inbox.covered, ["todo-2"]);

        await runDueAt(at: now.add(const Duration(minutes: 1)));
        expect(scripts.runs, hasLength(4));
        expect(inbox.filed, hasLength(2));
      });
      await withClock(
        Clock.fixed(start.add(const Duration(hours: 1))),
        () => runDueAt(at: now.add(const Duration(minutes: 2))),
      );
      expect(scripts.runs, hasLength(4));
      expect(inbox.filed, hasLength(4), reason: "the time is up, so both ask again");
    });

    test("a run allowed for a time that runs out while its use is saved asks instead", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await createWithSecret(secretId: "sec-key");
      final start = DateTime.utc(2026, 5, 4, 10);
      var time = start;
      await withClock(Clock(() => time), () async {
        await secrets.service.allowForTime(
          id: "sec-key",
          agentIds: {seo.id},
          duration: const Duration(hours: 1),
          keepsAlways: false,
        );
        whileUseSaves = () async => time = start.add(const Duration(hours: 1));

        await runDueAt(at: now);
      });

      expect(time, isNot(start), reason: "the use was saved");
      expect(scripts.runs, isEmpty);
      expect(inbox.filed, hasLength(1));
    });

    test("a script starts with the value its secret has once the use is saved, and hides that one", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      await createWithSecret(secretId: "sec-key");
      whileUseSaves = () => saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: "replaced-made-up-key"),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));

      await runDueAt(at: now);

      expect(scripts.runs.single.environment["SESORI_SECRET"], "replaced-made-up-key");
      expect(
        scripts.redactors.single,
        isA<SecretOutputRedactor>().having(
          (redactor) => redactor.redactEnd(text: "got replaced-made-up-key", cut: false),
          "redacted",
          isNot(contains("replaced-made-up-key")),
        ),
      );
    });

    test("allowing the secret in Settings runs the waiting scripts of every agent that may use it", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await createWithSecret(secretId: "sec-key");
      await createWithSecret(secretId: "sec-key");
      await runDueAt(at: now);
      expect(inbox.filed, hasLength(2));
      for (var run = 0; run < 2; run++) {
        scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));
      }

      await secretRuns.allowForTime(secretId: "sec-key", duration: const Duration(hours: 1));
      await pumpEventQueue();

      expect(scripts.runs, hasLength(2));
      expect(inbox.covered, ["todo-1", "todo-2"]);
    });

    test("a covered run whose permission ended before its turn asks anew", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await createWithSecret(secretId: "sec-key");
      await runDueAt(at: now);

      await answer(todoId: "todo-1", answer: const ApprovalCovered(inSettings: false));

      expect(scripts.runs, isEmpty);
      expect(inbox.filed, hasLength(2));
    });

    test("a denial holds even once the secret is always allowed", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await createWithSecret(secretId: "sec-key");
      await runDueAt(at: now);
      await answer(todoId: "todo-1", answer: const ApprovalDenied());

      await secretRuns.setAlwaysAllowed(secretId: "sec-key", alwaysAllowed: true);
      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(scripts.runs, isEmpty);
      expect(inbox.filed, hasLength(1));
    });

    test(
      "a timed-out run's failure notice keeps the safe stderr its capture kept, and no part of the secret",
      () async {
        const synthetic = "Zq8vR2mXk4Lp9TnB7wYc3HdF6sJa1GeU";
        await saveSecret(
          id: "sec-key",
          value: const SecretKeyValue(key: synthetic),
          retention: PageSecretRetention.persistent,
          alwaysAllowed: true,
        );
        final shell = ShellCommandApi.forPlatform(
          platform: PlatformOs.linux,
          runner: const StreamingProcessRunner(),
          clock: const Clock(),
          waitTimeout: ShellCommandApi.waitOnTimer,
          tools: ProcessRunner(),
          environment: const {"SHELL": "/bin/sh"},
        );
        final commands = ScheduledCommandService(
          commands: ScheduledCommandRepository(shell: shell, files: const FilesystemApi(), network: network),
          outputs: PromptUploadRepository(
            filesystemApi: const FilesystemApi(),
            uploadsRoot: p.join(root.path, "output"),
          ),
          formatter: const ScheduledCommandResultFormatter(),
          clock: const Clock(),
        );
        addTearDown(commands.dispose);
        final awaitable = _AwaitableCommands(commands: commands)..shortTimeout = const Duration(milliseconds: 500);
        service = scriptService(commands: awaitable, states: null);
        Directory(p.join(root.path, "work", "seo")).createSync(recursive: true);
        final duty = await dutyService.createDuty(
          caller: _sesori,
          name: "Price watch",
          category: null,
          projects: null,
          owner: DutyOwnerAgent(agentId: seo.id),
          cadence: const DutyCadenceRequestFixed(
            cadence: DutyCadence.script(
              script:
                  r'printf "key %s\n" "$SESORI_SECRET" >&2; printf "%0200d" 0 | tr 0 s >&2; '
                  r'printf "%s" "${SESORI_SECRET%????????????????}" >&2; sleep 5',
              everyMinutes: 1,
            ),
          ),
          template: _watch,
          secretId: "sec-key",
          command: null,
        );

        for (var run = 1; run <= DutyScriptService.failuresBeforeNotice; run++) {
          await runDueAt(at: now.add(Duration(minutes: run)));
          for (var wait = 0; awaitable.runs.length < run && wait < 500; wait++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          await awaitable.runs.last.timeout(const Duration(seconds: 30));
          await pumpEventQueue();
        }

        final last = await awaitable.runs.last;
        expect(last, isA<ScheduledCommandTimedOut>());
        final captured = switch (last) {
          ScheduledCommandTimedOut(:final stderr) => stderr.lastLines,
          _ => fail("not timed out"),
        };
        expect(captured.first, "key [secret hidden]");
        expect(captured.last, matches(RegExp(r"^s+$")), reason: "safe stderr the capture kept");
        final notice = notices.sent.single.notice;
        expect(
          notice.detail,
          SesoriNotice.dutyScriptFailing(
            dutyId: duty.id,
            lastLines: ["Timed out after ${DutyScriptService.timeout.inSeconds} seconds.", ...captured],
          ),
          reason: "the notice shows the capture as it is, masked once",
        );
        final written = [
          for (final file in root.listSync(recursive: true).whereType<File>()) file.readAsStringSync(),
        ];
        for (var start = 0; start + 8 <= synthetic.length; start++) {
          final piece = synthetic.substring(start, start + 8);
          expect(notice.guidance, isNot(contains(piece)));
          expect(captured.join("\n"), isNot(contains(piece)));
          for (final text in written) {
            expect(text, isNot(contains(piece)));
          }
        }
      },
      timeout: const Timeout(Duration(seconds: 60)),
    );

    test("a removed secret fails the run, counting toward the failure notice", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      final duty = await createWithSecret(secretId: "sec-key");
      await secretRuns.remove(secretId: "sec-key");

      for (var run = 0; run < DutyScriptService.failuresBeforeNotice; run++) {
        await runDueAt(at: now.add(const Duration(minutes: 1)));
      }
      expect(scripts.runs, isEmpty);
      expect(
        notices.sent.single.notice.detail,
        SesoriNotice.dutyScriptFailing(
          dutyId: duty.id,
          lastLines: const ["Could not start: ${DutyScriptService.secretGone}"],
        ),
      );
    });

    Future<void> insertSeoSession({required String sessionId}) async {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "fake",
        projectId: "/scratch",
        isDedicated: false,
        createdAt: 2,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      autoApproval.yoloSessionIds.add(sessionId);
    }

    test("after a harness move, the run uses the secret the owner's new session got along", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      await createWithSecret(secretId: "sec-key");
      await insertSeoSession(sessionId: "seo-2");
      // As a harness move stores and then publishes it.
      await db.transaction(() async {
        await agents.moveSession(
          agent: seo,
          sessionId: "seo-2",
          pluginId: "fake",
          movedImagePath: ({required path}) => path,
        );
        await secrets.service.moveReceiver(from: "seo", to: "seo-2");
      });
      agents.publishSessionMove(agent: seo, sessionId: "seo-2");
      secrets.service.publishReceiverMove(from: "seo", to: "seo-2");
      scripts.results.add(_exited(exitCode: 0, stdout: "", stderr: ""));

      await runDueAt(at: now.add(const Duration(minutes: 1)));

      expect(scripts.runs.single.environment["SESORI_SECRET"], key);
      expect(notices.sent, isEmpty);
    });

    test("when the owner's session never received the secret, the run fails and the duty keeps it", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: true,
      );
      final duty = await createWithSecret(secretId: "sec-key");
      await insertSeoSession(sessionId: "seo-2");
      // The agent moves without its secrets, a state no flow leaves.
      await agents.moveSession(
        agent: seo,
        sessionId: "seo-2",
        pluginId: "fake",
        movedImagePath: ({required path}) => path,
      );
      agents.publishSessionMove(agent: seo, sessionId: "seo-2");
      const notReceived =
          "Could not start: “Price watch” can't use the secret “Shop key” since SEO's session never received it; "
          "ask Sesori to share the secret with it again";

      for (var run = 0; run < DutyScriptService.failuresBeforeNotice; run++) {
        await runDueAt(at: now.add(const Duration(minutes: 1)));
      }
      expect(scripts.runs, isEmpty);
      expect(
        notices.sent.single.notice.detail,
        SesoriNotice.dutyScriptFailing(
          dutyId: duty.id,
          lastLines: const [notReceived],
        ),
      );
      expect((await duties.get(dutyId: duty.id))?.secretId, "sec-key", reason: "nothing is cleared");
    });

    test("a script with hidden characters is refused with a secret, on create and on a script edit", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      final group = DutyToolGroup(duties: dutyService);
      const hidden = "./check-prices \u202Erm -rf ~";

      final created = await group.call(
        tool: "create_duty",
        caller: _sesori,
        arguments: {
          "name": "Price watch",
          "owner": seo.id,
          "script": hidden,
          "every_minutes": 5,
          "secret_id": "sec-key",
        },
      );
      expect(created, isA<SesoriToolFailure>());
      expect(created.text, SecretToolGroup.hiddenCharactersText(field: "script"));

      final duty = await createWithSecret(secretId: "sec-key");
      await expectLater(
        edit(dutyId: duty.id, script: hidden, secret: null),
        throwsA(isA<DutyRefusedException>().having((error) => error.reason, "reason", DutyRefusal.hiddenCharacters)),
      );

      final plain = await createScript(script: hidden, everyMinutes: 5);
      expect(plain.secretId, isNull, reason: "without a secret, no approval card shows the script");
    });

    test("removing the secret withdraws the waiting To-do and the duty stops waiting", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      final duty = await createWithSecret(secretId: "sec-key");
      await runDueAt(at: now);

      await secretRuns.remove(secretId: "sec-key");
      await pumpEventQueue();
      expect(inbox.withdrawn, ["todo-1"]);
      expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalNone>());
      expect(notices.sent, isEmpty, reason: "no run_with_secret notice for a duty");
    });

    test("start withdraws the To-dos a restart left quietly, and the duty asks again", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      final duty = await createWithSecret(secretId: "sec-key");
      await duties.setSecretTodo(dutyId: duty.id, todoId: "todo-before-restart");

      await runDueAt(at: now);
      expect(inbox.filed, isEmpty, reason: "it still waits on the old To-do");

      await service.start();
      expect(inbox.withdrawn, ["todo-before-restart"]);
      expect((await duties.get(dutyId: duty.id))?.secretApproval, isA<DutySecretApprovalNone>());
      expect(notices.sent, isEmpty);

      await runDueAt(at: now.add(const Duration(minutes: 1)));
      expect(inbox.filed, hasLength(1));
    });

    test("secret_id must be a persistent secret the owner received, on a script duty", () async {
      await saveSecret(
        id: "sec-key",
        value: const SecretKeyValue(key: key),
        retention: PageSecretRetention.persistent,
        alwaysAllowed: false,
      );
      await saveSecret(
        id: "sec-session",
        value: const SecretKeyValue(key: "session-Only-Value-789"),
        retention: PageSecretRetention.ephemeral,
        alwaysAllowed: false,
      );
      final group = DutyToolGroup(duties: dutyService);
      Future<SesoriToolResult> create({required Map<String, Object?> arguments}) => group.call(
        tool: "create_duty",
        caller: _sesori,
        arguments: {"name": "Price watch", "owner": seo.id, ...arguments},
      );

      final sessionOnly = await create(arguments: {"script": "true", "every_minutes": 5, "secret_id": "sec-session"});
      expect(sessionOnly, isA<SesoriToolFailure>());
      expect(sessionOnly.text, contains("kept only until the bridge restarts"));

      final scheduled = await create(
        arguments: {
          "schedule": {
            "kind": "daily",
            "time": {"hour": 9, "minute": 0},
          },
          "time_zone": "UTC",
          "secret_id": "sec-key",
        },
      );
      expect(scheduled, isA<SesoriToolFailure>());
      expect(scheduled.text, contains("only for a script duty"));

      final notReceived = await group.call(
        tool: "create_duty",
        caller: _sesori,
        arguments: {"name": "Mine", "script": "true", "every_minutes": 5, "secret_id": "sec-key"},
      );
      expect(notReceived.text, contains("received no secret of that id"), reason: "Sesori's session did not");
      expect(await duties.ofProfile(profileId: orchestrator.profileId), isEmpty);

      expect(
        await create(arguments: {"script": "true", "every_minutes": 5, "secret_id": "sec-key"}),
        isA<SesoriToolSuccess>(),
      );
      final duty = (await duties.ofProfile(profileId: orchestrator.profileId)).single;
      expect(duty.secretId, "sec-key");
      expect(
        (await group.call(tool: "list_duties", caller: _sesori, arguments: {})).text,
        contains("runs with secret sec-key"),
      );
      final cleared = await group.call(
        tool: "update_duty",
        caller: _sesori,
        arguments: {"duty_id": duty.id, "secret_id": noSecret},
      );
      expect(cleared, isA<SesoriToolSuccess>());
      expect((await duties.get(dutyId: duty.id))?.secretId, isNull);
    });
  });

  test("a cadence stored before scripts existed, without a kind, reads as scheduled", () {
    final cadence = DutyCadence.fromJson({
      "schedule": {
        "kind": "daily",
        "time": {"hour": 9, "minute": 0},
      },
      "timeZone": "UTC",
    });
    expect(
      cadence,
      const DutyCadence.scheduled(
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
        timeZone: "UTC",
      ),
    );
  });
}

const CommandStreamOutput _empty = CommandStreamOutput(path: null, wordCount: 0, lastLines: [], text: "");

ScheduledCommandResult _exited({required int exitCode, required String stdout, required String stderr}) {
  CommandStreamOutput stream({required String text}) => CommandStreamOutput(
    path: null,
    wordCount: text.split(RegExp(r"\s+")).where((word) => word.isNotEmpty).length,
    lastLines: const LineSplitter().convert(text),
    text: text,
  );
  return ScheduledCommandExited(
    exitCode: exitCode,
    stdout: stream(text: stdout),
    stderr: stream(text: stderr),
  );
}

/// Records each script run and ends it with the next of [results], once
/// [hold] completes.
class _ScriptCommands() implements ScheduledCommandService {
  final List<
    ({String outputKey, String command, String workingDirectory, Duration timeout, Map<String, String> environment})
  >
  runs = [];
  final List<ScheduledCommandResult> results = [];
  final List<OutputRedactor?> redactors = [];
  Future<void>? hold;

  /// The output folders made and not deleted yet, by their keys.
  final Set<String> reserved = {};
  Future<void> Function() whileReserving = () async {};

  @override
  Future<String> reserveOutput({required String outputKey}) async {
    reserved.add(outputKey);
    await whileReserving();
    return "/output/$outputKey";
  }

  @override
  Future<void> deleteOutput({required String outputKey}) async => reserved.remove(outputKey);

  @override
  Future<ScheduledCommandResult> runForResult({
    required String outputKey,
    required String folder,
    required String command,
    required String workingDirectory,
    required Duration timeout,
    required Map<String, String> environment,
    required OutputRedactor? redactor,
  }) async {
    redactors.add(redactor);
    runs.add((
      outputKey: outputKey,
      command: command,
      workingDirectory: workingDirectory,
      timeout: timeout,
      environment: environment,
    ));
    await hold;
    return results.removeAt(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// [_commands], keeping the runs it started so a test can wait for them.
class _AwaitableCommands({required final ScheduledCommandService _commands}) implements ScheduledCommandService {
  final List<Future<ScheduledCommandResult>> runs = [];

  /// When set, every run times out after it instead.
  Duration? shortTimeout;

  @override
  Future<String> reserveOutput({required String outputKey}) => _commands.reserveOutput(outputKey: outputKey);

  @override
  Future<void> deleteOutput({required String outputKey}) => _commands.deleteOutput(outputKey: outputKey);

  @override
  Future<ScheduledCommandResult> runForResult({
    required String outputKey,
    required String folder,
    required String command,
    required String workingDirectory,
    required Duration timeout,
    required Map<String, String> environment,
    required OutputRedactor? redactor,
  }) {
    final run = _commands.runForResult(
      outputKey: outputKey,
      folder: folder,
      command: command,
      workingDirectory: workingDirectory,
      timeout: shortTimeout ?? timeout,
      environment: environment,
      redactor: redactor,
    );
    runs.add(run);
    return run;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Names each duty's state folder without creating it.
class _NamedStates({required final String Function({required String profileId, required String dutyId}) _directoryOf})
    implements DutyStateRepository {
  @override
  Future<String> prepare({required String profileId, required String dutyId}) async =>
      _directoryOf(profileId: profileId, dutyId: dutyId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Runs [preparing] while a run prepares.
class _HookedStates({required super.directoryOf, required final Future<void> Function() preparing})
    extends _NamedStates {
  @override
  Future<String> prepare({required String profileId, required String dutyId}) async {
    await preparing();
    return await super.prepare(profileId: profileId, dutyId: dutyId);
  }
}

/// Records each approval filed, and settles nothing on its own.
class _Inbox() implements InboxService {
  final List<({String title, String details, SesoriInboxApproval approval})> filed = [];
  final List<String> pushTitles = [];
  final List<String> withdrawn = [];

  /// When set, filing waits for it, as a slow database write.
  Future<void>? hold;

  @override
  Future<Todo> fileApproval({
    required SesoriAgent asker,
    required String title,
    required String details,
    required SesoriInboxApproval approval,
  }) async {
    await hold;
    filed.add((title: title, details: details, approval: approval));
    return Todo(
      id: "todo-${filed.length}",
      profileId: asker.profileId,
      title: title,
      details: details,
      summary: null,
      priority: SesoriInboxPriority.high,
      forAgentId: asker.id,
      createdAt: DateTime.utc(2026),
      updatedAt: null,
      question: null,
      state: const TodoOpen(),
      kind: TodoApproval(approval: approval),
      lastReadAt: null,
      readAt: null,
      snoozedUntil: null,
      returnedAt: null,
      announcedAt: null,
      handedOverAt: null,
      result: null,
    );
  }

  @override
  Future<void> announceApproval({required Todo todo, required String pushTitle}) async => pushTitles.add(pushTitle);

  /// The approvals another answer covered, and who hears of them.
  final List<String> covered = [];
  void Function(String todoId, ApprovalAnswer answer) answered = (_, _) {};

  @override
  Future<TodoSettleResult?> answerApproval({required String todoId, required ApprovalAnswer answer}) async {
    covered.add(todoId);
    answered(todoId, answer);
    return const TodoSettleAccepted();
  }

  @override
  Future<bool> withdrawApproval({required String todoId, required String reason}) async {
    withdrawn.add(todoId);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A duty's script never runs through run_with_secret's commands.
class _UnusedSecretCommands() implements SecretCommandRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Every session in a folder of its own.
class _Sessions({required final String Function(String sessionId) _directoryOf}) implements SessionRepository {
  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => StoredSession(
    id: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "fake",
    projectId: "/scratch",
    parentSessionId: null,
    directory: _directoryOf(sessionId),
    worktreePath: null,
    branchName: null,
    isDedicated: false,
    archivedAt: null,
    baseBranch: null,
    baseCommit: null,
  );

  /// Project ids here are their paths.
  @override
  Future<String?> getProjectPath({required String projectId}) async => projectId;

  @override
  Future<String?> getSessionTitle({required String sessionId}) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
