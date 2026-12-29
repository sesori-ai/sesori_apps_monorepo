import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriApi() extends Mock implements SesoriApi;

SesoriProfileSummary _profile({required String id, required int openCount}) => SesoriProfileSummary(
  id: id,
  name: id,
  pluginId: "claude",
  openCount: openCount,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  test("a computer's waiting count sums its profiles, and is null when it cannot be read", () async {
    final api = _MockSesoriApi();
    final repository = SesoriRepository(api: api);
    when(() => api.getStateOn(bridgeId: "studio")).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriState(
          profiles: [
            _profile(id: "work", openCount: 2),
            _profile(id: "home", openCount: 3),
          ],
          eligibleHarnesses: const [],
        ),
      ),
    );
    when(() => api.getStateOn(bridgeId: "offline")).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

    expect(await repository.waitingCountOn(bridgeId: "studio"), 5);
    expect(await repository.waitingCountOn(bridgeId: "offline"), isNull);
  });

  test("an Undo of a share says what came of it", () async {
    final api = _MockSesoriApi();
    final repository = SesoriRepository(api: api);
    ApiResponse<SesoriSkill> failure(int code) =>
        ApiResponse.error(ApiError.nonSuccessCode(errorCode: code, rawErrorString: "x"));
    when(
      () => api.unshareSkill(
        profileId: "p",
        skillId: "shared",
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        const SesoriSkill(
          id: "shared",
          name: "Deploy",
          description: "d",
          audience: SesoriSkillAudience.agents(agentIds: ["seo"]),
          learnedByAgentId: "seo",
          createdAt: 0,
          text: "t",
        ),
      ),
    );
    when(
      () => api.unshareSkill(
        profileId: "p",
        skillId: "again",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => failure(409));
    when(
      () => api.unshareSkill(
        profileId: "p",
        skillId: "gone",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => failure(404));
    when(
      () => api.unshareSkill(
        profileId: "p",
        skillId: "broken",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => failure(500));

    Future<SkillShareUndo> undo(String skillId) => repository.unshareSkill(
      profileId: "p",
      skillId: skillId,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(await undo("shared"), SkillShareUndo.undone);
    expect(await undo("again"), SkillShareUndo.alreadyUndone);
    expect(await undo("gone"), SkillShareUndo.skillGone);
    expect(await undo("broken"), SkillShareUndo.failed);
  });
}
