import "dart:math" as math;

import "package:clock/clock.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "transcript_duration_formatter.dart";
import "transcript_elapsed_time.dart";
import "transcript_motion.dart";

/// The turning sparkle that leads every live row of the transcript. Reduced
/// motion keeps it still.
class const TranscriptLiveSparkle({super.key}) extends StatelessWidget {
  static const double size = 20;

  @override
  Widget build(BuildContext context) =>
      PregoAiLoader(size: size, fillMode: .outline, color: context.prego.colors.textSecondary);
}

/// A live row's label. A primary-text band sweeps across the label in the
/// secondary text colour, so it reads in both themes. Reduced motion keeps the
/// label still in its own colour.
class const TranscriptLiveLabel({super.key, required final Widget label, required final String? semanticLabel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: PregoShimmer(
      appearDelay: Duration.zero,
      baseColor: context.prego.colors.textSecondary,
      highlightColor: context.prego.colors.textPrimary,
      semanticLabel: semanticLabel,
      child: label,
    ),
  );
}

/// The one line every step kind shows, so all of them line up: the status
/// icon, or the live sparkle, centred in a sparkle-sized slot, then the step's
/// bold label and its detail. A one-line row stands as tall as a button at the
/// theme's density, so tappable and inert rows match.
class const TranscriptStepRow({
  /// How many lines the row's words may take.
  final int maxLines = 1,
  super.key,
  required final Widget leading,
  required final String label,
  required final TextSpan? detail,

  /// Shimmers the text; a live row leads with [TranscriptLiveSparkle].
  required final bool live,

  /// Replaces the secondary text colour, such as a failed shell's red line.
  required final Color? color,

  /// After the label, filling the rest of its line, such as a streaming
  /// thought's latest words. One line tall at most, so the row keeps its
  /// height whatever it shows.
  required final Widget? trailing,
}) extends StatelessWidget {
  /// Every label starts with a capital, a raw tool name too. Only the label:
  /// the detail keeps its own case.
  static String capitalize({required String label}) =>
      label.characters.take(1).toUpperCase().string + label.characters.skip(1).string;

  /// Above and below the sparkle-sized line, so a one-line row stands as tall
  /// as a button: its 44 px minimum, adjusted for density as the button
  /// adjusts it.
  static double verticalInset({required BuildContext context}) =>
      (44 + Theme.of(context).visualDensity.baseSizeAdjustment.dy - TranscriptLiveSparkle.size) / 2;

  /// The gap every step widget leaves above and below its row.
  static const double stepGap = 4;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final color = this.color ?? prego.colors.textSecondary;
    final detail = this.detail;
    final trailing = this.trailing;
    final span = TextSpan(
      children: [
        TextSpan(
          text: capitalize(label: label),
          style: prego.textTheme.textSm.bold.copyWith(
            // A settled or live step names itself first; a failed one keeps its colour.
            // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
            color: this.color == null && PregoInteractionScope.of(context) == PregoInteractionMode.pointer
                ? prego.colors.textPrimary
                : color,
          ),
        ),
        if (detail != null) ...[const TextSpan(text: " "), detail],
      ],
    );
    final text = Text.rich(
      span,
      style: prego.textTheme.textSm.regular.copyWith(color: color),
      // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
      strutStyle: PregoInteractionScope.of(context) == PregoInteractionMode.pointer
          ? const StrutStyle(fontSize: 12.5, height: 18 / 12.5, forceStrutHeight: true)
          : null,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
    // The text reads in place, as a settled row's does, so a row that merges
    // its semantics announces the label first.
    final labelLine = live
        ? Semantics(
            label: span.toPlainText(),
            child: TranscriptLiveLabel(label: text, semanticLabel: null),
          )
        : text;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalInset(context: context)),
      child: Row(
        crossAxisAlignment: maxLines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: TranscriptLiveSparkle.size,
            // Beside several lines, the icon centres on the first one at every text size.
            height: maxLines > 1
                ? math.max(
                    TranscriptLiveSparkle.size,
                    MediaQuery.textScalerOf(context).lineHeightOf(style: prego.textTheme.textSm.regular),
                  )
                : TranscriptLiveSparkle.size,
            child: Center(child: leading),
          ),
          SizedBox(width: prego.spacing.md),
          Expanded(
            child: trailing == null
                // Text that fits one line stays centred on the icon, also where it may take more.
                ? ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: TranscriptLiveSparkle.size),
                    child: Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: labelLine),
                  )
                // The label keeps its own width, up to the whole line, and
                // the trailing widget takes what is left.
                : LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                          child: IntrinsicWidth(child: labelLine),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(start: prego.spacing.sm),
                            child: trailing,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The live row at the newest end of the transcript while the session works
