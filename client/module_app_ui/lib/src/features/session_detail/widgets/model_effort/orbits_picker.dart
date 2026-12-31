import "dart:async";
import "dart:math" as math;

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart"
    show EffortLevel, FastModeControl, FastModeToggleDecision, ModelOrbits, logw;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../../extensions/build_context_x.dart";
import "../fast_mode_toggle.dart";
import "../model_picker.dart" show ComposerAccountEntry;
import "orbit_geometry.dart";
import "orbits_painter.dart";

/// Opens the orbits picker over the screen, its rings centred on the leading
/// end of the control at [anchorRect] (global coordinates), half the
/// control's height in from its start.
///
/// One press, slide and release picks a model and its effort together, and so
/// does one tap. Releasing anywhere else closes the picker without a change.
Future<void> showOrbitsPicker({
  required BuildContext context,
  required Rect anchorRect,
  required ModelOrbits orbits,
  required void Function({required String providerID, required String modelID, required SessionVariant? variant})
  onModelSelected,
  required VoidCallback onShowAllModels,
  required FastModeControl fastModeControl,
  required FastModeToggleDecision? Function() decideFastModeToggle,
  required ValueChanged<bool> onFastModeChanged,
  required ComposerAccountEntry? account,
}) {
  // ignore: no_slop_linter/avoid_navigator_of, the picker covers the whole window from its own route
  final navigator = Navigator.of(context, rootNavigator: true);
  final overlayBox = navigator.context.findRenderObject();
  final localAnchor = overlayBox is RenderBox
      ? Rect.fromPoints(overlayBox.globalToLocal(anchorRect.topLeft), overlayBox.globalToLocal(anchorRect.bottomRight))
      : anchorRect;
  // ignore: no_slop_linter/avoid_raw_go_router, the picker is a transient route without an address
  return navigator.push(
    _OrbitsPickerRoute(
      reducedMotion: context.isReducedMotion,
      label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      builder: (context, animation) => OrbitsPicker(
        animation: animation,
        anchorRect: localAnchor,
        orbits: orbits,
        onModelSelected: onModelSelected,
        onShowAllModels: onShowAllModels,
        fastModeControl: fastModeControl,
        decideFastModeToggle: decideFastModeToggle,
        onFastModeChanged: onFastModeChanged,
        account: account,
      ),
    ),
  );
}

/// Plays [play], one of [HapticFeedback]'s patterns, for the options menu
/// and the orbits picker. A platform failure is logged, never thrown at the
/// gesture.
Future<void> playOrbitsHaptic({required Future<void> Function() play}) async {
  try {
    await play();
  } on Object catch (error, stackTrace) {
    logw("Failed to play orbits haptic feedback", error, stackTrace);
  }
}

final class _OrbitsPickerRoute({
  required final bool reducedMotion,
  required final String label,
  required final Widget Function(BuildContext context, Animation<double> animation) builder,
}) extends PopupRoute<void> {
  // Focus stays where it was, so an open keyboard stays up and the control does
  // not slide away from under the finger.
  this : super(requestFocus: false);

  @override
  String get barrierLabel => label;

  // The picker paints its own scrim, which leaves the control clear.
  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => reducedMotion ? OrbitsMotion.fade : OrbitsMotion.open;

  @override
  Duration get reverseTransitionDuration => reducedMotion ? OrbitsMotion.fade : OrbitsMotion.close;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) => Material(
    type: MaterialType.transparency,
    // Part of the composer: a touch here leaves the prompt field focused.
    child: TextFieldTapRegion(child: builder(context, animation)),
  );
}

/// The orbits picker: one ring per model, effort as the angle along the ring,
/// fast mode in the corner. Shown by [showOrbitsPicker].
class const OrbitsPicker({
  super.key,

  /// The route's animation, which drives the ripple entry.
  required final Animation<double> animation,

  /// The control the picker opened from, in the picker's coordinates.
  required final Rect anchorRect,
  required final ModelOrbits orbits,
  required final void Function({required String providerID, required String modelID, required SessionVariant? variant})
  onModelSelected,
  required final VoidCallback onShowAllModels,
  required final FastModeControl fastModeControl,
  required final FastModeToggleDecision? Function() decideFastModeToggle,
  required final ValueChanged<bool> onFastModeChanged,

  /// The orchestrator's account pill in the top corner, or null for none.
  required final ComposerAccountEntry? account,
}) extends StatefulWidget {
  @override
  State<OrbitsPicker> createState() => _OrbitsPickerState();
}

