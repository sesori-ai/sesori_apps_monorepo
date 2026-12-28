part of "bridge_onboarding.dart";

/// The connect screen's body before any computer was paired, in Halo: the
/// presence ring waiting, a small label over a two-tone headline, the account
/// to sign in with on the computer, and that this phone listens for it. Sesori
/// Desktop leads: its address, "Send link to my computer" (share sheet), "Copy
/// link", "Email me the link" ([DesktopLinkEmailAction]), then one line sending
/// Windows to the terminal. Quiet "Why is this
/// needed?" and "Prefer the terminal?" links follow, the latter a disclosure
/// holding the two numbered command steps, each label carrying an "ⓘ" info
/// popover. After about two minutes a quiet "Still waiting?" checklist joins
/// them. When [arrived], the ring, label and headline say the computer
/// connected (see [ConnectArrivalHold]). The "Need help?" support menu
/// ([NeedHelpMenu]) closes the page below this body (see
/// [ConnectSetupSlivers]).
class const ConnectBridgeChecklist({super.key, required final bool arrived}) extends StatefulWidget {
  /// How long the screen waits before suggesting what to check.
  static const stillWaitingAfter = Duration(minutes: 2);

  @override
  State<ConnectBridgeChecklist> createState() => _ConnectBridgeChecklistState();
}

class _ConnectBridgeChecklistState() extends State<ConnectBridgeChecklist> {
  /// Whether the "Prefer the terminal?" disclosure is expanded.
  bool _showTerminalSteps = false;
  final GlobalKey _terminalStepsKey = GlobalKey();

  /// Whether the steps were just opened and still have to scroll into view.
  bool _revealTerminalSteps = false;

  /// Whether [ConnectBridgeChecklist.stillWaitingAfter] has passed.
  bool _stillWaiting = false;
  late final Timer _stillWaitingTimer;

  @override
  void initState() {
    super.initState();
    _stillWaitingTimer = Timer(ConnectBridgeChecklist.stillWaitingAfter, () => setState(() => _stillWaiting = true));
  }

