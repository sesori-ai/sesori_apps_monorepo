import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginProvidersResult;
import "package:sesori_shared/sesori_shared.dart" show ProviderListResponse;

import "../api/database/daos/projects_dao.dart";
import "../runtime/plugin_runtime.dart";
import "mappers/plugin_provider_mapper.dart";
import "models/project_not_found_exception.dart";

/// Wraps plugin provider reads and maps plugin models to shared types.
class ProviderRepository({required final PluginRuntime _runtime, required final ProjectsDao _projectsDao}) {
  Future<ProviderListResponse> getProviders({required String projectId, required String pluginId}) async {
    return await _runtime.use(
      pluginId: pluginId,
      operation: _ProviderOperation.getProviders,
      body: (plugin) async {
        // The plugin reads provider config from the project's directory.
        final directory = await _projectsDao.getResolvedPath(projectId: projectId);
        if (directory == null) {
          throw ProjectNotFoundException(projectId: projectId);
        }
        return _mapped(result: await plugin.getProviders(projectId: directory));
      },
    );
  }

  /// [pluginId]'s providers as the harness reads them in [directory], a
  /// session's own folder, such as its worktree, rather than a catalog project.
  Future<ProviderListResponse> getFolderProviders({required String pluginId, required String directory}) =>
      _runtime.use(
        pluginId: pluginId,
        operation: _ProviderOperation.getProviders,
        body: (plugin) async => _mapped(result: await plugin.getProviders(projectId: directory)),
      );

  static ProviderListResponse _mapped({required PluginProvidersResult result}) => ProviderListResponse(
    items: result.providers.map((provider) => provider.toSharedProviderInfo()).toList(),
    connectedOnly: true,
  );
}

enum _ProviderOperation() {
  getProviders,
}
