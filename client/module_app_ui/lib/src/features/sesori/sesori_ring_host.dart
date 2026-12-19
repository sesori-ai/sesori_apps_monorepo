import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../session_detail/session_detail_activity_owner.dart";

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
/// [sessionId], where the ring sits, and whether Sesori is [speaking].
final class const SesoriOpeningReport({
  required final String sessionId,
  required final SesoriRingPlace place,
  required final bool speaking,
});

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

  /// Whether the chat is in view, such as on the phone's Chat tab. Only then
  /// does the centred ring move or fly; the docked ring shows on every tab.
  required final bool chatInView,
  required final Widget child,
}) extends StatefulWidget {
  /// The ring's size in the header.
  static const dockedDiameter = 26.0;

  /// The ring's size while centred above the opening's lines.
  static const centredDiameter = 80.0;

  /// Each half of the flight under reduced motion: a fade out, then a fade in.
  static const reducedFade = Duration(milliseconds: 300);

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

  /// Whether the ring has docked in this shell; a [SesoriRingDock] that
  /// collapses opens then, and stays open.
  var _dockOpen = false;

  /// Where the flight runs from and to, in this host's coordinates, and
  /// whether a collapsing dock opens with it: only the host's first docking.
  ({Rect from, Rect to, bool opensDock})? _path;

  @override
  void didUpdateWidget(SesoriRingHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another tab or chat mid-flight: the ring lands in the dock at once.
    if (_path != null && (widget.sessionId != oldWidget.sessionId || !widget.chatInView)) {
      _flight.stop();
      _path = null;
    }
  }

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
      if (flies) _fly(opensDock: !_dockOpen);
      _report = report;
      if (report.place == SesoriRingPlace.docked) _dockOpen = true;
    });
  }

  /// Starts the flight from the ring in its slot to the header's dock. A
  /// ring out of sight, such as one scrolled away, docks with no flight.
  void _fly({required bool opensDock}) {
    final ring = _ringKey.currentContext;
    final from = _rectOf(box: ring);
    final to = _rectOf(box: _dockKey.currentContext);
    // What the ring shows through: its scrolling lines, else the whole shell.
    final seen = _rectOf(box: ring == null ? null : Scrollable.maybeOf(ring)?.context) ?? _rectOf(box: context);
    if (from == null || to == null || seen == null || !seen.overlaps(from) || !widget.chatInView) return;
    _path = (from: from, to: to, opensDock: opensDock);
    _flight.duration = context.isReducedMotion ? SesoriRingHost.reducedFade * 2 : PregoMotion.slow;
    _flight.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted) setState(() => _path = null);
    });
  }

  /// Where [box]'s render box sits in this host.
  Rect? _rectOf({required BuildContext? box}) {
    final host = context.findRenderObject();
    final render = box?.findRenderObject();
    if (render is! RenderBox || host is! RenderBox || !render.attached || !render.hasSize) return null;
    return render.localToGlobal(Offset.zero, ancestor: host) & render.size;
  }

  /// Whether Sesori speaks in the chat the shell shows.
  bool get _speaking => switch (_report) {
    SesoriOpeningReport(:final sessionId, :final speaking) when sessionId == widget.sessionId => speaking,
    _ => false,
  };

  /// How far a collapsing dock is open, from 0 to 1: it opens with the
  /// host's first flight, so the title makes room as the ring flies in, and
  /// never closes again, whichever chat flies later.
  double get _dockOpenness {
    if (!_dockOpen) return 0;
    if (_path?.opensDock != true) return 1;
    final t = _flight.value;
    // Under reduced motion it opens as the ring fades in docked.
    if (context.isReducedMotion) return t >= 0.5 ? 1 : 0;
    return PregoMotion.standardCurve.transform(t);
  }

  Widget _presence({required double diameter}) =>
      PregoPresence(key: _ringKey, phase: PregoPresencePhase.resting, diameter: diameter, speaking: _speaking);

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
      dockOpen: _dockOpen,
      chatInView: widget.chatInView,
      speaking: _speaking,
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
  required final bool dockOpen,
  required final bool chatInView,
  required final bool speaking,
  required super.child,
}) extends InheritedWidget {
  /// The ring's place for [chat], with no ring while it flies or for another chat.
  SesoriRingPlace placeFor({required String? chat}) => flying || chat != sessionId ? SesoriRingPlace.none : place;

  @override
  bool updateShouldNotify(_HostScope oldWidget) =>
      sessionId != oldWidget.sessionId ||
      place != oldWidget.place ||
      flying != oldWidget.flying ||
      dockOpen != oldWidget.dockOpen ||
      chatInView != oldWidget.chatInView ||
      speaking != oldWidget.speaking;
}

/// The opening's centred slot for chat [sessionId]: the ring sits here, in
/// the scrolling lines, until it docks.
class const SesoriRingSlot({super.key, required final String sessionId}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_HostScope>();
    // A chat fading out, such as one a quick profile switch back left behind
    // next to its new self, gives the one ring up to the chat in view.
    final inView = SessionDetailRouteVisibility.isVisibleOf(context: context);
    return SizedBox.square(
      dimension: SesoriRingHost.centredDiameter,
      child: switch (inView ? scope?.placeFor(chat: sessionId) : null) {
        // Behind another tab, the ring holds still rather than ticking unseen.
        SesoriRingPlace.centred => switch (scope) {
          final scope? => TickerMode(
            enabled: scope.chatInView,
            child: scope.host._presence(diameter: SesoriRingHost.centredDiameter),
          ),
          null => null,
        },
        SesoriRingPlace.docked || SesoriRingPlace.none || null => null,
      },
    );
  }
}

/// Where Sesori's ring docks in a shell's header; one per [SesoriRingHost].
/// The docked ring shows here whichever tab is in view.
///
/// It takes the ring's width plus [gap], empty until the ring docks, so the
/// title never moves. One that [collapses], as for a chat whose opening still
/// runs, takes no room instead until the ring docks, and opens as the ring
/// flies in. Once the ring has docked, the dock stays open.
class const SesoriRingDock({super.key, final bool collapses = false, final double gap = 0}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_HostScope>();
    if (scope == null) {
      return collapses
          ? const SizedBox.shrink()
          : SizedBox(width: SesoriRingHost.dockedDiameter + gap, height: SesoriRingHost.dockedDiameter);
    }
    final host = scope.host;
    final square = SizedBox.square(
      key: host._dockKey,
      dimension: SesoriRingHost.dockedDiameter,
      child: switch (scope.placeFor(chat: scope.sessionId)) {
        SesoriRingPlace.docked => ExcludeSemantics(child: host._presence(diameter: SesoriRingHost.dockedDiameter)),
        SesoriRingPlace.centred || SesoriRingPlace.none => null,
      },
    );
    if (!collapses) {
      return Padding(
        padding: EdgeInsetsDirectional.only(end: gap),
        child: square,
      );
    }
    return AnimatedBuilder(
      animation: host._flight,
      builder: (context, ring) => SizedBox(
        width: (SesoriRingHost.dockedDiameter + gap) * host._dockOpenness,
        height: SesoriRingHost.dockedDiameter,
        // The ring keeps its place at the dock's start while the dock opens.
        child: OverflowBox(
          alignment: AlignmentDirectional.centerStart,
          minWidth: SesoriRingHost.dockedDiameter,
          maxWidth: SesoriRingHost.dockedDiameter,
          child: ring,
        ),
      ),
      child: square,
    );
  }
}
