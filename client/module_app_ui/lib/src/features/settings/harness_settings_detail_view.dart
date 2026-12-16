part of "harness_settings_flow_view.dart";

/// A URL-selected harness; never substitutes another registered identity.
class const HarnessSettingsDetailView({
  super.key,
  required final String pluginId,
  required final HarnessSettingsChrome chrome,
  required final VoidCallback onBack,
  required final VoidCallback onClose,
  required final Widget? connectionBanner,
  required final VoidCallback onShowMcp,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<PluginManagementCubit>();
    final state = cubit.state;
    final plugin = state is PluginManagementReady
        ? state.response.plugins.where((plugin) => plugin.setup.id == pluginId).firstOrNull
        : null;
    final content = SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          PregoSpacing.xl,
          _contentTopPadding,
          PregoSpacing.xl,
          PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state is PluginManagementReady) _HarnessErrors(state: state),
            if (plugin != null && state is PluginManagementReady)
              _HarnessActionFeedback(
                state: state,
                target: PluginManagementActionTarget.harness(pluginId: pluginId),
                groupForceReview: true,
              ),
            if (plugin != null && state is PluginManagementReady)
              _HarnessControlCard(
                plugin: plugin,
                action: state.harnessActions[pluginId] ?? const PluginManagementActionState.idle(),
                blocked: state.harnessControlsBlocked(pluginId: pluginId),
                globalActionBlocked: state.globalAction.blocksControls,
                authentication: state.authentication,
                authenticationTarget: state.authenticationTarget,
                install: state.installs[pluginId],
              ),
            if (plugin == null)
              switch (state) {
                PluginManagementLoading() => const _LoadingView(),
                PluginManagementUnsupported() => const _UnsupportedView(),
                PluginManagementFailure() => const _FailureView(),
                PluginManagementReady() => Text(context.loc.harnessManagementNotFound),
              }
            else if (_offersHarnessMcp(plugin: plugin))
              Padding(
                padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xl),
                child: PregoGroupedRows(
                  color: context.prego.colors.bgSurface2,
                  children: [
                    PregoGroupedRow(
                      iconDot: null,
                      icon: TablerRegular.plug,
                      title: Text(context.loc.mcpTitle),
                      trailing: const Icon(TablerRegular.chevron_right, size: PregoIconSize.sm),
                      onTap: onShowMcp,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    return switch (chrome) {
      // The window names the harness in its identity row and owns the close
      // button, so the page keeps only its way back to the list.
      HarnessSettingsChrome.window => SettingsWindowPage(
        onRefresh: cubit.refresh,
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: PregoSpacing.md),
            sliver: SliverToBoxAdapter(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PregoButtonsSolid(
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  leadingIcon: TablerRegular.chevron_left,
                  hierarchy: PregoButtonsSolidHierarchy.tertiary,
                  size: PregoButtonsSolidSize.sm,
                  onPressed: onBack,
                ),
              ),
            ),
          ),
          content,
        ],
      ),
      HarnessSettingsChrome.modal || HarnessSettingsChrome.pushed => PregoGlassScaffold(
        title: plugin?.setup.displayName ?? context.loc.settingsHarnessesTitle,
        titleMode: PregoTopNavigationTitleMode.inline,
        automaticallyImplyLeading: false,
        onBack: onBack,
        onRefresh: cubit.refresh,
        banner: connectionBanner,
        actions: [
          if (chrome == HarnessSettingsChrome.modal)
            PregoButtonsIconGlass(icon: TablerRegular.x, semanticLabel: context.loc.settingsClose, onPressed: onClose),
        ],
        slivers: [content],
        titleKeptSuffix: null,
      ),
    };
  }
}

