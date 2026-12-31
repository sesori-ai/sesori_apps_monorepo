import "dart:async";
import "dart:ui" as ui;

import "package:clock/clock.dart";
import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../extensions/device_date_format.dart";
import "../../l10n/app_localizations.dart";

/// Asks how long to allow a secret, out of [choices], in a sheet on touch and a
/// dialog under a pointer. Null when the user closed it without choosing.
Future<Duration?> showSecretTimeSheet({required BuildContext context, required List<Duration> choices}) =>
    showPregoModal<Duration>(
      context: context,
      title: context.loc.sesoriSecretTimeTitle,
      builder: (_) => _SecretTimeOptions(choices: choices),
    );

/// [time] in words: "40 minutes", "24 hours", "7 days".
String secretTimeLabel({required Duration time, required AppLocalizations loc}) {
  final minutes = time.inMinutes.remainder(60);
  if (minutes == 0 && time.inHours > 24 && time.inHours % 24 == 0) return loc.sesoriSecretTimeDays(time.inDays);
  return [
    if (time.inHours > 0) loc.sesoriSecretTimeHours(time.inHours),
    if (minutes > 0) loc.sesoriSecretTimeMinutes(minutes),
  ].join(" ");
}

class const _SecretTimeOptions({required final List<Duration> choices}) extends StatefulWidget {
  @override
  State<_SecretTimeOptions> createState() => _SecretTimeOptionsState();
}

class _SecretTimeOptionsState() extends State<_SecretTimeOptions> {
  late Duration _selected = widget.choices.first;

  /// Redraws at each full minute, so the ends move on with the clock: a time
  /// counts from the answer, not from when the sheet opened.
  late Timer _minute;

  Timer _nextMinute() => Timer(
    Duration(seconds: 60 - clock.now().second),
    () => setState(() => _minute = _nextMinute()),
  );

  @override
  void initState() {
    super.initState();
    _minute = _nextMinute();
  }

  @override
  void dispose() {
    _minute.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final now = clock.now();
    void select(Duration? time) {
      if (time != null) setState(() => _selected = time);
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.xl,
        children: [
          RadioGroup<Duration>(
            groupValue: _selected,
            onChanged: select,
            child: PregoGroupedRows(
              children: [
                for (final time in widget.choices)
                  MergeSemantics(
                    child: PregoGroupedRow(
                      iconDot: null,
                      key: Key("sesori-secret-time-${time.inMinutes}"),
                      title: Text(secretTimeLabel(time: time, loc: loc)),
                      subtitle: Text(_untilLabel(until: now.add(time), now: now, loc: loc)),
                      trailing: Radio<Duration>(value: time, activeColor: context.prego.colors.fgBrandPrimary),
                      onTap: () => select(time),
                    ),
                  ),
              ],
            ),
          ),
          PregoButtonsSolid(
            key: const Key("sesori-secret-time-allow"),
            label: loc.sesoriApprovalAllowFor(secretTimeLabel(time: _selected, loc: loc)),
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            labelWraps: true,
            onPressed: () => context.popModal(_selected),
          ),
        ],
      ),
    );
  }
}

/// When a time ends: today, tomorrow, or on a date.
String _untilLabel({required DateTime until, required DateTime now, required AppLocalizations loc}) {
  DateFormat format(String skeleton) =>
      deviceDateFormat(skeleton: skeleton, deviceLocale: ui.PlatformDispatcher.instance.locale);
  final time = format("jm").format(until);
  // Rounded, as a day across a DST change is 23 or 25 hours.
  final days =
      (DateTime(until.year, until.month, until.day).difference(DateTime(now.year, now.month, now.day)).inHours / 24)
          .round();
  return switch (days) {
    <= 0 => loc.sesoriSecretTimeUntilToday(time),
    1 => loc.sesoriSecretTimeUntilTomorrow(time),
    _ => loc.sesoriSecretTimeUntilDay(format("MMMd").format(until), time),
  };
}