  void _toggleTerminalSteps() {
    setState(() => _showTerminalSteps = _revealTerminalSteps = !_showTerminalSteps);
    // Without the growing animation nothing else reports that they are laid out.
    if (context.isReducedMotion) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTerminalSteps());
  }

  /// The steps open below the screen's edge, where nothing would seem to
  /// happen. Scrolls just far enough to show them.
  void _scrollToTerminalSteps() {
    final steps = _terminalStepsKey.currentContext;
    if (!_revealTerminalSteps || steps == null) return;
    _revealTerminalSteps = false;
    Scrollable.ensureVisible(
      steps,
      duration: context.isReducedMotion ? Duration.zero : PregoMotion.standard,
      curve: PregoMotion.standardCurve,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  void dispose() {
    _stillWaitingTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final colors = prego.colors;
    final reducedMotion = context.isReducedMotion;
    final arrived = widget.arrived;
    final account = context.select((SettingsCubit cubit) => cubit.state.account);

    /// Cross-fades the waiting and arrived versions of a line in place.
    Widget arrivalSwitch({required Widget child}) => AnimatedSwitcher(
      duration: reducedMotion ? Duration.zero : PregoMotion.standard,
      switchInCurve: PregoMotion.standardCurve,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(key: ValueKey(arrived), child: child),
    );

    final headlineStyle = prego.textTheme.displayXs.medium.copyWith(color: colors.textPrimary, height: 1.25);
    final (label, headline, headlineRest) = arrived
        ? (
            loc.projectsOnboardingConnectedLabel,
            loc.projectsOnboardingConnectedHeadline,
            loc.projectsOnboardingConnectedHeadlineRest,
          )
        : (
            loc.projectsOnboardingConnectLabel,
            loc.projectsOnboardingConnectHeadline,
            loc.projectsOnboardingConnectHeadlineRest,
          );

    // maintainState keeps the command boxes mounted while collapsed so the
    // selected OS group and install method survive closing and reopening the
    // disclosure.
    final terminalSteps = Visibility(
      key: _terminalStepsKey,
      visible: _showTerminalSteps,
      maintainState: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: PregoSpacing.lg),
          Text(
            loc.projectsOnboardingRunOnComputer,
            textAlign: TextAlign.center,
            style: prego.textTheme.textMd.regular.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: PregoSpacing.xl),
          // Step 1 — install: the OS segmented control drives the install-command
          // box; the numbered step label with its info popover sits between them.
          _InstallCommandBoxes(
            surface: OnboardingSurface.connectSetup,
            stepHeader: _InfoLabel(
              title: "1. ${loc.projectsOnboardingInstallStepTitle}",
              info: loc.projectsOnboardingInstallStepInfo,
            ),
          ),
          const SizedBox(height: PregoSpacing.xl),
          // Step 2 — start: a single, platform-independent command box.
          _InfoLabel(
            title: "2. ${loc.projectsOnboardingStartStepTitle}",
            info: loc.projectsOnboardingStartStepInfo,
          ),
          const SizedBox(height: PregoSpacing.xs),
          // Only a new window finds the command the installer just added.
          Text(
            loc.projectsOnboardingStartStepNewWindow,
            style: prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: PregoSpacing.md),
          _CommandBoxFrame(
            child: _CommandActionRow(
              command: BridgeInstall.runCommand,
              reportCopied: (cubit) => cubit.reportRunCommandCopied(surface: OnboardingSurface.connectSetup),
              reportShared: (cubit) => cubit.reportRunCommandShared(surface: OnboardingSurface.connectSetup),
            ),
          ),
          const SizedBox(height: PregoSpacing.xl),
        ],
      ),
    );

    // Under reduced motion no wrapper at all: a zero-length AnimatedSize would
    // re-dirty itself mid-layout.
    Widget growIn({required Widget child}) => reducedMotion
        ? child
        : AnimatedSize(
            duration: PregoMotion.standard,
            curve: PregoMotion.standardCurve,
            alignment: Alignment.topCenter,
            onEnd: _scrollToTerminalSteps,
            child: child,
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.x2l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The ring's glow and arrival ripple spread half a diameter beyond
          // it, inside this padding.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: PregoSpacing.x4l),
            child: Center(
              child: PregoPresence(
                phase: arrived ? PregoPresencePhase.arrived : PregoPresencePhase.waiting,
                diameter: _presenceDiameter,
                speaking: false,
              ),
            ),
          ),
          arrivalSwitch(
            child: Text(
              label.toUpperCase(),
              style: prego.textTheme.textXs.medium.copyWith(
                color: arrived ? colors.fgSuccessPrimary : colors.textTertiary,
                letterSpacing: 1.8,
              ),
            ),
          ),
          const SizedBox(height: PregoSpacing.md),
          arrivalSwitch(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: "$headline "),
                  TextSpan(
                    text: headlineRest,
                    style: headlineStyle.copyWith(color: colors.textTertiary),
                  ),
                ],
              ),
              style: headlineStyle,
            ),
          ),
          const SizedBox(height: PregoSpacing.md),
          Text(
            loc.projectsOnboardingConnectBody,
            style: prego.textTheme.textMd.regular.copyWith(color: colors.textSecondary),
          ),
          if (account case final account?) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(
              switch (account.email) {
                final email? => loc.projectsOnboardingSignedInAs(email, account.provider.label),
                null => loc.settingsAccountSignedInWith(account.provider.label),
              },
              style: prego.textTheme.textSm.medium.copyWith(color: colors.textPrimary),
            ),
          ],
          const SizedBox(height: PregoSpacing.md),
          _ListeningLine(arrived: arrived),
          const SizedBox(height: PregoSpacing.x3l),
          const _DesktopLinkRow(),
          const SizedBox(height: PregoSpacing.xl),
          Builder(
            builder: (buttonContext) => PregoButtonsSolid(
              fullWidth: true,
              leadingIcon: TablerRegular.share_3,
              label: loc.projectsOnboardingDesktopSendLink,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.xl,
              onPressed: () => unawaited(
                _shareDesktopLink(anchorContext: buttonContext, surface: OnboardingSurface.connectSetup),
              ),
            ),
          ),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            fullWidth: true,
            leadingIcon: TablerRegular.copy,
            label: loc.projectsOnboardingDesktopCopyLink,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.xl,
            onPressed: () => unawaited(_copyDesktopLink(context: context, surface: OnboardingSurface.connectSetup)),
          ),
          const SizedBox(height: PregoSpacing.md),
          const DesktopLinkEmailAction(),
          const SizedBox(height: PregoSpacing.md),
          Text(
            loc.projectsOnboardingWindowsLine,
            textAlign: TextAlign.center,
            style: prego.textTheme.textSm.regular.copyWith(color: colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.xl),
          const _WhyBridgeButton(surface: OnboardingSurface.connectSetup),
          const SizedBox(height: PregoSpacing.xs),
          // expanded semantics so screen readers announce the open/closed
          // state of the disclosure; MergeSemantics folds it onto the
          // button's own node.
          MergeSemantics(
            child: Semantics(
              expanded: _showTerminalSteps,
              // A quiet link, the same weight as "Why is this needed?".
              child: Center(
                child: PregoButtonsSolid(
                  label: loc.projectsOnboardingPreferTerminal,
                  hierarchy: PregoButtonsSolidHierarchy.tertiary,
                  size: PregoButtonsSolidSize.sm,
                  trailingIcon: _showTerminalSteps ? TablerRegular.chevron_up : TablerRegular.chevron_down,
                  fullWidth: false,
                  onPressed: _toggleTerminalSteps,
                ),
              ),
            ),
          ),
          growIn(child: terminalSteps),
          // Last, so it never moves a command the user is reading or copying.
          growIn(
            child: _stillWaiting && !arrived
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
                    child: _StillWaitingChecklist(provider: account?.provider),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// The ring's size on the connect screen.
const double _presenceDiameter = 104;

/// A dot and what the phone is doing: listening for the computer, or that it
/// connected.
class const _ListeningLine({required final bool arrived}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final loc = context.loc;
    return Row(
      spacing: PregoSpacing.sm,
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: arrived ? colors.fgSuccessPrimary : colors.fgBrandPrimary,
            ),
            child: const SizedBox.square(dimension: 7),
          ),
        ),
        Flexible(
          child: Text(
            arrived ? loc.projectsOnboardingConnectedLabel : loc.projectsOnboardingListening,
            style: prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// The Sesori Desktop address between hairlines, to type straight into the
/// computer's browser.
class const _DesktopLinkRow() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: colors.borderSecondary)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PregoSpacing.lg),
        child: Row(
          spacing: PregoSpacing.md,
          children: [
            Icon(TablerRegular.device_laptop, size: PregoIconSize.md, color: colors.textSecondary),
            Flexible(
              child: Text(
                BridgeInstall.desktopDownloadLabel,
                style: prego.textTheme.textMd.medium.copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What to check when no computer connected after
/// [ConnectBridgeChecklist.stillWaitingAfter]. [provider] names the account
/// to sign in with on the computer; without it that line is left out.
class const _StillWaitingChecklist({required final AuthProvider? provider}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final loc = context.loc;
    final items = [
      loc.projectsOnboardingStillWaitingOpen,
      if (provider case final provider?) loc.projectsOnboardingStillWaitingAccount(provider.label),
      loc.projectsOnboardingStillWaitingOnline,
      loc.projectsOnboardingStillWaitingRefresh,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: PregoSpacing.sm,
      children: [
        Text(
          loc.projectsOnboardingStillWaitingTitle,
          style: prego.textTheme.textSm.bold.copyWith(color: colors.textPrimary),
        ),
        for (final item in items)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: PregoSpacing.sm,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 2),
                child: Icon(TablerRegular.circle_check, size: PregoIconSize.sm, color: colors.textTertiary),
              ),
              Expanded(
                child: Text(item, style: prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary)),
              ),
            ],
          ),
      ],
    );
  }
}

