import "dart:async";

import "package:flutter/widgets.dart";

/// Pushes [route] onto [navigator], over the page of [context], so that one
/// system back closes only [route].
///
/// The page's route mirrors [route] in its local history, so Android's back
/// closes it whichever navigator receives the event first.
Future<void> pushTransientRoute({
  required BuildContext context,
  required NavigatorState navigator,
  required TransitionRoute<void> route,
}) {
  final sourceRoute = ModalRoute.of(context);
  if (sourceRoute == null) throw StateError("A transient route requires a source route");
  var shouldDismissWithHistory = true;
  final historyEntry = LocalHistoryEntry(
    impliesAppBarDismissal: false,
    onRemove: () {
      if (shouldDismissWithHistory && route.isCurrent) navigator.pop();
    },
  );
  // ignore: no_slop_linter/avoid_raw_go_router, a transient route carries in-memory content that cannot be represented in a URL
  final result = navigator.push<void>(route);
  sourceRoute.addLocalHistoryEntry(historyEntry);
  // Hold the mirror entry until the exit transition finishes, not just until
  // the route is popped. Android's back gesture can deliver a second pop right
  // after the one that dismissed it; while the entry is still there the page
  // absorbs it instead of closing too.
  unawaited(
    route.completed.whenComplete(() {
      shouldDismissWithHistory = false;
      // The transition also completes when the whole navigator is torn down,
      // where the page is already gone and has nothing left to update.
      if (sourceRoute.isActive) historyEntry.remove();
    }),
  );
  return result;
}
