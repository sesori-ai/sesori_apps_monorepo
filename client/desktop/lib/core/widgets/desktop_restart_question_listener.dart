import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

/// Asks before Sesori restarts into its update when that stops something, for
/// Settings, the title line, the tray and the macOS menu alike.
class const DesktopRestartQuestionListener({
  super.key,
  required final GlobalKey<NavigatorState> navigatorKey,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<DesktopRestartQuestionListener> createState() => _DesktopRestartQuestionListenerState();
}

class _DesktopRestartQuestionListenerState() extends State<DesktopRestartQuestionListener> {
  late final StreamSubscription<RestartImpact?> _questions;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _questions = context.read<BridgeControlCubit>().restartQuestions.listen((impact) => unawaited(_ask(impact)));
  }

  @override
  void dispose() {
    unawaited(_questions.cancel());
    super.dispose();
  }

  Future<void> _ask(RestartImpact? impact) async {
    final control = context.read<BridgeControlCubit>();
    final navigator = widget.navigatorKey.currentContext;
    final update = control.state.updateState;
    // The tray can ask again while the question is still open.
    if (_open || navigator == null || update is! DesktopUpdateReady) return;
    _open = true;
    final loc = navigator.loc;
    final bool? confirmed;
    try {
      confirmed = await showPregoModal<bool>(
        context: navigator,
        title: loc.settingsDesktopRestartSheetTitle,
        width: PregoModalWidth.request,
        builder: (_) => RestartQuestionBody(
          lead: loc.settingsDesktopRestartSheetReady(switch (update.internalBuildNumber) {
            final build? => loc.desktopUpdatesInternalBuildVersion(update.version, build),
            null => update.version,
          }),
          impact: impact,
          after: null,
        ),
      );
    } finally {
      _open = false;
    }
    if (confirmed ?? false) await control.restartToUpdate();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