/// Copies the Sesori Desktop link, confirms it in a popup and reports it for
/// [surface].
Future<void> _copyDesktopLink({required BuildContext context, required OnboardingSurface surface}) async {
  final popupAlertPresenter = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final cubit = context.read<ProjectListCubit>();
  if (!await copyTextToClipboard(text: BridgeInstall.desktopDownloadUrl, operation: "desktop link")) return;
  cubit.reportDesktopLinkCopied(surface: surface);
  popupAlertPresenter.show(
    title: loc.projectsOnboardingDesktopLinkCopied,
    variant: PregoPopupAlertsNotificationsVariant.info,
  );
}

/// Hands the Sesori Desktop link to the share sheet and reports a confirmed
/// share for [surface]. [anchorContext] is the button's own context, so the
/// iPad popover points at it.
Future<void> _shareDesktopLink({required BuildContext anchorContext, required OnboardingSurface surface}) async {
  final cubit = anchorContext.read<ProjectListCubit>();
  final shared = await _shareFromAnchor(
    anchorContext: anchorContext,
    params: (origin) => ShareParams(uri: Uri.parse(BridgeInstall.desktopDownloadUrl), sharePositionOrigin: origin),
    failureMessage: "Failed to share desktop link",
  );
  if (shared) cubit.reportDesktopLinkShared(surface: surface);
}

