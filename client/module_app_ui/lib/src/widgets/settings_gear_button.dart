import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";

/// The Settings gear. A small muted dot on it says the connected computer's
/// Sesori Desktop has an update ready to restart into.
class const SettingsGearButton({
  super.key,
  required final PregoButtonsIconGlassSize size,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  static const double _dotSize = 6;

  @override
  Widget build(BuildContext context) {
    final updateReady = switch (context.watch<DesktopRestartOfferCubit>().state) {
      DesktopRestartOfferReady() || DesktopRestartOfferScheduled() => true,
      DesktopRestartOfferRestarting() || DesktopRestartOfferHidden() => false,
    };
    final loc = context.loc;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        PregoButtonsIconGlass(
          icon: VESPRSolid.gear,
          size: size,
          semanticLabel: updateReady ? loc.settingsUpdateReadySemantics : loc.settingsTitle,
          onPressed: onPressed,
        ),
        PositionedDirectional(
          top: 2,
          end: 2,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedScale(
                key: const Key("settings-update-dot"),
                scale: updateReady ? 1 : 0,
                duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: context.prego.colors.fgDisabledSubtle, shape: BoxShape.circle),
                  child: const SizedBox.square(dimension: _dotSize),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
