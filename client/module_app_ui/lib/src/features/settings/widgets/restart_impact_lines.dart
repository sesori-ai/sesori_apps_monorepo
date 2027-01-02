import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";

/// What a restart stops, one line each, in the restart sheets. A null
/// [impact] is a bridge that couldn't say.
class const RestartImpactLines({
  super.key,
  required final RestartImpact? impact,

  /// A harness didn't say what it runs, so a restart may stop more than
  /// [impact] lists.
  required final bool impactIncomplete,

  /// The files in unsent messages that go with this app. 0 for another
  /// computer's restart, where nobody can tell.
  required final int unsentFileCount,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: PregoSpacing.sm,
    children: [
      for (final (icon, text) in _lines(loc: context.loc)) PregoIconTextLine(icon: icon, iconLabel: null, text: text),
    ],
  );

  List<(IconData, String)> _lines({required AppLocalizations loc}) {
    final impact = this.impact;
    final files = [
      if (unsentFileCount > 0) (TablerRegular.paperclip, loc.restartImpactUnsentFiles(unsentFileCount)),
    ];
    if (impact == null) return [(TablerRegular.eye_off, loc.restartImpactUnknown), ...files];
    return [
      if (impact.commandCount > 0)
        (
          TablerRegular.terminal_2,
          impact.commandNames.isEmpty
              ? loc.restartImpactCommands(impact.commandCount)
              : loc.restartImpactNamedCommands(
                  impact.commandCount,
                  _names(loc: loc, names: impact.commandNames, count: impact.commandCount),
                ),
        ),
      if (impact.subAgentCount > 0)
        (
          TablerRegular.sitemap,
          impact.subAgentsResumable
              ? loc.restartImpactResumableSubAgents(impact.subAgentCount)
              : loc.restartImpactSubAgents(impact.subAgentCount),
        ),
      if (impact.cutOffChatCount > 0) (TablerRegular.messages, loc.restartImpactCutOffChats(impact.cutOffChatCount)),
      if (impact.requestCount > 0) (TablerRegular.message_circle, loc.restartImpactRequests(impact.requestCount)),
      if (impact.secretCount > 0) (TablerRegular.key, loc.restartImpactSecrets(impact.secretCount)),
      if (impact.scheduledJobCount > 0)
        (
          TablerRegular.calendar_event,
          loc.restartImpactScheduledJobs(
            impact.scheduledJobCount,
            _names(loc: loc, names: impact.scheduledJobNames, count: impact.scheduledJobCount),
          ),
        ),
      ...files,
      if (impact.unseenPluginIds.map(PregoBrandLogo.displayNameFor).toList() case final harnesses
          when harnesses.isNotEmpty)
        (
          TablerRegular.eye_off,
          impact.commandCount > 0
              ? loc.restartImpactUnseenToo(_anyOf(loc: loc, names: harnesses))
              : loc.restartImpactUnseen(_anyOf(loc: loc, names: harnesses)),
        ),
      if (impactIncomplete) (TablerRegular.eye_off, loc.restartImpactUnknown),
      // Whether an agent is mid-turn is only sure when seen.
      if (impact.agentTurnRunning || !impactIncomplete)
        (
          TablerRegular.robot,
          impact.agentTurnRunning ? loc.restartImpactAgentsRepeatStep : loc.restartImpactAgentsGoOn,
        ),
    ];
  }

  /// What a running restart stops. [withoutCommands] says it for [agents]
  /// alone, or for nothing at all.
  static String stoppingLabel({
    required AppLocalizations loc,
    required int agents,
    required int commands,
    required String withoutCommands,
  }) => switch ((agents, commands)) {
    (_, 0) => withoutCommands,
    (0, _) => loc.restartStoppingCommands(commands),
    (_, _) => loc.restartStoppingAgentsAndCommands(
      loc.restartStoppingAgentCount(agents),
      loc.restartStoppingCommandCount(commands),
    ),
  };

  /// The one thing to name of what [wait] waits for, such as "npm run dev".
  static String waitLabel({required AppLocalizations loc, required RestartWait wait}) {
    final RestartWait(:impact, :sessionCount, :quietPluginIds, :activityUnavailable) = wait;
    if (impact.commandCount > 0) {
      return impact.commandNames.isEmpty
          ? loc.restartWaitCommands(impact.commandCount)
          : _names(loc: loc, names: impact.commandNames, count: impact.commandCount);
    }
    if (impact.subAgentCount > 0) return loc.restartWaitSubAgents(impact.subAgentCount);
    if (impact.requestCount > 0) return loc.restartWaitRequests(impact.requestCount);
    if (impact.scheduledJobCount > 0) {
      return _names(loc: loc, names: impact.scheduledJobNames, count: impact.scheduledJobCount);
    }
    if (sessionCount > 0) return loc.restartWaitSessions(sessionCount);
    // An activity read that couldn't be established has no harness to name, so
    // it would otherwise render an empty "15 quiet minutes in ". Name the real
    // blocker: the read recovering, not a timed quiet window.
    if (activityUnavailable && quietPluginIds.isEmpty) return loc.restartWaitActivityUnknown;
    return loc.restartWaitQuiet(harnesses(loc: loc, pluginIds: quietPluginIds));
  }

  /// The names of [pluginIds], such as "Cursor and Grok".
  static String harnesses({required AppLocalizations loc, required List<String> pluginIds}) =>
      _names(loc: loc, names: pluginIds.map(PregoBrandLogo.displayNameFor).toList(), count: pluginIds.length);

  /// [names], then how many of [count] they leave out.
  static String _names({required AppLocalizations loc, required List<String> names, required int count}) {
    final more = count - names.length;
    if (more > 0) return loc.restartImpactNamesAndMore(names.join(", "), more);
    return switch (names) {
      [...final first, final last] when first.isNotEmpty => loc.restartImpactNamesAnd(first.join(", "), last),
      _ => names.join(),
    };
  }

  static String _anyOf({required AppLocalizations loc, required List<String> names}) => switch (names) {
    [...final first, final last] when first.isNotEmpty => loc.restartImpactNamesOr(first.join(", "), last),
    _ => names.join(),
  };
}
