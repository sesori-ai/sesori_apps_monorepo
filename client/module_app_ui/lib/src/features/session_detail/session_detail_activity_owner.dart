import "dart:async";

import "package:flutter/widgets.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Carries a containing route's visibility across a nested navigator.
///
/// Hosts without a containing-route scope use the nearest page as their boundary.
class const SessionDetailRouteVisibility({
  super.key,
  required final bool isVisible,
  required super.child,
}) extends InheritedWidget {
  static bool isVisibleOf({required BuildContext context}) =>
      context.dependOnInheritedWidgetOfExactType<SessionDetailRouteVisibility>()?.isVisible ?? true;

  @override
  bool updateShouldNotify(SessionDetailRouteVisibility oldWidget) => isVisible != oldWidget.isVisible;
}

/// Owns visibility, activity analytics and Sesori's funnel analytics for the
/// inherited [SessionDetailCubit].
///
/// The shell constructs and owns the cubit above this widget. The top route
/// identifies the detail kind; the nearest page distinguishes retained details
/// when another detail of the same kind is pushed in the nested navigator.
class const SessionDetailActivityOwner({
  super.key,
  required final RouteSource routeSource,
  required final LifecycleSource lifecycleSource,
  required final ProductAnalyticsService productAnalyticsService,
  required final SesoriFunnelAnalyticsService sesoriFunnelAnalyticsService,
  required final AppRouteDef expectedDetailRoute,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<SessionDetailActivityOwner> createState() => _SessionDetailActivityOwnerState();
}

class _SessionDetailActivityOwnerState() extends State<SessionDetailActivityOwner> {
  SessionActivityAnalyticsListener? _listener;
  SesoriChatFunnelListener? _funnelListener;
  StreamSubscription<AppRouteDef?>? _routeSubscription;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeSubscription ??= widget.routeSource.currentRouteStream.listen((_) => _updateRouteVisibility());
    _updateRouteVisibility();
  }

  void _updateRouteVisibility() {
    final isPageCurrent = ModalRoute.of(context)?.isCurrent ?? false;
    final isContainingRouteVisible = SessionDetailRouteVisibility.isVisibleOf(context: context);
    final isRouteVisible =
        widget.routeSource.currentRoute == widget.expectedDetailRoute && isPageCurrent && isContainingRouteVisible;
    final cubit = context.read<SessionDetailCubit>();
    cubit.setRouteVisible(isVisible: isRouteVisible);
    _funnelListener ??= SesoriChatFunnelListener(
      sessionDetailCubit: cubit,
      funnelService: widget.sesoriFunnelAnalyticsService,
    );
    final listener = _listener;
    if (listener == null) {
      _listener = SessionActivityAnalyticsListener(
        sessionDetailCubit: cubit,
        lifecycleSource: widget.lifecycleSource,
        productAnalyticsService: widget.productAnalyticsService,
        initialRouteVisible: isRouteVisible,
      );
    } else {
      listener.setRouteVisible(isVisible: isRouteVisible);
    }
  }

  @override
  void dispose() {
    final listener = _listener;
    if (listener != null) unawaited(listener.dispose());
    final funnelListener = _funnelListener;
    if (funnelListener != null) unawaited(funnelListener.dispose());
    unawaited(_routeSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
