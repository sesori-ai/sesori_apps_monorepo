import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../cubits/agents/sesori_agents_fixtures.dart";

void main() {
  test("knows the names of the profiles and of every agent reported, by their latest name", () async {
    final computer = BehaviorSubject<SesoriComputerState>.seeded(readyComputer(profile: mainProfile));
    addTearDown(computer.close);
    final profileService = MockSesoriProfileService();
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    final agentsRepository = MockAgentsRepository();
    final agent = agentSummary(id: "seo", pause: null);
    final service = SesoriAgentsService(
      agentsRepository: agentsRepository,
      calendarRepository: MockCalendarRepository(),
      pullRequestWatchRepository: MockPullRequestWatchRepository(),
      sessionRepository: MockSessionRepository(),
      pluginManagementService: stubbedPluginManagementService(),
      profileService: profileService,
      connectionService: MockConnectionService(),
    );
    addTearDown(service.dispose);
    expect(service.knownNames, contains(mainProfile.name));

    for (final name in ["Scout", "Ranger"]) {
      when(() => agentsRepository.listAgents(profileId: "main")).thenAnswer(
        (_) async => ApiResponse.success([agent.copyWith(name: name)]),
      );
      await service.profileOfAgent(agentId: "seo", profileIds: ["main"]);
    }

    expect(service.knownNames, contains("Ranger"));
    expect(service.knownNames, isNot(contains("Scout")));

    computer.add(const SesoriComputerState.pending());
    expect(service.knownNames, {"Ranger"});
  });
}
