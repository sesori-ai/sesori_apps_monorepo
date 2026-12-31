import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show McpInventoryRequest;

import "../../core/di/injection.dart";

/// The desktop shell's [McpSignInCubitFactory], for an MCP sign-in To-do.
McpSignInCubit createDesktopMcpSignInCubit({required McpInventoryRequest inventory, required String serverKey}) =>
    McpSignInCubit(
      authentication: getIt<McpAuthenticationService>(),
      signIns: getIt<McpSignInService>(),
      inventory: inventory,
      serverKey: serverKey,
    );

/// The desktop shell's [McpServerSetupCubitFactory], for a setup request.
McpServerSetupCubit createDesktopMcpServerSetupCubit({required OnlyComputer computer, required String todoId}) =>
    McpServerSetupCubit(
      inbox: getIt<InboxRepository>(),
      servers: getIt<AddedMcpServersRepository>(),
      signIns: getIt<AddedMcpSignInService>(),
      profiles: getIt<SesoriProfileService>(),
      computer: computer,
      todoId: todoId,
    );

/// The desktop shell's [IssueReportEditorOpener], for an agent's report To-do.
Future<void> openDesktopIssueReportEditor({required BuildContext context, required IssueReportFromAgent origin}) =>
    showIssueReportEditor(context: context, origin: origin, createService: getIt.call<IssueReportService>);
