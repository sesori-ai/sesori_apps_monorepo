import "package:sesori_bridge/src/repositories/agent_approval_repository.dart";
import "package:sesori_bridge/src/repositories/models/one_off_task.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/one_off_task_repository.dart";
import "package:sesori_bridge/src/repositories/permission_repository.dart";
import "package:sesori_bridge/src/repositories/question_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/routing/restart_impact_handler.dart";
import "package:sesori_bridge/src/services/duty_script_service.dart";
import "package:sesori_bridge/src/services/restart_impact_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginRestartGoesOn, PluginRestartImpact, PluginRestartStops;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../routing/routing_test_helpers.dart";

void main() {
  test("nothing runs, so nothing stops", () async {
    expect(
      await _impact(
        works: [_work(impact: const PluginRestartStops(backgroundCommands: []))],
      ),
      _nothing,
    );
  });

  test("counts every command, names two and never shows a key", () async {
    final impact = await _impact(
      secretRun: "curl -H 'Authorization: Bearer madeupkey' https://x.test",
      works: [
        _work(
          impact: const PluginRestartStops(
            backgroundCommands: [
              (sessionId: "a", command: null),
              (sessionId: "a", command: "sk-madeup-a1b2c3d4e5f6"),
              (sessionId: "b", command: "TOKEN=madeupkey npm run dev"),
              (sessionId: "b", command: "flutter test --x"),
            ],
          ),
        ),
      ],
    );

    expect(impact, _nothing.copyWith(commandCount: 5, commandNames: ["curl", "npm run dev"]));
    expect(impact.toJson().toString(), isNot(contains("madeup")));
  });

  test("sub-agents can be resumed only when every harness that runs some can", () async {
    const stops = PluginRestartStops(backgroundCommands: []);
    final claude = _work(
      impact: stops,
      sessions: [
        _session(id: "a", children: ["a1", "a2"]),
      ],
    );
    PluginRestartWork other({required List<String> children}) => _work(
      pluginId: "other",
      impact: stops,
      subAgentsResumable: false,
      sessions: [_session(id: "b", children: children, running: true)],
    );

    expect(
      await _impact(
        works: [
          claude,
          other(children: const []),
        ],
      ),
      _nothing.copyWith(subAgentCount: 2, cutOffChatCount: 2),
    );
    expect(
      await _impact(
        works: [
          claude,
          other(children: const ["b1"]),
        ],
      ),
      _nothing.copyWith(subAgentCount: 3, subAgentsResumable: false, cutOffChatCount: 2),
    );
  });

  test("a working one-off task counts as a sub-agent that can't be resumed", () async {
    for (final (running, impact, expected) in [
      (
        true,
        const PluginRestartStops(backgroundCommands: []),
        _nothing.copyWith(subAgentCount: 1, subAgentsResumable: false),
      ),
      (false, const PluginRestartStops(backgroundCommands: []), _nothing),
      (true, const PluginRestartGoesOn(), _nothing),
    ]) {
      expect(
        await _impact(
          works: [
            _work(
              impact: impact,
              sessions: [_session(id: "task", running: running)],
            ),
          ],
        ),
        expected,
        reason: "$running $impact",
      );
    }
  });

  test("says which harness it can't see into only while that works", () async {
    PluginRestartWork unseen({required bool running}) => _work(
      pluginId: "cursor",
      impact: null,
      sessions: [_session(id: "c", awaiting: true, running: running)],
    );

    expect(await _impact(works: [unseen(running: false)]), _nothing.copyWith(requestCount: 1));
    expect(
      await _impact(works: [unseen(running: true)]),
      _nothing.copyWith(requestCount: 1, unseenPluginIds: ["cursor"], cutOffChatCount: 1),
    );
  });

  test("a harness that can't answer is listed for a command an idle session left running", () async {
    final session = _session(id: "c").copyWith(
      backgroundCommands: const [
        ActiveSessionBackgroundCommand(id: "1", command: "npm run dev", startedAt: null, stoppable: false),
      ],
    );

    expect(
      await _impact(
        works: [
          _work(impact: null, sessions: [session]),
        ],
      ),
      _nothing.copyWith(unseenPluginIds: ["claude"]),
    );
  });

  test("a harness that runs on loses nothing", () async {
    final impact = await _impact(
      works: [
        _work(
          impact: const PluginRestartGoesOn(),
          sessions: [
            _session(id: "member", awaiting: true, running: true, children: ["x"]),
          ],
        ),
      ],
    );

    expect(impact, _nothing);
  });

  test("a running turn goes on for Sesori and its agents, and is cut off in any other chat", () async {
    const stops = PluginRestartStops(backgroundCommands: []);
    for (final (id, running, expected) in [
      ("member", true, _nothing.copyWith(agentTurnRunning: true)),
      ("member", false, _nothing),
      ("leftover", true, _nothing.copyWith(cutOffChatCount: 1)),
      ("leftover", false, _nothing),
    ]) {
      final impact = await _impact(
        works: [
          _work(
            impact: stops,
            sessions: [_session(id: id, running: running)],
          ),
        ],
      );
      expect(impact, expected, reason: "$id $running");
      // Only the chat nobody goes on with is worth asking about.
      expect(impact.stopsNothing, expected.cutOffChatCount == 0, reason: "$id $running");
    }
  });

  test("a restart waits for leftover sessions and knows which harness can't tell about its commands", () async {
    final hold = await _hold(
      works: [
        _work(
          impact: const PluginRestartStops(backgroundCommands: []),
          sessions: [
            _session(id: "member", running: true),
            _session(id: "leftover", running: true),
            _session(id: "idle"),
          ],
        ),
        _work(
          pluginId: "codex",
          impact: const PluginRestartGoesOn(),
          sessions: [_session(id: "goes-on", running: true)],
        ),
        _work(
          pluginId: "cursor",
          impact: null,
          sessions: [_session(id: "other", running: true)],
        ),
        _work(
          pluginId: "grok",
          impact: null,
          sessions: [_session(id: "quiet")],
        ),
      ],
    );

    expect(hold.sessionCount, 2);
    expect(hold.impact.cutOffChatCount, 2);
    expect(hold.silentPluginIds, ["cursor", "grok"]);
    expect(hold.impact.unseenPluginIds, ["cursor"]);
  });

  test("an activity read that failed marks the hold incomplete so the restart keeps waiting", () async {
    final complete = await _hold(
      works: [_work(impact: const PluginRestartStops(backgroundCommands: []))],
    );
    expect(complete.activityIncomplete, isFalse);

    final incomplete = await _hold(
      works: [_work(impact: const PluginRestartStops(backgroundCommands: []), activityReadFailed: true)],
    );
    expect(incomplete.activityIncomplete, isTrue);
  });

  test("the request fails when a harness didn't say what it runs, and answers otherwise", () async {
    for (final (failed, status) in [(true, 503), (false, 200)]) {
      final response = await GetRestartImpactHandler(
        service: _service(
          works: [
            _work(
              impact: const PluginRestartStops(backgroundCommands: []),
              activityReadFailed: failed,
            ),
          ],
        ),
      ).routeForTest(makeRequest("GET", "/restart-impact"));
      expect(response.status, status);
    }
  });

  test("counts the bridge's own approvals, secrets and scripts", () async {
    final impact = await _impact(works: const [], approvals: 2, secrets: 1, scripts: ["Nightly backup", "B", "C"]);

    expect(
      impact,
      _nothing.copyWith(
        requestCount: 2,
        secretCount: 1,
        scheduledJobCount: 3,
        scheduledJobNames: ["Nightly backup", "B"],
      ),
    );
  });

  test("a running row counts as an unrecorded end only when its session doesn't work", () async {
    Future<bool> unrecorded({required Set<String> rows}) async => (await _service(
      works: [
        _work(
          impact: const PluginRestartGoesOn(),
          sessions: [
            _session(id: "member", running: true),
            _session(id: "parent", children: ["child"]),
            _session(id: "ended", awaiting: true),
          ],
        ),
      ],
      runningRows: rows,
    ).hold()).turnEndUnrecorded;

    expect(await unrecorded(rows: {"member", "parent", "child"}), isFalse);
    expect(await unrecorded(rows: {"member", "ended"}), isTrue);
    expect(await unrecorded(rows: {"gone"}), isTrue);
  });
}

