part of "bridge_onboarding.dart";

/// Holds the connect screen a moment once the computer connects, so it can
/// say so before the home moves on.
///
/// When the home's own [surface] leaves [SesoriHomeSurfaceConnectSetup] while
/// [computerOnline], [builder] keeps getting the connect screen, now with
/// `arrived`, for [holdDuration], and a light haptic plays. Then [builder]
/// gets the live surface again. The hold follows the connection, not the
/// surface: losing the computer ends it at once, whatever the home would show.
class const ConnectArrivalHold({
  super.key,
  required final SesoriHomeSurface surface,

  /// Whether the computer is connected, with its handshake accepted. Never
  /// read from what the home shows: a live chat and a loaded project list
  /// both outlive the connection.
  required final bool computerOnline,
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
    final online = widget.computerOnline;
    if (_hold case final hold?) {
      if (online) return;
      hold.cancel();
      _hold = null;
      return;
    }
    if (oldWidget.surface is! SesoriHomeSurfaceConnectSetup || !online) return;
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
