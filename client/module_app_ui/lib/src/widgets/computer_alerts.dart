import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "computer_menu.dart";

/// Announces news about the account's computers above whatever screen is
/// showing: one newly linked, such as "workstation is now linked", with a
/// Switch action, the one the app left because it was removed, and a check-in
/// change that was not saved.
class const ComputerAlerts({
  super.key,

  /// The navigator whose overlay shows the alert, for a shell that mounts
  /// this above its router. Null where this already sits under a navigator.
  required final GlobalKey<NavigatorState>? navigatorKey,
  required final ComputerSwitchCallback onSwitchComputer,
  required final Widget child,
}) extends StatelessWidget {
  /// Long enough to read a name and decide, unlike the default for a status.
  static const Duration _linkedDuration = Duration(seconds: 8);

  PregoPopupAlertPresenter? _presenter({required BuildContext context}) {
    final key = navigatorKey;
    if (key == null) return PregoPopupAlertPresenter.of(context);
    final overlay = key.currentState?.overlay;
    return overlay == null ? null : PregoPopupAlertPresenter.fromOverlayState(overlay);
  }

  void _showLinked({required BuildContext context, required LinkedComputerAlert alert}) {
    final presenter = _presenter(context: context);
    if (presenter == null) return;
    presenter.show(
      title: context.loc.linkedComputerAlertTitle(alert.name),
      variant: PregoPopupAlertsNotificationsVariant.success,
      duration: _linkedDuration,
      content: PregoPopupAlertContent(
        primaryAction: PregoPopupAlertsNotificationsAction(
          label: context.loc.linkedComputerAlertSwitch,
          onPressed: () {
            presenter.dismiss();
            onSwitchComputer(bridgeId: alert.bridgeId, source: ComputerSwitchSource.alert);
          },
        ),
      ),
    );
  }

  void _showRemoved({required BuildContext context, required RemovedComputerAlert alert}) {
    final loc = context.loc;
    _presenter(context: context)?.show(
      title: switch (alert.name) {
        final name? => loc.computerRemovedAlertTitle(name),
        null => loc.computerRemovedAlertUnnamedTitle,
      },
      variant: PregoPopupAlertsNotificationsVariant.info,
    );
  }

  void _showDroppedCheckIns({required BuildContext context}) => _presenter(context: context)?.show(
    title: context.loc.settingsCheckInsSaveFailed,
    variant: PregoPopupAlertsNotificationsVariant.error,
  );

  @override
  Widget build(BuildContext context) => BlocListener<ComputerAlertCubit, ComputerAlert?>(
    listener: (context, alert) {
      switch (alert) {
        case final LinkedComputerAlert alert:
          _showLinked(context: context, alert: alert);
        case final RemovedComputerAlert alert:
          _showRemoved(context: context, alert: alert);
        case DroppedCheckInsAlert():
          _showDroppedCheckIns(context: context);
        // Signed out: the previous account's Switch must not linger.
        case null:
          _presenter(context: context)?.dismiss();
      }
    },
    child: child,
  );
}
