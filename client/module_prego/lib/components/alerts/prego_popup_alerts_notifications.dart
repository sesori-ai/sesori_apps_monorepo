import "dart:async";

import "package:material_ui/material_ui.dart";

import "../../icons/tabler_icons.g.dart";
import "../../interactions/prego_interaction_scope.dart";
import "../../interactions/prego_tappable.dart";
import "../../motion/prego_reduced_motion.dart";
import "../../theme/prego_theme.dart";
import "../buttons/prego_buttons_solid.dart";
import "../navigation/prego_top_bar_inset.dart";
import "../navigation/prego_top_navigation.dart";

/// Visual variant for [PregoPopupAlertsNotifications].
enum PregoPopupAlertsNotificationsVariant() {
  info,
  success,
  warning,
  error,
  loading,
}

/// Configuration for an alert action.
class const PregoPopupAlertsNotificationsAction({
  required final String label,
  required final VoidCallback onPressed,
});

/// Optional supporting content for an alert presented by
/// [PregoPopupAlertPresenter].
class const PregoPopupAlertContent({
  final String? message,
  final PregoPopupAlertsNotificationsAction? primaryAction,
  final PregoPopupAlertsNotificationsAction? secondaryAction,
});

/// A floating alert matching Figma's `pregoPopupAlertsNotifications`.
class const PregoPopupAlertsNotifications({
  super.key,
  required final String title,
  final String? message,
  final VoidCallback? onClose,
  final PregoPopupAlertsNotificationsAction? primaryAction,
  final PregoPopupAlertsNotificationsAction? secondaryAction,
  final PregoPopupAlertsNotificationsVariant variant = PregoPopupAlertsNotificationsVariant.info,
}) extends StatelessWidget {
  static const Color _surfaceColor = Color(0xFF333333);
  static const double _iconSize = 22;
  static const double _closeIconSize = 20;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final desktop = theme.extension<PregoDesignSystem>()?.isDesktopScale ?? false;
    return Theme(
      data: theme.copyWith(
        extensions: [
          ...theme.extensions.values,
          if (desktop) PregoDesignSystem.desktopDark else PregoDesignSystem.dark,
        ],
      ),
      child: Builder(builder: _buildCard),
    );
  }

  Widget _buildCard(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final radius = BorderRadius.circular(PregoRadius.xl);

    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: pointer && colors.brightness == .dark ? colors.bgSurface3 : _surfaceColor,
          borderRadius: radius,
          border: Border.all(color: colors.borderPrimary),
          boxShadow: const [
            BoxShadow(color: Color(0x1A000000), blurRadius: 2),
            BoxShadow(color: Color(0x59000000), spreadRadius: 1),
            BoxShadow(color: Color(0x1A000000), offset: Offset(0, 2), blurRadius: 4),
            BoxShadow(color: Color(0x17000000), offset: Offset(0, 8), blurRadius: 8),
            BoxShadow(color: Color(0x0D000000), offset: Offset(0, 13), blurRadius: 10),
          ],
        ),
        // The icon alone carries the variant: no glow behind the card.
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              // A lone title keeps its actions and close button on its own
              // line, centred, instead of stacking a button under one word.
              // When large text leaves no room, the actions wrap below.
              if (message == null && _hasActions)
                Padding(
                  // The actions and close button take a 44pt row, so the
                  // vertical padding and the close button's edge come in by
                  // its extra 4pt each side to keep the designed spacing.
                  padding: EdgeInsetsDirectional.fromSTEB(
                    PregoSpacing.xl,
                    PregoSpacing.md,
                    onClose == null ? PregoSpacing.lg : PregoSpacing.xxs,
                    PregoSpacing.md,
                  ),
                  child: Wrap(
                    // Under a pointer, actions that wrap onto their own line keep to the trailing edge.
                    alignment: pointer ? WrapAlignment.end : WrapAlignment.start,
                    spacing: PregoSpacing.x2l,
                    runSpacing: PregoSpacing.md,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildLeading(colors),
                          const SizedBox(width: PregoSpacing.lg),
                          Flexible(child: _buildTitle(prego)),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: _buildActions(colors)),
                          if (onClose case final onClose?) _CloseButton(onPressed: onClose),
                        ],
                      ),
                    ],
                  ),
                )
              else ...[
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    PregoSpacing.xl,
                    PregoSpacing.xl,
                    onClose == null ? PregoSpacing.xl : PregoSpacing.xl * 2 + _closeIconSize,
                    PregoSpacing.xl,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLeading(colors),
                      const SizedBox(width: PregoSpacing.lg),
                      Flexible(child: _buildContent(prego)),
                    ],
                  ),
                ),
                if (onClose case final onClose?)
                  // 4pt off the corner, so the glyph sits 16pt in.
                  PositionedDirectional(
                    top: PregoSpacing.xs,
                    end: PregoSpacing.xs,
                    child: _CloseButton(onPressed: onClose),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasActions => primaryAction != null || secondaryAction != null;

  Widget _buildContent(PregoDesignSystem prego) {
    final message = this.message;
    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTitle(prego),
          if (message != null) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(
              message,
              style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
            ),
          ],
          if (_hasActions) ...[
            const SizedBox(height: PregoSpacing.lg),
            Align(alignment: AlignmentDirectional.centerEnd, child: _buildActions(prego.colors)),
          ],
        ],
      ),
    );
  }

  Widget _buildTitle(PregoDesignSystem prego) => Text(
    title,
    style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
  );

  /// The actions side by side, or below each other when large text leaves no
  /// room.
  Widget _buildActions(PregoColors colors) => Wrap(
    runSpacing: PregoSpacing.sm,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (secondaryAction case final action?)
        PregoButtonsSolid(
          label: action.label,
          hierarchy: PregoButtonsSolidHierarchy.tertiary,
          // The hierarchy's own is too faint on this card.
          labelColor: colors.textPrimary,
          size: PregoButtonsSolidSize.sm,
          onPressed: action.onPressed,
        ),
      if (primaryAction case final action?)
        Padding(
          // Not the Wrap's own spacing, which its intrinsic width leaves out.
          padding: const EdgeInsetsDirectional.only(start: PregoSpacing.lg),
          child: PregoButtonsSolid(
            label: action.label,
            hierarchy: _primaryButtonHierarchy,
            size: PregoButtonsSolidSize.sm,
            type: _primaryButtonType,
            onPressed: action.onPressed,
          ),
        ),
    ],
  );

  Widget _buildLeading(PregoColors colors) {
    if (variant == PregoPopupAlertsNotificationsVariant.loading) {
      return Icon(TablerRegular.sparkles, size: _iconSize, color: colors.textPrimary);
    }
    return Icon(_icon, size: _iconSize, color: _iconColor(colors));
  }

  IconData get _icon => switch (variant) {
    PregoPopupAlertsNotificationsVariant.info => TablerRegular.info_circle,
    PregoPopupAlertsNotificationsVariant.success => TablerRegular.circle_check,
    PregoPopupAlertsNotificationsVariant.warning => TablerRegular.alert_triangle,
    PregoPopupAlertsNotificationsVariant.error => TablerRegular.alert_circle,
    PregoPopupAlertsNotificationsVariant.loading => TablerRegular.sparkles,
  };

  Color _iconColor(PregoColors colors) => switch (variant) {
    PregoPopupAlertsNotificationsVariant.info || PregoPopupAlertsNotificationsVariant.loading => colors.textPrimary,
    PregoPopupAlertsNotificationsVariant.success => colors.fgSuccessSecondary,
    PregoPopupAlertsNotificationsVariant.warning => colors.fgWarningSecondary,
    PregoPopupAlertsNotificationsVariant.error => colors.fgErrorPrimary,
  };

  PregoButtonsSolidHierarchy get _primaryButtonHierarchy => switch (variant) {
    PregoPopupAlertsNotificationsVariant.loading => PregoButtonsSolidHierarchy.primaryAlt,
    PregoPopupAlertsNotificationsVariant.info ||
    PregoPopupAlertsNotificationsVariant.success ||
    PregoPopupAlertsNotificationsVariant.warning ||
    PregoPopupAlertsNotificationsVariant.error => PregoButtonsSolidHierarchy.primary,
  };

  PregoButtonsSolidType get _primaryButtonType => switch (variant) {
    PregoPopupAlertsNotificationsVariant.success => PregoButtonsSolidType.success,
    PregoPopupAlertsNotificationsVariant.warning => PregoButtonsSolidType.warning,
    PregoPopupAlertsNotificationsVariant.error => PregoButtonsSolidType.destructive,
    PregoPopupAlertsNotificationsVariant.info ||
    PregoPopupAlertsNotificationsVariant.loading => PregoButtonsSolidType.regular,
  };
}

