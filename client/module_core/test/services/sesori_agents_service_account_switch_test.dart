import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../cubits/agents/sesori_agents_fixtures.dart";

const _connected = ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "wss://relay.test", authToken: null, bridgeId: null),
  health: HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false),
);

void main() {
  late MockAgentsRepository agentsRepository;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late SesoriAgentsService service;

  setUp(() {
    agentsRepository = MockAgentsRepository();
    final profileService = MockSesoriProfileService();
    final connectionService = MockConnectionService();
    computer = BehaviorSubject<SesoriComputerState>.seeded(const SesoriComputerState.pending());
    status = BehaviorSubject<ConnectionStatus>.seeded(
      _connected,
    );
    addTearDown(computer.close);
    addTearDown(status.close);
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    service = SesoriAgentsService(
      agentsRepository: agentsRepository,
      calendarRepository: MockCalendarRepository(),
      pullRequestWatchRepository: MockPullRequestWatchRepository(),
      sessionRepository: MockSessionRepository(),
      pluginManagementService: stubbedPluginManagementService(),
      profileService: profileService,
      connectionService: connectionService,
    );
  });

  ApiResponse<SesoriAgentList> canSwitch() => ApiResponse.success(
    const SesoriAgentList(agents: [], supportsSetModel: true, supportsSetAccount: true, orchestratorOutage: null),
  );

  test("finds the orchestrator's chat once Sesori's profiles load, on a bridge that can switch it", () async {
    when(() => agentsRepository.loadAgentList(profileId: mainProfile.id)).thenAnswer((_) async => canSwitch());

    final agentIds = <String?>[];
    final subscription = service.accountSwitchAgentOf(sessionId: "sesori-session").listen(agentIds.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    computer.add(readyComputer(profile: mainProfile));
    await pumpEventQueue();

    expect(agentIds, [null, "sesori"]);
  });

  test("asks the bridge again after a reconnect when the first lookup failed", () async {
    var calls = 0;
    when(() => agentsRepository.loadAgentList(profileId: mainProfile.id)).thenAnswer(
      (_) async => ++calls == 1
          ? ApiResponse.error(ApiError.nonSuccessCode(errorCode: 503, rawErrorString: "offline"))
          : canSwitch(),
    );
    computer.add(readyComputer(profile: mainProfile));

    final agentIds = <String?>[];
    final subscription = service.accountSwitchAgentOf(sessionId: "sesori-session").listen(agentIds.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    status.add(const ConnectionStatus.disconnected());
    await pumpEventQueue();
    status.add(_connected);
    await pumpEventQueue();

    expect(agentIds, [null, "sesori"]);
  });

  test("tells the orchestrator's chat apart once Sesori's profiles load, and is unknown until then", () async {
    final chat = <SesoriChatMatch>[];
    final other = <SesoriChatMatch>[];
    final chatSubscription = service.sesoriChatMatch(sessionId: "sesori-session").listen(chat.add);
    final otherSubscription = service.sesoriChatMatch(sessionId: "agent-session").listen(other.add);
    addTearDown(chatSubscription.cancel);
    addTearDown(otherSubscription.cancel);
    await pumpEventQueue();
    computer.add(readyComputer(profile: mainProfile));
    await pumpEventQueue();

    expect(chat, [SesoriChatMatch.unknown, SesoriChatMatch.sesoriChat]);
    expect(other, [SesoriChatMatch.unknown, SesoriChatMatch.otherSession]);
  });
}