const _nothing = RestartImpact(
  commandCount: 0,
  commandNames: [],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

ActiveSession _session({
  required String id,
  bool running = false,
  bool awaiting = false,
  List<String> children = const [],
}) => ActiveSession(
  id: id,
  mainAgentRunning: running,
  awaitingInput: awaiting,
  childSessionIds: children,
  lastUserActivityAt: null,
  updatedAt: null,
  sending: null,
);

PluginRestartWork _work({
  required PluginRestartImpact? impact,
  String pluginId = "claude",
  bool subAgentsResumable = true,
  List<ActiveSession> sessions = const [],
  bool activityReadFailed = false,
}) => (
  pluginId: pluginId,
  impact: impact,
  subAgentsResumable: subAgentsResumable,
  sessions: sessions,
  activityReadFailed: activityReadFailed,
);

Future<RestartImpact> _impact({
  required List<PluginRestartWork> works,
  String? secretRun,
  int approvals = 0,
  int secrets = 0,
  List<String> scripts = const [],
}) async => (await _hold(
  works: works,
  secretRun: secretRun,
  approvals: approvals,
  secrets: secrets,
  scripts: scripts,
)).impact;

Future<RestartHold> _hold({
  required List<PluginRestartWork> works,
  String? secretRun,
  int approvals = 0,
  int secrets = 0,
  List<String> scripts = const [],
}) => _service(
  works: works,
  secretRun: secretRun,
  approvals: approvals,
  secrets: secrets,
  scripts: scripts,
).hold();

RestartImpactService _service({
  required List<PluginRestartWork> works,
  String? secretRun,
  int approvals = 0,
  int secrets = 0,
  List<String> scripts = const [],
  Set<String> runningRows = const {},
}) => RestartImpactService(
  sessions: _Sessions(works: works),
  agents: _Agents(),
  oneOffTasks: _OneOffTasks(),
  permissions: _Permissions(),
  questions: _Questions(),
  agentApprovals: _Approvals(pendingCount: approvals),
  secrets: _Secrets(memoryOnlyCount: secrets),
  secretRuns: _SecretRuns(runningCommands: [?secretRun]),
  dutyScripts: _Scripts(runningNames: scripts),
  interruptions: _Interruptions(running: runningRows),
);

class _Fake() {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sessions({required final List<PluginRestartWork> works}) extends _Fake implements SessionRepository {
  @override
  Future<List<PluginRestartWork>> restartImpacts() async => works;
}

class _Interruptions({required final Set<String> running}) extends _Fake implements SessionInterruptionRepository {
  @override
  Future<Set<String>> runningSessionIds() async => running;
}

class _Agents() extends _Fake implements SesoriAgentRepository {
  @override
  Future<List<SesoriAgent>> activeMembers() async => [_member];
}

class _OneOffTasks() extends _Fake implements OneOffTaskRepository {
  @override
  Future<List<OneOffTask>> unreported() async => [
    OneOffTask(sessionId: "task", agentId: "agent", name: "Task", createdAt: DateTime.utc(2026, 12, 31)),
  ];
}

final _member = SesoriAgent(
  id: "agent",
  profileId: "profile",
  role: SesoriAgentRole.agent,
  name: "Member",
  label: null,
  sessionId: "member",
  sessionNumber: 1,
  pluginId: "claude",
  pause: null,
  createdAt: DateTime.utc(2026, 12, 31),
  retiredAt: null,
);

class _Permissions() extends _Fake implements PermissionRepository {
  @override
  Future<List<PendingPermission>> getPendingPermissions({required String sessionId}) async => const [];
}

class _Questions() extends _Fake implements QuestionRepository {
  @override
  Future<List<PendingQuestion>> getPendingQuestions({required String sessionId}) async => const [];
}

class _Approvals({@override required final int pendingCount}) extends _Fake implements AgentApprovalRepository;

class _Secrets({@override required final int memoryOnlyCount}) extends _Fake implements SecretService;

class _SecretRuns({@override required final List<String> runningCommands}) extends _Fake implements SecretRunService;

class _Scripts({@override required final List<String> runningNames}) extends _Fake implements DutyScriptService;