/// A stable presentation target that can be captured before asynchronous work.
final class PregoPopupAlertPresenter._({
  required final OverlayState _overlay,
  required final OverlayState _rootOverlay,
  required final BuildContext? _source,
}) {
  static final Expando<_PregoPopupAlertPresentation> _presentations = Expando<_PregoPopupAlertPresentation>();

  /// How long an alert stays up when the caller doesn't say.
  static const Duration defaultDuration = Duration(seconds: 3);

  /// Captures the nearest overlay so an alert can still be shown after the
  /// source widget is removed or a modal route is dismissed.
  static PregoPopupAlertPresenter of(BuildContext context) {
    return PregoPopupAlertPresenter._(
      overlay: Overlay.of(context),
      rootOverlay: Overlay.of(context, rootOverlay: true),
      source: context,
    );
  }

  /// Captures an explicit overlay for callers outside any route's context,
  /// such as app-wide listeners driven by backend events. The alert clears
  /// the top bar and a visible banner through the published root top-bar
  /// geometry, falling back to the plain top-bar inset when no Prego scaffold
  /// is mounted.
  static PregoPopupAlertPresenter fromOverlayState(OverlayState overlay) {
    return PregoPopupAlertPresenter._(overlay: overlay, rootOverlay: overlay, source: null);
  }

  /// Resolves the live top-bar geometry when the alert is shown, not when the
  /// presenter is captured: a scaffold captured before asynchronous work may
  /// have been disposed since, together with its banner-height notifier.
  PregoTopBarGeometry _currentTopBar() {
    final source = _source;
    final scoped = source != null && source.mounted ? pregoTopBarGeometryOf(context: source) : null;
    // A context above its screen's scaffold, such as the screen widget's own,
    // sees no scope; the topmost scaffold's published geometry still clears
    // that screen's banner.
    return scoped ??
        pregoRootTopBarInsetFor(_rootOverlay) ??
        (
          baseInset: MediaQuery.paddingOf(_rootOverlay.context).top + PregoTopNavigation.barHeight,
          bannerHeight: const AlwaysStoppedAnimation<double>(0),
        );
  }

  /// Shows an alert above the current route and replaces any alert already
  /// visible on the same overlay.
  void show({
    required String title,
    PregoPopupAlertsNotificationsVariant variant = PregoPopupAlertsNotificationsVariant.info,
    PregoPopupAlertContent content = const PregoPopupAlertContent(),
    Duration? duration = defaultDuration,
    bool showCloseButton = true,
  }) {
    if (!_overlay.mounted) return;

    // Repeating the alert that is already up keeps it on screen and restarts
    // its timer, so quick repeated taps do not make it blink. Alerts with
    // actions always replace, since their callbacks may differ.
    final current = _presentations[_overlay];
    final alert = content.primaryAction == null && content.secondaryAction == null
        ? (title: title, message: content.message, variant: variant, showCloseButton: showCloseButton)
        : null;
    if (alert != null && current != null && current.alert == alert && current.restart(duration: duration)) return;

    current?.dismiss(immediately: true);
    final topBar = _currentTopBar();
    late final _PregoPopupAlertPresentation presentation;
    final entry = OverlayEntry(
      builder: (context) => _PregoPopupAlertOverlay(
        title: title,
        message: content.message,
        variant: variant,
        primaryAction: content.primaryAction,
        secondaryAction: content.secondaryAction,
        duration: duration,
        showCloseButton: showCloseButton,
        onDismissed: () {
          if (_presentations[_overlay] == presentation) {
            _presentations[_overlay] = null;
          }
          presentation.remove();
        },
        presentation: presentation,
        topBar: topBar,
      ),
    );
    presentation = _PregoPopupAlertPresentation(entry: entry, alert: alert);
    _presentations[_overlay] = presentation;
    _overlay.insert(entry);
  }

  void dismiss() {
    if (!_overlay.mounted) return;
    _presentations[_overlay]?.dismiss(immediately: false);
  }

  /// Dismisses the alert [title], unless another one has replaced it.
  void dismissTitled({required String title}) {
    if (_presentations[_overlay]?.alert?.title == title) dismiss();
  }
}

