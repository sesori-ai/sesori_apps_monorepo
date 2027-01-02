part of "sesori_first_run_view.dart";

/// Sesori's first run with the first setup over it: a tool's Set up, Install
/// or Sign in opens a page here that installs it and signs in, and goes on to
/// the first chat by itself once the tool is ready.
///
/// Needs [SesoriFirstSetupCubit], which follows the tool, and
/// [PluginManagementCubit], which runs its sign-in. A tool that only its
/// settings can fix opens them ([onOpenHarness]).
class const SesoriFirstSetupView({
  super.key,
  required final List<SesoriEligibleHarness> harnesses,
  required final SesoriFirstRunSetup setup,

  /// The connected computer, or null while it is not known.
  required final BridgeSummary? computer,
  required final SesoriOtherToolsPresentation otherTools,
  required final void Function({required String pluginId}) onUse,
  required final void Function({required String pluginId}) onOpenHarness,
  required final VoidCallback onOpenSettings,
}) extends StatefulWidget {
  /// How long the page says a tool is ready before the first chat opens.
  static const readyHold = Duration(milliseconds: 1500);

  @override
  State<SesoriFirstSetupView> createState() => _SesoriFirstSetupViewState();
}

class _SesoriFirstSetupViewState() extends State<SesoriFirstSetupView> {
  /// Runs while the ready page shows, then starts Sesori. Set once per ready
  /// page, so Sesori starts once.
  Timer? _start;

  @override
  void initState() {
    super.initState();
    _onSetup(context.read<SesoriFirstSetupCubit>().state);
  }

  @override
  void didUpdateWidget(SesoriFirstSetupView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The first run says why Sesori did not start, and offers it again.
    if (widget.setup is SesoriFirstRunFailed && oldWidget.setup is! SesoriFirstRunFailed) {
      context.read<SesoriFirstSetupCubit>().leave();
    }
  }

  @override
  void dispose() {
    _start?.cancel();
    super.dispose();
  }

  void _onSetup(SesoriFirstSetupState setup) {
    if (setup case SesoriFirstSetupTool(:final pluginId, step: SesoriFirstSetupReady())) {
      _start ??= Timer(SesoriFirstSetupView.readyHold, () => widget.onUse(pluginId: pluginId));
    } else {
      _start?.cancel();
      _start = null;
    }
  }

  void _open({required String pluginId}) {
    final opened = context.read<SesoriFirstSetupCubit>().open(
      pluginId: pluginId,
      installsByHand: SesoriSuggestedTool.of(pluginId: pluginId) != null,
    );
    if (!opened) widget.onOpenHarness(pluginId: pluginId);
  }

  @override
  Widget build(BuildContext context) {
    final setup = context.watch<SesoriFirstSetupCubit>().state;
    final computer = widget.computer?.name ?? context.loc.sesoriFirstRunYourComputer;
    String nameOf({required String pluginId}) =>
        widget.harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull?.name ??
        PregoBrandLogo.displayNameFor(pluginId);
    return BlocListener<SesoriFirstSetupCubit, SesoriFirstSetupState>(
      listener: (_, setup) => _onSetup(setup),
      child: AnimatedSwitcher(
        duration: context.isReducedMotion ? Duration.zero : PregoMotion.standard,
        child: switch (setup) {
          SesoriFirstSetupClosed() => SesoriFirstRunView(
            key: const ValueKey("firstRun"),
            harnesses: widget.harnesses,
            setup: widget.setup,
            computerName: widget.computer?.name,
            otherTools: widget.otherTools,
            onUse: widget.onUse,
            onOpenHarness: _open,
            onSetUpBest: context.read<SesoriFirstSetupCubit>().choose,
            onOpenSettings: widget.onOpenSettings,
          ),
          SesoriFirstSetupChoosing(:final installable) => _ChooseToolPage(
            key: const ValueKey("choose"),
            harnesses: widget.harnesses,
            installable: installable,
            computer: computer,
            nameOf: nameOf,
            onPick: _open,
            onOpenSettings: widget.onOpenSettings,
          ),
          SesoriFirstSetupTool(:final pluginId, :final step) => _ToolSetupPage(
            key: ValueKey("tool-$pluginId"),
            pluginId: pluginId,
            name: nameOf(pluginId: pluginId),
            step: step,
            computer: computer,
            platform: widget.computer?.platform ?? BridgePlatform.unknown,
            canLeaveInstall: widget.harnesses.any((harness) => harness.available),
            onOpenHarness: () => widget.onOpenHarness(pluginId: pluginId),
            onOpenSettings: widget.onOpenSettings,
          ),
        },
      ),
    );
  }
}

/// What one page of the first setup shows. Pages with the same [id] change in
/// place; another one fades in.
typedef _SetupPageContent = ({String id, bool waiting, String headline, String line, List<Widget> body});

