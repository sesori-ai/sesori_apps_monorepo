import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "delete_account_sheet.dart";
import "widgets/account_row.dart";
import "widgets/settings_section.dart";
import "widgets/settings_window_page.dart";

/// Vertical inset between the nav bar and the first card.
const double _contentTopPadding = 10.0;

/// Shared account profile view.
///
/// The product shell injects the complete logout workflow. Mobile preserves
/// its notification/analytics cleanup through `SettingsCubit.logout`, while
/// desktop supplies its supervised-helper-aware logout orchestrator. The shell
/// also provides the [DeleteAccountCubit].
class const ProfileView({
  super.key,
  required final AuthUser? account,
  required final SettingsPageChrome chrome,
  required final Future<bool> Function() logout,

  /// Apple's own sign-in sheet, where the platform has one.
  required final AppleSheetLauncher? showAppleSheet,
}) extends StatefulWidget {
  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState() extends State<ProfileView> {
  /// Set from the confirmed Log out tap until logout fails or the screen
  /// leaves. Logout clears the session while this screen is still visible, so
  /// the screen keeps the account captured here, and the analytics row its
  /// last state, instead of changing under the user.
  ({AuthUser? account, ProductAnalyticsState analytics})? _loggingOut;

  bool get _isLoggingOut => _loggingOut != null;

  Future<void> _logout() async {
    if (_isLoggingOut) return;
    // One stray tap must not sign the user out, so logging out asks first.
    final confirmed = await showPregoModal<bool>(
      context: context,
      title: context.loc.settingsLogoutConfirmTitle,
      builder: (_) => const _LogoutConfirmation(),
    );
    if (!mounted || confirmed != true || _isLoggingOut) return;
    setState(
      () => _loggingOut = (
        account: widget.account,
        analytics: context.read<ProductAnalyticsPreferenceCubit>().state,
      ),
    );

    final bool succeeded;
    try {
      succeeded = await widget.logout();
    } on Object catch (error, stackTrace) {
      loge("Settings logout strategy failed", error, stackTrace);
      if (!mounted) return;
      setState(() => _loggingOut = null);
      _showLogoutFailure();
      return;
    }

    // A successful logout leaves this screen; it stays as it is until then.
    if (succeeded || !mounted) return;
    setState(() => _loggingOut = null);
    _showLogoutFailure();
  }

  void _showAlreadyLoggingOut() {
    PregoPopupAlertPresenter.of(context).show(
      title: context.loc.settingsLogoutInProgress,
      variant: PregoPopupAlertsNotificationsVariant.info,
    );
  }

  void _showLogoutFailure() {
    PregoPopupAlertPresenter.of(context).show(
      title: context.loc.connectErrorUnknown,
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final account = switch (_loggingOut) {
      (:final account, analytics: _) => account,
      null => widget.account,
    };
    // Nothing to tap before the server says it can delete the account.
    final canDelete = context.select((DeleteAccountCubit cubit) => cubit.state is! DeleteAccountUnavailable);

    return SettingsChromePage(
      chrome: widget.chrome,
      onRefresh: null,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PregoSpacing.xl,
              vertical: _contentTopPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (account != null) ...[
                  PregoGroupedRows(
                    children: [AccountRow(account: account, onTap: null)],
                  ),
                  const SizedBox(height: PregoSpacing.xl),
                ],
                SettingsSection(
                  title: loc.settingsSectionAnalytics,
                  // Always tracks the cubit, so a failed logout shows its current state.
                  child: BlocBuilder<ProductAnalyticsPreferenceCubit, ProductAnalyticsState>(
                    builder: (_, state) => _ProductAnalyticsPreferenceRow(
                      state: switch (_loggingOut) {
                        (account: _, :final analytics) => analytics,
                        null => state,
                      },
                      blocked: _isLoggingOut,
                    ),
                  ),
                ),
                const SizedBox(height: PregoSpacing.xl),
                _AccountActions(
                  children: [
                    PregoGroupedRow(
                      iconDot: null,
                      icon: TablerRegular.logout,
                      title: Text(loc.settingsLogout),
                      trailing: _isLoggingOut
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: PregoActivityIndicator(color: null),
                            )
                          : null,
                      onTap: _isLoggingOut ? _showAlreadyLoggingOut : () => unawaited(_logout()),
                    ),
                    if (account != null && canDelete)
                      DeleteAccountRow(
                        account: account,
                        showAppleSheet: widget.showAppleSheet,
                        onBlockedTap: _isLoggingOut ? _showAlreadyLoggingOut : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.paddingOf(context).bottom + PregoSpacing.xl),
        ),
      ],
    );
  }
}

/// Log out and Delete account. The second row can arrive late, once the server
/// has answered, and the card then grows to it.
class const _AccountActions({required final List<Widget> children}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = PregoGroupedRows(children: children);
    // Under reduced motion no wrapper at all: a zero-length AnimatedSize would
    // re-dirty itself mid-layout.
    if (context.isReducedMotion) return rows;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: AlignmentDirectional.topStart,
      child: rows,
    );
  }
}

/// The log-out question's body: what logging out means, then Cancel and a
/// destructive Log out. Pops `true` only for Log out.
class const _LogoutConfirmation() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            loc.settingsLogoutConfirmMessage,
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
          const SizedBox(height: PregoSpacing.x2l),
          PregoSheetActions(
            secondary: PregoButtonsSolid(
              key: const Key("logout_confirm_cancel"),
              label: loc.settingsLogoutConfirmCancel,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => context.pop(false),
            ),
            primary: PregoButtonsSolid(
              key: const Key("logout_confirm_action"),
              label: loc.settingsLogout,
              hierarchy: PregoButtonsSolidHierarchy.primary,
              type: PregoButtonsSolidType.destructive,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => context.pop(true),
            ),
          ),
        ],
      ),
    );
  }
}

