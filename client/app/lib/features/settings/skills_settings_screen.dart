import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/di/injection.dart";

/// Mobile-shell composition for the shared skills view.
class const SkillsSettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SesoriSettingsCubit(
      profileService: getIt<SesoriProfileService>(),
      bridgeSettings: getIt<BridgeSettingsService>(),
      agentsService: getIt<SesoriAgentsService>(),
    ),
    child: Builder(
      builder: (context) => SkillsSettingsView(
        chrome: SettingsPageOwnBar(
          title: context.loc.settingsSkillsTitle,
          connectionBanner: ConnectionBanner.maybeFor(context),
        ),
      ),
    ),
  );
}
