part of "bridge_onboarding.dart";

/// Holds the connect screen a moment once the computer connects, so it can
/// say so before the home moves on.
///
/// The home's own [surface] drives it: when it leaves
/// [SesoriHomeSurfaceConnectSetup], [builder] keeps getting the connect
/// screen, now with `arrived`, for [holdDuration], and a light haptic plays.
/// Then [builder] gets the live surface again.
class const ConnectArrivalHold({
  super.key,
  required final SesoriHomeSurface surface,
  required final Widget Function({
    required BuildContext context,
    required SesoriHomeSurface surface,
    required bool arrived,
  })
  builder,
}) extends StatefulWidget {
  /// Long enough for the ring's arrival and the headline to read.
  static const holdDuration = Duration(milliseconds: 1600);

  @override
  State<ConnectArrivalHold> createState() => _ConnectArrivalHoldState();
}

class _ConnectArrivalHoldState() extends State<ConnectArrivalHold> {
  /// Running while the connect screen shows the arrival.
  Timer? _hold;

  @override
  void didUpdateWidget(ConnectArrivalHold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final connected =
        oldWidget.surface is SesoriHomeSurfaceConnectSetup && widget.surface is! SesoriHomeSurfaceConnectSetup;
    if (!connected || _hold != null) return;
    unawaited(_playArrivalHaptic());
    _hold = Timer(ConnectArrivalHold.holdDuration, () => setState(() => _hold = null));
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final holding = _hold != null;
    return widget.builder(
      context: context,
      surface: holding ? const SesoriHomeSurface.connectSetup() : widget.surface,
      arrived: holding,
    );
  }
}

Future<void> _playArrivalHaptic() async {
  try {
    await HapticFeedback.lightImpact();
  } on Object catch (error, stackTrace) {
    logw("Failed to play the computer arrival haptic", error, stackTrace);
  }
}
