import "dart:async";
import "dart:ui" as ui;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../extensions/device_date_format.dart";
import "../../l10n/app_localizations.dart";

/// Gives a waiting Inbox row its menu, on a long-press or a secondary click:
/// Mark as unread for a read item, then the times to be reminded of it. A
/// bridge that keeps no read state can do neither, so its rows get no menu.
class const SesoriInboxItemMenu({
  super.key,
  required final InboxOpenItem item,
  required final bool tracksRead,
  required final Widget child,
}) extends StatelessWidget {
  static const double _menuWidth = 260;

  @override
  Widget build(BuildContext context) {
    if (!tracksRead) return child;
    return PregoContextMenu(
      anchorRect: null,
      menuWidth: _menuWidth,
      spotlight: PregoMenuSpotlight.listRow,
      onOpenChanged: null,
      entriesBuilder: ({required byLongPress}) => _entries(context: context),
      builder: (context, _) => child,
    );
  }

  List<PregoMenuEntry> _entries({required BuildContext context}) {
    final loc = context.loc;
    final cubit = context.read<InboxCubit>();
    // Taken while the row is up: the menu outlives a row another device
    // settles while it is open, and the cubit then turns the tap away.
    final presenter = PregoPopupAlertPresenter.of(context);
    final now = DateTime.now();
    final time = _format(skeleton: "jm");
    return [
      // A snoozed item comes back unread anyway.
      if (item.readAt != null && item.snoozedUntil == null)
        PregoMenuItem(
          key: const Key("sesori-inbox-mark-unread"),
          leadingIcon: TablerRegular.mail,
          title: loc.sesoriInboxMarkUnread,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => _send(
            loc: loc,
            presenter: presenter,
            change: cubit.markUnread(item: item),
          ),
        ),
      PregoMenuLabel(text: loc.sesoriInboxRemindMe),
      for (final choice in InboxSnoozeChoice.values)
        PregoMenuItem(
          key: Key("sesori-inbox-snooze-${choice.name}"),
          leadingIcon: switch (choice) {
            InboxSnoozeChoice.inAnHour => TablerRegular.clock,
            InboxSnoozeChoice.tomorrow => TablerRegular.sun,
            InboxSnoozeChoice.nextWeek => TablerRegular.calendar,
          },
          title: switch (choice) {
            InboxSnoozeChoice.inAnHour => loc.sesoriInboxRemindInAnHour,
            InboxSnoozeChoice.tomorrow => loc.sesoriInboxRemindTomorrow,
            InboxSnoozeChoice.nextWeek => loc.sesoriInboxRemindNextWeek,
          },
          subtitle: switch (choice) {
            InboxSnoozeChoice.nextWeek =>
              "${_format(skeleton: "E").format(choice.until(now: now))} "
                  "${time.format(choice.until(now: now))}",
            InboxSnoozeChoice.inAnHour || InboxSnoozeChoice.tomorrow => time.format(choice.until(now: now)),
          },
          isSelected: false,
          shortcutLabel: null,
          onTap: () => _send(
            loc: loc,
            presenter: presenter,
            change: cubit.snooze(item: item, choice: choice),
          ),
        ),
    ];
  }

  /// Answers a change that was not made: the row shows as before.
  void _send({
    required AppLocalizations loc,
    required PregoPopupAlertPresenter presenter,
    required Future<InboxItemChangeResult> change,
  }) {
    unawaited(
      change.then((result) {
        final message = switch (result) {
          InboxItemChangeResult.sent => null,
          InboxItemChangeResult.failed => loc.sesoriInboxItemChangeFailed,
          InboxItemChangeResult.busy => loc.sesoriInboxItemChangeBusy,
          InboxItemChangeResult.gone => loc.sesoriInboxItemGone,
        };
        if (message != null) presenter.show(title: message, variant: PregoPopupAlertsNotificationsVariant.error);
      }),
    );
  }
}

/// When a snoozed item comes back: at a time today, tomorrow, on a weekday
/// this week, or on a date.
String sesoriInboxBackLabel({required int snoozedUntil, required DateTime now, required AppLocalizations loc}) {
  final until = DateTime.fromMillisecondsSinceEpoch(snoozedUntil);
  final time = _format(skeleton: "jm").format(until);
  // Rounded, as a day across a DST change is 23 or 25 hours.
  final days =
      (DateTime(until.year, until.month, until.day).difference(DateTime(now.year, now.month, now.day)).inHours / 24)
          .round();
  return switch (days) {
    <= 0 => loc.sesoriInboxBackToday(time),
    1 => loc.sesoriInboxBackTomorrow(time),
    < 7 => loc.sesoriInboxBackOn(_format(skeleton: "E").format(until), time),
    _ => loc.sesoriInboxBackOn(_format(skeleton: "MMMd").format(until), time),
  };
}

DateFormat _format({required String skeleton}) =>
    deviceDateFormat(skeleton: skeleton, deviceLocale: ui.PlatformDispatcher.instance.locale);