typedef _PregoPopupAlertIdentity = ({
  String title,
  String? message,
  PregoPopupAlertsNotificationsVariant variant,
  bool showCloseButton,
});

final class _PregoPopupAlertPresentation({
  required final OverlayEntry entry,
  required final _PregoPopupAlertIdentity? alert,
}) {
  VoidCallback? dismissAnimated;
  bool Function({required Duration? duration})? restartTimer;
  bool _removed = false;

  /// Restarts the visible alert's timer; false when it is already leaving.
  bool restart({required Duration? duration}) => !_removed && (restartTimer?.call(duration: duration) ?? false);

  void dismiss({required bool immediately}) {
    if (_removed) return;
    final dismiss = dismissAnimated;
    if (!immediately && dismiss != null) {
      dismiss();
      return;
    }
    remove();
  }

  void remove() {
    if (_removed) return;
    _removed = true;
    entry.remove();
    entry.dispose();
  }
}

class const _PregoPopupAlertOverlay({
  required final String title,
  required final String? message,
  required final PregoPopupAlertsNotificationsVariant variant,
  required final PregoPopupAlertsNotificationsAction? primaryAction,
  required final PregoPopupAlertsNotificationsAction? secondaryAction,
  required final Duration? duration,
  required final bool showCloseButton,
  required final VoidCallback onDismissed,
  required final _PregoPopupAlertPresentation presentation,
  required final PregoTopBarGeometry topBar,
}) extends StatefulWidget {
  @override
  State<_PregoPopupAlertOverlay> createState() => _PregoPopupAlertOverlayState();
}

