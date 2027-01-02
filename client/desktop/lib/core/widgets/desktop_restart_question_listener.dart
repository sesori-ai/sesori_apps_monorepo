import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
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
  late final StreamSubscription<DesktopRestartQuestion> _questions;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _questions = context.read<BridgeControlCubit>().restartQuestions.listen((question) => unawaited(_ask(question)));
  }

  @override
  void dispose() {
    unawaited(_questions.cancel());
    super.dispose();
  }

  Future<void> _ask(DesktopRestartQuestion question) async {
    final control = context.read<BridgeControlCubit>();
    final navigator = widget.navigatorKey.currentContext;
    final update = control.state.updateState;
    // The tray can ask again while the question is still open.
    if (_open || navigator == null || update is! DesktopUpdateReady) return;
    _open = true;
    final RestartChoice? choice;
    try {
      choice = await showPregoModal<RestartChoice>(
        context: navigator,
        title: navigator.loc.settingsDesktopRestartSheetTitle,
        width: PregoModalWidth.request,
        builder: (_) => _RestartQuestion(question: question, update: update),
      );
    } finally {
      _open = false;
    }
    switch (choice) {
      case RestartChoice.now:
        await control.restartToUpdate(stoppingCommandCount: question.impact?.commandCount ?? 0);
      case RestartChoice.whenIdle:
        if (!control.restartWhenIdle()) _sayFailed(text: (loc) => loc.bridgeDisconnectedTitle);
      case RestartChoice.cancelScheduled:
        if (!control.cancelScheduledRestart()) _sayFailed(text: (loc) => loc.settingsDesktopRestartCancelFailed);
      case null:
    }
  }

  /// The bridge went between the question and the click.
  void _sayFailed({required String Function(AppLocalizations loc) text}) {
    final navigator = widget.navigatorKey.currentContext;
    final overlay = widget.navigatorKey.currentState?.overlay;
    if (navigator == null || overlay == null) return;
    PregoPopupAlertPresenter.fromOverlayState(
      overlay,
    ).show(title: text(navigator.loc), variant: PregoPopupAlertsNotificationsVariant.error);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Follows a waiting restart, which another client can schedule or cancel.
class const _RestartQuestion({required final DesktopRestartQuestion question, required final DesktopUpdateReady update})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final (:impact, :impactIncomplete, :unsentFileCount, :whenIdle) = question;
    final version = switch (update.internalBuildNumber) {
      final build? => loc.desktopUpdatesInternalBuildVersion(update.version, build),
      null => update.version,
    };
    final offer = context.select((BridgeControlCubit control) => control.state.controlStatus.updateOffer);
    // The offer clears for two distinct reasons: the update genuinely withdrew,
    // or the helper's control socket dropped while Desktop still holds the
    // verified update (markHelperDisconnected resets the offer but not the
    // separately tracked local update state). The latter can still install
    // locally, so tell them apart by whether a verified update remains.
    final updateStillReady = context.select(
      (BridgeControlCubit control) => control.state.updateState is DesktopUpdateReady,
    );
    final (String? lead, bool scheduled, bool busy) = switch (offer) {
      DesktopUpdateOfferRestartWhenIdle(:final waitingFor) => (
        // Desktop's own bridge comes with it, so it always waits this way.
        RestartChoiceBody.waitingLead(loc: loc, version: version, waitingFor: waitingFor, lossAware: true),
        true,
        false,
      ),
      DesktopUpdateOfferReady() => (loc.settingsDesktopRestartSheetReady(version), false, false),
      // Helper gone but the update is still verified locally: keep the ask and
      // Restart now live so a disconnected helper can't block the local install.
      DesktopUpdateOfferNone() when updateStillReady => (loc.settingsDesktopRestartSheetReady(version), false, false),
      // The update withdrew: keep the sheet open so nothing jumps, but drop the
      // stale ask and leave only Cancel live to dismiss it.
      DesktopUpdateOfferNone() => (null, false, true),
    };
    return RestartChoiceBody(
      lead: lead,
      impact: impact,
      impactIncomplete: impactIncomplete,
      unsentFileCount: unsentFileCount,
      scheduled: scheduled,
      busy: busy,
      // A cleared offer has no connected helper to watch for idle.
      whenIdle: offer is DesktopUpdateOfferNone ? const WhenIdleRestart.notOffered() : whenIdle,
    );
  }
}
