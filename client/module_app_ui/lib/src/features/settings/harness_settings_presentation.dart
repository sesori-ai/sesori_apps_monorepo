part of "harness_settings_flow_view.dart";

enum _HarnessGroup() {
  needsAttention,
  enabled,
  notInstalled,
  disabled,
}

_HarnessGroup _group({required PluginManagementMetadata plugin, required PluginInstallState? install}) {
  if (install is PluginInstallInProgress) return _HarnessGroup.notInstalled;
  // A stopping harness is winding down, not asking for attention. Group it with
  // disabled harnesses so a toggled-off harness lands where it will settle.
  if (plugin.runtimeState == PluginRuntimeState.disabled || plugin.runtimeState == PluginRuntimeState.stopping) {
    return _HarnessGroup.disabled;
  }
  if (plugin.setup.state == PluginSetupState.runtimeMissing) return _HarnessGroup.notInstalled;
  if (_isBeingChecked(plugin: plugin)) return _HarnessGroup.enabled;
  if (plugin.setup.state == PluginSetupState.ready &&
      (plugin.runtimeState == PluginRuntimeState.dormant ||
          plugin.runtimeState == PluginRuntimeState.starting ||
          plugin.runtimeState == PluginRuntimeState.active)) {
    return _HarnessGroup.enabled;
  }
  return _HarnessGroup.needsAttention;
}

/// The bridge leaves only a disabled harness unchecked, so an enabled one's
/// first check since the bridge started still runs.
bool _isBeingChecked({required PluginManagementMetadata plugin}) =>
    plugin.runtimeState != PluginRuntimeState.disabled && plugin.setup.state == PluginSetupState.notInspected;

String _groupTitle({required BuildContext context, required _HarnessGroup group}) => switch (group) {
  _HarnessGroup.needsAttention => context.loc.harnessesNeedsAttention,
  _HarnessGroup.enabled => context.loc.harnessManagementEnabled,
  _HarnessGroup.notInstalled => context.loc.harnessesNotInstalled,
  _HarnessGroup.disabled => context.loc.harnessesStatusDisabled,
};

bool _canInstall({required PluginManagementMetadata plugin}) =>
    plugin.managementCapabilities.contains(PluginManagementCapability.install) &&
    (plugin.setup.state == PluginSetupState.runtimeMissing || plugin.setup.state == PluginSetupState.unavailable);

bool _showOverviewStatus({required PluginManagementMetadata plugin, required PluginInstallState? install}) {
  if (_group(plugin: plugin, install: install) == _HarnessGroup.disabled) {
    // A disabled harness that isn't installed says so, explaining its
    // unavailable switch.
    return plugin.runtimeState == PluginRuntimeState.stopping || plugin.setup.state == PluginSetupState.runtimeMissing;
  }
  if (install != null || plugin.setup.state != PluginSetupState.ready) return true;
  return plugin.runtimeState != PluginRuntimeState.dormant &&
      (plugin.runtimeState != PluginRuntimeState.active || plugin.workState != PluginManagementWorkState.idle);
}

/// How a status's dot reads beside its words.
enum _StatusTone() {
  /// The harness can take a task now.
  ready,

  /// The harness is on a task.
  working,

  /// An installation runs.
  installing,

  /// The harness can't run until the user acts.
  error,

  /// The harness is too old to run until the user updates it.
  outdated,

  /// Anything else, which the words explain.
  neutral;

  Color dotColor({required PregoColors colors}) => switch (this) {
    _StatusTone.ready || _StatusTone.working => colors.fgSuccessPrimary,
    _StatusTone.installing => colors.fgBrandPrimary,
    _StatusTone.error => colors.fgErrorPrimary,
    _StatusTone.outdated => colors.fgWarningPrimary,
    _StatusTone.neutral => colors.textTertiary,
  };
}