/// The first run's shape for one setup page: the ring stays put while the
/// pages under it change.
class const _SetupPage({required final _SetupPageContent content, required final VoidCallback onOpenSettings})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    const padding = EdgeInsetsDirectional.fromSTEB(
      PregoSpacing.xl,
      PregoSpacing.x5l,
      PregoSpacing.xl,
      PregoSpacing.x3l,
    );
    return SafeArea(
      child: Padding(
        // The home does not make room for the keyboard, which the code field needs.
        padding: EdgeInsetsDirectional.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: SesoriFirstRunView.maxWidth),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: padding,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - padding.vertical).clamp(0, double.infinity),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: PregoPresence(
                              phase: content.waiting ? PregoPresencePhase.waiting : PregoPresencePhase.resting,
                              diameter: SesoriFirstRunView._presenceDiameter,
                              speaking: false,
                            ),
                          ),
                          const SizedBox(height: PregoSpacing.x3l),
                          AnimatedSwitcher(
                            duration: context.isReducedMotion ? Duration.zero : PregoMotion.standard,
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                // A page on its way out takes no taps.
                                for (final page in previous) IgnorePointer(key: page.key, child: page),
                                ?current,
                              ],
                            ),
                            child: Column(
                              key: ValueKey(content.id),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  content.headline,
                                  textAlign: TextAlign.center,
                                  style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary),
                                ),
                                const SizedBox(height: PregoSpacing.md),
                                Text(
                                  content.line,
                                  textAlign: TextAlign.center,
                                  style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textTertiary),
                                ),
                                const SizedBox(height: PregoSpacing.x3l),
                                ...content.body,
                              ],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const SizedBox(height: PregoSpacing.x3l),
                          Text(
                            loc.sesoriFirstRunPrivacy,
                            textAlign: TextAlign.center,
                            style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                          ),
                          const SizedBox(height: PregoSpacing.sm),
                          _QuietButton(
                            key: const Key("sesori-first-setup-open-settings"),
                            label: loc.settingsTitle,
                            onTap: onOpenSettings,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Picks one of the suggested tools. The first starts selected, so the button
/// always works.
class const _ChooseToolPage({
  super.key,
  required final List<SesoriEligibleHarness> harnesses,
  required final Set<String> installable,
  required final String computer,
  required final String Function({required String pluginId}) nameOf,
  required final void Function({required String pluginId}) onPick,
  required final VoidCallback onOpenSettings,
}) extends StatefulWidget {
  @override
  State<_ChooseToolPage> createState() => _ChooseToolPageState();
}

class _ChooseToolPageState() extends State<_ChooseToolPage> {
  SesoriSuggestedTool _picked = SesoriSuggestedTool.values.first;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final pickedId = _picked.harness.name;
    final name = widget.nameOf(pluginId: pickedId);
    final harness = widget.harnesses.where((harness) => harness.pluginId == pickedId).firstOrNull;
    final action = harness == null ? SesoriFirstRunAction.setUp : SesoriFirstRunTool.of(harness: harness).action;
    final installs = action == SesoriFirstRunAction.install && widget.installable.contains(pickedId);
    return _SetupPage(
      onOpenSettings: widget.onOpenSettings,
      content: (
        id: "choose",
        waiting: false,
        headline: loc.sesoriFirstSetupChooseTitle,
        line: loc.sesoriFirstSetupChooseBody,
        body: [
          _Card(
            lifted: false,
            child: Column(
              children: [
                for (final (index, tool) in SesoriSuggestedTool.values.indexed) ...[
                  if (index > 0) Divider(height: 1, thickness: 1, color: context.prego.colors.borderSecondary),
                  _PickRow(
                    pluginId: tool.harness.name,
                    name: widget.nameOf(pluginId: tool.harness.name),
                    body: loc.sesoriFirstSetupToolBody(tool.maker, tool.plan),
                    selected: tool == _picked,
                    best: false,
                    onTap: () => setState(() => _picked = tool),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: PregoSpacing.lg),
          _MainButton(
            key: const Key("sesori-first-setup-pick"),
            label: switch (action) {
              SesoriFirstRunAction.install when installs => loc.sesoriFirstSetupInstall(name),
              SesoriFirstRunAction.signIn => loc.sesoriFirstRunSignIn,
              SesoriFirstRunAction.use => loc.sesoriFirstRunUseHarness(name),
              SesoriFirstRunAction.install ||
              SesoriFirstRunAction.wait ||
              SesoriFirstRunAction.setUp => loc.sesoriFirstSetupSetUp(name),
            },
            onTap: () => widget.onPick(pluginId: pickedId),
          ),
          if (installs) ...[
            const SizedBox(height: PregoSpacing.lg),
            _Note(
              text: _picked.runsMakersInstaller
                  ? loc.sesoriFirstSetupRunsInstaller(_picked.maker, widget.computer)
                  : loc.sesoriFirstSetupInstallsRelease(_picked.maker, widget.computer),
            ),
          ],
          const SizedBox(height: PregoSpacing.lg),
          _QuietButton(
            key: const Key("sesori-first-setup-back"),
            label: loc.sesoriFirstSetupBack,
            onTap: context.read<SesoriFirstSetupCubit>().leave,
          ),
        ],
      ),
    );
  }
}

/// Follows one tool from its install to its sign-in and on to ready.
class const _ToolSetupPage({
  super.key,
  required final String pluginId,
  required final String name,
  required final SesoriFirstSetupStep step,
  required final String computer,
  required final BridgePlatform platform,

  /// Whether another tool is ready, so the first run is worth going back to
  /// while this one installs.
  required final bool canLeaveInstall,
  required final VoidCallback onOpenHarness,
  required final VoidCallback onOpenSettings,
}) extends StatefulWidget {
  @override
  State<_ToolSetupPage> createState() => _ToolSetupPageState();
}

class _ToolSetupPageState() extends State<_ToolSetupPage> {
  final _code = TextEditingController();

  SesoriSuggestedTool? get _suggested => SesoriSuggestedTool.of(pluginId: widget.pluginId);

  /// Whose sign-in page opens.
  String get _maker => _suggested?.maker ?? widget.name;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authentication = context.select(
      (PluginManagementCubit cubit) => _authenticationOf(state: cubit.state),
    );
    return BlocListener<PluginManagementCubit, PluginManagementState>(
      listenWhen: (previous, current) => _authenticationOf(state: previous) != _authenticationOf(state: current),
      listener: (context, state) => _onAuthentication(authentication: _authenticationOf(state: state)),
      child: _SetupPage(
        onOpenSettings: widget.onOpenSettings,
        content: _content(authentication: authentication),
      ),
    );
  }

  /// This tool's sign-in, idle while another tool's runs.
  PluginAuthenticationPresentationState _authenticationOf({required PluginManagementState state}) {
    if (state is! PluginManagementReady) return const PluginAuthenticationPresentationState.idle();
    final ours = switch (state.authentication) {
      PluginAuthenticationPresentationIdle() => false,
      PluginAuthenticationPresentationSucceeded(:final pluginId) ||
      PluginAuthenticationPresentationCancelled(:final pluginId) => pluginId == widget.pluginId,
      PluginAuthenticationPresentationFailed(:final pluginId) => pluginId == widget.pluginId,
      PluginAuthenticationPresentationStarting() ||
      PluginAuthenticationPresentationChallenge() ||
      PluginAuthenticationPresentationBrowserOpening() ||
      PluginAuthenticationPresentationBrowserSwitchingToCode() ||
      PluginAuthenticationPresentationBrowserWaiting() ||
      PluginAuthenticationPresentationBrowserLaunchFailedState() ||
      PluginAuthenticationPresentationBrowserFinalizing() ||
      PluginAuthenticationPresentationCodeSubmitting() ||
      PluginAuthenticationPresentationCodeSubmitted() ||
      PluginAuthenticationPresentationCodeRetry() ||
      PluginAuthenticationPresentationCancelling() ||
      PluginAuthenticationPresentationCancellingUncertain() => state.authenticationPluginId == widget.pluginId,
    };
    return ours ? state.authentication : const PluginAuthenticationPresentationState.idle();
  }

  /// The user asked for the sign-in page, which opens once the computer has it.
  bool _opensPage = false;

  /// The code sign-in on screen. It outlives the sign-in when that ends by
  /// itself, so a wrong code is said where it was pasted.
  PluginAuthenticationPastedCodeChallenge? _codeSignIn;
  bool _codeSent = false;

  /// The user cancelled the sign-in, however its end is reported.
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    _trackCodeSignIn(authentication: _authenticationOf(state: context.read<PluginManagementCubit>().state));
  }

  void _trackCodeSignIn({required PluginAuthenticationPresentationState authentication}) {
    switch (authentication) {
      case PluginAuthenticationPresentationChallenge(
        challenge: PluginAuthenticationPastedCodePresentation(:final challenge),
      ):
        _codeSignIn = challenge;
        _codeSent = false;
      case PluginAuthenticationPresentationCodeSubmitting() || PluginAuthenticationPresentationCodeSubmitted():
        _codeSent = true;
      case PluginAuthenticationPresentationIdle() ||
          PluginAuthenticationPresentationStarting() ||
          PluginAuthenticationPresentationCancelling() ||
          PluginAuthenticationPresentationCancelled() ||
          PluginAuthenticationPresentationSucceeded():
        _codeSignIn = null;
      case PluginAuthenticationPresentationChallenge() ||
          PluginAuthenticationPresentationBrowserOpening() ||
          PluginAuthenticationPresentationBrowserSwitchingToCode() ||
          PluginAuthenticationPresentationBrowserWaiting() ||
          PluginAuthenticationPresentationBrowserLaunchFailedState() ||
          PluginAuthenticationPresentationBrowserFinalizing() ||
          PluginAuthenticationPresentationCodeRetry() ||
          PluginAuthenticationPresentationCancellingUncertain() ||
          PluginAuthenticationPresentationFailed():
        break;
    }
  }

  void _onAuthentication({required PluginAuthenticationPresentationState authentication}) {
    _trackCodeSignIn(authentication: authentication);
    final management = context.read<PluginManagementCubit>();
    switch (authentication) {
      case PluginAuthenticationPresentationStarting():
        // A new sign-in needs a new code.
        _code.clear();
        _cancelled = false;
        _opensPage = true;
      // The user asked for the page with Sign in. A device code is shown
      // first, and a browser sign-in opens its page itself.
      case PluginAuthenticationPresentationChallenge(challenge: PluginAuthenticationPastedCodePresentation())
          when _opensPage:
        _opensPage = false;
        unawaited(management.launchAuthenticationBrowser());
      case PluginAuthenticationPresentationSucceeded():
        unawaited(_finishSignIn(management: management));
      case PluginAuthenticationPresentationIdle() ||
          PluginAuthenticationPresentationChallenge() ||
          PluginAuthenticationPresentationBrowserOpening() ||
          PluginAuthenticationPresentationBrowserSwitchingToCode() ||
          PluginAuthenticationPresentationBrowserWaiting() ||
          PluginAuthenticationPresentationBrowserLaunchFailedState() ||
          PluginAuthenticationPresentationBrowserFinalizing() ||
          PluginAuthenticationPresentationCodeSubmitting() ||
          PluginAuthenticationPresentationCodeSubmitted() ||
          PluginAuthenticationPresentationCodeRetry() ||
          PluginAuthenticationPresentationCancelling() ||
          PluginAuthenticationPresentationCancellingUncertain() ||
          PluginAuthenticationPresentationCancelled() ||
          PluginAuthenticationPresentationFailed():
        break;
    }
  }

  /// Goes back to Sign in only if the computer still finds no login.
  Future<void> _finishSignIn({required PluginManagementCubit management}) async {
    await context.read<SesoriFirstSetupCubit>().recheck();
    if (!management.isClosed) management.dismissAuthentication();
  }

  void _signIn() {
    final management = context.read<PluginManagementCubit>();
    final state = management.state;
    final blocked = switch (state) {
      PluginManagementReady() when state.authenticationPluginId != null => context.loc.harnessAuthenticationBrowserBusy,
      PluginManagementReady() when state.harnessControlsBlocked(pluginId: widget.pluginId) =>
        context.loc.harnessAuthenticationConflict,
      PluginManagementReady() => null,
      PluginManagementLoading() ||
      PluginManagementUnsupported() ||
      PluginManagementFailure() => context.loc.harnessAuthenticationRequestFailed,
    };
    if (blocked != null) return PregoPopupAlertPresenter.of(context).show(title: blocked);
    unawaited(
      management.startAuthentication(
        computer: management.computer,
        pluginId: widget.pluginId,
        target: const PluginAuthenticationTarget.computer(),
      ),
    );
  }

  Future<void> _pasteCode() async {
    final text = await readClipboardText();
    if (!mounted) return;
    if (text == null) {
      return PregoPopupAlertPresenter.of(context).show(title: context.loc.sesoriFirstSetupPasteEmpty);
    }
    // Typed into while the clipboard was read.
    if (_code.text.isEmpty) _code.text = text;
  }

  Future<void> _copyCode({required String code}) => _copy(
    context: context,
    text: code,
    operation: "authentication code",
    copied: context.loc.harnessAuthenticationCodeCopied,
  );

  _SetupPageContent _content({required PluginAuthenticationPresentationState authentication}) {
    final loc = context.loc;
    final colors = context.prego.colors;
    final setup = context.read<SesoriFirstSetupCubit>();
    final pickAnother = _QuietButton(
      key: const Key("sesori-first-setup-pick-another"),
      label: loc.sesoriFirstSetupPickAnother,
      onTap: setup.leave,
    );
    switch (widget.step) {
      case SesoriFirstSetupChecking():
        return (
          id: "checking",
          waiting: true,
          headline: loc.sesoriFirstSetupCheckingTitle(widget.name, widget.computer),
          line: loc.sesoriFirstRunCheckingToolsNote,
          body: [
            _card(status: _BusyLine(text: loc.sesoriFirstRunChecking)),
            const SizedBox(height: PregoSpacing.lg),
            pickAnother,
          ],
        );
      case SesoriFirstSetupInstalling():
        return (
          id: "installing",
          waiting: true,
          headline: loc.sesoriFirstSetupInstallingTitle(widget.name, widget.computer),
          line: _suggested == null ? loc.sesoriFirstSetupStartNext : loc.sesoriFirstSetupSignInNext,
          body: [
            _card(status: _BusyLine(text: loc.sesoriFirstSetupInstalling)),
            const SizedBox(height: PregoSpacing.lg),
            _Note(
              text: switch (_suggested) {
                final tool? =>
                  tool.runsMakersInstaller
                      ? loc.sesoriFirstSetupLeaveWithInstaller(tool.maker)
                      : loc.sesoriFirstSetupLeaveWithRelease(tool.maker),
                null => loc.sesoriFirstSetupLeave,
              },
            ),
            if (widget.canLeaveInstall) ...[
              const SizedBox(height: PregoSpacing.lg),
              _QuietButton(
                key: const Key("sesori-first-setup-back"),
                label: loc.sesoriFirstSetupBack,
                onTap: setup.leave,
              ),
            ],
          ],
        );
      case SesoriFirstSetupInstallFailed(:final problem):
        return (
          id: "failed",
          waiting: false,
          headline: loc.sesoriFirstSetupFailedTitle(widget.name, widget.computer),
          line: _suggested == null ? loc.sesoriFirstSetupFailedBodyRetry : loc.sesoriFirstSetupFailedBody,
          body: [
            _card(
              status: _StatusLine(
                dot: colors.fgErrorPrimary,
                text: switch (problem) {
                  SesoriInstallProblem.stopped => loc.sesoriFirstSetupStopped(widget.computer),
                  SesoriInstallProblem.refused => loc.sesoriFirstSetupRefused,
                },
              ),
              actions: [
                _MainButton(
                  key: const Key("sesori-first-setup-retry"),
                  label: loc.sesoriRetry,
                  onTap: setup.retryInstall,
                ),
              ],
            ),
            const SizedBox(height: PregoSpacing.x2l),
            ..._commands(
              intro: loc.sesoriFirstSetupOrRunCommand(widget.computer),
              noticing: loc.sesoriFirstSetupNoticing,
            ),
            pickAnother,
          ],
        );
      case SesoriFirstSetupInstallByHand(:final update):
        return (
          id: "byHand",
          waiting: false,
          headline: update
              ? loc.sesoriFirstSetupUpdateTitle(widget.name, widget.computer)
              : loc.sesoriFirstSetupByHandTitle(widget.name, widget.computer),
          line: loc.sesoriFirstSetupByHandBody,
          body: [
            _card(
              status: update
                  ? _StatusLine(dot: colors.fgWarningPrimary, text: loc.sesoriFirstRunOutdated)
                  : _StatusLine(dot: colors.fgQuaternary, text: loc.sesoriFirstRunNotInstalled),
            ),
            const SizedBox(height: PregoSpacing.x2l),
            ..._commands(
              intro: loc.sesoriFirstSetupRunCommand(widget.computer),
              noticing: update ? loc.sesoriFirstSetupNoticingUpdate : loc.sesoriFirstSetupNoticing,
            ),
            pickAnother,
          ],
        );
      case SesoriFirstSetupBlocked(:final reason, :final hint, :final tried):
        final turnedOff = reason == SesoriHarnessUnavailableReason.turnedOff;
        return (
          id: "blocked",
          waiting: false,
          headline: loc.sesoriFirstSetupBlockedTitle(widget.name, widget.computer),
          line: switch (hint) {
            _ when turnedOff => loc.sesoriFirstSetupTurnedOffBody,
            null => loc.sesoriFirstSetupFailedBodyRetry,
            _ => loc.sesoriFirstSetupHintBody(widget.computer),
          },
          body: [
            _card(
              status: _StatusLine(
                dot: colors.fgWarningPrimary,
                text: sesoriHarnessUnavailableText(loc: loc, reason: reason),
              ),
              actions: [
                if (hint != null && !turnedOff) ...[
                  PregoInlineCodeText(
                    text: hint,
                    style: context.prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary),
                  ),
                  const SizedBox(height: PregoSpacing.lg),
                ],
                _MainButton(
                  key: const Key("sesori-first-setup-start"),
                  label: turnedOff ? loc.sesoriFirstSetupTurnOn(widget.name) : loc.sesoriRetry,
                  onTap: () => unawaited(setup.start()),
                ),
              ],
            ),
            if (tried) ...[
              const SizedBox(height: PregoSpacing.lg),
              _Note(text: loc.sesoriFirstSetupStillBlocked, failed: true),
            ],
            const SizedBox(height: PregoSpacing.lg),
            pickAnother,
          ],
        );
      case SesoriFirstSetupNeedsSettings(:final reason):
        return (
          id: "needsSettings",
          waiting: false,
          headline: loc.sesoriFirstSetupBlockedTitle(widget.name, widget.computer),
          line: loc.sesoriFirstSetupBlockedBody,
          body: [
            _card(
              status: _StatusLine(
                dot: colors.fgWarningPrimary,
                text: sesoriHarnessUnavailableText(loc: loc, reason: reason),
              ),
              actions: [
                _MainButton(
                  key: const Key("sesori-first-setup-tool-settings"),
                  label: loc.sesoriFirstSetupOpenToolSettings,
                  onTap: widget.onOpenHarness,
                ),
              ],
            ),
            const SizedBox(height: PregoSpacing.lg),
            pickAnother,
          ],
        );
      case SesoriFirstSetupSignIn():
        return _signInContent(authentication: authentication, pickAnother: pickAnother);
      case SesoriFirstSetupReady():
        return (
          id: "ready",
          waiting: true,
          headline: loc.sesoriFirstSetupReadyTitle(widget.name, widget.computer),
          line: loc.sesoriFirstSetupGettingStarted,
          body: [
            _card(
              status: _StatusLine(dot: colors.fgSuccessPrimary, text: loc.sesoriFirstRunReady),
            ),
          ],
        );
    }
  }

  _SetupPageContent _signInContent({
    required PluginAuthenticationPresentationState authentication,
    required Widget pickAnother,
  }) {
    final loc = context.loc;
    final colors = context.prego.colors;
    _SetupPageContent signIn({required String note, bool failed = false}) => (
      id: "signIn",
      waiting: false,
      headline: loc.sesoriFirstSetupInstalledTitle(widget.name, widget.computer),
      line: loc.sesoriFirstSetupSignInLeft,
      body: [
        _card(
          status: _StatusLine(dot: colors.fgWarningPrimary, text: loc.sesoriFirstRunInstalledNeedsSignIn),
          actions: [
            _MainButton(
              key: const Key("sesori-first-setup-sign-in"),
              label: loc.sesoriFirstRunSignIn,
              onTap: _signIn,
            ),
          ],
        ),
        const SizedBox(height: PregoSpacing.lg),
        _Note(text: note, failed: failed),
        const SizedBox(height: PregoSpacing.lg),
        pickAnother,
      ],
    );
    _SetupPageContent busy({required String status}) => (
      id: "signInBusy",
      waiting: true,
      headline: loc.sesoriFirstSetupInstalledTitle(widget.name, widget.computer),
      line: loc.sesoriFirstSetupSignInLeft,
      body: [_card(status: _BusyLine(text: status))],
    );
    _SetupPageContent open({
      required PluginAuthenticationChallenge challenge,
      required String? problem,
      bool ended = false,
      bool cancelling = false,
      bool pageClosed = false,
    }) => _openSignIn(
      challenge: challenge,
      problem: problem,
      ended: ended,
      cancelling: cancelling,
      pageClosed: pageClosed,
    );
    return switch (authentication) {
      PluginAuthenticationPresentationIdle() => signIn(note: loc.sesoriFirstSetupSignInNote(_maker)),
      PluginAuthenticationPresentationCancelled() => signIn(note: loc.sesoriFirstSetupSignInCancelled),
      // Stopping a sign-in can make the tool report it as failed.
      PluginAuthenticationPresentationFailed(
        error: PluginAuthenticationPresentationRemoteError() ||
            PluginAuthenticationPresentationUncertain() ||
            PluginAuthenticationPresentationNotFound(),
      )
          when _cancelled =>
        signIn(note: loc.sesoriFirstSetupSignInCancelled),
      PluginAuthenticationPresentationFailed(:final error) => switch (_codeSignIn) {
        final codeSignIn? => open(
          challenge: codeSignIn,
          problem: _codeSent && error is PluginAuthenticationPresentationRemoteError
              ? loc.sesoriFirstSetupCodeRefused
              : loc.sesoriFirstSetupSignInEnded,
          ended: true,
        ),
        null => signIn(note: _signInProblem(error: error), failed: true),
      },
      PluginAuthenticationPresentationStarting() => busy(status: loc.harnessAuthenticationPreparing),
      PluginAuthenticationPresentationSucceeded() ||
      PluginAuthenticationPresentationBrowserFinalizing() ||
      PluginAuthenticationPresentationCodeSubmitting() ||
      PluginAuthenticationPresentationCodeSubmitted() => busy(status: loc.harnessAuthenticationFinalizing),
      PluginAuthenticationPresentationBrowserSwitchingToCode() => busy(status: loc.harnessAuthenticationGettingCode),
      PluginAuthenticationPresentationCancelling() => busy(status: loc.harnessAuthenticationCancelling),
      PluginAuthenticationPresentationCancellingUncertain(:final challenge) => open(
        challenge: challenge,
        problem: loc.harnessAuthenticationCancellingUncertain,
        cancelling: true,
      ),
      PluginAuthenticationPresentationChallenge(:final challenge) => open(
        challenge: challenge.challenge,
        problem: null,
      ),
      PluginAuthenticationPresentationBrowserOpening(:final challenge) ||
      PluginAuthenticationPresentationBrowserWaiting(:final challenge) => open(challenge: challenge, problem: null),
      PluginAuthenticationPresentationBrowserLaunchFailedState(:final challenge, :final reason) => open(
        challenge: challenge,
        pageClosed: reason == PluginAuthenticationBrowserRetryReason.pageClosed,
        problem: switch (reason) {
          PluginAuthenticationBrowserRetryReason.launchFailed => loc.harnessAuthenticationBrowserFailed,
          PluginAuthenticationBrowserRetryReason.busy => loc.harnessAuthenticationBrowserBusy,
          PluginAuthenticationBrowserRetryReason.pageClosed => loc.harnessAuthenticationPageClosed,
        },
      ),
      PluginAuthenticationPresentationCodeRetry(:final challenge, :final reason) => open(
        challenge: challenge,
        problem: switch (reason) {
          PluginAuthenticationCodeRetryReason.invalidCode => loc.harnessAuthenticationPastedCodeInvalid,
          PluginAuthenticationCodeRetryReason.notConfirmed => loc.harnessAuthenticationPastedCodeNotConfirmed,
        },
      ),
    };
  }

  /// The sign-in is open on the maker's page. [problem] says what went wrong
  /// with it. Once it [ended], opening the page starts a new one. While
  /// [cancelling], it takes nothing but another cancel. With [pageClosed]
  /// nothing went wrong: the user closed the page and can go on.
  _SetupPageContent _openSignIn({
    required PluginAuthenticationChallenge challenge,
    required String? problem,
    required bool ended,
    required bool cancelling,
    required bool pageClosed,
  }) {
    final loc = context.loc;
    final prego = context.prego;
    final management = context.read<PluginManagementCubit>();
    void sayWhy({required String problem}) => PregoPopupAlertPresenter.of(context).show(title: problem);
    Future<void> openPage() async {
      if (cancelling && problem != null) return sayWhy(problem: problem);
      if (ended) return _signIn();
      await management.launchAuthenticationBrowser();
    }

    void submitCode() {
      // The keyboard's Done, as an ended sign-in takes no code.
      if (ended) return unawaited(openPage());
      if (cancelling && problem != null) return sayWhy(problem: problem);
      unawaited(management.submitAuthenticationCode(code: _code.text));
    }

    final problemNote = [
      if (problem != null) ...[
        const SizedBox(height: PregoSpacing.md),
        // Under the code field, which starts at the left.
        _Note(text: problem, failed: !pageClosed, align: TextAlign.start),
      ],
    ];
    final (:title, :line, :actions) = switch (challenge) {
      PluginAuthenticationDeviceCodeChallenge(:final userCode) => (
        title: loc.sesoriFirstSetupDeviceCodeTitle(_maker),
        line: loc.sesoriFirstSetupCarryOn,
        actions: <Widget>[
          _CopyBox(
            key: const Key("sesori-first-setup-code"),
            text: userCode,
            style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary, letterSpacing: 2),
            tooltip: loc.harnessAuthenticationCopyCode,
            onCopy: () => unawaited(_copyCode(code: userCode)),
          ),
          const SizedBox(height: PregoSpacing.lg),
          _MainButton(
            key: const Key("sesori-first-setup-open-page"),
            label: loc.sesoriFirstSetupCopyCodeAndOpen,
            onTap: () async {
              await _copyCode(code: userCode);
              await openPage();
            },
          ),
          ...problemNote,
        ],
      ),
      PluginAuthenticationPastedCodeChallenge() => (
        title: loc.sesoriFirstSetupSigningInTitle(_maker),
        line: loc.sesoriFirstSetupPasteCode,
        actions: <Widget>[
          ValueListenableBuilder(
            valueListenable: _code,
            builder: (context, code, _) => PregoInputField(
              key: const Key("sesori-first-setup-code-input"),
              controller: _code,
              label: loc.harnessAuthenticationPastedCodeLabel,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => submitCode(),
              trailing: code.text.isEmpty
                  ? _CodeButton(
                      key: const Key("sesori-first-setup-paste-code"),
                      icon: TablerRegular.clipboard,
                      tooltip: loc.sesoriFirstSetupPasteButton,
                      onTap: () => unawaited(_pasteCode()),
                    )
                  : null,
            ),
          ),
          ...problemNote,
          const SizedBox(height: PregoSpacing.lg),
          if (ended)
            _MainButton(
              key: const Key("sesori-first-setup-open-page"),
              label: loc.sesoriFirstSetupOpenPageAgain,
              onTap: openPage,
            )
          else ...[
            _MainButton(
              key: const Key("sesori-first-setup-submit-code"),
              label: loc.sesoriFirstSetupSubmitCode,
              onTap: submitCode,
            ),
            const SizedBox(height: PregoSpacing.md),
            _QuietButton(
              key: const Key("sesori-first-setup-open-page"),
              label: loc.sesoriFirstSetupOpenPageAgain,
              onTap: openPage,
            ),
          ],
        ],
      ),
      PluginAuthenticationBrowserChallenge() => (
        title: loc.sesoriFirstSetupSigningInTitle(_maker),
        line: loc.sesoriFirstSetupCarryOn,
        actions: <Widget>[
          _MainButton(
            key: const Key("sesori-first-setup-open-page"),
            label: loc.sesoriFirstSetupOpenPageAgain,
            onTap: openPage,
          ),
          ...problemNote,
          if (!cancelling) ...[
            const SizedBox(height: PregoSpacing.md),
            _QuietButton(
              key: const Key("sesori-first-setup-use-code"),
              label: loc.harnessAuthenticationUseCode,
              onTap: management.useAuthenticationCode,
            ),
          ],
        ],
      ),
      PluginAuthenticationLinkChallenge(:final matchingCode) => (
        title: loc.sesoriFirstSetupSigningInTitle(_maker),
        line: [
          ?linkSignInSite(context: context, challenge: challenge),
          loc.sesoriFirstSetupCarryOn,
        ].join(" "),
        actions: <Widget>[
          if (matchingCode != null && !ended) ...[
            LinkSignInCode(key: const Key("sesori-first-setup-matching-code"), code: matchingCode),
            const SizedBox(height: PregoSpacing.lg),
          ],
          _MainButton(
            key: const Key("sesori-first-setup-open-page"),
            label: loc.sesoriFirstSetupOpenPageAgain,
            onTap: openPage,
          ),
          ...problemNote,
        ],
      ),
      PluginAuthenticationUnsupportedChallenge() => (
        title: loc.sesoriFirstSetupInstalledTitle(widget.name, widget.computer),
        line: loc.harnessAuthenticationUpdateRequired,
        actions: problemNote,
      ),
    };
    return (
      id: "signingIn",
      waiting: false,
      headline: title,
      line: line,
      body: [
        _card(
          status: ended || pageClosed
              ? _StatusLine(dot: prego.colors.fgWarningPrimary, text: loc.sesoriFirstRunInstalledNeedsSignIn)
              : _BusyLine(text: loc.sesoriFirstSetupWaitingForSignIn),
          actions: actions,
        ),
        const SizedBox(height: PregoSpacing.lg),
        _QuietButton(
          key: const Key("sesori-first-setup-cancel-sign-in"),
          label: loc.sesoriFirstSetupCancelSignIn,
          onTap: ended
              ? management.dismissAuthentication
              : () {
                  _cancelled = true;
                  unawaited(management.cancelAuthentication());
                },
        ),
      ],
    );
  }

  String _signInProblem({required PluginAuthenticationPresentationError error}) {
    final loc = context.loc;
    return switch (error) {
      PluginAuthenticationPresentationNotFound() => loc.harnessAuthenticationNotFound,
      PluginAuthenticationPresentationUnsupported() => loc.harnessAuthenticationUnsupported,
      PluginAuthenticationPresentationConflict(:final conflict)
          when conflict.reasons.contains(PluginAuthenticationConflictReason.updating) =>
        loc.harnessBeingUpdated(conflict.current.setup.displayName),
      PluginAuthenticationPresentationConflict() => loc.harnessAuthenticationConflict,
      PluginAuthenticationPresentationUncertain() => loc.sesoriFirstSetupSignInInterrupted,
      PluginAuthenticationPresentationInvalidChallenge() => loc.harnessAuthenticationInvalidChallenge,
      PluginAuthenticationPresentationRemoteError(:final message) => message,
      PluginAuthenticationPresentationRequestError() => loc.harnessAuthenticationRequestFailed,
    };
  }

  Widget _card({required Widget status, List<Widget> actions = const []}) => _Card(
    lifted: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ToolRow(pluginId: widget.pluginId, name: widget.name, status: status),
        if (actions.isNotEmpty) const SizedBox(height: PregoSpacing.xl),
        ...actions,
      ],
    ),
  );

  /// The maker's command to install or update the tool by hand; nothing for a tool
  /// without one.
  List<Widget> _commands({required String intro, required String noticing}) {
    final loc = context.loc;
    final prego = context.prego;
    final commands = _suggested?.installCommands(platform: widget.platform) ?? const [];
    if (commands.isEmpty) return const [];
    return [
      _Note(text: intro),
      const SizedBox(height: PregoSpacing.md),
      for (final command in commands) ...[
        _CopyBox(
          text: command,
          style: prego.textTheme.code.copyWith(color: prego.colors.textPrimary),
          tooltip: loc.sesoriFirstSetupCopyCommand,
          onCopy: () => unawaited(
            _copy(
              context: context,
              text: command,
              operation: "install command",
              copied: loc.sesoriFirstSetupCommandCopied,
            ),
          ),
        ),
        const SizedBox(height: PregoSpacing.md),
      ],
      if (commands.length > 1) ...[
        _Note(text: loc.sesoriFirstSetupTwoCommands),
        const SizedBox(height: PregoSpacing.md),
      ],
      _Note(text: noticing),
      const SizedBox(height: PregoSpacing.lg),
    ];
  }
}

