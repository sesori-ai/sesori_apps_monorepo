import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriApi() extends Mock implements SesoriApi;

void main() {
  test("an Undo of a share says what came of it", () async {
    final api = _MockSesoriApi();
    final repository = SesoriRepository(api: api);
    ApiResponse<SesoriSkill> failure(int code) =>
        ApiResponse.error(ApiError.nonSuccessCode(errorCode: code, rawErrorString: "x"));
    when(() => api.unshareSkill(profileId: "p", skillId: "shared")).thenAnswer(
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
    when(() => api.unshareSkill(profileId: "p", skillId: "again")).thenAnswer((_) async => failure(409));
    when(() => api.unshareSkill(profileId: "p", skillId: "gone")).thenAnswer((_) async => failure(404));
    when(() => api.unshareSkill(profileId: "p", skillId: "broken")).thenAnswer((_) async => failure(500));

    Future<SkillShareUndo> undo(String skillId) => repository.unshareSkill(profileId: "p", skillId: skillId);
    expect(await undo("shared"), SkillShareUndo.undone);
    expect(await undo("again"), SkillShareUndo.alreadyUndone);
    expect(await undo("gone"), SkillShareUndo.skillGone);
    expect(await undo("broken"), SkillShareUndo.failed);
  });
}