/// The Sesori Desktop card in the bridge-offline reinstall disclosure
/// ([BridgeOfflineView]): Sesori Desktop bundles the bridge, so downloading it
/// and signing in connects this phone with no terminal. Shows the download
/// address to read off the phone, then hands the link to the computer through
/// the share sheet (AirDrop, messages) or the clipboard. Shares the command
/// boxes' bordered chrome ([_CommandBoxFrame]). [surface] is reported with its
/// analytics.
class const _DesktopDownloadCard({required final OnboardingSurface surface}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final colors = prego.colors;

    return _CommandBoxFrame(
      child: Container(
        color: colors.bgSurface2,
        padding: const EdgeInsets.all(PregoSpacing.x2l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.projectsOnboardingDesktopTitle,
              textAlign: TextAlign.center,
              style: prego.textTheme.textMd.bold.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: PregoSpacing.xs),
            Text(
              loc.projectsOnboardingDesktopBody,
              textAlign: TextAlign.center,
              style: prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: PregoSpacing.lg),
            // The address itself, above the buttons, for typing it straight
            // into the computer's browser.
            Text(
              BridgeInstall.desktopDownloadLabel,
              textAlign: TextAlign.center,
              style: prego.textTheme.textMd.bold.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: PregoSpacing.xl),
            Builder(
              builder: (buttonContext) => PregoButtonsSolid(
                fullWidth: true,
                leadingIcon: TablerRegular.share_3,
                label: loc.projectsOnboardingDesktopSendLink,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.xl,
                onPressed: () => unawaited(_shareDesktopLink(anchorContext: buttonContext, surface: surface)),
              ),
            ),
            const SizedBox(height: PregoSpacing.md),
            PregoButtonsSolid(
              fullWidth: true,
              leadingIcon: TablerRegular.copy,
              label: loc.projectsOnboardingDesktopCopyLink,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.xl,
              onPressed: () => unawaited(_copyDesktopLink(context: context, surface: surface)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the native share sheet with [params] and reports whether the sheet
/// confirmed a handoff. iPad presents the sheet as a popover anchored to a
/// source rect, so it is derived from [anchorContext]'s box (an unanchored
/// sheet throws on iPad). Dismissing the sheet is reported through
/// [ShareResultStatus], not a throw, so a throw is a real platform failure with
/// nothing to recover: it is logged with [failureMessage].
Future<bool> _shareFromAnchor({
  required BuildContext anchorContext,
  required ShareParams Function(Rect? origin) params,
  required String failureMessage,
}) async {
  final renderObject = anchorContext.findRenderObject();
  final origin = renderObject is RenderBox && renderObject.attached && renderObject.hasSize
      ? renderObject.localToGlobal(Offset.zero) & renderObject.size
      : null;
  try {
    final result = await SharePlus.instance.share(params(origin));
    return result.status == ShareResultStatus.success;
  } on Object catch (error, stackTrace) {
    logw(failureMessage, error, stackTrace);
    return false;
  }
}

/// The "Why is this needed?" explainer button: a compact tertiary (ghost)
/// pill that opens the [_WhyBridgeInfoSheet] bottom sheet. Centred so the
/// stretch parent doesn't force it full-width. Shared by both empty Projects
/// states and the bridge-offline recovery view.
class const _WhyBridgeButton({
  /// The onboarding surface hosting the button, reported with the open event.
  required final OnboardingSurface surface,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Center(
      child: PregoButtonsSolid(
        fullWidth: false,
        leadingIcon: TablerRegular.info_circle,
        label: loc.projectsOnboardingPcStatusWhy,
        hierarchy: PregoButtonsSolidHierarchy.tertiary,
        size: PregoButtonsSolidSize.sm,
        onPressed: () {
          final presentation = showPregoModal<void>(
            context: context,
            title: loc.projectsOnboardingPcStatusWhy,
            builder: (_) => const _WhyBridgeInfoSheet(),
          );
          context.read<ProjectListCubit>().reportWhyBridgeOpened(surface: surface);
          unawaited(presentation);
        },
      ),
    );
  }
}

/// A command-box label with a trailing "ⓘ" info popover — e.g. "1. Install the
/// bridge ⓘ" on the connect onboarding. Tapping the icon opens a
/// [PregoInfoPopover] (glass on iOS, flat/`cue` on Android) anchored to it,
/// showing [info].
class const _InfoLabel({
  required final String title,
  required final String info,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary),
          ),
        ),
        PregoInfoPopover(
          message: info,
          triggerBuilder: (_, toggle) => Semantics(
            button: true,
            label: loc.projectsOnboardingStepInfoSemantics,
            // Put the tap action on the same node as the button role + label so
            // screen readers (VoiceOver/TalkBack) can activate the popover: a
            // child GestureDetector's tap action lands on a separate semantics
            // node the assistive-tech focus doesn't target.
            onTap: toggle,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: toggle,
                // 40×40 hit area keeps the tap target comfortably above the
                // touch-target minimum while the 14px glyph stays visually snug
                // against the step title via the small leading inset.
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: PregoSpacing.xs),
                      child: Icon(TablerRegular.info_circle, size: PregoIconSize.sm, color: prego.colors.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The onboarding support menu: a "Need help?" pill or quiet link
/// button that opens a flat anchored menu of support channels (email, Discord,
/// X), each launching an external link. Forced flat on every platform
/// ([PregoAnchorMenu.flat]) so the popup matches its flat trigger instead of
/// morphing in as glass.
class const NeedHelpMenu({
  super.key,

  /// The onboarding surface hosting the pill, reported with every event so
  /// help-seeking is attributable to the funnel step the user was on.
  required final OnboardingSurface surface,

  /// A plain link instead of a pill, for a surface whose own fix should
  /// outweigh asking for help.
  required final bool quiet,
}) extends StatelessWidget {
  /// Opens one of the "Need help?" contact links ([SupportLinks]) through the
  /// shared [openExternalLink] helper. Reports the tapped [channel] to
  /// analytics only after the platform confirms the handoff.
  Future<void> _openSupportLink({
    required ProjectListCubit cubit,
    required String url,
    required SupportChannel channel,
  }) async {
    final launched = await openExternalLink(url: Uri.parse(url), mode: UrlLaunchMode.externalApp);
    if (launched) {
      cubit.reportSupportLinkOpened(channel: channel, surface: surface);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return PregoAnchorMenu(
      flat: true,
      menuWidth: 200,
      triggerBuilder: (context, toggle) => PregoButtonsSolid(
        leadingIcon: quiet ? null : TablerRegular.help,
        label: loc.projectsOnboardingNeedHelp,
        hierarchy: quiet ? PregoButtonsSolidHierarchy.tertiary : PregoButtonsSolidHierarchy.secondary,
        size: quiet ? PregoButtonsSolidSize.sm : PregoButtonsSolidSize.xl,
        onPressed: () {
          // While the popup is up its barrier covers the trigger, so a pill
          // tap can only ever open the menu — safe to count as an open.
          toggle();
          context.read<ProjectListCubit>().reportNeedHelpMenuOpened(surface: surface);
        },
      ),
      entriesBuilder: () => [
        PregoMenuItem(
          leadingIcon: TablerRegular.mail,
          title: loc.projectsOnboardingNeedHelpEmail,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => unawaited(
            _openSupportLink(
              cubit: context.read<ProjectListCubit>(),
              url: SupportLinks.email,
              channel: SupportChannel.email,
            ),
          ),
        ),
        PregoMenuItem(
          leadingIcon: TablerRegular.brand_discord,
          title: loc.projectsOnboardingNeedHelpDiscord,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => unawaited(
            _openSupportLink(
              cubit: context.read<ProjectListCubit>(),
              url: SupportLinks.discord,
              channel: SupportChannel.discord,
            ),
          ),
        ),
        PregoMenuItem(
          // Tabler's pinned set ships the legacy bird glyph, not the X mark.
          leadingIcon: TablerRegular.brand_twitter,
          title: loc.projectsOnboardingNeedHelpX,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => unawaited(
            _openSupportLink(
              cubit: context.read<ProjectListCubit>(),
              url: SupportLinks.x,
              channel: SupportChannel.x,
            ),
          ),
        ),
      ],
    );
  }
}

/// The per-platform install commands: a flat iOS-style segmented control that
/// switches between the Unix (macOS/Linux/WSL) and Windows install groups, and
/// a single [_InstallCommandBox] showing the selected group's methods. Shared
/// by the connect-setup terminal disclosure ([ConnectBridgeChecklist]) and the
/// bridge-offline reconnect disclosure ([BridgeOfflineView]) so both stay in
/// sync; callers supply their own surrounding padding.
class const _InstallCommandBoxes({
  /// The surface hosting the boxes, stamped on the copy/share analytics of
  /// every install method built here.
  required final OnboardingSurface surface,

  /// Optional widget rendered between the OS segmented control and the install
  /// command box. The connect onboarding slots its "1. Install the bridge" step
  /// label here; the bridge-offline disclosure passes none and shows the switch
  /// directly above the box.
  final Widget? stepHeader,
}) extends StatefulWidget {
  @override
  State<_InstallCommandBoxes> createState() => _InstallCommandBoxesState();
}

class _InstallCommandBoxesState() extends State<_InstallCommandBoxes> {
  /// Index of the selected platform group; 0 (Unix) initially.
  int _selectedOs = 0;

  /// One install method entry with its copy/share analytics stamped from the
  /// method identity, the OS group it sits under, and this widget's surface.
  _InstallMethod _method({
    required String label,
    required String command,
    required BridgeInstallMethod method,
    required BridgeInstallOs os,
  }) {
    return _InstallMethod(
      label: label,
      command: command,
      method: method,
      os: os,
      surface: widget.surface,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;

    // The two platform groups the segmented control switches between. Built
    // per-frame so the labels/commands follow the active locale.
    final osGroups = <({String label, List<_InstallMethod> methods})>[
      (
        label: loc.projectsOnboardingInstallUnixLabel,
        methods: [
          _method(
            label: loc.projectsOnboardingInstallUnixMethod,
            command: BridgeInstall.macLinuxCommand,
            method: BridgeInstallMethod.curl,
            os: BridgeInstallOs.unix,
          ),
          _method(
            label: loc.projectsOnboardingInstallMethodNpm,
            command: BridgeInstall.npmCommand,
            method: BridgeInstallMethod.npm,
            os: BridgeInstallOs.unix,
          ),
          _method(
            label: loc.projectsOnboardingInstallMethodBun,
            command: BridgeInstall.bunCommand,
            method: BridgeInstallMethod.bun,
            os: BridgeInstallOs.unix,
          ),
        ],
      ),
      (
        label: loc.projectsOnboardingInstallWindowsLabel,
        methods: [
          _method(
            label: loc.projectsOnboardingInstallWindowsMethod,
            command: BridgeInstall.windowsCommand,
            method: BridgeInstallMethod.powershell,
            os: BridgeInstallOs.windows,
          ),
          _method(
            label: loc.projectsOnboardingInstallMethodNpm,
            command: BridgeInstall.npmCommand,
            method: BridgeInstallMethod.npm,
            os: BridgeInstallOs.windows,
          ),
          _method(
            label: loc.projectsOnboardingInstallMethodBun,
            command: BridgeInstall.bunCommand,
            method: BridgeInstallMethod.bun,
            os: BridgeInstallOs.windows,
          ),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OsSegmentedControl(
          labels: [for (final group in osGroups) group.label],
          selectedIndex: _selectedOs,
          onChanged: (index) => setState(() => _selectedOs = index),
        ),
        const SizedBox(height: PregoSpacing.xl),
        if (widget.stepHeader case final stepHeader?) ...[
          stepHeader,
          const SizedBox(height: PregoSpacing.xl),
        ],
        // Keyed by platform so switching groups remounts the box and resets its
        // method tab to the group's first entry (curl / native).
        _InstallCommandBox(
          key: ValueKey(_selectedOs),
          methods: osGroups[_selectedOs].methods,
        ),
      ],
    );
  }
}

/// Flat, non-glass segmented control that switches the install command group.
/// Matches the Figma's pill-shaped iOS segmented control — a fully-rounded track
/// with a rounded thumb that slides under the selected segment. Flutter's
/// [CupertinoSlidingSegmentedControl] can't be used because its track (9px) and
/// thumb (7px) corner radii are hardcoded constants with no override, and the
/// design wants a full pill; this is a compact reimplementation that reuses the
/// same adaptive iOS fills (so it themes in light and dark) with the prego text
/// theme for the labels. Selection is tap-driven — the two-segment switch has no
/// need for Cupertino's drag-to-slide gesture — and the thumb still animates.
class const _OsSegmentedControl({
  required final List<String> labels,
  required final int selectedIndex,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  /// iOS segmented-control thumb fill (white in light, grey in dark) and its
  /// subtle lift shadow, taken from Cupertino's own values so the thumb reads as
  /// native despite the rounder pill shape.
  static const CupertinoDynamicColor _thumbColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF636366),
  );
  static const List<BoxShadow> _thumbShadow = [
    BoxShadow(color: Color(0x1F000000), offset: Offset(0, 3), blurRadius: 8),
    BoxShadow(color: Color(0x0A000000), offset: Offset(0, 3), blurRadius: 1),
  ];

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final count = labels.length;

    return Container(
      height: 36,
      padding: const EdgeInsets.all(2),
      decoration: ShapeDecoration(
        color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
        shape: const StadiumBorder(),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / count;
          return Stack(
            fit: StackFit.expand,
            children: [
              // The sliding thumb: one segment wide, positioned under the
              // selected label and glided into place on selection change.
              AnimatedPositioned(
                duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                left: selectedIndex * segmentWidth,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: _thumbColor.resolveFrom(context),
                      shape: const StadiumBorder(),
                      shadows: _thumbShadow,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selectedIndex,
                        label: labels[i],
                        child: SelectionContainer.disabled(
                          child: MouseRegion(
                            cursor: i == selectedIndex ? SystemMouseCursors.basic : SystemMouseCursors.click,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: i == selectedIndex ? null : () => onChanged(i),
                              child: Center(
                                child: Text(
                                  labels[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  // Selected segment is bolded to highlight it,
                                  // matching the design.
                                  style:
                                      (i == selectedIndex
                                              ? prego.textTheme.textSm.bold
                                              : prego.textTheme.textSm.regular)
                                          .copyWith(color: prego.colors.textPrimary),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One selectable install method within an [_InstallCommandBox]: the tab
/// [label] (e.g. "curl", "npm"), the one-line [command] it installs with, and
/// the bounded dimensions its copy/share outcome intents report.
class const _InstallMethod({
  /// Tab label (literal tool name — not translated).
  required final String label,

  /// The one-line install command shown and copied when this tab is selected.
  required final String command,
  required final BridgeInstallMethod method,
  required final BridgeInstallOs os,
  required final OnboardingSurface surface,
});

/// One platform's install instruction box: a row of method tabs (e.g.
/// curl/npm/bun) and, below them, the monospace one-line command for the
/// selected method with copy and share actions. The platform group is chosen by
/// the [_OsSegmentedControl] above it; this box just renders the given
/// [methods]. Mirrors the Figma onboarding install box.
class const _InstallCommandBox({
  super.key,

  /// Selectable install methods; the first is selected initially.
  required final List<_InstallMethod> methods,
}) extends StatefulWidget {
  @override
  State<_InstallCommandBox> createState() => _InstallCommandBoxState();
}

class _InstallCommandBoxState() extends State<_InstallCommandBox> {
  int _selectedIndex = 0;

  _InstallMethod get _selected => widget.methods[_selectedIndex];

  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    final selected = _selected;

    return _CommandBoxFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Method tabs (curl/npm/bun); the selected one is highlighted and
          // drives the command shown below.
          Container(
            width: double.infinity,
            color: colors.bgSurface3,
            child: Row(
              spacing: PregoSpacing.sm,
              children: [
                for (var i = 0; i < widget.methods.length; i++) _buildTab(index: i),
              ],
            ),
          ),
          _CommandActionRow(
            command: selected.command,
            reportCopied: (cubit) => cubit.reportInstallCommandCopied(
              method: selected.method,
              os: selected.os,
              surface: selected.surface,
            ),
            reportShared: (cubit) => cubit.reportInstallCommandShared(
              method: selected.method,
              os: selected.os,
              surface: selected.surface,
            ),
            topDivider: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTab({required int index}) {
    final prego = context.prego;
    final colors = prego.colors;
    final method = widget.methods[index];
    final selected = index == _selectedIndex;
    return Semantics(
      button: true,
      selected: selected,
      label: method.label,
      // Transparent Material so the InkWell splash paints on top of the
      // bgSurface3 tab strip instead of behind it on the Scaffold's Material.
      child: Material(
        type: MaterialType.transparency,
        child: SelectionContainer.disabled(
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: selected ? null : () => setState(() => _selectedIndex = index),
            borderRadius: BorderRadius.circular(PregoRadius.sm),
            child: Padding(
              // 40px-tall tab: the 20px label line with 10px above and below —
              // off the spacing scale, so it is written out.
              padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: 10),
              // The selected tab reads as the active method (brand color); the
              // rest stay quiet in the tertiary text color. Both are bold to match
              // the Figma tab strip.
              child: Text(
                method.label,
                style: prego.textTheme.textSm.bold.copyWith(
                  color: selected ? colors.textPrimaryOnBrand : colors.textTertiary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The rounded, bordered chrome shared by the install-command box and the
/// bridge-offline "Start your bridge" box, so both command boxes read as the
/// same component. Clips [child] to the radius and paints the border on top.
class const _CommandBoxFrame({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PregoRadius.xl),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PregoRadius.xl),
        border: Border.all(color: colors.borderPrimary),
      ),
      child: child,
    );
  }
}

/// The command display plus copy/share actions, shared by the install-command
/// box and the bridge-offline "Start your bridge" box. Shows all of [command],
/// on as many monospace lines as it needs, since some users type it off the
/// phone, with copy and native-share buttons. [topDivider] draws the hairline separating this row
/// from the method tabs above it in the install box.
class const _CommandActionRow({
  required final String command,

  /// Dispatches the copy outcome through the owning Cubit after clipboard
  /// success. The host supplies the command's bounded identity.
  required final void Function(ProjectListCubit cubit) reportCopied,

  /// Dispatches the share outcome after the native sheet confirms a handoff.
  required final void Function(ProjectListCubit cubit) reportShared,
  final bool topDivider = false,
}) extends StatefulWidget {
  @override
  State<_CommandActionRow> createState() => _CommandActionRowState();
}

class _CommandActionRowState() extends State<_CommandActionRow> {
  Future<void> _copyCommand() async {
    final popupAlertPresenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final cubit = context.read<ProjectListCubit>();
    final command = widget.command;
    final reportCopied = widget.reportCopied;
    if (!await copyTextToClipboard(text: command, operation: "command")) return;
    reportCopied(cubit);
    popupAlertPresenter.show(
      title: loc.projectsOnboardingCommandCopied,
      variant: PregoPopupAlertsNotificationsVariant.info,
    );
  }

  Future<void> _shareCommand() async {
    final cubit = context.read<ProjectListCubit>();
    final command = widget.command;
    final reportShared = widget.reportShared;
    // Anchored to this row so the iPad popover points at the command.
    final shared = await _shareFromAnchor(
      anchorContext: context,
      params: (origin) => ShareParams(text: command, sharePositionOrigin: origin),
      failureMessage: "Failed to share command",
    );
    if (shared) reportShared(cubit);
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final loc = context.loc;
    final mono = prego.textTheme.code.copyWith(color: colors.textSecondary);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.bgSurface2,
        border: widget.topDivider ? Border(top: BorderSide(color: colors.borderSecondary)) : null,
      ),
      // Figma insets the command 20px from the box edge and lets the action
      // buttons set a one-line row's 44px height.
      padding: const EdgeInsetsDirectional.only(start: PregoSpacing.x2l),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: PregoSpacing.md),
              child: Text(widget.command, style: mono),
            ),
          ),
          const SizedBox(width: PregoSpacing.md),
          _CommandIconButton(
            icon: TablerRegular.copy,
            label: loc.projectsOnboardingCopyCommand,
            onTap: _copyCommand,
          ),
          // Hands the command to the native share sheet so it can be sent to the
          // machine that will run it (AirDrop, etc.).
          _CommandIconButton(
            icon: TablerRegular.share_3,
            label: loc.projectsOnboardingShareCommand,
            onTap: _shareCommand,
          ),
        ],
      ),
    );
  }
}

/// A 40×44 tap target rendering [icon] over the command surface, used for the
/// copy and share actions. Its height is what sets the command row's, so it
/// carries the box's full 44px inner height rather than the row padding it.
/// Transparent [Material] so the ripple paints on top of the surface fill
/// rather than behind it on the Scaffold's Material.
class const _CommandIconButton({
  required final IconData icon,
  required final String label,
  required final Future<void> Function() onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onTap,
          radius: 22,
          child: SizedBox(
            width: 40,
            height: 44,
            child: Center(
              child: Icon(icon, size: PregoIconSize.md, color: colors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}
