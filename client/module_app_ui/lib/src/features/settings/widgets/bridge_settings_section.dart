import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/bridge_update_sheet.dart";
import "../../../widgets/computer_menu.dart";
import "../../session_detail/widgets/yolo_chip.dart";
import "agent_tools_settings_section.dart";
import "computer_settings_entry.dart";
import "desktop_restart_row.dart";
import "host_update_row.dart";
import "settings_section.dart";

/// How far the rows dim while no bridge is connected.
const double _offlineRowsOpacity = 0.4;

/// The computer the app works on, followed by the settings that apply to that
/// computer only, then its agent tools.
class const BridgeSettingsSection({
  super.key,
  required final String title,

  /// A quiet sentence between the computer entry and the settings card, or
  /// null for none.
  required final String? description,

  /// Opens harness management, or null where the surface gives harnesses a
  /// place of their own.
  required final VoidCallback? onOpenHarnesses,

  /// Opens Settings › Secrets, the secrets the computer keeps for agents.
  required final VoidCallback onOpenSecrets,

  /// Switches to a computer picked from the computer entry's menu.
  required final ComputerSwitchCallback onSwitchComputer,

  /// Opens the Computers page from the computer entry's menu.
  required final VoidCallback onManageComputers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<BridgeSettingsCubit>().state;
    // Optional rows wait out a reload or a dropped connection instead of
    // closing and opening again under the finger.
    final (:showPreventSleep, :showReleaseTrack) = switch (state) {
      BridgeSettingsReady(:final preventSleep, :final releaseTrack) => (
        showPreventSleep: preventSleep != null,
        showReleaseTrack: releaseTrack != null,
      ),
      BridgeSettingsLoading(:final reported) ||
      BridgeSettingsDisconnected(:final reported) ||
      BridgeSettingsFailure(:final reported) => (
        showPreventSleep: reported.preventSleep,
        showReleaseTrack: reported.releaseTrack,
      ),
      BridgeSettingsUnsupported() => (showPreventSleep: false, showReleaseTrack: false),
    };
    final offline = state is BridgeSettingsDisconnected;
    final onOpenHarnesses = this.onOpenHarnesses;
    // Keyed, so a row that comes with the loaded settings, such as Internal
    // builds, opens in place instead of snapping in.
    final desktopRestart = context.watch<DesktopRestartOfferCubit>().state;
    final hostUpdate = context.watch<HostUpdateCubit>().state;
    final bridgeRows = <(String, Widget)>[
      // One slot: Desktop's restart offer takes it over the updates row.
      if (desktopRestart is! DesktopRestartOfferHidden)
        ("desktop_restart", DesktopRestartRow(offer: desktopRestart, offline: offline))
      else if (hostUpdate is! HostUpdateHidden)
        ("host_update", HostUpdateRow(state: hostUpdate, offline: offline)),
      if (onOpenHarnesses != null)
        (
          "harnesses",
          PregoGroupedRow(
            iconDot: null,
            icon: TablerRegular.plug,
            title: Text(context.loc.settingsHarnessesTitle),
            trailing: const Icon(TablerRegular.chevron_right),
            onTap: offline ? null : onOpenHarnesses,
          ),
        ),
      (
        "secrets",
        PregoGroupedRow(
          iconDot: null,
          key: const Key("bridge-settings-secrets"),
          icon: TablerRegular.key,
          title: Text(context.loc.settingsSecretsTitle),
          trailing: const Icon(TablerRegular.chevron_right),
          onTap: offline ? null : onOpenSecrets,
        ),
      ),
      ("yolo", const _YoloSettingsRow()),
      if (showPreventSleep) ("prevent_sleep", const _PreventSleepSettingsRow()),
      if (showReleaseTrack) ("release_track", const _ReleaseTrackSettingsRow()),
    ];
    // Offline, one line above the group says why every row, Harnesses
    // included, is dimmed and disabled, in place of the rows each saying it.
    // A restart banner already says why, so the line stays out then.
    final restarting = context.select(
      (ConnectionOverlayCubit cubit) => cubit.state is ConnectionOverlayBridgeRestarting,
    );
    final description = offline && !restarting ? context.loc.settingsBridgeOffline : this.description;
    return SettingsSection(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ComputerSettingsEntry(onSwitchComputer: onSwitchComputer, onManageComputers: onManageComputers),
          if (description != null) ...[
            Text(
              description,
              style: context.prego.textTheme.textXs.regular.copyWith(color: context.prego.colors.textTertiary),
            ),
            const SizedBox(height: PregoSpacing.md),
          ],
          PregoGroupedRows(
            children: [
              PregoAnimatedList<(String, Widget)>(
                items: bridgeRows,
                itemKey: (row) => ValueKey(row.$1),
                itemBuilder: (context, index, row) => PregoGroupedRowPosition(
                  isLast: index == bridgeRows.length - 1,
                  child: Opacity(opacity: offline ? _offlineRowsOpacity : 1, child: row.$2),
                ),
              ),
            ],
          ),
          const AgentToolsSettingsSection(),
        ],
      ),
    );
  }
}

