import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../cubits/agents/sesori_agents_fixtures.dart";

void main() {
  test("finds the orchestrator's chat once Sesori's profiles load, on a bridge that can switch it", () async {
    final agentsRepository = MockAgentsRepository();
    final profileService = MockSesoriProfileService();
    final computer = BehaviorSubject<SesoriComputerState>.seeded(const SesoriComputerState.pending());
    addTearDown(computer.close);
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => agentsRepository.loadAgentList(profileId: mainProfile.id)).thenAnswer(
      (_) async =>
          ApiResponse.success(const SesoriAgentList(agents: [], supportsSetModel: true, supportsSetAccount: true)),
    );
    final service = SesoriAgentsService(
      agentsRepository: agentsRepository,
      calendarRepository: MockCalendarRepository(),
      pullRequestWatchRepository: MockPullRequestWatchRepository(),
      sessionRepository: MockSessionRepository(),
      pluginManagementService: stubbedPluginManagementService(),
      profileService: profileService,
    );

    final agentIds = <String?>[];
    final subscription = service.accountSwitchAgentOf(sessionId: "sesori-session").listen(agentIds.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    computer.add(readyComputer(profile: mainProfile));
    await pumpEventQueue();

    expect(agentIds, [null, "sesori"]);
  });
}