class _OrbitsPickerState() extends State<OrbitsPicker> with SingleTickerProviderStateMixin {
  static const Size _fastToggleSize = Size(88, 36);
  static const Size _accountSize = Size(200, 36);

  /// The largest text the fixed-size corner pills have room for.
  static const double _maxPillTextScale = 1.5;

  late final AnimationController _hotFade = AnimationController(vsync: this, duration: OrbitsMotion.hotFade);

  /// The fast-mode state as toggled here, since the route does not rebuild
  /// with the composer.
  late FastModeControl _fastMode = widget.fastModeControl;

  OrbitLabels? _labels;
  OrbitPalette? _palette;

  /// The pointer that owns the gesture, what it pressed first, and what it is
  /// on now.
  int? _pointer;
  OrbitTarget? _pressed;
  OrbitTarget? _hot;
  OrbitTarget? _previousHot;
  bool _done = false;

  Offset get _origin => Offset(widget.anchorRect.left + widget.anchorRect.height / 2, widget.anchorRect.center.dy);

  bool get _showsFastToggle =>
      widget.fastModeControl != FastModeControl.hidden || widget.orbits.rings.any((ring) => ring.hasFastMode);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prego = context.prego;
    final loc = context.loc;
    final palette = OrbitPalette(colors: prego.colors);
    _labels?.dispose();
    _palette = palette;
    _labels = OrbitLabels(
      orbits: widget.orbits,
      textTheme: prego.textTheme,
      palette: palette,
      noEffortText: loc.orbitsPickerNoEffort,
      allModelsText: loc.orbitsPickerAllModels(widget.orbits.totalModels),
    );
  }

  @override
  void dispose() {
    _hotFade.dispose();
    _labels?.dispose();
    super.dispose();
  }

  OrbitGeometry _geometry({required Size size, required OrbitLabels labels}) => OrbitGeometry(
    orbits: widget.orbits,
    origin: _origin,
    size: size,
    // The bold face is the longer one.
    nameLengths: [for (final name in labels.chosenNames) name.length],
    wordLengths: [for (final word in labels.rays) word.width],
    fastToggleRect: _showsFastToggle
        ? Rect.fromLTWH(
            size.width - widget.anchorRect.left - _fastToggleSize.width,
            _origin.dy - _fastToggleSize.height / 2,
            _fastToggleSize.width,
            _fastToggleSize.height,
          )
        : null,
    // Top corner, away from the rings that rise from the bottom-left control.
    accountRect: widget.account == null
        ? null
        : Rect.fromLTWH(
            size.width - widget.anchorRect.left - _accountSize.width,
            MediaQuery.paddingOf(context).top + 8,
            _accountSize.width,
            _accountSize.height,
          ),
  );

  /// Lights up [target] under the finger, with a selection [haptic] when it
  /// is new.
  void _setHot({required OrbitTarget? target, required bool haptic}) {
    // Only things a slide can pick light up under the finger.
    final hot = target is OrbitFastToggleTarget || target is OrbitAccountTarget ? null : target;
    if (hot == _hot) return;
    setState(() {
      _previousHot = _hot;
      _hot = hot;
    });
    _hotFade.forward(from: 0);
    if (hot != null && haptic) unawaited(playOrbitsHaptic(play: HapticFeedback.selectionClick));
  }

  /// Hit tests what is drawn: while the ripple settles, each ring is still
  /// scaled about the origin, so the finger is mapped back into each ring's
  /// own scale and only that ring's targets count. Once settled this is the
  /// plain [OrbitGeometry.hitTest].
  OrbitTarget? _hitTest({required OrbitGeometry geometry, required Offset position}) {
    final direct = geometry.hitTest(position);
    // The fast toggle and the account pill are not part of the ripple.
    if (direct is OrbitFastToggleTarget || direct is OrbitAccountTarget) return direct;
    OrbitTarget? drawnAt({required int stagger}) {
      final scale = OrbitsMotion.scaleOf(
        entry: widget.animation,
        reducedMotion: context.isReducedMotion,
        stagger: stagger,
      );
      return geometry.hitTest(_origin + (position - _origin) / scale);
    }

    final ringCount = widget.orbits.rings.length;
    for (var ringIndex = 0; ringIndex < ringCount; ringIndex++) {
      final target = drawnAt(
        stagger: OrbitsMotion.ringStagger(ringCount: ringCount, ringIndex: ringIndex),
      );
      final onThisRing = switch (target) {
        OrbitLevelTarget(ringIndex: final hit) || OrbitNameTarget(ringIndex: final hit) => hit == ringIndex,
        null || OrbitAllModelsTarget() || OrbitFastToggleTarget() || OrbitAccountTarget() => false,
      };
      if (onThisRing) return target;
    }
    final pill = drawnAt(stagger: 0);
    return pill is OrbitAllModelsTarget ? pill : null;
  }

  void _onPointerDown({required PointerDownEvent event, required OrbitGeometry geometry}) {
    if (_pointer != null || _done) return;
    _pointer = event.pointer;
    final target = _hitTest(geometry: geometry, position: event.localPosition);
    _pressed = target;
    _setHot(target: target, haptic: true);
  }

  void _onPointerMove({required PointerMoveEvent event, required OrbitGeometry geometry}) {
    if (event.pointer != _pointer) return;
    _setHot(
      target: _hitTest(geometry: geometry, position: event.localPosition),
      haptic: true,
    );
  }

  void _onPointerUp({required PointerUpEvent event, required OrbitGeometry geometry}) {
    if (event.pointer != _pointer) return;
    _release(
      target: _hitTest(geometry: geometry, position: event.localPosition),
    );
  }

  void _release({required OrbitTarget? target}) {
    final pressed = _pressed;
    _endGesture();
    // The fast toggle answers only a press that started on it, so a slide
    // that ends there cannot switch speed by accident.
    if (target == null || (target is OrbitFastToggleTarget && pressed is! OrbitFastToggleTarget)) {
      _close();
    } else {
      _activate(target);
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer == _pointer) _endGesture();
  }

  void _endGesture() {
    _pointer = null;
    _pressed = null;
    _setHot(target: null, haptic: false);
  }

  void _activate(OrbitTarget target) {
    if (_done) return;
    final orbits = widget.orbits;
    switch (target) {
      case OrbitLevelTarget(:final ringIndex, :final levelIndex):
        final ring = orbits.rings[ringIndex];
        _pick(providerID: ring.providerID, modelID: ring.modelID, variant: ring.levels[levelIndex].variant);
      case OrbitNameTarget(:final ringIndex):
        final ring = orbits.rings[ringIndex];
        _pick(providerID: ring.providerID, modelID: ring.modelID, variant: null);
      case OrbitAllModelsTarget():
        _close();
        widget.onShowAllModels();
      case OrbitFastToggleTarget():
        unawaited(_toggleFastMode());
      case OrbitAccountTarget():
        _close();
        widget.account?.onSwitch();
    }
  }

  void _pick({required String providerID, required String modelID, required SessionVariant? variant}) {
    unawaited(playOrbitsHaptic(play: HapticFeedback.lightImpact));
    widget.onModelSelected(providerID: providerID, modelID: modelID, variant: variant);
    _close();
  }

  void _close() {
    if (_done) return;
    _done = true;
    context.popModal();
  }

  Future<void> _toggleFastMode() async {
    if (_fastMode == FastModeControl.hidden) {
      // Never swallow the tap: say why there is nothing to switch.
      final loc = context.loc;
      PregoPopupAlertPresenter.of(context).show(
        title: loc.sessionDetailFastModeUnavailableTitle,
        variant: PregoPopupAlertsNotificationsVariant.error,
        content: PregoPopupAlertContent(message: loc.orbitsPickerFastModeNotOffered(widget.orbits.current.name)),
      );
      return;
    }
    await toggleFastMode(
      context: context,
      decide: widget.decideFastModeToggle,
      onFastModeChanged: (fastMode) {
        widget.onFastModeChanged(fastMode);
        if (mounted) setState(() => _fastMode = fastMode ? FastModeControl.on : FastModeControl.off);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = _labels;
    final palette = _palette;
    if (labels == null || palette == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final geometry = _geometry(size: constraints.biggest, labels: labels);
        final fastToggleRect = geometry.fastToggleRect;
        final accountRect = geometry.accountRect;
        final account = widget.account;
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _onPointerDown(event: event, geometry: geometry),
          onPointerMove: (event) => _onPointerMove(event: event, geometry: geometry),
          onPointerUp: (event) => _onPointerUp(event: event, geometry: geometry),
          onPointerCancel: _onPointerCancel,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: OrbitsPainter(
                    geometry: geometry,
                    labels: labels,
                    palette: palette,
                    anchorRect: widget.anchorRect,
                    entry: widget.animation,
                    reducedMotion: context.isReducedMotion,
                    hot: _hot,
                    previousHot: _previousHot,
                    hotFade: _hotFade,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([widget.animation, _hotFade]),
                      builder: (context, _) {
                        final fade = Curves.easeOut.transform(_hotFade.value);
                        return Stack(
                          children: [
                            ?_levelWord(geometry: geometry, palette: palette, target: _previousHot, opacity: 1 - fade),
                            ?_levelWord(geometry: geometry, palette: palette, target: _hot, opacity: fade),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (fastToggleRect != null)
                Positioned.fromRect(
                  rect: fastToggleRect,
                  child: FadeTransition(
                    opacity: widget.animation,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: _maxPillTextScale,
                      child: _FastToggleFace(control: _fastMode, palette: palette),
                    ),
                  ),
                ),
              if (accountRect != null && account != null)
                Positioned.fromRect(
                  rect: accountRect,
                  child: FadeTransition(
                    opacity: widget.animation,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: _maxPillTextScale,
                      child: _AccountFace(label: account.label, palette: palette),
                    ),
                  ),
                ),
              ..._semanticTargets(geometry: geometry),
            ],
          ),
        );
      },
    );
  }

  /// The level word of the dot under the finger, in a pill just above it, so
  /// the finger never hides which level it is about to pick. Null for any
  /// other target or a faded-out one.
  Widget? _levelWord({
    required OrbitGeometry geometry,
    required OrbitPalette palette,
    required OrbitTarget? target,
    required double opacity,
  }) {
    if (target is! OrbitLevelTarget || opacity <= 0) return null;
    final OrbitLevelTarget(:ringIndex, :levelIndex) = target;
    // Follow the dot as drawn while the rings still ripple in.
    final scale = OrbitsMotion.scaleOf(
      entry: widget.animation,
      reducedMotion: context.isReducedMotion,
      stagger: OrbitsMotion.ringStagger(ringCount: widget.orbits.rings.length, ringIndex: ringIndex),
    );
    final dot = _origin + (geometry.dotCenter(ringIndex: ringIndex, levelIndex: levelIndex) - _origin) * scale;
    final prego = context.prego;
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: _LevelWordLayout(dot: dot),
        child: Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.text,
              borderRadius: BorderRadius.circular(PregoRadius.full),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              child: Text(
                widget.orbits.rings[ringIndex].levels[levelIndex].level.wireId.toUpperCase(),
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6),
                style: prego.textTheme.textXs.bold.copyWith(
                  fontSize: 11,
                  height: 1,
                  letterSpacing: 1.1,
                  color: palette.background,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Invisible screen-reader buttons over every target. Pointers never reach
  /// them: the gesture layer above owns every touch.
  List<Widget> _semanticTargets({required OrbitGeometry geometry}) {
    final loc = context.loc;
    final orbits = widget.orbits;
    Widget target({
      required Offset center,
      required Size size,
      required String label,
      required bool selected,
      required OrbitTarget onTap,
      required bool? toggled,
    }) => Positioned.fromRect(
      rect: Rect.fromCenter(center: center, width: size.width, height: size.height),
      child: Semantics(
        button: true,
        label: label,
        selected: selected,
        toggled: toggled,
        onTap: () => _activate(onTap),
        child: const SizedBox.expand(),
      ),
    );
    const dotSize = Size.square(44);
    return [
      for (var ringIndex = 0; ringIndex < orbits.rings.length; ringIndex++) ...[
        target(
          center: geometry.nameCenter(ringIndex: ringIndex),
          size: dotSize,
          label: orbits.rings[ringIndex].name,
          selected: orbits.rings[ringIndex] == orbits.current && orbits.currentLevel == null,
          onTap: OrbitNameTarget(ringIndex: ringIndex),
          toggled: null,
        ),
        for (var levelIndex = 0; levelIndex < orbits.rings[ringIndex].levels.length; levelIndex++)
          target(
            center: geometry.dotCenter(ringIndex: ringIndex, levelIndex: levelIndex),
            size: dotSize,
            label: orbits.rings[ringIndex].levels[levelIndex].level == EffortLevel.off
                ? loc.orbitsPickerLevelOff(orbits.rings[ringIndex].name)
                : loc.orbitsPickerLevel(
                    orbits.rings[ringIndex].name,
                    orbits.rings[ringIndex].levels[levelIndex].level.wireId,
                  ),
            selected:
                orbits.rings[ringIndex] == orbits.current &&
                orbits.rings[ringIndex].levels[levelIndex].level == orbits.currentLevel,
            onTap: OrbitLevelTarget(ringIndex: ringIndex, levelIndex: levelIndex),
            toggled: null,
          ),
      ],
      if (geometry.showsAllModels)
        target(
          center: geometry.allModelsCenter,
          size: geometry.allModelsTouchRect.size,
          label: loc.orbitsPickerAllModels(orbits.totalModels),
          selected: false,
          onTap: const OrbitAllModelsTarget(),
          toggled: null,
        ),
      if (geometry.fastToggleRect case final rect?)
        target(
          center: rect.center,
          size: rect.size,
          label: loc.sessionDetailFastMode,
          selected: false,
          toggled: _fastMode == FastModeControl.on,
          onTap: const OrbitFastToggleTarget(),
        ),
      if (geometry.accountRect case final rect?)
        target(
          center: rect.center,
          size: rect.size,
          label: loc.sesoriAgentAccount,
          selected: false,
          onTap: const OrbitAccountTarget(),
          toggled: null,
        ),
    ];
  }
}

/// Sets the level-word pill centred above [dot], clear of the fingertip on
/// it, and kept inside the overlay.
final class _LevelWordLayout({required final Offset dot}) extends SingleChildLayoutDelegate {
  /// From the dot's centre to the pill's bottom edge.
  static const double _lift = 26;
  static const double _margin = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (dot.dx - childSize.width / 2).clamp(_margin, math.max(_margin, size.width - _margin - childSize.width)),
    math.max(_margin, dot.dy - _lift - childSize.height),
  );

  @override
  bool shouldRelayout(_LevelWordLayout oldDelegate) => oldDelegate.dot != dot;
}