/// The harness's status in words, with its dot's tone. Only a harness that
/// could take a task now is ready.
({String label, _StatusTone tone}) _status({
  required AppLocalizations loc,
  required PluginManagementMetadata plugin,
  required PluginInstallState? install,
}) {
  if (install is PluginInstallInProgress) {
    return (label: loc.harnessesInstallingStatus, tone: _StatusTone.installing);
  }
  return switch (plugin.setup.state) {
    PluginSetupState.runtimeMissing => (label: loc.harnessesNotInstalled, tone: _StatusTone.error),
    PluginSetupState.notInspected => (
      label: _isBeingChecked(plugin: plugin) ? loc.harnessesSetupChecking : loc.harnessesSetupNotInspected,
      tone: _StatusTone.neutral,
    ),
    // The bridge offers no runtime update action; the user updates the harness.
    // The same words as the first setup's row.
    PluginSetupState.runtimeOutdated => (label: loc.sesoriFirstRunOutdated, tone: _StatusTone.outdated),
    PluginSetupState.unavailable => (label: loc.harnessesSetupUnavailable, tone: _StatusTone.neutral),
    // The same words as the signed-out login's row in Accounts.
    PluginSetupState.authenticationRequired => (label: loc.harnessAccountsSignedOut, tone: _StatusTone.neutral),
    PluginSetupState.unknown => (label: loc.harnessesStatusUnknown, tone: _StatusTone.neutral),
    PluginSetupState.ready => switch (plugin.runtimeState) {
      PluginRuntimeState.active => switch (plugin.workState) {
        PluginManagementWorkState.busy => (label: loc.harnessesStatusWorking, tone: _StatusTone.working),
        PluginManagementWorkState.idle => (label: loc.harnessesStatusReady, tone: _StatusTone.ready),
        PluginManagementWorkState.unknown => (label: loc.harnessesStatusUnknown, tone: _StatusTone.neutral),
      },
      // The bridge starts a harness that isn't running as soon as a task needs it.
      PluginRuntimeState.dormant => (label: loc.harnessesStatusReady, tone: _StatusTone.ready),
      PluginRuntimeState.disabled => (label: loc.harnessesStatusDisabled, tone: _StatusTone.neutral),
      PluginRuntimeState.blocked => (label: loc.harnessesStatusBlocked, tone: _StatusTone.neutral),
      PluginRuntimeState.starting => (label: loc.harnessesStatusStarting, tone: _StatusTone.neutral),
      PluginRuntimeState.degraded => (label: loc.harnessesStatusDegraded, tone: _StatusTone.neutral),
      PluginRuntimeState.stopping => (label: loc.harnessesStatusStopping, tone: _StatusTone.neutral),
      PluginRuntimeState.failed => (label: loc.harnessesStatusFailed, tone: _StatusTone.neutral),
      PluginRuntimeState.unknown => (label: loc.harnessesStatusUnknown, tone: _StatusTone.neutral),
    },
  };
}

/// Why a failed harness could not start, when its plugin gave a reason. Null
/// whenever the status line says something other than Failed.
String? _failureReason({required PluginManagementMetadata plugin, required PluginInstallState? install}) =>
    install == null && plugin.setup.state == PluginSetupState.ready && plugin.runtimeState == PluginRuntimeState.failed
    ? plugin.failureReason
    : null;

class const _HarnessStatus({
  required final PluginManagementMetadata plugin,
  required final PluginInstallState? install,
  required final bool overview,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (:label, :tone) = _status(loc: context.loc, plugin: plugin, install: install);
    final color = (install is PluginInstallFailed ? _StatusTone.error : tone).dotColor(colors: context.prego.colors);
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PregoBreathing(
          active: tone == _StatusTone.working,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: PregoSpacing.md),
        Flexible(
          child: Text(overview && install is PluginInstallFailed ? context.loc.harnessesInstallationFailed : label),
        ),
      ],
    );
    // The detail page gives the reason a row of its own.
    if (!overview) return status;
    // The reason fades in under Failed as a second line, and the row eases to
    // its new height so the harnesses below glide rather than jump. The whole
    // reason is on the detail page the row opens.
    final reason = _failureReason(plugin: plugin, install: install);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        status,
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: reason == null
              ? const SizedBox.shrink()
              : Padding(
                  key: ValueKey(reason),
                  padding: const EdgeInsetsDirectional.only(start: 6 + PregoSpacing.md, top: PregoSpacing.xxs),
                  child: Text(reason, maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
        ),
      ],
    );
    if (context.isReducedMotion) return column;
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOutCubic,
      alignment: AlignmentDirectional.topStart,
      child: column,
    );
  }
}

