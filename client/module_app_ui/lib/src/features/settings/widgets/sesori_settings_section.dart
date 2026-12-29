import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../sesori/sesori_ai_sheet.dart";
import "settings_section.dart";

/// The open Sesori profile's settings on the Settings landing page: the AI
/// Sesori runs on, and the Check-ins, Skills and MCP servers pages. Shows nothing while no
/// profile is open.
class const SesoriSettingsSection({
  super.key,
  required final VoidCallback onOpenCheckIns,
  required final VoidCallback onOpenSkills,
  required final VoidCallback onOpenMcpServers,

  /// The AI state and write queue of agent `agentId`, the one its agent page
  /// shares.
  required final SesoriAiWrites Function({required String agentId}) aiWritesOf,

  /// Lists the models harness `pluginId` offers in project `projectId`, as
  /// the composer's picker lists them, or null when they cannot load.
  required final Future<List<ProviderInfo>?> Function({required String projectId, required String pluginId}) loadModels,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final valueStyle = prego.textTheme.textMd.regular.copyWith(color: prego.colors.textTertiary);
    switch (context.watch<SesoriSettingsCubit>().state) {
      case SesoriSettingsClosed():
        return const SizedBox.shrink();
      case SesoriSettingsOpen(
        :final profileName,
        :final pluginId,
        :final ai,
        :final checkIns,
        :final supportsAddedMcpServers,
      ):
        final checkInsValue = switch (checkIns) {
          SesoriCheckInsLoaded(:final settings) => checkInsSummary(loc: loc, settings: settings),
          SesoriCheckInsLoading() || SesoriCheckInsLoadFailed() => null,
        };
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
          child: SettingsSection(
            title: loc.settingsSesoriSection(profileName),
            child: PregoGroupedRows(
              children: [
                switch (ai) {
                  SesoriSettingsAiReady(:final agentId) => _SesoriAiRow(
                    // Another profile's Sesori has its own state and queue.
                    key: ValueKey(agentId),
                    ai: ai,
                    pluginId: pluginId,
                    writes: aiWritesOf(agentId: agentId),
                    loadModels: loadModels,
                  ),
                  SesoriSettingsAiOlderBridge() => _aiRow(
                    context: context,
                    value: PregoBrandLogo.displayNameFor(pluginId),
                    onTap: () => _refuse(context: context, title: loc.sesoriAiOlderBridge),
                  ),
                  SesoriSettingsAiMissing() => _aiRow(
                    context: context,
                    value: PregoBrandLogo.displayNameFor(pluginId),
                    onTap: () => _refuse(context: context, title: loc.settingsSesoriAiLoadFailed),
                  ),
                },
                PregoGroupedRow(
                  iconDot: null,
                  key: const Key("sesori-settings-check-ins"),
                  icon: TablerRegular.clock,
                  title: Text(loc.settingsCheckInsTitle),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: PregoSpacing.xl,
                    children: [
                      if (checkInsValue != null) Text(checkInsValue, style: valueStyle),
                      const Icon(TablerRegular.chevron_right),
                    ],
                  ),
                  onTap: onOpenCheckIns,
                ),
                PregoGroupedRow(
                  iconDot: null,
                  key: const Key("sesori-settings-skills"),
                  icon: TablerRegular.school,
                  title: Text(loc.settingsSkillsTitle),
                  trailing: const Icon(TablerRegular.chevron_right),
                  onTap: onOpenSkills,
                ),
                PregoGroupedRow(
                  iconDot: null,
                  key: const Key("sesori-settings-mcp-servers"),
                  icon: TablerRegular.plug,
                  title: Text(loc.settingsMcpServersTitle),
                  subtitle: supportsAddedMcpServers ? null : Text(loc.settingsMcpServersOlderBridge),
                  trailing: supportsAddedMcpServers ? const Icon(TablerRegular.chevron_right) : null,
                  onTap: supportsAddedMcpServers
                      ? onOpenMcpServers
                      : () => _refuse(context: context, title: loc.settingsMcpServersOlderBridge),
                ),
              ],
            ),
          ),
        );
    }
  }
}

/// The height of the Sesori's AI row, on touch and pointer alike.
const double _aiRowHeight = 52;

