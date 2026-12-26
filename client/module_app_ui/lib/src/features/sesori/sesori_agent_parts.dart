import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/chat_link.dart";
import "../../widgets/markdown_styles.dart";
import "../../widgets/sesori_logo.dart";
import "duty_schedule_formatter.dart";

/// The orchestrator's name wherever it stands beside its agents.
const sesoriName = "Sesori";

/// What an agent, or Sesori, is doing: "idle", "working · 2 sub-tasks".
String sesoriActivityText({required AppLocalizations loc, required SesoriAgentActivity activity}) => switch (activity) {
  SesoriAgentIdle() => loc.sesoriAgentIdle,
  SesoriAgentWorking(backgroundTasks: 0) => loc.sesoriAgentWorking,
  SesoriAgentWorking(:final backgroundTasks) =>
    "${loc.sesoriAgentWorking} · ${loc.sesoriAgentSubTasks(backgroundTasks)}",
  SesoriAgentAwaitingInput() => loc.sesoriAgentAwaitingInput,
};

/// An agent's state: retired, paused with its reason, or what it is doing.
String sesoriAgentStateText({
  required AppLocalizations loc,
  required SesoriAgentSummary agent,
  required SesoriAgentActivity activity,
}) => switch ((agent.retiredAt, agent.pause)) {
  (_?, _) => loc.sesoriAgentRetired,
  (null, final pause?) => switch (pause.pausedBy) {
    SesoriAgentPausedBy.user => loc.sesoriAgentPausedByYou,
    SesoriAgentPausedBy.sesori => loc.sesoriAgentPausedBySesori(pause.reason),
    SesoriAgentPausedBy.self => loc.sesoriAgentPausedByItself(pause.reason),
    SesoriAgentPausedBy.unknown => loc.sesoriAgentPaused(pause.reason),
  },
  (null, null) => sesoriActivityText(loc: loc, activity: activity),
};

/// How often [duty] fires, in a line: "Every day at 9:00 AM", "Checks every
/// 15 min", with the duty's zone when its times are not this device's.
String sesoriDutyCadenceText({required AppLocalizations loc, required SesoriCalendarDuty duty}) =>
    switch (duty.cadence) {
      SesoriDutyCadenceScheduled(:final schedule, :final timeZone) => DutyScheduleFormatter(
        loc: loc,
        now: DateTime.now,
      ).dutySchedule(schedule: schedule, timeZone: timeZone, nextDueAt: duty.nextDueAt),
      SesoriDutyCadenceScript(:final everyMinutes) => loc.sesoriDutyChecksEvery(everyMinutes),
      SesoriDutyCadenceUnknown() => loc.scheduledTaskNewerApp,
    };

/// How often a duty fires, in a word: "daily", "once"; null when this app
/// does not know its cadence.
String? sesoriDutyCadenceShort({required AppLocalizations loc, required SesoriDutyCadence cadence}) =>
    switch (cadence) {
      SesoriDutyCadenceScheduled(:final schedule) => switch (schedule) {
        TaskScheduleOnce() => loc.sesoriCadenceOnce,
        TaskScheduleDaily() => loc.sesoriCadenceDaily,
        TaskScheduleWeekdays() => loc.sesoriCadenceWeekdays,
        TaskScheduleWeekly() => loc.sesoriCadenceWeekly,
        TaskScheduleEveryHours(:final hours) => loc.sesoriCadenceEveryHours(hours),
        TaskScheduleUnknown() => null,
      },
      SesoriDutyCadenceScript(:final everyMinutes) => loc.sesoriDutyChecksEvery(everyMinutes),
      SesoriDutyCadenceUnknown() => null,
    };

/// A duty row's subtitle: [text], then the duty's projects as tags when it has
/// any.
class const SesoriDutySubtitle({super.key, required final String text, required final SesoriCalendarDuty duty})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text),
        if (duty.projects.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: PregoSpacing.xs),
            child: Wrap(
              spacing: PregoSpacing.xs,
              runSpacing: PregoSpacing.xs,
              children: [
                for (final project in duty.projects)
                  PregoTag(
                    icon: TablerRegular.folder,
                    label: hostPathBasename(path: project),
                    accent: null,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// When something happens, short: the time alone today, else the weekday and
/// time within a week, else the date and time.
String sesoriWhenText({required BuildContext context, required int ms}) {
  final at = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  // UTC dates count whole days even across a daylight saving change.
  final days = DateTime.utc(at.year, at.month, at.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  final time = context.formatTimeOfDay(ms);
  if (days == 0) return time;
  if (days > 0 && days < 7) return "${context.dateFormatFor(skeleton: "E").format(at)} $time";
  return "${context.dateFormatFor(skeleton: "MMMd").format(at)} $time";
}

/// A name's first two letters in a small circle, as an agent's avatar.
class const SesoriAgentInitials({super.key, required final String name}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final initials = name.characters.take(2).toString().toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        // Light rows are white, as is the light bgSurface4.
        decoration: BoxDecoration(
          color: prego.colors.brightness == .light ? prego.colors.bgSurface1 : prego.colors.bgSurface4,
          shape: BoxShape.circle,
        ),
        child: Text(initials, style: prego.textTheme.textXs.bold.copyWith(color: prego.colors.textSecondary)),
      ),
    );
  }
}

/// Sesori's own mark at an agent avatar's size, so the orchestrator's row can't
/// be mistaken for an agent whose name starts the same way. The logo's shadow
/// paints past the 32-point box, as it does around the full-size logo.
class const SesoriAgentMark({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox.square(
      dimension: 32,
      child: OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        alignment: Alignment.topCenter,
        child: SesoriLogo(squareSize: 32),
      ),
    ),
  );
}

/// Markdown an agent wrote, such as a skill, in the chat's styles. Links and
/// images stay inert: the page has nowhere to open them.
class const SesoriAgentMarkdown({
  super.key,
  required final String data,
  required final ExternalLinkOpener openExternalLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoReadableSelectionArea(
    child: MarkdownBody(
      data: data,
      imageBuilder: (_, _, _) => const SizedBox.shrink(),
      styleSheet: buildChatMessageMarkdownStyleSheet(prego: context.prego),
      builders: {
        "a": ChatLinkMarkdownBuilder(
          onTapLink: buildMarkdownLinkTapHandler(context: context, openExternalLink: openExternalLink),
        ),
      },
    ),
  );
}

/// Fades a page's content in when it first shows, so it does not pop in
/// where the spinner was.
class const SesoriSliverFadeIn({super.key, required final Widget sliver}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
    builder: (context, opacity, child) => SliverOpacity(opacity: opacity, sliver: child),
    child: sliver,
  );
}