class const _HarnessSwitch({
  required final PluginManagementMetadata plugin,
  required final PluginManagementActionState action,
  required final _HarnessHold? hold,
  required final PluginInstallState? install,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (plugin.runtimeState == PluginRuntimeState.unknown ||
        !plugin.managementCapabilities.contains(PluginManagementCapability.lifecycle)) {
      return const SizedBox.shrink();
    }
    if (action
        case PluginManagementActionInProgress(
          target: PluginManagementActionTargetHarness(:final pluginId),
        )
        when pluginId == plugin.setup.id && install is! PluginInstallInProgress) {
      return Semantics(
        label: context.loc.harnessesUpdatingLabel(plugin.setup.displayName),
        liveRegion: true,
        child: SizedBox(
          key: Key("harness_management_enabled_target_${plugin.setup.id}"),
          width: 64,
          height: 44,
          child: Center(
            child: PregoActivityIndicator(
              key: Key("harness_management_enabled_progress_${plugin.setup.id}"),
              color: null,
            ),
          ),
        ),
      );
    }
    Future<void> setEnabled({required bool enabled}) => enabled
        ? context.read<PluginManagementCubit>().enable(pluginId: plugin.setup.id)
        : context.read<PluginManagementCubit>().disable(pluginId: plugin.setup.id);
    // A harness that isn't installed cannot run, so its switch reads off and
    // waits for the install. The stored setting stays untouched and shows
    // again once the runtime is installed.
    final installed = plugin.setup.state != PluginSetupState.runtimeMissing;
    final hold = this.hold ?? (installed ? null : _HarnessHold.notInstalled);
    final interactive = hold == null;

    // Its own node, so the label and 44px target hold wherever the row sits.
    return Semantics(
      container: true,
      label: context.loc.harnessesEnabledLabel(plugin.setup.displayName),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: Key("harness_management_enabled_target_${plugin.setup.id}"),
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: hold != null
              ? () => _showControlHold(context: context, hold: hold)
              : () => unawaited(setEnabled(enabled: !plugin.runtimeState.isEnabled)),
          child: SizedBox(
            height: 44,
            // Expand the hit target without stretching the 64×28 design-system track.
            child: Center(
              widthFactor: 1,
              child: PregoSwitch(
                key: Key("harness_management_enabled_${plugin.setup.id}"),
                value: installed && plugin.runtimeState.isEnabled,
                onChanged: interactive ? (value) => unawaited(setEnabled(enabled: value)) : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _installPhase({required BuildContext context, required PluginInstallProgress progress}) => switch (progress) {
  PluginInstallProgressDownloading(:final receivedBytes?, totalBytes: final totalBytes?) when totalBytes > 0 =>
    context.loc.harnessManagementInstallDownloadingMegabytesOfTotal(
      _megabytes(bytes: receivedBytes),
      _megabytes(bytes: totalBytes),
    ),
  PluginInstallProgressDownloading(:final receivedBytes?) => context.loc.harnessManagementInstallDownloadingMegabytes(
    _megabytes(bytes: receivedBytes),
  ),
  // An older bridge reports only the percent.
  PluginInstallProgressDownloading(:final percent?) => context.loc.harnessManagementInstallDownloadingPercent(percent),
  PluginInstallProgressDownloading() => context.loc.harnessManagementInstallDownloading,
  PluginInstallProgressVerifying() => context.loc.harnessManagementInstallVerifying,
  PluginInstallProgressExtracting() => context.loc.harnessManagementInstallExtracting,
  PluginInstallProgressFinalizing() => context.loc.harnessManagementInstallFinishing,
  PluginInstallProgressUnknown() => context.loc.harnessManagementInstallInProgress,
};

/// Decimal megabytes, rounded to whole numbers, as download sizes are shown.
int _megabytes({required int bytes}) => (bytes / 1000000).round();

double? _downloadFraction({required PluginInstallProgress progress}) => switch (progress) {
  PluginInstallProgressDownloading(:final receivedBytes?, totalBytes: final totalBytes?) when totalBytes > 0 =>
    (receivedBytes / totalBytes).clamp(0.0, 1.0),
  PluginInstallProgressDownloading(:final percent?) => percent / 100,
  PluginInstallProgressDownloading() ||
  PluginInstallProgressVerifying() ||
  PluginInstallProgressExtracting() ||
  PluginInstallProgressFinalizing() ||
  PluginInstallProgressUnknown() => null,
};
