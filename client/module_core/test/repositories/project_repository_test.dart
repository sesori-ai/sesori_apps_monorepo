import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/repositories/project_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  test("project operations delegate to ProjectApi", () async {
    final api = MockProjectApi();
    final repository = ProjectRepository(api: api);
    const project = Project(id: "project-1", name: "Project 1", path: "/project-1", time: null, voiceGlossaryKey: null);
    const projectSummary = ProjectSummary(id: "project-1", name: "Project 1", path: "/project-1", time: null);
    const projects = Projects(data: [projectSummary]);

    when(api.listProjects).thenAnswer((_) async => ApiResponse.success(projects));
    when(() => api.getProject(projectId: "project-1")).thenAnswer((_) async => ApiResponse.success(project));

    expect(await repository.listProjects(), ApiResponse<Projects>.success(projects));
    expect(await repository.getProject(projectId: "project-1"), ApiResponse<Project>.success(project));

    verify(api.listProjects).called(1);
    verify(() => api.getProject(projectId: "project-1")).called(1);
  });
}
