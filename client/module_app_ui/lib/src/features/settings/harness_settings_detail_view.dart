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
        titleLeading: null,
        titleKeptSuffix: null,
      ),
    };
  }
}

class const _HarnessControlCard({
  required final PluginManagementMetadata plugin,
  required final PluginManagementActionState action,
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
    final newerRuntimeVersion = plugin.setup.newerRuntimeVersion;
    final enabled = plugin.runtimeState.isEnabled;
    final showOperational = setupReady && enabled;
    // The advertised capability is authoritative; unavailable does not imply an update.
    final showInstall = _canInstall(plugin: plugin);
    final showRestart = showOperational && supportsLifecycle;
    final showTimeout = showOperational && supportsIdleTimeout;
    final supportsAuthentication = capabilities.signsInComputer;
    // A bridge that leaves accounts undeclared, or declares a newer kind, shows none.
    final accountsSupport = plugin.accountsSupport == HarnessAccountsSupport.unknown ? null : plugin.accountsSupport;
    // A harness without added accounts still signs its computer login in here.
    final showAccounts = _isInstalled(plugin: plugin) && (accountsSupport != null || supportsAuthentication);
    final authenticationStarting = switch (authentication) {
      PluginAuthenticationPresentationStarting(pluginId: final targetPluginId) => targetPluginId == pluginId,
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationChallenge() ||
      PluginAuthenticationPresentationBrowserOpening() ||
      PluginAuthenticationPresentationBrowserSwitchingToCode() ||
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
    // A cancel waiting for the bridge's answer holds this harness's sign-in row.
    final authenticationCancelling = switch (authentication) {
      PluginAuthenticationPresentationCancelling(pluginId: final targetPluginId) => targetPluginId == pluginId,
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationStarting() ||
      PluginAuthenticationPresentationChallenge() ||
      PluginAuthenticationPresentationBrowserOpening() ||
      PluginAuthenticationPresentationBrowserSwitchingToCode() ||
      PluginAuthenticationPresentationBrowserWaiting() ||
      PluginAuthenticationPresentationBrowserFinalizing() ||
      PluginAuthenticationPresentationBrowserLaunchFailedState() ||
      PluginAuthenticationPresentationCodeRetry() ||
      PluginAuthenticationPresentationCodeSubmitting() ||
      PluginAuthenticationPresentationCodeSubmitted() ||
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
      PluginAuthenticationPresentationBrowserSwitchingToCode() ||
      PluginAuthenticationPresentationBrowserWaiting() ||
      PluginAuthenticationPresentationBrowserFinalizing() ||
      PluginAuthenticationPresentationBrowserLaunchFailedState() ||
      PluginAuthenticationPresentationCodeRetry() ||
      PluginAuthenticationPresentationCodeSubmitting() ||
      PluginAuthenticationPresentationCodeSubmitted() ||
      PluginAuthenticationPresentationCancelling() ||
      PluginAuthenticationPresentationCancellingUncertain() => true,
    };
    final authenticationForThisHarness =
        authenticationActive && _authenticationPluginId(authentication: authentication) == pluginId;
    // What holds a sign-in or another control back, so a tap that cannot
    // start one says why.
    final busyHold = _busyHold(globalActionBlocked: globalActionBlocked, action: action, install: install);
    final loginHold = authenticationActive ? _HarnessHold.signInOpen : busyHold;
    final accountHold = loginHold ?? (setupReady ? null : _HarnessHold.notReady);
    final controlHold = busyHold ?? (authenticationForThisHarness ? _HarnessHold.signInOpen : null);
    final failureReason = _failureReason(plugin: plugin, install: install);
    // A specific start failure reason replaces the generic console hint.
    // Nor is there a hint to sign in by hand where the Accounts section offers
    // the sign-in itself.
    final signsInHere = supportsAuthentication && plugin.setup.state == PluginSetupState.authenticationRequired;
    final actionHint = failureReason != null || signsInHere ? null : plugin.actionHint ?? plugin.setup.actionHint;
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
          trailing: _HarnessSwitch(plugin: plugin, action: action, install: install, hold: controlHold),
        ),
      ),
      (
        "status",
        _FactRow(
          title: loc.harnessesStatusLabel,
          note: null,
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
      if (runtimeVersion != null)
        (
          "version",
          // Eases to its new height when the note comes or goes.
          PregoAnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOutCubic,
            alignment: AlignmentDirectional.topStart,
            child: _FactRow(
              title: loc.harnessesVersionLabel,
              note: newerRuntimeVersion == null ? null : loc.harnessesNewerVersion(newerRuntimeVersion),
              value: Text(runtimeVersion),
            ),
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
      if (showInstall || install != null)
        ("installation", _HarnessInstallation(plugin: plugin, install: install, hold: controlHold)),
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
          // The section eases in once the harness is installed, and out again,
          // so what is below it glides.
          PregoAnimatedList<_HarnessAccounts>(
            items: [
              if (showAccounts)
                _HarnessAccounts(
                  support: accountsSupport,
                  plugin: plugin,
                  loginHold: loginHold,
                  openSignIn: authenticationForThisHarness ? (target: authenticationTarget) : null,
                  accountSignInHold: accountHold,
                  signInStarting: authenticationStarting || authenticationCancelling,
                ),
            ],
            itemKey: (_) => const ValueKey("accounts"),
            itemBuilder: (context, _, accounts) => Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xl),
              child: accounts,
            ),
          ),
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

/// Whether the harness is known to be installed. Added accounts were signed in
/// with it, so they answer for a harness whose setup check can't tell.
bool _isInstalled({required PluginManagementMetadata plugin}) => switch (plugin.setup.state) {
  PluginSetupState.ready || PluginSetupState.authenticationRequired || PluginSetupState.runtimeOutdated => true,
  PluginSetupState.runtimeMissing => false,
  PluginSetupState.notInspected ||
  PluginSetupState.unavailable ||
  PluginSetupState.unknown => plugin.setup.runtimeVersion != null || plugin.accounts.isNotEmpty,
};

/// What is known of the computer's own login.
enum _ComputerLogin() {
  signedIn,
  signedOut,
  unknown,
}

_ComputerLogin _computerLogin({required PluginSetupState state}) => switch (state) {
  PluginSetupState.ready => _ComputerLogin.signedIn,
  PluginSetupState.authenticationRequired => _ComputerLogin.signedOut,
  PluginSetupState.notInspected ||
  PluginSetupState.runtimeMissing ||
  PluginSetupState.runtimeOutdated ||
  PluginSetupState.unavailable ||
  PluginSetupState.unknown => _ComputerLogin.unknown,
};

/// Every way to sign in to the harness: the computer's login, then the added
/// accounts with their actions and "Add account", or a note when the harness
/// declares accounts unavailable on this platform. The login an open sign-in
/// signs in carries "Finish sign-in" on its own row, with a new account's row
/// standing in until it is added.
class const _HarnessAccounts({
  /// Null when the harness has no added accounts, only the computer's login.
  required final HarnessAccountsSupport? support,
  required final PluginManagementMetadata plugin,

  /// What holds signing the computer in and removing an account back, or null
  /// when they can run.
  required final _HarnessHold? loginHold,

  /// This harness's open sign-in: [target] is the login it signs in, or null
  /// when the app no longer knows which.
  required final ({PluginAuthenticationTarget? target})? openSignIn,

  /// What holds an account's sign-in back, or null when one can start. Unlike
  /// the computer's, it needs a ready harness.
  required final _HarnessHold? accountSignInHold,

  /// The open sign-in is being prepared or cancelled, so its row waits.
  required final bool signInStarting,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final pluginId = plugin.setup.id;
    final accountSignInHold = this.accountSignInHold;
    final loginHold = this.loginHold;
    final cubit = context.read<PluginManagementCubit>();
    final signInTarget = openSignIn?.target;
    final computerLogin = _computerLogin(state: plugin.setup.state);
    final offersAccounts = support == HarnessAccountsSupport.supported;
    // Only a ready harness signs an account in, so a sign-in the app no longer
    // places is the computer's when it is signed out or the only login.
    final signingInComputer = switch (signInTarget) {
      PluginAuthenticationTargetComputer() => true,
      PluginAuthenticationTargetNewAccount() || PluginAuthenticationTargetExistingAccount() => false,
      null => openSignIn != null && (computerLogin == _ComputerLogin.signedOut || !offersAccounts),
    };
    final signingInAccountId = switch (signInTarget) {
      PluginAuthenticationTargetExistingAccount(:final accountId) => accountId,
      PluginAuthenticationTargetComputer() || PluginAuthenticationTargetNewAccount() || null => null,
    };
    // Answers a tap on Finish sign-in by reopening the open sign-in's sheet.
    void finishSignIn() => unawaited(_showAuthenticationSheet(context: context, cubit: cubit, pluginId: pluginId));
    void signInComputer() => loginHold != null
        ? _showSignInHold(context: context, hold: loginHold)
        : unawaited(
            cubit.startAuthentication(
              computer: cubit.computer,
              pluginId: pluginId,
              target: const PluginAuthenticationTarget.computer(),
            ),
          );
    PregoMenuItem cancelSignIn({required String keySuffix}) => PregoMenuItem(
      key: Key("harness_cancel_sign_in_$keySuffix"),
      title: loc.harnessAccountsCancelSignIn,
      subtitle: null,
      leadingIcon: TablerRegular.x,
      isSelected: false,
      shortcutLabel: null,
      onTap: () => unawaited(_cancelSignIn(context: context, cubit: cubit)),
    );
    PregoMenuItem rename({required String keySuffix, required VoidCallback onTap, required bool unavailable}) =>
        PregoMenuItem(
          key: Key("harness_rename_$keySuffix"),
          title: loc.harnessAccountsRename,
          subtitle: null,
          leadingIcon: TablerRegular.pencil,
          isSelected: false,
          shortcutLabel: null,
          looksUnavailable: unavailable,
          onTap: onTap,
        );
    // Only the name changes, so a rename runs beside a sign-in or an action.
    VoidCallback renameAccount(HarnessAccountSummary account) =>
        () => unawaited(_renameAccount(context: context, cubit: cubit, pluginId: pluginId, account: account));
    return SettingsSection(
      title: loc.harnessAccountsTitle,
      child: PregoGroupedRows(
        key: Key("harness_accounts_$pluginId"),
        color: context.prego.colors.bgSurface2,
        children: [
          _LoginRow(
            key: Key("harness_computer_login_$pluginId"),
            icon: TablerRegular.device_desktop,
            title: Text(loc.harnessAccountsComputerLogin),
            subtitle: Text(
              switch (computerLogin) {
                _ComputerLogin.signedIn => plugin.computerAccountEmail ?? loc.harnessAccountsSignedIn,
                _ComputerLogin.signedOut => loc.harnessAccountsSignedOut,
                _ComputerLogin.unknown => loc.harnessAccountsSignInUnknown,
              },
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            openSignIn: signingInComputer
                ? (
                    keySuffix: "computer_$pluginId",
                    actionsKey: Key("harness_computer_login_actions_$pluginId"),
                    label: loc.harnessAccountsComputerLogin,
                    starting: signInStarting,
                    onFinish: finishSignIn,
                    entriesBuilder: () => [cancelSignIn(keySuffix: "computer_$pluginId")],
                  )
                : null,
            trailing: switch (computerLogin) {
              _ComputerLogin.signedOut when plugin.managementCapabilities.signsInComputer => PregoButtonsSolid(
                key: Key("harness_authentication_$pluginId"),
                // Signing in joins the sign-in the bridge already runs,
                // such as one another device started.
                label: plugin.authenticationState == PluginAuthenticationState.inProgress
                    ? loc.harnessAccountsFinishSignIn
                    : loc.harnessAuthenticationLogIn,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.sm,
                onPressed: signInComputer,
              ),
              _ComputerLogin.signedIn
                  when plugin.managementCapabilities.contains(PluginManagementCapability.signInAgain) =>
                _AccountActionsMenu(
                  actionsKey: Key("harness_computer_login_actions_$pluginId"),
                  label: loc.harnessAccountsComputerLogin,
                  entriesBuilder: () => [
                    PregoMenuItem(
                      key: Key("harness_computer_login_sign_in_$pluginId"),
                      title: loc.harnessAccountsSignInAgain,
                      subtitle: null,
                      leadingIcon: TablerRegular.login,
                      isSelected: false,
                      shortcutLabel: null,
                      looksUnavailable: loginHold != null,
                      onTap: signInComputer,
                    ),
                  ],
                ),
              _ComputerLogin.signedOut || _ComputerLogin.signedIn || _ComputerLogin.unknown => null,
            },
          ),
          for (final account in plugin.accounts)
            _LoginRow(
              key: Key("harness_account_${account.id}"),
              icon: TablerRegular.user,
              title: Text(account.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: _accountEmail(email: account.email, label: account.label),
              openSignIn: account.id == signingInAccountId
                  ? (
                      keySuffix: account.id,
                      actionsKey: Key("harness_account_actions_${account.id}"),
                      label: account.label,
                      starting: signInStarting,
                      onFinish: finishSignIn,
                      entriesBuilder: () => [
                        rename(
                          keySuffix: account.id,
                          onTap: renameAccount(account),
                          unavailable: false,
                        ),
                        cancelSignIn(keySuffix: account.id),
                      ],
                    )
                  : null,
              trailing: _AccountActionsMenu(
                actionsKey: Key("harness_account_actions_${account.id}"),
                label: account.label,
                entriesBuilder: () => [
                  PregoMenuItem(
                    key: Key("harness_account_sign_in_${account.id}"),
                    title: loc.harnessAccountsSignInAgain,
                    subtitle: null,
                    leadingIcon: TablerRegular.login,
                    isSelected: false,
                    shortcutLabel: null,
                    looksUnavailable: accountSignInHold != null,
                    onTap: accountSignInHold != null
                        ? () => _showSignInHold(context: context, hold: accountSignInHold)
                        : () => unawaited(
                            cubit.startAuthentication(
                              computer: cubit.computer,
                              pluginId: pluginId,
                              target: PluginAuthenticationTarget.existingAccount(accountId: account.id),
                            ),
                          ),
                  ),
                  rename(
                    keySuffix: account.id,
                    onTap: renameAccount(account),
                    unavailable: false,
                  ),
                  PregoMenuItem(
                    key: Key("harness_account_remove_${account.id}"),
                    title: loc.harnessAccountsRemove,
                    subtitle: null,
                    leadingIcon: TablerRegular.trash,
                    isSelected: false,
                    shortcutLabel: null,
                    looksUnavailable: loginHold != null,
                    isDestructive: true,
                    onTap: loginHold != null
                        ? () => _showControlHold(context: context, hold: loginHold)
                        : () => unawaited(
                            _confirmRemoveAccount(
                              context: context,
                              cubit: cubit,
                              pluginId: pluginId,
                              account: account,
                              notice: plugin.accountRemovalNotice,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          // A new account is added only once its sign-in completes, so its row
          // stands in until then.
          if (signInTarget case PluginAuthenticationTargetNewAccount(:final label))
            _LoginRow(
              key: Key("harness_account_pending_$pluginId"),
              icon: TablerRegular.user,
              title: Text(label ?? loc.harnessAccountsNewAccountTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: null,
              trailing: null,
              openSignIn: (
                keySuffix: "pending_$pluginId",
                actionsKey: Key("harness_account_pending_actions_$pluginId"),
                label: label ?? loc.harnessAccountsNewAccountTitle,
                starting: signInStarting,
                onFinish: finishSignIn,
                entriesBuilder: () => [
                  rename(
                    keySuffix: "pending_$pluginId",
                    onTap: () => PregoPopupAlertPresenter.of(context).show(
                      title: loc.harnessAccountsRenameAfterSignIn,
                      variant: PregoPopupAlertsNotificationsVariant.info,
                    ),
                    unavailable: true,
                  ),
                  cancelSignIn(keySuffix: "pending_$pluginId"),
                ],
              ),
            )
          // A sign-in the app no longer places on a row keeps a way back.
          else if (openSignIn != null && signInTarget == null && !signingInComputer)
            PregoGroupedRow(
              iconDot: null,
              key: Key("harness_accounts_view_sign_in_$pluginId"),
              icon: TablerRegular.login,
              title: Text(loc.harnessAccountsFinishSignIn),
              trailing: signInStarting ? const PregoActivityIndicator(color: null) : null,
              onTap: signInStarting ? null : finishSignIn,
            ),
          if (offersAccounts)
            PregoGroupedRow(
              iconDot: null,
              key: Key("harness_accounts_add_$pluginId"),
              icon: TablerRegular.plus,
              title: Text(loc.harnessAccountsAdd),
              onTap: accountSignInHold == null
                  ? () => unawaited(
                      _addAccount(
                        context: context,
                        cubit: cubit,
                        pluginId: pluginId,
                        defaultName: plugin.accountDefaultName,
                      ),
                    )
                  : () => _showSignInHold(context: context, hold: accountSignInHold),
            ),
          if (support == HarnessAccountsSupport.unavailableOnThisPlatform)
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
}

/// The "⋯" button of a login's row, opening its actions.
class const _AccountActionsMenu({
  required final Key actionsKey,

  /// The login's name, for the button's screen reader label.
  required final String label,
  required final List<PregoMenuItem> Function() entriesBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoAnchorMenu(
    flat: true,
    placement: PregoMenuPlacement.belowRightAligned,
    menuWidth: 220,
    entriesBuilder: entriesBuilder,
    triggerBuilder: (context, openMenu) => PregoButtonsSolid.iconOnly(
      key: actionsKey,
      leadingIcon: TablerRegular.dots,
      semanticLabel: context.loc.harnessAccountsActions(label),
      showsTooltip: true,
      hierarchy: PregoButtonsSolidHierarchy.tertiary,
      size: PregoButtonsSolidSize.sm,
      onPressed: openMenu,
    ),
  );
}

/// The open sign-in of the login a [_LoginRow] shows.
typedef _LoginSignIn = ({
  String keySuffix,
  Key actionsKey,

  /// The login's name, for the "⋯" button's screen reader label.
  String label,

  /// It is still being prepared, or a cancel waits for its answer.
  bool starting,
  VoidCallback onFinish,
  List<PregoMenuItem> Function() entriesBuilder,
});

/// One login of a harness. While its [openSignIn] is open, "Finish sign-in",
/// which reopens the sign-in sheet, and the row's "⋯" menu take the place of
/// [trailing], or a spinner while that sign-in is starting. A row too narrow
/// for the button beside its text shows it under the text.
class const _LoginRow({
  super.key,
  required final IconData icon,
  required final Widget title,
  required final Widget? subtitle,
  required final _LoginSignIn? openSignIn,
  required final Widget? trailing,
}) extends StatelessWidget {
  /// The narrowest row, at the standard text size, that fits the button beside
  /// "This computer's login".
  static const double _minWidthForButton = 340;

  @override
  Widget build(BuildContext context) => PregoAnimatedSize(
    duration: PregoMotion.quick,
    curve: PregoMotion.standardCurve,
    alignment: Alignment.topCenter,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final subtitle = this.subtitle;
        final Widget? shownSubtitle;
        final Widget? shownTrailing;
        switch (openSignIn) {
          case null:
            shownSubtitle = subtitle;
            shownTrailing = trailing;
          case _LoginSignIn(starting: true):
            shownSubtitle = subtitle;
            shownTrailing = const PregoActivityIndicator(color: null);
          case final signIn:
            final finish = PregoButtonsSolid(
              key: Key("harness_finish_sign_in_${signIn.keySuffix}"),
              label: context.loc.harnessAccountsFinishSignIn,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.sm,
              onPressed: signIn.onFinish,
            );
            final menu = _AccountActionsMenu(
              actionsKey: signIn.actionsKey,
              label: signIn.label,
              entriesBuilder: signIn.entriesBuilder,
            );
            if (constraints.maxWidth <
                _minWidthForButton *
                    MediaQuery.textScalerOf(context).growthOf(style: context.prego.textTheme.textSm.regular)) {
              shownSubtitle = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ?subtitle,
                  const SizedBox(height: PregoSpacing.md),
                  finish,
                ],
              );
              shownTrailing = menu;
            } else {
              shownSubtitle = subtitle;
              // The "⋯" button's 44 pt hit area keeps the gap between the two.
              shownTrailing = Row(mainAxisSize: MainAxisSize.min, children: [finish, menu]);
            }
        }
        return PregoGroupedRow(
          iconDot: null,
          icon: icon,
          title: title,
          subtitle: shownSubtitle,
          trailing: shownTrailing,
        );
      },
    ),
  );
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

  /// The harness isn't installed, which holds only its switch back.
  notInstalled,
}

/// The hold a running action or install puts on every control of a harness.
_HarnessHold? _busyHold({
  required bool globalActionBlocked,
  required PluginManagementActionState action,
  required PluginInstallState? install,
}) => globalActionBlocked || action.blocksControls
    ? _HarnessHold.actionRunning
    : install is PluginInstallInProgress
    ? _HarnessHold.installing
    : null;

/// Answers a sign-in tap that [hold] keeps from starting with why.
void _showSignInHold({required BuildContext context, required _HarnessHold hold}) {
  final loc = context.loc;
  PregoPopupAlertPresenter.of(context).show(
    title: switch (hold) {
      _HarnessHold.signInOpen => loc.harnessAccountsFinishSignInFirst,
      _HarnessHold.actionRunning => loc.harnessSignInWaitsForAction,
      _HarnessHold.installing => loc.harnessSignInWaitsForInstall,
      _HarnessHold.notReady || _HarnessHold.notInstalled => loc.harnessSignInNeedsReadyHarness,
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
      _HarnessHold.notInstalled => loc.harnessSwitchNeedsInstall,
    },
    variant: PregoPopupAlertsNotificationsVariant.info,
  );
}

class const _HarnessInstallation({
  required final PluginManagementMetadata plugin,
  required final PluginInstallState? install,
  required final _HarnessHold? hold,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final install = this.install;
    final hold = this.hold;
    // The install button names the installation itself, so a title only says
    // what became of it.
    final title = switch (install) {
      PluginInstallInProgress() => loc.harnessesInstallingTitle(plugin.setup.displayName),
      PluginInstallFailed() => loc.harnessesInstallationFailed,
      null => null,
    };
    return PregoAnimatedSize(
      duration: PregoMotion.quick,
      curve: PregoMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: context.prego.textTheme.textMd.medium.copyWith(color: context.prego.colors.textPrimary),
              ),
              const SizedBox(height: PregoSpacing.md),
            ],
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
                      : loc.harnessesInstallTitle(plugin.setup.displayName),
                  hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                  size: PregoButtonsSolidSize.lg,
                  fullWidth: true,
                  onPressed: hold != null
                      ? () => _showControlHold(context: context, hold: hold)
                      : () => context.read<PluginManagementCubit>().install(pluginId: plugin.setup.id),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class const _FactRow({
  required final String title,

  /// A quiet line under [title].
  required final String? note,
  required final Widget value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => PregoGroupedRow(
      iconDot: null,
      minHeight: 52,
      title: Text(title),
      subtitle: switch (note) {
        final note? => Text(note),
        null => null,
      },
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
