import "dart:math" as math;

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
  /// The dot's outer diameter, ring included.
  static const double _dotSize = 8;

  /// The ring in the surface colour that separates the dot from the glass.
  static const double _ringWidth = 1.5;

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
        // Centred on the circle's top-end diagonal, just inside its edge.
        PositionedDirectional(
          top: _dotInset(size: size),
          end: _dotInset(size: size),
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedScale(
                key: const Key("settings-update-dot"),
                scale: updateReady ? 1 : 0,
                duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.prego.colors.fgTertiary,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.prego.colors.bgSurface1, width: _ringWidth),
                  ),
                  child: const SizedBox.square(dimension: _dotSize),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// How far the dot's box sits from the button's top and end edges, so its
  /// centre lands on the 45° diagonal a dot's width inside the circle.
  static double _dotInset({required PregoButtonsIconGlassSize size}) {
    final radius = size.diameter / 2;
    final centreFromEdge = radius - (radius - _dotSize) * math.sqrt1_2;
    return centreFromEdge - _dotSize / 2;
  }
}
