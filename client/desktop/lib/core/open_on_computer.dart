import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:theme_prego/module_prego.dart";

/// Opens the logs folder, or says that it didn't open.
Future<void> openLogsFolder({required BuildContext context}) => _openOrSay(
  context: context,
  open: context.read<BridgeControlCubit>().openLogs,
  failure: context.loc.desktopLogsOpenFailed,
);

/// Opens System Settings for Full Disk Access through [open], one of
/// [FileAccessCubit]'s two ways, or says that they didn't open.
Future<void> openFileAccessSettings({required BuildContext context, required Future<bool> Function() open}) =>
    _openOrSay(context: context, open: open, failure: context.loc.desktopFileAccessSettingsOpenFailed);

Future<void> _openOrSay({
  required BuildContext context,
  required Future<bool> Function() open,
  required String failure,
}) async {
  // Taken first: the menu or card that asked may be gone by then.
  final alerts = PregoPopupAlertPresenter.of(context);
  if (await open()) return;
  alerts.show(title: failure, variant: PregoPopupAlertsNotificationsVariant.error);
}