Future<void> _copy({
  required BuildContext context,
  required String text,
  required String operation,
  required String copied,
}) async {
  final done = await copyTextToClipboard(text: text, operation: operation);
  if (!context.mounted) return;
  PregoPopupAlertPresenter.of(context).show(
    title: done ? copied : context.loc.sesoriFirstSetupCopyFailed,
    variant: done ? PregoPopupAlertsNotificationsVariant.success : PregoPopupAlertsNotificationsVariant.error,
  );
}

/// A line under a page's card. A [failed] one says what went wrong.
class const _Note({
  required final String text,
  final bool failed = false,
  final TextAlign align = TextAlign.center,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Text(
      text,
      textAlign: align,
      style: prego.textTheme.textSm.regular.copyWith(
        color: failed ? prego.colors.textErrorPrimary : prego.colors.textTertiary,
      ),
    );
  }
}

class const _MainButton({super.key, required final String label, required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _TapTarget(
    onTap: onTap,
    child: PregoButtonsSolid(
      label: label,
      hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
      size: PregoButtonsSolidSize.xl,
      fullWidth: true,
      labelWraps: true,
      onPressed: onTap,
    ),
  );
}

class const _QuietButton({super.key, required final String label, required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: _TapTarget(
      onTap: onTap,
      child: PregoButtonsSolid(
        label: label,
        hierarchy: PregoButtonsSolidHierarchy.link,
        size: PregoButtonsSolidSize.sm,
        labelWraps: true,
        onPressed: onTap,
      ),
    ),
  );
}

/// A small spinner before a status line.
class const _BusyLine({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Row(
      children: [
        const SizedBox.square(dimension: 14, child: PregoActivityIndicator(color: null)),
        const SizedBox(width: PregoSpacing.md),
        Expanded(
          child: Text(text, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary)),
        ),
      ],
    );
  }
}

/// Copies or pastes the text it sits beside.
class const _CodeButton({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    constraints: const BoxConstraints.tightFor(width: _minTapTarget, height: _minTapTarget),
    icon: Icon(icon, size: 20, color: context.prego.colors.fgPrimary),
  );
}

/// Text to copy, with its copy button.
class const _CopyBox({
  super.key,
  required final String text,
  required final TextStyle style,
  required final String tooltip,
  required final VoidCallback onCopy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgSecondary,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          PregoSpacing.lg,
          PregoSpacing.xs,
          PregoSpacing.xs,
          PregoSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(child: Text(text, style: style)),
            _CodeButton(icon: TablerRegular.copy, tooltip: tooltip, onTap: onCopy),
          ],
        ),
      ),
    );
  }
}
