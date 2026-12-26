import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/di/injection.dart";

/// Mobile-shell composition for Settings › Secrets.
class const SecretsSettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SecretsCubit(
      repository: getIt<SecretsRepository>(),
      connectionService: getIt<ConnectionService>(),
    ),
    child: SecretsSettingsView(
      chrome: SettingsPageOwnBar(
        title: context.loc.settingsSecretsTitle,
        connectionBanner: ConnectionBanner.maybeFor(context),
      ),
    ),
  );
}
