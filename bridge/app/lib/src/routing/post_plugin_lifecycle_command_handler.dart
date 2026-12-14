import "package:sesori_shared/sesori_shared.dart";

import "../services/plugin_lifecycle_service.dart";
import "../services/plugin_management_plugin_not_found_exception.dart";
import "request_handler.dart";

class PostPluginLifecycleCommandHandler({required final PluginLifecycleService _lifecycleService})
    extends TargetBodyRequestHandler<PluginLifecycleCommandRequest, PluginManagementResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/plugin/:id/command",
        fromJson: PluginLifecycleCommandRequest.fromJson,
      );

  @override
  Future<PluginManagementResponse> handle({
    required RelayRequest request,
    required PluginLifecycleCommandRequest body,
    required Map<String, String> pathParams,
  }) async {
    try {
      final pluginId = pathParams["id"];
      if (pluginId == null) throw buildErrorResponse(request: request, status: 400, message: "plugin id is required");
      return await _lifecycleService.command(pluginId: pluginId, request: body);
    } on PluginManagementPluginNotFoundException {
      throw buildErrorResponse(request: request, status: 404, message: "plugin not found");
    } on PluginManagementConflictException catch (error) {
      throw buildJsonErrorResponse(request: request, status: 409, body: error.conflict.toJson());
    } on PluginManagementMutationOutcomeUncertainException {
      throw buildErrorResponse(request: request, status: 503, message: "plugin mutation outcome is uncertain");
    } on PluginManagementCommandFailedException {
      throw buildErrorResponse(request: request, status: 500, message: "plugin command failed");
    }
  }
}
