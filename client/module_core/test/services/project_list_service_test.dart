import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/repositories/project_repository.dart";
import "package:sesori_dart_core/src/services/project_list_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockProjectRepository() extends Mock implements ProjectRepository;

void main() {
  test("listProjects sorts by newest update, then name, then id", () async {
    final repository = _MockProjectRepository();
    when(repository.listProjects).thenAnswer(
      (_) async => ApiResponse.success(
        Projects(
          data: [
            _project(id: "older", name: "Alpha", updatedAt: 1),
            _project(id: "newer-b", name: "Zulu", updatedAt: 2),
            _project(id: "newer-a", name: "Beta", updatedAt: 2),
          ],
        ),
      ),
    );

    final response = await ProjectListService(repository: repository).listProjects();

    switch (response) {
      case SuccessResponse(data: Projects(data: final projects)):
        expect(projects.map((project) => project.id), ["newer-a", "newer-b", "older"]);
      case ErrorResponse(:final error):
        fail("Expected success, got $error");
    }
  });
}

ProjectSummary _project({required String id, required String? name, required int updatedAt}) {
  return ProjectSummary(
    id: id,
    name: name,
    path: "/projects/$id",
    time: ProjectTime(created: 1, updated: updatedAt),
  );
}
