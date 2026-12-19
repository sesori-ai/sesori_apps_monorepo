import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "sesori_opening.dart";

/// Where Sesori's ring sits in its chat.
enum SesoriRingPlace() {
  /// Not known yet, as while the transcript loads: no ring, so a return
  /// visit neither flashes nor flies.
  none,

  /// Centred above the opening's lines, in its [SesoriRingSlot].
  centred,

  /// Small, in the header's [SesoriRingDock].
  docked,
}

/// What a chat's opening tells its shell about Sesori's ring: the chat
/// [sessionId] and where the ring sits.
final class const SesoriOpeningReport({required final String sessionId, required final SesoriRingPlace place});

typedef SesoriOpeningReporter = void Function({required SesoriOpeningReport report});

/// Owns Sesori's one ring in a chat shell. The ring is one widget that
/// moves: in the opening's [SesoriRingSlot] while centred, over the whole
/// shell while it flies, and in the header's [SesoriRingDock] once docked.
/// The chat's opening below reports where it sits through [reporterOf].
class const SesoriRingHost({
  super.key,

  /// The chat the shell shows now; reports from any other chat, such as one
  /// fading out on a profile switch, are ignored.
  required final String? sessionId,

  /// Whether the chat is in view, such as on the phone's Chat tab.
  required final bool showsRing,
  required final Widget child,
}) extends StatefulWidget {
  /// The ring's size in the header.
  static const dockedDiameter = 26.0;

  /// How the chat's opening tells the host above it where the ring sits; null
  /// in a chat no host draws a ring for.
  static SesoriOpeningReporter? reporterOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_HostScope>()?.host._onReport;

  @override
  State<SesoriRingHost> createState() => _SesoriRingHostState();
}

class _SesoriRingHostState() extends State<SesoriRingHost> with SingleTickerProviderStateMixin {
  /// One key, so the ring keeps its state as it moves between its places.
  final _ringKey = GlobalKey();
  final _dockKey = GlobalKey();
  late final _flight = AnimationController(vsync: this);
  SesoriOpeningReport? _report;

  /// Where the flight runs from and to, in this host's coordinates.
  ({Rect from, Rect to})? _path;

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  void _onReport({required SesoriOpeningReport report}) {
    if (!mounted || report.sessionId != widget.sessionId) return;
    final previous = _report;
    final flies =
        previous != null &&
        previous.sessionId == report.sessionId &&
        previous.place == SesoriRingPlace.centred &&
        report.place == SesoriRingPlace.docked;
    setState(() {
      if (flies) _fly();
      _report = report;
    });
  }

  /// Starts the flight from the ring in its slot to the header's dock.
  void _fly() {
    final from = _rectOf(key: _ringKey);
    final to = _rectOf(key: _dockKey);
    if (from == null || to == null || !widget.showsRing) return;
    _path = (from: from, to: to);
    _flight.duration = context.isReducedMotion ? SesoriOpening.reducedFade * 2 : PregoMotion.slow;
    _flight.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted) setState(() => _path = null);
    });
  }

  Rect? _rectOf({required GlobalKey key}) {
    final box = key.currentContext?.findRenderObject();
    final host = context.findRenderObject();
    if (box is! RenderBox || host is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero, ancestor: host) & box.size;
  }

  Widget _presence({required double diameter}) =>
      PregoPresence(key: _ringKey, phase: PregoPresencePhase.resting, diameter: diameter);

  @override
  Widget build(BuildContext context) {
    final path = _path;
    return _HostScope(
      host: this,
      sessionId: widget.sessionId,
      place: switch (_report) {
        SesoriOpeningReport(:final sessionId, :final place) when sessionId == widget.sessionId => place,
        _ => SesoriRingPlace.none,
      },
      flying: path != null,
      showsRing: widget.showsRing,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          // Over the header and the chat while it flies.
          if (path != null)
            Positioned(
              left: 0,
              top: 0,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _flight,
                    builder: (context, _) => _flying(from: path.from, to: path.to),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _flying({required Rect from, required Rect to}) {
    final t = _flight.value;
    if (context.isReducedMotion) {
      // Fades out where it was, then in where it docks.
      final docked = t >= 0.5;
      final rect = docked ? to : from;
      return Transform.translate(
        offset: rect.topLeft,
        child: Opacity(
          opacity: docked ? t * 2 - 1 : 1 - t * 2,
          child: _presence(diameter: rect.width),
        ),
      );
    }
    final rect = Rect.lerp(from, to, PregoMotion.standardCurve.transform(t)) ?? to;
    return Transform.translate(
      offset: rect.topLeft,
      child: _presence(diameter: rect.width),
    );
  }
}

class const _HostScope({
  required final _SesoriRingHostState host,
  required final String? sessionId,
  required final SesoriRingPlace place,
  required final bool flying,
  required final bool showsRing,
  required super.child,
}) extends InheritedWidget {
  /// The ring's place for [chat], with no ring while it flies or for another chat.
  SesoriRingPlace placeFor({required String? chat}) => flying || chat != sessionId ? SesoriRingPlace.none : place;

  @override
  bool updateShouldNotify(_HostScope oldWidget) =>
      sessionId != oldWidget.sessionId ||
      place != oldWidget.place ||
      flying != oldWidget.flying ||
      showsRing != oldWidget.showsRing;
}

/// The opening's centred slot for chat [sessionId]: the ring sits here, in
/// the scrolling lines, until it docks.
class const SesoriRingSlot({super.key, required final String sessionId}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_HostScope>();
    return SizedBox.square(
      dimension: SesoriOpening.ringDiameter,
      child: switch (scope?.placeFor(chat: sessionId)) {
        SesoriRingPlace.centred => scope?.host._presence(diameter: SesoriOpening.ringDiameter),
        SesoriRingPlace.docked || SesoriRingPlace.none || null => null,
      },
    );
  }
}

/// Where Sesori's ring docks in a shell's header; one per [SesoriRingHost].
/// Without a host, or before the ring docks, it keeps the ring's room empty,
/// so the title never moves.
class const SesoriRingDock({super.key, final bool collapses = false, final double gap = 0}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_HostScope>();
    if (scope == null) {
      return collapses ? const SizedBox.shrink() : const SizedBox.square(dimension: SesoriRingHost.dockedDiameter);
    }
    final square = SizedBox.square(
      key: scope.host._dockKey,
      dimension: SesoriRingHost.dockedDiameter,
      child: switch (scope.placeFor(chat: scope.sessionId)) {
        SesoriRingPlace.docked => ExcludeSemantics(
          child: AnimatedOpacity(
            opacity: scope.showsRing ? 1 : 0,
            duration: context.isReducedMotion ? Duration.zero : PregoMotion.quick,
            child: scope.host._presence(diameter: SesoriRingHost.dockedDiameter),
          ),
        ),
        SesoriRingPlace.centred || SesoriRingPlace.none => null,
      },
    );
    if (!collapses) return square;
    // PROPOSAL (b): no room until the ring docks; it opens as the ring flies in.
    final docked = scope.place == SesoriRingPlace.docked;
    return AnimatedContainer(
      width: docked ? SesoriRingHost.dockedDiameter + gap : 0,
      height: SesoriRingHost.dockedDiameter,
      duration: context.isReducedMotion ? Duration.zero : PregoMotion.slow,
      curve: PregoMotion.standardCurve,
      child: OverflowBox(
        alignment: AlignmentDirectional.centerStart,
        minWidth: SesoriRingHost.dockedDiameter,
        maxWidth: SesoriRingHost.dockedDiameter,
        child: square,
      ),
    );
  }
}
