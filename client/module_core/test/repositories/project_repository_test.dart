import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/repositories/project_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  test("listing projects delegates to ProjectApi", () async {
    final api = MockProjectApi();
    final repository = ProjectRepository(api: api);
    const projectSummary = ProjectSummary(id: "project-1", name: "Project 1", path: "/project-1", time: null);
    const projects = Projects(data: [projectSummary]);

    when(api.listProjects).thenAnswer((_) async => ApiResponse.success(projects));

    expect(await repository.listProjects(), ApiResponse<Projects>.success(projects));

    verify(api.listProjects).called(1);
  });
}