class const _YoloSettingsRow() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<BridgeSettingsCubit>().state;
    final ready = state is BridgeSettingsReady ? state : null;
    final interactive =
        ready != null &&
        ready.yoloMutation is! YoloMutationInProgress &&
        ready.yoloMutation is! YoloMutationUncertain &&
        ready.yoloMutation is! YoloMutationUnsupported &&
        ready.releaseTrack?.mutation is! ReleaseTrackMutationInProgress &&
        ready.preventSleep?.mutation is! PreventSleepMutationInProgress;
    final bridgeOutdated = switch (state) {
      BridgeSettingsReady(yoloMutation: YoloMutationUnsupported()) || BridgeSettingsUnsupported() => true,
      BridgeSettingsReady() ||
      BridgeSettingsLoading() ||
      BridgeSettingsDisconnected() ||
      BridgeSettingsFailure() => false,
    };

    void toggle({required bool enabled}) {
      final current = ready;
      if (current == null || !interactive) return;
      unawaited(context.read<BridgeSettingsCubit>().updateYolo(enabled: enabled, expectedState: current));
    }

    return MergeSemantics(
      child: PregoGroupedRow(
        iconDot: null,
        key: const Key("yolo_setting"),
        icon: YoloChip.icon,
        title: Text(context.loc.settingsYoloTitle),
        subtitle: Text(_yoloDescription(context: context, state: state)),
        trailing: switch (state) {
          BridgeSettingsLoading() ||
          BridgeSettingsReady(yoloMutation: YoloMutationInProgress()) => const PregoActivityIndicator(color: null),
          BridgeSettingsReady(yoloMutation: YoloMutationUnsupported()) ||
          BridgeSettingsUnsupported() => const BridgeUpdateRowTrailing(),
          BridgeSettingsFailure() || BridgeSettingsReady(yoloMutation: YoloMutationUncertain()) => IconButton(
            key: const Key("yolo_retry"),
            tooltip: context.loc.settingsYoloRetry,
            onPressed: context.read<BridgeSettingsCubit>().refresh,
            icon: const Icon(TablerRegular.refresh),
          ),
          BridgeSettingsReady(:final yoloEnabled) => PregoSwitch(
            key: const Key("yolo_switch"),
            value: yoloEnabled,
            onChanged: interactive ? (enabled) => toggle(enabled: enabled) : null,
          ),
          BridgeSettingsDisconnected() => null,
        },
        onTap: bridgeOutdated
            ? () => unawaited(showBridgeUpdateSheet(context: context))
            : !interactive
            ? null
            : () => toggle(enabled: !ready.yoloEnabled),
      ),
    );
  }
}

/// Whether the bridge keeps its computer awake. Shown only for a bridge that
/// reports the setting; it waits out a reload or a dropped connection like the
/// rows above it.
class const _PreventSleepSettingsRow() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<BridgeSettingsCubit>().state;
    final ready = state is BridgeSettingsReady ? state : null;
    final preventSleep = ready?.preventSleep;
    final interactive =
        ready != null &&
        ready.yoloMutation is! YoloMutationInProgress &&
        ready.releaseTrack?.mutation is! ReleaseTrackMutationInProgress &&
        switch (preventSleep?.mutation) {
          PreventSleepMutationIdle() || PreventSleepMutationFailed() => true,
          PreventSleepMutationInProgress() || PreventSleepMutationUncertain() || null => false,
        };

    void toggle({required bool enabled}) {
      if (ready == null || !interactive) return;
      unawaited(context.read<BridgeSettingsCubit>().updatePreventSleep(enabled: enabled, expectedState: ready));
    }

    return MergeSemantics(
      child: PregoGroupedRow(
        iconDot: null,
        key: const Key("prevent_sleep_setting"),
        icon: TablerRegular.coffee,
        title: Text(context.loc.settingsPreventSleepTitle),
        subtitle: Text(switch (preventSleep) {
          PreventSleepSettings(mutation: PreventSleepMutationUncertain()) => context.loc.settingsPreventSleepUncertain,
          PreventSleepSettings(mutation: PreventSleepMutationFailed()) => context.loc.settingsPreventSleepUpdateFailed,
          PreventSleepSettings(status: PreventSleepStatus.failed, mutation: PreventSleepMutationIdle()) =>
            context.loc.settingsPreventSleepNotHeld,
          PreventSleepSettings(mutation: PreventSleepMutationIdle() || PreventSleepMutationInProgress()) ||
          null => context.loc.settingsPreventSleepDescription,
        }),
        trailing: switch (state) {
          BridgeSettingsLoading() ||
          BridgeSettingsReady(
            preventSleep: PreventSleepSettings(mutation: PreventSleepMutationInProgress()),
          ) => PregoActivityIndicator(color: context.prego.colors.fgBrandPrimary),
          BridgeSettingsReady(
            preventSleep: PreventSleepSettings(
              :final enabled,
              mutation: PreventSleepMutationIdle() || PreventSleepMutationFailed(),
            ),
          ) =>
            PregoSwitch(
              key: const Key("prevent_sleep_switch"),
              value: enabled,
              onChanged: interactive ? (enabled) => toggle(enabled: enabled) : null,
            ),
          BridgeSettingsFailure() ||
          BridgeSettingsReady(
            preventSleep: PreventSleepSettings(mutation: PreventSleepMutationUncertain()),
          ) => IconButton(
            key: const Key("prevent_sleep_retry"),
            tooltip: context.loc.settingsPreventSleepRetry,
            onPressed: context.read<BridgeSettingsCubit>().refresh,
            icon: const Icon(TablerRegular.refresh),
          ),
          // Leaving: the bridge no longer reports the setting.
          BridgeSettingsReady(preventSleep: null) ||
          BridgeSettingsDisconnected() ||
          BridgeSettingsUnsupported() => null,
        },
        onTap: switch (preventSleep) {
          PreventSleepSettings(:final enabled) when interactive => () => toggle(enabled: !enabled),
          _ => null,
        },
      ),
    );
  }
}

