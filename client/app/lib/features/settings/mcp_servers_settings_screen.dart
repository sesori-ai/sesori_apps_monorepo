import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/di/injection.dart";

/// Mobile-shell composition for Settings › MCP servers.
class const McpServersSettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AddedMcpServersCubit(
      repository: getIt<AddedMcpServersRepository>(),
      profileService: getIt<SesoriProfileService>(),
      connectionService: getIt<ConnectionService>(),
    ),
    child: McpServersSettingsView(
      chrome: SettingsPageOwnBar(
        title: context.loc.settingsMcpServersTitle,
        connectionBanner: ConnectionBanner.maybeFor(context),
      ),
      createAddCubit: ({required profileId}) => AddMcpServerCubit(
        computer: getIt<ConnectionService>().currentComputer,
        repository: getIt<AddedMcpServersRepository>(),
        signIns: getIt<AddedMcpSignInService>(),
        profileId: profileId,
      ),
      createSignInCubit: ({required serverId}) => McpServerSignInCubit(
        computer: getIt<ConnectionService>().currentComputer,
        signIns: getIt<AddedMcpSignInService>(),
        serverId: serverId,
      ),
    ),
  );
}