/// and no step is live: before the first token and between steps. With a
/// known [sinceMs], the prompt's sent time, it ticks the time since.
///
/// It stands as tall as a step widget, gaps included, so a step that takes
/// over grows in exactly as fast as this row folds away and the transcript
/// holds still.
class const TranscriptWorkingRow({
  super.key,
  required final int? sinceMs,

  /// Around the row, as the reply's card pads its content: with its vertical
  /// part while no reply shows, since the first step's card brings that too.
  required final EdgeInsets padding,
}) extends StatelessWidget {
  /// How tall the row stands with its padding while no reply shows.
  static double heightAsFirstRow({required BuildContext context}) {
    final label = context.prego.textTheme.textSm.regular;
    final labelHeight = MediaQuery.textScalerOf(context).scale(label.fontSize ?? 14) * (label.height ?? 1);
    return math.max(labelHeight, TranscriptLiveSparkle.size) +
        2 * (TranscriptStepRow.stepGap + TranscriptStepRow.verticalInset(context: context) + 4);
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final working = loc.sessionDetailWorking;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final sinceMs = this.sinceMs;
    // Eases when a reply starts showing beside the row, as the reply's card
    // eases in.
    return AnimatedPadding(
      duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
      curve: transcriptMotionCurve,
      padding:
          padding +
          EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap + TranscriptStepRow.verticalInset(context: context)),
      child: Row(
        children: [
          const TranscriptLiveSparkle(),
          SizedBox(width: prego.spacing.md),
          Expanded(
            // The label replaces the ticking text for screen readers, so the
            // time is read as of this build instead of every second.
            child: TranscriptLiveLabel(
              label: _RunningLine(running: working, sinceMs: sinceMs, style: style),
              semanticLabel: sinceMs == null ? working : "$working · ${_elapsed(loc: loc, sinceMs: sinceMs)}",
            ),
          ),
        ],
      ),
    );
  }

  static String _elapsed({required AppLocalizations loc, required int sinceMs}) => TranscriptDurationFormatter.format(
    loc: loc,
    duration: Duration(milliseconds: clock.now().millisecondsSinceEpoch - sinceMs),
  );
}

/// What runs and, with a known [sinceMs], for how long. One line, but large text
/// leaves the words too little room beside the time, so there both wrap.
class const _RunningLine({required final String running, required final int? sinceMs, required final TextStyle style})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sinceMs = this.sinceMs;
    if (context.hasLargeText) {
      return Wrap(
        children: [
          Text(sinceMs == null ? running : "$running · ", style: style),
          if (sinceMs != null) TranscriptElapsedTime(sinceMs: sinceMs, style: style),
        ],
      );
    }
    if (sinceMs == null) return Text(running, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
    return Row(
      mainAxisSize: MainAxisSize.min,
      // In a narrow row the words give way and the time stays whole.
      children: [
        Flexible(
          child: Text("$running · ", style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        TranscriptElapsedTime(sinceMs: sinceMs, style: style),
      ],
    );
  }
}

/// The live row while only sub-agents work: a spinner, as on the composer's
/// sub-agent pill, never the sparkle, since the main agent is not working.
/// With a known [sinceMs], when the earliest running sub-agent started, the
/// first line ticks the time since. The second line always shows, so the row
/// keeps its height as the count or the time changes.
class const TranscriptSubAgentsRow({super.key, required final int count, required final int? sinceMs})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final running = loc.transcriptSubAgentsRunning(count);
    final keepChatting = loc.transcriptSubAgentsKeepChatting;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final sinceMs = this.sinceMs;
    final firstLine = sinceMs == null
        ? running
        : "$running · ${TranscriptWorkingRow._elapsed(loc: loc, sinceMs: sinceMs)}";
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      // The label replaces the ticking text for screen readers, so the time is
      // read as of this build instead of every second.
      child: Semantics(
        label: "$firstLine\n$keepChatting",
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox.square(
              dimension: TranscriptLiveSparkle.size,
              child: PregoActivityIndicator(color: null),
            ),
            SizedBox(width: prego.spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RunningLine(running: running, sinceMs: sinceMs, style: style),
                  Text(
                    keepChatting,
                    style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                    maxLines: context.hasLargeText ? null : 1,
                    overflow: context.hasLargeText ? null : TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The live row once the agent's turn has ended and only commands it left
/// running work: a still terminal glyph, since no agent works, the count and
/// the time since the earliest command started, then up to three commands on
/// a line each. Stop ends every stoppable command shown; while their stops
/// are on the way it spins. The session's own Stop stays for a turn.
class const TranscriptBackgroundCommandsRow({
  super.key,
  required final List<ActiveSessionBackgroundCommand> commands,
  required final int? sinceMs,

  /// Whether every stoppable command shown has a stop on its way.
  required final bool stopping,

  /// Null when no command shown can be stopped here.
  required final VoidCallback? onStop,
}) extends StatelessWidget {
  static const _shownCommands = 3;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final running = loc.transcriptBackgroundCommandsRunning(commands.length);
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final commandStyle = prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary).monospace;
    final sinceMs = this.sinceMs;
    final firstLine = sinceMs == null
        ? running
        : "$running · ${TranscriptWorkingRow._elapsed(loc: loc, sinceMs: sinceMs)}";
    final shown = [
      for (final command in commands.take(_shownCommands)) ?command.command,
    ];
    final onStop = this.onStop;
    final stop = onStop == null
        ? null
        : PregoButtonsSolid(
            label: loc.transcriptBackgroundCommandsStop,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.sm,
            isLoading: stopping,
            onPressed: onStop,
          );
    // Beside large text the button would leave the words too narrow a column.
    final stopsBelow = context.hasLargeText;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: TranscriptLiveSparkle.size,
            child: Icon(TablerRegular.terminal_2, size: 16, color: prego.colors.textSecondary),
          ),
          SizedBox(width: prego.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The label replaces the ticking text for screen readers, so the
                // time is read as of this build instead of every second.
                Semantics(
                  label: [firstLine, ...shown].join("\n"),
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RunningLine(running: running, sinceMs: sinceMs, style: style),
                      for (final text in shown)
                        Text(text, style: commandStyle, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false),
                    ],
                  ),
                ),
                if (stop != null && stopsBelow) ...[SizedBox(height: prego.spacing.sm), stop],
              ],
            ),
          ),
          if (stop != null && !stopsBelow) ...[SizedBox(width: prego.spacing.sm), stop],
        ],
      ),
    );
  }
}
