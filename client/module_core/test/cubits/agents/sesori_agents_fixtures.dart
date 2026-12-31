import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

class MockSesoriProfileService() extends Mock implements SesoriProfileService;

class MockAgentsRepository() extends Mock implements AgentsRepository;

class MockCalendarRepository() extends Mock implements CalendarRepository;

const mainProfile = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "scratch",
    sessionNumber: 1,
    sessionId: "sesori-session",
  ),
);
const workProfile = SesoriProfileSummary(
  id: "work",
  name: "Work",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);

SesoriComputerState readyComputer({required SesoriProfileSummary profile}) => SesoriComputerState.ready(
  bridgeId: "computer-a",
  sesori: const SesoriState(profiles: [mainProfile, workProfile], eligibleHarnesses: []),
  openProfile: profile,
);

ConnectionStatus connectedStatus() => const ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
  health: HealthResponse(healthy: true, version: "2.0.0", filesystemAccessDegraded: false, bridgeKind: BridgeKind.cli),
);

SesoriAgentSummary agentSummary({required String id, required SesoriAgentPauseSummary? pause}) => SesoriAgentSummary(
  id: id,
  name: id.toUpperCase(),
  label: null,
  pluginId: "codex",
  sessionNumber: 1,
  sessionId: "$id-session",
  pause: pause,
  retiredAt: null,
  outage: null,
);

SesoriCalendarDuty calendarDuty({
  required String id,
  required String? owner,
  required int? nextDueAt,
  required String? label,
  List<String> projects = const [],
  bool enabled = true,
  SesoriDutyCadence cadence = const SesoriDutyCadence.scheduled(
    schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
    timeZone: "Europe/Bucharest",
  ),
}) => SesoriCalendarDuty(
  id: id,
  name: id,
  category: label,
  projects: projects,
  ownerAgentId: owner,
  cadence: cadence,
  itemName: id,
  enabled: enabled,
  nextDueAt: nextDueAt,
);

/// The activity map of [running] root sessions, each with
/// [backgroundTasks] sub-agents and commands.
Map<String, Map<String, SessionActivityInfo>> runningSessions(List<String> running, {int backgroundTasks = 0}) => {
  "scratch": {
    for (final sessionId in running)
      sessionId: SessionActivityInfo(
        isRunning: true,
        backgroundTaskCount: backgroundTasks,
        lastUserActivityAt: null,
        updatedAt: null,
        sending: null,
      ),
  },
};