/// Whether the bridge's auto-updater also takes internal pre-releases. Shown
/// only for a bridge that updates itself and reports its track; it waits out a
/// reload or a dropped connection like the rows above it.
class const _ReleaseTrackSettingsRow() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<BridgeSettingsCubit>().state;
    final ready = state is BridgeSettingsReady ? state : null;
    final releaseTrack = ready?.releaseTrack;
    final interactive =
        ready != null &&
        ready.yoloMutation is! YoloMutationInProgress &&
        ready.preventSleep?.mutation is! PreventSleepMutationInProgress &&
        switch (releaseTrack?.mutation) {
          ReleaseTrackMutationIdle() || ReleaseTrackMutationFailed() => true,
          ReleaseTrackMutationInProgress() || ReleaseTrackMutationUncertain() || null => false,
        };

    void toggle({required bool internalBuilds}) {
      if (ready == null || !interactive) return;
      unawaited(
        context.read<BridgeSettingsCubit>().updateReleaseTrack(internalBuilds: internalBuilds, expectedState: ready),
      );
    }

    return MergeSemantics(
      child: PregoGroupedRow(
        iconDot: null,
        key: const Key("release_track_setting"),
        icon: TablerRegular.flask,
        title: Text(context.loc.settingsReleaseTrackTitle),
        subtitle: Text(switch (releaseTrack?.mutation) {
          ReleaseTrackMutationUncertain() => context.loc.settingsReleaseTrackUncertain,
          ReleaseTrackMutationFailed() => context.loc.settingsReleaseTrackUpdateFailed,
          ReleaseTrackMutationIdle() ||
          ReleaseTrackMutationInProgress() ||
          null => context.loc.settingsReleaseTrackDescription,
        }),
        trailing: switch (state) {
          BridgeSettingsLoading() ||
          BridgeSettingsReady(
            releaseTrack: ReleaseTrackSettings(mutation: ReleaseTrackMutationInProgress()),
          ) => PregoActivityIndicator(color: context.prego.colors.fgBrandPrimary),
          BridgeSettingsReady(
            releaseTrack: ReleaseTrackSettings(
              :final internalBuilds,
              mutation: ReleaseTrackMutationIdle() || ReleaseTrackMutationFailed(),
            ),
          ) =>
            PregoSwitch(
              key: const Key("release_track_switch"),
              value: internalBuilds,
              onChanged: interactive ? (internalBuilds) => toggle(internalBuilds: internalBuilds) : null,
            ),
          BridgeSettingsFailure() ||
          BridgeSettingsReady(
            releaseTrack: ReleaseTrackSettings(mutation: ReleaseTrackMutationUncertain()),
          ) => IconButton(
            key: const Key("release_track_retry"),
            tooltip: context.loc.settingsReleaseTrackRetry,
            onPressed: context.read<BridgeSettingsCubit>().refresh,
            icon: const Icon(TablerRegular.refresh),
          ),
          // Leaving: the bridge no longer reports a track.
          BridgeSettingsReady(releaseTrack: null) ||
          BridgeSettingsDisconnected() ||
          BridgeSettingsUnsupported() => null,
        },
        onTap: switch (releaseTrack) {
          ReleaseTrackSettings(:final internalBuilds) when interactive => () => toggle(internalBuilds: !internalBuilds),
          _ => null,
        },
      ),
    );
  }
}

String _yoloDescription({required BuildContext context, required BridgeSettingsState state}) {
  return switch (state) {
    BridgeSettingsUnsupported() ||
    BridgeSettingsReady(yoloMutation: YoloMutationUnsupported()) => context.loc.settingsYoloUnsupported,
    BridgeSettingsFailure() => context.loc.settingsYoloLoadFailed,
    BridgeSettingsReady(yoloMutation: YoloMutationUncertain()) => context.loc.settingsYoloUncertain,
    BridgeSettingsReady(yoloMutation: YoloMutationFailed()) => context.loc.settingsYoloUpdateFailed,
    BridgeSettingsLoading() ||
    BridgeSettingsReady() ||
    BridgeSettingsDisconnected() => context.loc.settingsYoloDescription,
  };
}