class const _ProductAnalyticsPreferenceRow({
  required final ProductAnalyticsState state,
  required final bool blocked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final preference = state.displayedPreference;
    final isBusy =
        state.synchronization is ProductAnalyticsSynchronizationInProgress ||
        state.synchronization is ProductAnalyticsDisableRequestInProgress ||
        state.synchronization is ProductAnalyticsEnableRequestInProgress;
    final status = switch (state.synchronization) {
      ProductAnalyticsSynchronizationInProgress() || ProductAnalyticsNotSynchronized() => (
        text: loc.settingsBasicUsageAnalyticsLoading,
        isFailure: false,
      ),
      ProductAnalyticsDisableRequestInProgress() || ProductAnalyticsEnableRequestInProgress() => (
        text: loc.settingsBasicUsageAnalyticsSaving,
        isFailure: false,
      ),
      ProductAnalyticsDisablePending() || ProductAnalyticsEnablePending() || ProductAnalyticsDisableRetryRequired() => (
        text: loc.settingsBasicUsageAnalyticsSyncFailed,
        isFailure: true,
      ),
      ProductAnalyticsSynchronizationFailed() => (
        text: preference == null
            ? loc.settingsBasicUsageAnalyticsLoadFailed
            : loc.settingsBasicUsageAnalyticsSyncFailed,
        isFailure: true,
      ),
      ProductAnalyticsSynchronized() => null,
    };
    final hasFailure = status?.isFailure ?? false;
    final canToggle = preference != null && !isBusy;

    // A tap that cannot change the preference says why instead of doing
    // nothing. While signing out the row also keeps its look.
    String? unavailableNotice() {
      if (blocked) return loc.settingsBasicUsageAnalyticsSigningOut;
      if (canToggle) return null;
      return switch (state.synchronization) {
        ProductAnalyticsDisableRequestInProgress() ||
        ProductAnalyticsEnableRequestInProgress() => loc.settingsBasicUsageAnalyticsSavingNotice,
        ProductAnalyticsSynchronizationInProgress() ||
        ProductAnalyticsNotSynchronized() ||
        ProductAnalyticsSynchronized() => loc.settingsBasicUsageAnalyticsLoadingNotice,
        ProductAnalyticsDisablePending() ||
        ProductAnalyticsEnablePending() ||
        ProductAnalyticsDisableRetryRequired() ||
        ProductAnalyticsSynchronizationFailed() => loc.settingsBasicUsageAnalyticsLoadFailedNotice,
      };
    }

    void showNotice({required String notice}) {
      PregoPopupAlertPresenter.of(context).show(
        title: notice,
        variant: PregoPopupAlertsNotificationsVariant.info,
      );
    }

    void toggle({required bool enabled}) {
      final notice = unavailableNotice();
      if (notice != null) {
        showNotice(notice: notice);
        return;
      }
      unawaited(context.read<ProductAnalyticsPreferenceCubit>().setEnabled(enabled: enabled));
    }

    // Loading and saving keep the disabled switch; its taps reach the row.
    final preferenceSwitch = PregoSwitch(
      value: preference == ProductAnalyticsPreference.enabled,
      onChanged: canToggle || blocked ? (enabled) => toggle(enabled: enabled) : null,
    );
    final retryButton = PregoButtonsSolid.iconOnly(
      key: const Key("analytics_preference_retry"),
      semanticLabel: loc.settingsBasicUsageAnalyticsRetry,
      hierarchy: PregoButtonsSolidHierarchy.link,
      size: PregoButtonsSolidSize.sm,
      leadingIcon: TablerRegular.refresh,
      onPressed: blocked
          ? () => showNotice(notice: loc.settingsBasicUsageAnalyticsSigningOut)
          : () => unawaited(context.read<ProductAnalyticsPreferenceCubit>().refresh()),
    );
    final Widget trailing;
    if (!hasFailure) {
      trailing = preferenceSwitch;
    } else if (preference == null) {
      trailing = retryButton;
    } else {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.xs,
        children: [retryButton, preferenceSwitch],
      );
    }

    final row = PregoGroupedRow(
      iconDot: null,
      icon: TablerRegular.chart_bar,
      title: Text(loc.settingsBasicUsageAnalyticsTitle),
      subtitle: _ProductAnalyticsPreferenceSubtitle(
        status: status?.text,
        statusIsFailure: hasFailure,
      ),
      trailing: trailing,
      onTap: () => toggle(enabled: preference != ProductAnalyticsPreference.enabled),
    );
    return PregoGroupedRows(
      children: [hasFailure ? row : MergeSemantics(child: row)],
    );
  }
}

class const _ProductAnalyticsPreferenceSubtitle({
  required final String? status,
  required final bool statusIsFailure,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final subtitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.loc.settingsBasicUsageAnalyticsDescription),
        if (status != null) ...[
          const SizedBox(height: PregoSpacing.xs),
          Text(
            status,
            style: statusIsFailure
                ? context.prego.textTheme.textXs.medium.copyWith(
                    color: context.prego.colors.textErrorPrimary,
                  )
                : null,
          ),
        ],
      ],
    );
    // The status line grows and shrinks the card instead of jumping the rows
    // below it. Under reduced motion no wrapper at all: a zero-length
    // AnimatedSize would re-dirty itself mid-layout.
    if (context.isReducedMotion) return subtitle;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: AlignmentDirectional.topStart,
      child: subtitle,
    );
  }
}
