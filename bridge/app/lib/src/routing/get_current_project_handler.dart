import "package:sesori_shared/sesori_shared.dart";

import "../repositories/project_repository.dart";
import "request_handler.dart";

/// Handles `POST /project/current` — returns project for a given project id.
/// The route keeps its name for released apps; nothing on the bridge tracks a
/// current project.
class GetCurrentProjectHandler({required final ProjectRepository _projectRepository})
    extends BodyRequestHandler<ProjectIdRequest, Project> {
  this
    : super(
        method: HttpMethod.post,
        path: "/project/current",
        fromJson: ProjectIdRequest.fromJson,
      );

  @override
  Future<Project> handle({
    required RelayRequest request,
    required ProjectIdRequest body,
  }) async {
    final projectId = body.projectId;
    requireNonEmpty(request: request, value: projectId, label: "project id");

    return await _projectRepository.getProject(projectId: projectId);
  }
}
