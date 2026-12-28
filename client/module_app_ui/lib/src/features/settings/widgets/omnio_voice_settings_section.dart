import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "settings_section.dart";

/// The Developer section with the Omnio voice test switch, shown only to
/// accounts the auth server allows. It brings its own bottom gap, so it leaves
/// none while hidden.
class const OmnioVoiceSettingsSection({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return switch (context.watch<OmnioVoiceSwitchCubit>().state) {
      OmnioVoiceSwitchChecking() || OmnioVoiceSwitchHidden() => const SizedBox.shrink(),
      OmnioVoiceSwitchShown(:final enabled) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
        child: SettingsSection(
          title: loc.settingsSectionDeveloper,
          child: PregoGroupedRows(
            children: [
              PregoGroupedRow(
                iconDot: null,
                icon: TablerRegular.microphone,
                title: Text(loc.settingsVoiceOmnioTitle),
                subtitle: Text(loc.settingsVoiceOmnioSubtitle),
                trailing: PregoSwitch(
                  key: const Key("settings-voice-omnio"),
                  value: enabled,
                  onChanged: (on) => context.read<OmnioVoiceSwitchCubit>().setEnabled(enabled: on),
                ),
              ),
            ],
          ),
        ),
      ),
    };
  }
}
