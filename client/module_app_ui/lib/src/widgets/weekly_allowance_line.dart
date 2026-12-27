import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";

/// "Claude Code 62% · Codex 80% left this week": the weekly plan allowance
/// left on each harness that reports one, from the nearest
/// [WeeklyAllowanceCubit]. Grows in from nothing once there is something to
/// show; its tooltip has the reset times.
class const WeeklyAllowanceLine({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final allowances = context.select<WeeklyAllowanceCubit, List<HarnessWeeklyAllowance>>((cubit) => cubit.state);
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220);
    return AnimatedSize(
      duration: duration,
      alignment: AlignmentDirectional.topStart,
      child: AnimatedSwitcher(
        duration: duration,
        child: allowances.isEmpty ? const SizedBox.shrink() : _Line(allowances: allowances),
      ),
    );
  }
}

class const _Line({required final List<HarnessWeeklyAllowance> allowances}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final weekday = context.dateFormatFor(skeleton: "E");
    final details = [
      for (final allowance in allowances)
        switch (allowance.resetsAt) {
          final resetsAt? => loc.weeklyAllowanceDetail(
            allowance.displayName,
            allowance.percentLeft,
            "${weekday.format(resetsAt)} ${context.formatTimeOfDay(resetsAt.millisecondsSinceEpoch)}",
          ),
          null => loc.weeklyAllowanceDetailNoReset(allowance.displayName, allowance.percentLeft),
        },
    ].join("\n");
    return Tooltip(
      key: const Key("weekly-allowance-line"),
      message: details,
      excludeFromSemantics: true,
      child: Semantics(
        label: details,
        excludeSemantics: true,
        child: Text(
          loc.weeklyAllowanceLine(
            [
              for (final allowance in allowances)
                loc.weeklyAllowanceEntry(allowance.displayName, allowance.percentLeft),
            ].join(" · "),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: prego.textTheme.textXs.regular.copyWith(height: 16 / 12, color: prego.colors.textTertiary),
        ),
      ),
    );
  }
}
