import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

@lazySingleton
class McpApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<McpEntryActionResult>> executeAction({
    required OnlyComputer computer,
    required McpEntryActionRequest request,
  }) => request.action is McpConnectorSetupEntryAction
      ? _client.postWithTimeout(
          "/mcp/entry/action",
          body: request.toJson(),
          fromJson: McpEntryActionResult.fromJson,
          // Setup destinations must stay out of response diagnostics.
          timeout: const Duration(minutes: 3, seconds: 30),
          computer: computer,
        )
      : _client.post(
          "/mcp/entry/action",
          body: request.toJson(),
          fromJson: McpEntryActionResult.fromJson,
          // Native management and its subsequent discovery need a longer bounded budget.
          timeout: const Duration(minutes: 3, seconds: 30),
          computer: computer,
        );

  Future<ApiResponse<McpAuthenticationResult>> getAuthentication() => _client.get(
    "/mcp/authentication",
    fromJson: McpAuthenticationResult.fromJson,
    computer: const ConnectedComputer(),
  );

  Future<ApiResponse<McpAuthenticationResult>> startAuthentication({
    required OnlyComputer computer,
    required McpAuthenticationStartRequest request,
  }) => _client.post(
    "/mcp/authentication",
    body: request.toJson(),
    fromJson: McpAuthenticationResult.fromJson,
    computer: computer,
  );

  Future<ApiResponse<McpAuthenticationResult>> continueAuthentication({
    required OnlyComputer computer,
    required McpAuthenticationContinueRequest request,
  }) => _client.post(
    "/mcp/authentication/continue",
    body: request.toJson(),
    fromJson: McpAuthenticationResult.fromJson,
    computer: computer,
  );

  Future<ApiResponse<McpAuthenticationResult>> cancelAuthentication({
    required OnlyComputer computer,
    required McpAuthenticationCancelRequest request,
  }) => _client.post(
    "/mcp/authentication/cancel",
    body: request.toJson(),
    fromJson: McpAuthenticationResult.fromJson,
    computer: computer,
  );

  Future<ApiResponse<McpInventoryResult>> getInventory({required McpInventoryRequest request}) => _client.post(
    "/mcp/inventory",
    body: request.toJson(),
    fromJson: McpInventoryResult.fromJson,
    computer: const ConnectedComputer(),
  );
}
