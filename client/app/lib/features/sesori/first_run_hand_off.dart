import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

/// Halo's field behind the connect screen and Sesori's first run, which hands
/// off into the chat the first run opens.
///
/// One field instance runs from the connect screen through the first run, so
/// the handover between them never fades it.
///
/// While [surface] is the first run, the field shows behind [builder]'s home,
/// with the presence ring's light spilling onto it. When the surface turns
/// straight into the chat, the field settles into the chat's own surface
/// colour and [builder] is told the home is handing off, so the chat fades in
/// only as the field reaches that colour: the chat appears without a flash in
/// either theme. The settled field stays until the surface changes again; it
/// then matches the page behind it and draws no frames.
class const FirstRunHandOff({
  super.key,
  required final SesoriHomeSurface surface,

  /// Whether the connect screen's computer just arrived, which flares the field.
  required final bool arrived,
  required final Widget Function({required bool handingOff}) builder,
}) extends StatefulWidget {
  /// How long the hand-off takes, matching the field's settle.
  static const duration = Duration(milliseconds: 1400);

  /// The chat's opacity over a hand-off running linearly on [animation]: it
  /// waits for the first run to fade and the field to near the chat's colour.
  static Animation<double> chatOpacity({required Animation<double> animation}) => CurvedAnimation(
    parent: animation,
    curve: const Interval(0.6, 1, curve: Curves.easeOut),
  );

  @override
  State<FirstRunHandOff> createState() => _FirstRunHandOffState();
}

class _FirstRunHandOffState() extends State<FirstRunHandOff> {
  bool _handingOff = false;

  @override
  void didUpdateWidget(FirstRunHandOff oldWidget) {
    super.didUpdateWidget(oldWidget);
    _handingOff = switch ((oldWidget.surface, widget.surface)) {
      (SesoriHomeSurfaceFirstRun(), SesoriHomeSurfaceChat()) => true,
      // The chat stays the one handed off to, through profile changes too.
      (SesoriHomeSurfaceChat(), SesoriHomeSurfaceChat()) => _handingOff,
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final connect = widget.surface is SesoriHomeSurfaceConnectSetup;
    final firstRun = widget.surface is SesoriHomeSurfaceFirstRun;
    // The page that waits to know whether a setup comes next sits between them.
    final checking = widget.surface is SesoriHomeSurfaceCheckingSetup;
    final hostsField = connect || checking || firstRun || _handingOff;
    return Stack(
      children: [
        // The field fades in and out with the first run; once settled it
        // matches the page behind it, so leaving the chat shows nothing.
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: context.isReducedMotion ? Duration.zero : PregoMotion.standard,
            child: hostsField
                ? LayoutBuilder(
                    builder: (context, constraints) => PregoHaloField(
                      arrived: connect && widget.arrived,
                      settled: _handingOff,
                      presenceAt: connect || checking
                          ? null
                          : _presenceAt(context: context, height: constraints.maxHeight),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        widget.builder(handingOff: _handingOff),
      ],
    );
  }

  /// Where the first run's presence ring sits on a field [height] tall that
  /// fills the home, with the first run below the status bar's inset.
  static Alignment _presenceAt({required BuildContext context, required double height}) {
    final centre = MediaQuery.paddingOf(context).top + SesoriFirstRunView.presenceCentreTop;
    return Alignment(0, 2 * centre / height - 1);
  }
}