/// The fast-mode toggle's look: a plain pill at standard speed, filled with
/// ink while fast, dimmed when the model cannot use it.
class const _FastToggleFace({required final FastModeControl control, required final OrbitPalette palette})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final on = control == FastModeControl.on;
    final usable = control == FastModeControl.on || control == FastModeControl.off;
    final foreground = on ? palette.background : palette.text;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Opacity(
          opacity: usable ? 1 : .55,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: on ? palette.text : palette.surface,
              border: Border.all(color: on ? palette.text : prego.colors.borderPrimary),
              borderRadius: BorderRadius.circular(PregoRadius.full),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(usable ? TablerRegular.bolt : TablerRegular.bolt_off, size: 18, color: foreground),
                const SizedBox(width: 6),
                Text(
                  context.loc.orbitsPickerFastToggle,
                  style: prego.textTheme.textMd.medium.copyWith(color: foreground, height: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The account pill's look: the current account beside a person glyph.
class const _AccountFace({required final String label, required final OrbitPalette palette}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border.all(color: prego.colors.borderPrimary),
            borderRadius: BorderRadius.circular(PregoRadius.full),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(TablerRegular.user_circle, size: 18, color: palette.text),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: prego.textTheme.textMd.medium.copyWith(color: palette.text, height: 1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