/// The Sesori's AI row: its name, then [value], which gives way first.
Widget _aiRow({required BuildContext context, required String value, required VoidCallback onTap}) {
  final prego = context.prego;
  return PregoGroupedRow(
    iconDot: null,
    key: const Key("sesori-settings-ai"),
    // The touch row's height on desktop too: the row opens a sheet.
    minHeight: _aiRowHeight,
    icon: TablerRegular.cpu,
    // The value sits in the title's row, so it gives way first: the name
    // stays whole and a long value ends in an ellipsis.
    title: Row(
      spacing: PregoSpacing.xl,
      children: [
        Text(context.loc.settingsSesoriAi),
        Expanded(
          child: Text(
            value,
            style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textTertiary),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
    trailing: const Icon(TablerRegular.chevron_right),
    onTap: onTap,
  );
}

void _refuse({required BuildContext context, required String title}) =>
    PregoPopupAlertPresenter.of(context).show(title: title, variant: PregoPopupAlertsNotificationsVariant.error);

/// The Sesori's AI row while the bridge can change it: it reads what Sesori
/// runs on from [writes], which Sesori's agent page shares, and follows it.
class const _SesoriAiRow({
  super.key,
  required final SesoriSettingsAiReady ai,
  required final String pluginId,
  required final SesoriAiWrites writes,
  required final Future<List<ProviderInfo>?> Function({required String projectId, required String pluginId}) loadModels,
}) extends StatefulWidget {
  @override
  State<_SesoriAiRow> createState() => _SesoriAiRowState();
}

class _SesoriAiRowState() extends State<_SesoriAiRow> {
  late final StreamSubscription<SesoriAiShown> _changes;

  /// The added accounts Sesori can run on, by harness, which name its account.
  Map<String, List<HarnessAccountSummary>> _accounts = const {};

  /// Set from a tap until the sheet it opened is dismissed, so a tap
  /// meanwhile opens no second sheet.
  bool _aiShowing = false;

  @override
  void initState() {
    super.initState();
    _changes = widget.writes.changes.listen((_) => setState(() {}));
    unawaited(_load());
  }

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }

  Future<void> _load() async {
    final (_, accounts) = await (widget.writes.reload(), context.read<SesoriSettingsCubit>().loadAccounts()).wait;
    if (mounted) setState(() => _accounts = accounts);
  }

  /// Opens the AI sheet once what Sesori runs on is read, or says it could
  /// not be read. Nothing shows once Settings is no longer on top.
  Future<void> _openAi() async {
    if (_aiShowing) return;
    _aiShowing = true;
    try {
      final presenter = PregoPopupAlertPresenter.of(context);
      final loc = context.loc;
      final cubit = context.read<SesoriSettingsCubit>();
      final writes = widget.writes;
      final ai = widget.ai;
      final (_, accounts) = await (
        writes.shown == null ? writes.reload() : Future<void>.value(),
        cubit.loadAccounts(),
      ).wait;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      setState(() => _accounts = accounts);
      final shown = writes.shown;
      if (shown == null) {
        return presenter.show(
          title: loc.settingsSesoriAiLoadFailed,
          variant: PregoPopupAlertsNotificationsVariant.error,
        );
      }
      await showSesoriAiSheet(
        context: context,
        name: loc.settingsAppName,
        harnesses: ai.harnesses,
        opened: shown,
        busy: cubit.orchestratorBusy(),
        loadModels: ({required pluginId}) => widget.loadModels(projectId: ai.projectId, pluginId: pluginId),
        accountsOf: ({required pluginId}) => accounts[pluginId] ?? const [],
        canSwitch: ai.harnesses.isNotEmpty,
        writes: writes,
      );
    } finally {
      _aiShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) => _aiRow(
    context: context,
    // `Claude Code · Opus 5.5 · High`, or only the harness until it is read.
    value: sesoriAiText(
      loc: context.loc,
      pluginId: widget.pluginId,
      ai: widget.writes.shown,
      account: switch (widget.writes.shown?.current) {
        (:final pluginId, :final accountId, model: _) =>
          _accounts[pluginId]?.where((account) => account.id == accountId).firstOrNull,
        null => null,
      },
    ),
    onTap: () => unawaited(_openAi()),
  );
}

/// "Every 2 hours", or "Off" when no check-in may run.
String checkInsSummary({required AppLocalizations loc, required CheckInSettings settings}) =>
    settings.dailyCheckInCap == 0
    ? loc.settingsCheckInsOff
    : loc.settingsCheckInsEverySummary(checkInsInterval(loc: loc, minutes: settings.cadenceMinutes));

/// "30 min", "2 hours".
String checkInsInterval({required AppLocalizations loc, required int minutes}) =>
    minutes % 60 == 0 ? loc.settingsCheckInsHours(minutes ~/ 60) : loc.settingsCheckInsMinutes(minutes);
