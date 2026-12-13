import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show McpInventoryRequest;

import "../../core/di/injection.dart";

/// The desktop shell's [McpInventoryOpener], letting the user change the
/// inventory, such as signing in to one of its servers.
Future<void> openDesktopMcpInventory({required BuildContext context, required McpInventoryRequest request}) =>
    showMcpInventory(
      context: context,
      request: request,
      createService: getIt.call<McpService>,
      authenticationService: getIt.call<McpAuthenticationService>,
      mutationsAllowed: true,
    );

/// The desktop shell's [IssueReportEditorOpener], for an agent's report To-do.
Future<void> openDesktopIssueReportEditor({required BuildContext context, required IssueReportFromAgent origin}) =>
    showIssueReportEditor(context: context, origin: origin, createService: getIt.call<IssueReportService>);
