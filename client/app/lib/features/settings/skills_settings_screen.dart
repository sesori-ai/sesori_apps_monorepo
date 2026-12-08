import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";

import "check_ins_settings_screen.dart";

/// Mobile-shell composition for the shared skills view.
class const SkillsSettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createSesoriSettingsCubit(),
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