class const _HarnessControlCard({
  required final PluginManagementMetadata plugin,
  required final PluginManagementActionState action,
  required final bool blocked,
  required final bool globalActionBlocked,
  required final PluginAuthenticationPresentationState authentication,
  required final PluginAuthenticationTarget? authenticationTarget,

  /// This harness' in-flight installation or retained failure.
  required final PluginInstallState? install,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final pluginId = plugin.setup.id;
    final capabilities = plugin.managementCapabilities;
    final supportsLifecycle = capabilities.contains(PluginManagementCapability.lifecycle);
    final showSetupRefresh =
        capabilities.contains(PluginManagementCapability.setupRefresh) &&
        plugin.setup.state != PluginSetupState.runtimeMissing;
    final supportsIdleTimeout = capabilities.contains(PluginManagementCapability.idleTimeout);
    final showExternal = !supportsLifecycle && !capabilities.contains(PluginManagementCapability.unknown);
    final setupReady = plugin.setup.state == PluginSetupState.ready;
    final runtimeVersion = plugin.setup.runtimeVersion;
    final enabled = plugin.runtimeState.isEnabled;
    final showOperational = setupReady && enabled;
    final showWork = showOperational && plugin.workState != PluginManagementWorkState.unknown;
    // The advertised capability is authoritative; unavailable does not imply an update.
    final showInstall = _canInstall(plugin: plugin);
    final showRestart = showOperational && supportsLifecycle;
    final showTimeout = showOperational && supportsIdleTimeout;
    final supportsAuthentication = capabilities.contains(PluginManagementCapability.authentication);
    final showAuthentication = supportsAuthentication && plugin.setup.state == PluginSetupState.authenticationRequired;
    // A bridge that leaves accounts undeclared, or declares a newer kind, shows none.
    final accountsSupport = plugin.accountsSupport == HarnessAccountsSupport.unknown ? null : plugin.accountsSupport;
    final showAccounts = accountsSupport != null;
    final authenticationForThisHarness = switch (authentication) {
      PluginAuthenticationPresentationStarting(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationChallenge(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationBrowserOpening(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationBrowserWaiting(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationBrowserFinalizing(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationBrowserLaunchFailedState(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationCodeRetry(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationCodeSubmitting(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationCodeSubmitted(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationCancelling(pluginId: final targetPluginId) ||
      PluginAuthenticationPresentationCancellingUncertain(pluginId: final targetPluginId) => targetPluginId == pluginId,
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationSucceeded() ||
      PluginAuthenticationPresentationCancelled() ||
      PluginAuthenticationPresentationFailed() => false,
    };
    final authenticationStarting = switch (authentication) {
      PluginAuthenticationPresentationStarting(pluginId: final targetPluginId) => targetPluginId == pluginId,
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationChallenge() ||
      PluginAuthenticationPresentationBrowserOpening() ||
      PluginAuthenticationPresentationBrowserWaiting() ||
      PluginAuthenticationPresentationBrowserFinalizing() ||
      PluginAuthenticationPresentationBrowserLaunchFailedState() ||
      PluginAuthenticationPresentationCodeRetry() ||
      PluginAuthenticationPresentationCodeSubmitting() ||
      PluginAuthenticationPresentationCodeSubmitted() ||
      PluginAuthenticationPresentationCancelling() ||
      PluginAuthenticationPresentationCancellingUncertain() ||
      PluginAuthenticationPresentationSucceeded() ||
      PluginAuthenticationPresentationCancelled() ||
      PluginAuthenticationPresentationFailed() => false,
    };
    final authenticationActive = switch (authentication) {
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationSucceeded() ||
      PluginAuthenticationPresentationCancelled() ||
      PluginAuthenticationPresentationFailed() => false,
      PluginAuthenticationPresentationStarting() ||
      PluginAuthenticationPresentationChallenge() ||
      PluginAuthenticationPresentationBrowserOpening() ||
      PluginAuthenticationPresentationBrowserWaiting() ||
      PluginAuthenticationPresentationBrowserFinalizing() ||
      PluginAuthenticationPresentationBrowserLaunchFailedState() ||
      PluginAuthenticationPresentationCodeRetry() ||
      PluginAuthenticationPresentationCodeSubmitting() ||
      PluginAuthenticationPresentationCodeSubmitted() ||
      PluginAuthenticationPresentationCancelling() ||
      PluginAuthenticationPresentationCancellingUncertain() => true,
    };
    // What holds a sign-in or another control back, so a tap that cannot
    // start one says why.
    final busyHold = globalActionBlocked || action.blocksControls
        ? _HarnessHold.actionRunning
        : install is PluginInstallInProgress
        ? _HarnessHold.installing
        : null;
    final loginHold = authenticationActive && !authenticationForThisHarness ? _HarnessHold.signInOpen : busyHold;
    final accountHold = authenticationActive
        ? _HarnessHold.signInOpen
        : busyHold ?? (setupReady ? null : _HarnessHold.notReady);
    final controlHold = busyHold ?? (authenticationForThisHarness ? _HarnessHold.signInOpen : null);
    final failureReason = _failureReason(plugin: plugin, install: install);
    // A specific start failure reason replaces the generic console hint.
    final actionHint = failureReason == null ? plugin.actionHint ?? plugin.setup.actionHint : null;
    // The service reports an install as in-flight from the moment its command
    // is issued until the bridge's terminal event, so this covers the window
    // before the first progress event without borrowing the generic action
    // spinner (which any harness action would trigger).

    final rows = <(String, Widget)>[
      (
        "identity",
        PregoGroupedRow(
          iconDot: null,
          key: Key("harness_management_identity_$pluginId"),
          minHeight: 52,
          verticalPadding: PregoSpacing.xs,
          title: Row(
            children: [
              PregoBrandLogo(pluginId: pluginId, color: context.prego.colors.textTertiary),
              const SizedBox(width: PregoSpacing.md),
              Expanded(child: Text(plugin.setup.displayName)),
            ],
          ),
          trailing: _HarnessSwitch(plugin: plugin, action: action, install: install, blocked: blocked),
        ),
      ),
      (
        "status",
        _FactRow(
          title: loc.harnessesStatusLabel,
          value: _HarnessStatus(plugin: plugin, install: install, overview: false),
        ),
      ),
      if (failureReason != null)
        (
          "failure_reason",
          PregoGroupedRow(
            iconDot: null,
            key: Key("harness_management_failure_reason_$pluginId"),
            title: Text(failureReason),
          ),
        ),
      if (runtimeVersion != null) ("version", _FactRow(title: loc.harnessesVersionLabel, value: Text(runtimeVersion))),
      if (showWork)
        (
          "activity",
          _FactRow(
            title: loc.harnessesActivityLabel,
            value: Text(_workStatus(context: context, state: plugin.workState)),
          ),
        ),
      if (actionHint != null)
        (
          "action_hint",
          PregoGroupedRow(
            iconDot: null,
            key: Key("harness_management_action_hint_$pluginId"),
            title: PregoInlineCodeText(text: actionHint),
          ),
        ),
      if (showExternal)
        (
          "external",
          PregoGroupedRow(
            iconDot: null,
            key: Key("harness_management_external_$pluginId"),
            icon: TablerRegular.info_circle,
            title: Text(loc.harnessManagementExternalTitle),
            subtitle: Text(loc.harnessManagementExternalDescription),
          ),
        ),
      if (showAuthentication)
        (
          "authentication",
          PregoGroupedRow(
            iconDot: null,
            key: Key("harness_authentication_$pluginId"),
            icon: TablerRegular.login,
            title: Text(
              // With accounts listed, the open sign-in names the login it continues.
              authenticationForThisHarness && showAccounts
                  ? _continueSignInTitle(context: context, accounts: plugin.accounts, target: authenticationTarget)
                  : plugin.authenticationState == PluginAuthenticationState.inProgress || authenticationForThisHarness
                  ? loc.harnessAuthenticationViewProgress
                  : loc.harnessAuthenticationLogIn,
            ),
            subtitle: Text(loc.harnessAuthenticationDescription),
            trailing: authenticationStarting ? const PregoActivityIndicator(color: null) : null,
            // Only one authentication flow can exist. Its own row can reopen
            // a retained challenge after uncertain cancellation; every other
            // row says so until that flow settles.
            onTap: loginHold != null
                ? () => _showSignInHold(context: context, hold: loginHold)
                : authenticationStarting
                ? null
                : authenticationForThisHarness
                ? () => unawaited(
                    _showAuthenticationSheet(
                      context: context,
                      cubit: context.read<PluginManagementCubit>(),
                    ),
                  )
                : () => context.read<PluginManagementCubit>().startAuthentication(
                    pluginId: pluginId,
                    target: const PluginAuthenticationTarget.computer(),
                  ),
          ),
        ),
      if (showInstall || install != null)
        ("installation", _HarnessInstallation(plugin: plugin, install: install, blocked: blocked)),
    ];

    return KeyedSubtree(
      key: Key("harness_management_card_$pluginId"),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSection(
            title: loc.harnessesStatusSetupSection,
            child: PregoGroupedRows(
              color: context.prego.colors.bgSurface2,
              key: Key("harnesses_detail_card_$pluginId"),
              children: [
                // Rows that come and go with the harness's state (a failure
                // reason, a hint, the version) size and fade in or out while
                // the rows below them glide, instead of snapping.
                PregoAnimatedList<(String, Widget)>(
                  items: rows,
                  itemKey: (row) => ValueKey(row.$1),
                  itemBuilder: (context, index, row) =>
                      PregoGroupedRowPosition(isLast: index == rows.length - 1, child: row.$2),
                ),
              ],
            ),
          ),
          if (accountsSupport case final support?) ...[
            const SizedBox(height: PregoSpacing.xl),
            _HarnessAccounts(
              support: support,
              plugin: plugin,
              removeHold: busyHold ?? (authenticationActive ? _HarnessHold.signInOpen : null),
              // A dismissed account sign-in has no other way back to its sheet.
              viewSignIn: authenticationForThisHarness && !showAuthentication,
              signInTarget: authenticationTarget,
              signInHold: accountHold,
              signInStarting: authenticationStarting,
            ),
          ],
          if (showSetupRefresh || showRestart) ...[
            const SizedBox(height: PregoSpacing.xl),
            SettingsSection(
              title: loc.harnessesActionsSection,
              child: PregoGroupedRows(
                color: context.prego.colors.bgSurface2,
                children: [
                  if (showSetupRefresh)
                    PregoGroupedRow(
                      iconDot: null,
                      key: Key("harness_management_refresh_$pluginId"),
                      icon: TablerRegular.refresh,
                      minHeight: 68,
                      verticalPadding: PregoSpacing.lg,
                      title: Text(loc.harnessManagementRefreshSetup),
                      subtitle: Text(loc.harnessManagementRefreshSetupDescription),
                      onTap: controlHold != null
                          ? () => _showControlHold(context: context, hold: controlHold)
                          : () => context.read<PluginManagementCubit>().refreshSetup(pluginId: pluginId),
                    ),
                  if (showRestart)
                    PregoGroupedRow(
                      iconDot: null,
                      key: Key("harness_management_restart_$pluginId"),
                      icon: TablerRegular.rotate,
                      minHeight: 68,
                      verticalPadding: PregoSpacing.lg,
                      title: Text(loc.harnessManagementRestart),
                      subtitle: Text(loc.harnessManagementRestartDescription(plugin.setup.displayName)),
                      onTap: controlHold != null
                          ? () => _showControlHold(context: context, hold: controlHold)
                          : () => context.read<PluginManagementCubit>().restart(pluginId: pluginId),
                    ),
                ],
              ),
            ),
          ],
          if (showTimeout) ...[
            const SizedBox(height: PregoSpacing.xl),
            SettingsSection(
              title: loc.harnessesAutomationSection,
              child: PregoGroupedRows(
                color: context.prego.colors.bgSurface2,
                children: [
                  if (showTimeout)
                    PregoGroupedRow(
                      iconDot: null,
                      key: Key("harness_management_timeout_$pluginId"),
                      icon: TablerRegular.clock,
                      verticalPadding: PregoSpacing.lg,
                      title: Text(loc.harnessManagementIdleTimeout),
                      subtitle: Text(loc.harnessManagementIdleTimeoutDescription),
                      trailing: Text(
                        _timeoutLabel(context: context, minutes: plugin.idleTimeoutMins),
                        style: context.prego.textTheme.textSm.regular.copyWith(
                          color: context.prego.colors.textTertiary,
                        ),
                      ),
                      onTap: controlHold != null
                          ? () => _showControlHold(context: context, hold: controlHold)
                          : () => _editHarnessTimeout(context: context, plugin: plugin),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The email a login reports, under its name, or null when it reports none
/// or its [label] already is that email.
Widget? _accountEmail({required String? email, required String? label}) => switch (email) {
  final email? when email != label => Text(email, maxLines: 1, overflow: TextOverflow.ellipsis),
  _ => null,
};

/// The computer's login, the added accounts with their actions, and "Add
/// account", or a note when the harness declares accounts unavailable on this
/// platform.
class const _HarnessAccounts({
  required final HarnessAccountsSupport support,
  required final PluginManagementMetadata plugin,

  /// What holds removing an account back, or null when it can run.
  required final _HarnessHold? removeHold,
  required final bool viewSignIn,

  /// The login the open sign-in signs in, when this screen started it.
  required final PluginAuthenticationTarget? signInTarget,

  /// What holds a sign-in back, or null when one can start. Signing in needs
  /// a ready harness; removing an account does not.
  required final _HarnessHold? signInHold,
  required final bool signInStarting,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final pluginId = plugin.setup.id;
    final signInHold = this.signInHold;
    final removeHold = this.removeHold;
    if (support == HarnessAccountsSupport.unavailableOnThisPlatform) {
      return SettingsSection(
        title: loc.harnessAccountsTitle,
        child: PregoGroupedRows(
          color: context.prego.colors.bgSurface2,
          children: [
            PregoGroupedRow(
              iconDot: null,
              key: Key("harness_accounts_unavailable_$pluginId"),
              icon: TablerRegular.info_circle,
              title: Text(loc.harnessAccountsWindowsUnavailable),
            ),
          ],
        ),
      );
    }
    final cubit = context.read<PluginManagementCubit>();
    return SettingsSection(
      title: loc.harnessAccountsTitle,
      child: PregoGroupedRows(
        key: Key("harness_accounts_$pluginId"),
        color: context.prego.colors.bgSurface2,
        children: [
          PregoGroupedRow(
            iconDot: null,
            key: Key("harness_computer_login_$pluginId"),
            icon: TablerRegular.device_desktop,
            title: Text(loc.harnessAccountsComputerLogin),
            subtitle: _accountEmail(email: plugin.computerAccountEmail, label: null),
            // A harness that is not ready signs the computer in from its setup rows.
            trailing:
                plugin.managementCapabilities.contains(PluginManagementCapability.signInAgain) &&
                    plugin.setup.state == PluginSetupState.ready
                ? PregoAnchorMenu(
                    flat: true,
                    placement: PregoMenuPlacement.belowRightAligned,
                    menuWidth: 220,
                    entriesBuilder: () => [
                      PregoMenuItem(
                        key: Key("harness_computer_login_sign_in_$pluginId"),
                        title: loc.harnessAccountsSignInAgain,
                        subtitle: null,
                        leadingIcon: TablerRegular.login,
                        isSelected: false,
                        shortcutLabel: null,
                        looksUnavailable: signInHold != null,
                        onTap: signInHold != null
                            ? () => _showSignInHold(context: context, hold: signInHold)
                            : () => unawaited(
                                cubit.startAuthentication(
                                  pluginId: pluginId,
                                  target: const PluginAuthenticationTarget.computer(),
                                ),
                              ),
                      ),
                    ],
                    triggerBuilder: (context, openMenu) => PregoButtonsSolid.iconOnly(
                      key: Key("harness_computer_login_actions_$pluginId"),
                      leadingIcon: TablerRegular.dots,
                      semanticLabel: loc.harnessAccountsActions(loc.harnessAccountsComputerLogin),
                      showsTooltip: true,
                      hierarchy: PregoButtonsSolidHierarchy.tertiary,
                      size: PregoButtonsSolidSize.sm,
                      onPressed: openMenu,
                    ),
                  )
                : null,
          ),
          for (final account in plugin.accounts)
            PregoGroupedRow(
              iconDot: null,
              key: Key("harness_account_${account.id}"),
              icon: TablerRegular.user,
              title: Text(account.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: _accountEmail(email: account.email, label: account.label),
              trailing: PregoAnchorMenu(
                flat: true,
                placement: PregoMenuPlacement.belowRightAligned,
                menuWidth: 220,
                entriesBuilder: () => [
                  PregoMenuItem(
                    key: Key("harness_account_sign_in_${account.id}"),
                    title: loc.harnessAccountsSignInAgain,
                    subtitle: null,
                    leadingIcon: TablerRegular.login,
                    isSelected: false,
                    shortcutLabel: null,
                    looksUnavailable: signInHold != null,
                    onTap: signInHold != null
                        ? () => _showSignInHold(context: context, hold: signInHold)
                        : () => unawaited(
                            cubit.startAuthentication(
                              pluginId: pluginId,
                              target: PluginAuthenticationTarget.existingAccount(accountId: account.id),
                            ),
                          ),
                  ),
                  PregoMenuItem(
                    key: Key("harness_account_remove_${account.id}"),
                    title: loc.harnessAccountsRemove,
                    subtitle: null,
                    leadingIcon: TablerRegular.trash,
                    isSelected: false,
                    shortcutLabel: null,
                    looksUnavailable: removeHold != null,
                    isDestructive: true,
                    onTap: removeHold != null
                        ? () => _showControlHold(context: context, hold: removeHold)
                        : () => unawaited(
                            _confirmRemoveAccount(context: context, cubit: cubit, pluginId: pluginId, account: account),
                          ),
                  ),
                ],
                triggerBuilder: (context, openMenu) => PregoButtonsSolid.iconOnly(
                  key: Key("harness_account_actions_${account.id}"),
                  leadingIcon: TablerRegular.dots,
                  semanticLabel: loc.harnessAccountsActions(account.label),
                  showsTooltip: true,
                  hierarchy: PregoButtonsSolidHierarchy.tertiary,
                  size: PregoButtonsSolidSize.sm,
                  onPressed: openMenu,
                ),
              ),
            ),
          if (viewSignIn)
            PregoGroupedRow(
              iconDot: null,
              key: Key("harness_accounts_view_sign_in_$pluginId"),
              icon: TablerRegular.login,
              title: Text(_continueSignInTitle(context: context, accounts: plugin.accounts, target: signInTarget)),
              trailing: signInStarting ? const PregoActivityIndicator(color: null) : null,
              onTap: signInStarting ? null : () => unawaited(_showAuthenticationSheet(context: context, cubit: cubit)),
            )
          else
            PregoGroupedRow(
              iconDot: null,
              key: Key("harness_accounts_add_$pluginId"),
              icon: TablerRegular.plus,
              title: Text(loc.harnessAccountsAdd),
              onTap: signInHold == null
                  ? () => unawaited(
                      _addAccount(
                        context: context,
                        cubit: cubit,
                        pluginId: pluginId,
                        defaultName: plugin.accountDefaultName,
                      ),
                    )
                  : () => _showSignInHold(context: context, hold: signInHold),
            ),
        ],
      ),
    );
  }
}

/// Names the login the open sign-in signs in, so its row says which one it
/// continues.
String _continueSignInTitle({
  required BuildContext context,
  required List<HarnessAccountSummary> accounts,
  required PluginAuthenticationTarget? target,
}) {
  final loc = context.loc;
  final name = switch (target) {
    PluginAuthenticationTargetComputer() => loc.harnessAccountsComputerLogin,
    PluginAuthenticationTargetNewAccount(:final label) => label ?? loc.harnessAccountsNewAccount,
    PluginAuthenticationTargetExistingAccount(:final accountId) =>
      accounts.where((account) => account.id == accountId).firstOrNull?.label,
    null => null,
  };
  return switch (name) {
    final name? => loc.harnessAccountsContinueSignIn(name),
    null => loc.harnessAccountsContinueSignInUnnamed,
  };
}

/// What keeps a harness from starting a sign-in or another control right now.
enum _HarnessHold() {
  /// Another sign-in is open; only one can run.
  signInOpen,

  /// A harness action, or one for every harness, is running.
  actionRunning,

  /// The harness is installing.
  installing,

  /// The harness's setup is not ready, which holds only a sign-in back.
  notReady,
}

/// Answers a sign-in tap that [hold] keeps from starting with why.
void _showSignInHold({required BuildContext context, required _HarnessHold hold}) {
  final loc = context.loc;
  PregoPopupAlertPresenter.of(context).show(
    title: switch (hold) {
      _HarnessHold.signInOpen => loc.harnessAccountsFinishSignInFirst,
      _HarnessHold.actionRunning => loc.harnessSignInWaitsForAction,
      _HarnessHold.installing => loc.harnessSignInWaitsForInstall,
      _HarnessHold.notReady => loc.harnessSignInNeedsReadyHarness,
    },
    variant: PregoPopupAlertsNotificationsVariant.info,
  );
}

/// Answers a tap on a harness control other than a sign-in that [hold] keeps
/// from running with why.
void _showControlHold({required BuildContext context, required _HarnessHold hold}) {
  final loc = context.loc;
  PregoPopupAlertPresenter.of(context).show(
    title: switch (hold) {
      _HarnessHold.signInOpen => loc.harnessAccountsFinishSignInFirst,
      _HarnessHold.actionRunning => loc.harnessWaitsForAction,
      _HarnessHold.installing => loc.harnessWaitsForInstall,
      // Only a sign-in waits for a ready harness.
      _HarnessHold.notReady => loc.harnessSignInNeedsReadyHarness,
    },
    variant: PregoPopupAlertsNotificationsVariant.info,
  );
}

class const _HarnessInstallation({
  required final PluginManagementMetadata plugin,
  required final PluginInstallState? install,
  required final bool blocked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final install = this.install;
    return Padding(
      padding: const EdgeInsets.all(PregoSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(switch (install) {
            PluginInstallInProgress() => loc.harnessesInstallingTitle(plugin.setup.displayName),
            PluginInstallFailed() => loc.harnessesInstallationFailed,
            null => loc.harnessesInstallTitle(plugin.setup.displayName),
          }, style: context.prego.textTheme.textMd.medium.copyWith(color: context.prego.colors.textPrimary)),
          const SizedBox(height: PregoSpacing.md),
          if (install case PluginInstallInProgress(:final progress)) ...[
            Text(
              _installPhase(context: context, progress: progress),
              style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
            const SizedBox(height: PregoSpacing.md),
            LinearProgressIndicator(
              value: _downloadFraction(progress: progress),
              minHeight: 6,
              borderRadius: BorderRadius.circular(PregoRadius.xs),
              color: context.prego.colors.fgBrandPrimary,
              backgroundColor: context.prego.colors.bgSurface1,
            ),
          ] else ...[
            Text(
              install is PluginInstallFailed
                  ? loc.harnessesInstallationFailedDescription
                  : loc.harnessesInstallDescription,
              style: context.prego.textTheme.textXs.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
            if (_canInstall(plugin: plugin)) ...[
              const SizedBox(height: PregoSpacing.xl),
              PregoButtonsSolid(
                key: Key("harness_management_install_${plugin.setup.id}"),
                label: install is PluginInstallFailed
                    ? loc.harnessesRestartInstallation
                    : loc.harnessesStartInstallation,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: blocked
                    ? null
                    : () => context.read<PluginManagementCubit>().install(pluginId: plugin.setup.id),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class const _FactRow({required final String title, required final Widget value}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => PregoGroupedRow(
      iconDot: null,
      minHeight: 52,
      title: Text(title),
      trailing: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: constraints.maxWidth * .55),
        child: DefaultTextStyle(
          textAlign: TextAlign.end,
          style: context.prego.textTheme.textMd.regular.copyWith(color: context.prego.colors.textSecondary),
          child: value,
        ),
      ),
    ),
  );
}

bool _supportsOperationalTimeout(PluginManagementMetadata plugin) {
  return plugin.setup.state == PluginSetupState.ready &&
      plugin.runtimeState.isEnabled &&
      plugin.managementCapabilities.contains(PluginManagementCapability.idleTimeout);
}

/// Whether harness-wide MCP answers for [plugin]. A harness without MCP, or
/// one that reads MCP only per session or project, would open a dead end, and
/// its sessions already offer MCP from their own menu.
bool _offersHarnessMcp({required PluginManagementMetadata plugin}) => switch (plugin.mcpScopes) {
  // COMPATIBILITY 2026-11-09 (v1.12.0): an older bridge reports no scopes, so
  // keep the entry it has always had. Remove this branch with the nullable field.
  null => true,
  final scopes => scopes.contains(McpScopeKind.harness),
};
