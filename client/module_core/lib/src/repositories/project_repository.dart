import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/project_api.dart";

@lazySingleton
class ProjectRepository({required final ProjectApi _api}) {
  Future<ApiResponse<Projects>> listProjects() {
    return _api.listProjects();
  }

  Future<ApiResponse<Project>> getProject({required String projectId}) {
    return _api.getProject(projectId: projectId);
  }

  Future<ApiResponse<SessionListResponse>> listSessions({required String projectId}) {
    return _api.listSessions(projectId: projectId);
  }
}