class _PregoPopupAlertOverlayState()
    extends State<_PregoPopupAlertOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const Curve _motionCurve = Cubic(0.23, 1, 0.32, 1);

  late final AnimationController _controller;
  late final Animation<Offset> _position;
  late final CurvedAnimation _opacity;
  late final Animation<double> _scale;
  Timer? _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 160),
      animationBehavior: AnimationBehavior.preserve,
    );
    _position = _controller.drive(Tween<Offset>(begin: const Offset(0, -0.12), end: Offset.zero));
    _scale = _controller.drive(Tween<double>(begin: 0.96, end: 1));
    // Solid within 40 ms under a pointer, so its words never sit over the page's
    // while it slides; with nothing moving, Reduce Motion fades it as on the phone.
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.18, curve: Curves.easeOut),
    );
    _controller.animateTo(1, curve: _motionCurve);
    widget.presentation.dismissAnimated = _dismiss;
    widget.presentation.restartTimer = _restartTimer;
    _startTimer(duration: widget.duration);
  }

  void _startTimer({required Duration? duration}) {
    _timer?.cancel();
    _timer = duration == null ? null : Timer(duration, _dismiss);
  }

  bool _restartTimer({required Duration? duration}) {
    if (_dismissing || !mounted) return false;
    _startTimer(duration: duration);
    return true;
  }

  @override
  void didChangeAccessibilityFeatures() {
    // iOS Reduce Motion is not carried by MediaQuery.
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    widget.presentation.dismissAnimated = null;
    widget.presentation.restartTimer = null;
    _opacity.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _timer?.cancel();
    try {
      // Ease from the current painted value, including an interrupted entrance.
      await _controller.animateBack(0, curve: _motionCurve).orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted) widget.onDismissed();
  }

  /// [Dismissible] has already animated the card off-screen, so the entry must
  /// leave the tree immediately instead of replaying the reverse transition.
  void _dismissBySwipe() {
    _dismissing = true;
    _timer?.cancel();
    widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = prefersReducedMotion(context);
    final alert = SafeArea(
      top: false,
      bottom: false,
      child: Center(
        child: FadeTransition(
          // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
          opacity: !reducedMotion && PregoInteractionScope.of(context) == PregoInteractionMode.pointer
              ? _opacity
              : _controller,
          child: SlideTransition(
            position: reducedMotion ? const AlwaysStoppedAnimation(Offset.zero) : _position,
            child: ScaleTransition(
              scale: reducedMotion ? const AlwaysStoppedAnimation(1) : _scale,
              alignment: Alignment.topCenter,
              child: Dismissible(
                key: const ValueKey("prego_popup_alert"),
                direction: DismissDirection.up,
                resizeDuration: null,
                onDismissed: (_) => _dismissBySwipe(),
                child: RepaintBoundary(
                  child: Semantics(
                    liveRegion: true,
                    child: PregoPopupAlertsNotifications(
                      title: widget.title,
                      message: widget.message,
                      variant: widget.variant,
                      primaryAction: widget.primaryAction,
                      secondaryAction: widget.secondaryAction,
                      onClose: widget.showCloseButton ? _dismiss : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Follows the banner as it animates in or out while the alert is showing,
    // so a banner that appears after presentation never slides under the card.
    return ValueListenableBuilder<double>(
      valueListenable: widget.topBar.bannerHeight,
      builder: (context, bannerHeight, _) => PositionedDirectional(
        top: widget.topBar.baseInset + bannerHeight + PregoSpacing.xl,
        start: PregoSpacing.xl,
        end: PregoSpacing.xl,
        child: alert,
      ),
    );
  }
}

class const _CloseButton({required final VoidCallback onPressed}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      // The swipe-to-dismiss gesture handler above would otherwise merge this
      // button into the alert's own semantics node.
      container: true,
      button: true,
      label: "Close notification",
      child: PregoTappable(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(PregoRadius.full),
        // The padding sits inside the hover and press feedback, so the circle
        // covers the whole 44pt tap target rather than only the glyph.
        containerBuilder: (child) => child,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(PregoSpacing.lg),
          child: Icon(
            TablerRegular.x,
            size: PregoPopupAlertsNotifications._closeIconSize,
            color: context.prego.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
