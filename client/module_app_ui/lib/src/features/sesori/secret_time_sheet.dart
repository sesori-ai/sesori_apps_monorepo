import "dart:ui" as ui;

import "package:clock/clock.dart";
import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../extensions/device_date_format.dart";
import "../../l10n/app_localizations.dart";
import "../../widgets/choice_row.dart";
import "../../widgets/minute_builder.dart";

/// Asks how long to allow a secret, out of [choices], in a sheet on touch and a
/// dialog under a pointer. [covers] says above them what the time is for. With
/// a [latestEnd] the user can also pick another end up to then. Null when the
/// user closed it without choosing.
Future<Duration?> showSecretTimeSheet({
  required BuildContext context,
  required List<Duration> choices,
  required String? covers,
  required DateTime? latestEnd,
}) => showPregoModal<Duration>(
  context: context,
  title: context.loc.sesoriSecretTimeTitle,
  builder: (_) => _SecretTimeOptions(choices: choices, covers: covers, latestEnd: latestEnd),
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

class const _SecretTimeOptions({
  required final List<Duration> choices,
  required final String? covers,
  required final DateTime? latestEnd,
}) extends StatefulWidget {
  @override
  State<_SecretTimeOptions> createState() => _SecretTimeOptionsState();
}

class _SecretTimeOptionsState() extends State<_SecretTimeOptions> {
  late Duration _selected = widget.choices.first;

  /// The end the user picked instead of one of the choices.
  DateTime? _end;

  void _select(Duration time) => setState(() {
    _selected = time;
    _end = null;
  });

  void _allow() {
    final time = _end?.difference(clock.now()) ?? _selected;
    // The picked end passed while the sheet stood open: back to the choice.
    if (time.inSeconds < 1) return setState(() => _end = null);
    context.popModal(time);
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final covers = widget.covers;
    final latestEnd = widget.latestEnd;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.xl,
        children: [
          if (covers != null)
            Text(covers, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
          // The ends move on with the clock: a time counts from the answer, not
          // from when the sheet opened.
          MinuteBuilder(
            builder: ({required context, required now}) {
              final end = switch (_end) {
                final end? when end.isAfter(now) => end,
                _ => null,
              };
              return PregoGroupedRows(
                children: [
                  for (final time in widget.choices)
                    ChoiceRow(
                      key: Key("sesori-secret-time-${time.inMinutes}"),
                      title: secretTimeLabel(time: time, loc: loc),
                      subtitle: Text(secretUntilLabel(until: now.add(time), now: now, loc: loc)),
                      selected: end == null && time == _selected,
                      action: null,
                      busy: false,
                      onTap: () => _select(time),
                    ),
                  if (latestEnd != null && latestEnd.isAfter(now.add(const Duration(minutes: 5))))
                    PregoDateTimeField(
                      key: const Key("sesori-secret-time-another-end"),
                      icon: null,
                      label: loc.sesoriSecretTimeAnotherEnd,
                      valueLabel: end == null
                          ? loc.sesoriSecretTimePickEnd
                          : secretUntilLabel(until: end, now: now, loc: loc),
                      value: end ?? now.add(_selected),
                      mode: PregoDateTimeFieldMode.dateAndTime,
                      minimum: now,
                      maximum: latestEnd,
                      onChanged: (picked) => setState(() => _end = picked.isAfter(latestEnd) ? latestEnd : picked),
                    ),
                ],
              );
            },
          ),
          PregoButtonsSolid(
            key: const Key("sesori-secret-time-allow"),
            label: _end == null
                ? loc.sesoriApprovalAllowFor(secretTimeLabel(time: _selected, loc: loc))
                : loc.sesoriSecretTimeAllowUntilThen,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            labelWraps: true,
            onPressed: _allow,
          ),
        ],
      ),
    );
  }
}

/// When a time ends: today, tomorrow, or on a date.
String secretUntilLabel({required DateTime until, required DateTime now, required AppLocalizations loc}) {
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
