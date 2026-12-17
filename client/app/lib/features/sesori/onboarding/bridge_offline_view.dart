part of "bridge_onboarding.dart";

/// How to bring an offline computer back, in the sheet Sesori's chat opens
/// while it is offline ([showComputerOfflineHelp]): the account's other online
/// computers to switch to ([OtherComputersCard]), then how to start that
/// computer's bridge (see [_StartBridgeInstructions]), and quiet "Why is this
/// needed?" and install links, the latter a disclosure for when the bridge
/// needs to be (re)installed, again by how it was installed: "Reinstall Sesori
/// Desktop" holds the Sesori Desktop download card, "Install commands" the CLI
/// installers, and for an unknown kind "Install options" holds both, the card
/// first. The chat itself names the computer and when it was last seen, and
/// offers the retry.
class const BridgeOfflineView({
  super.key,

  /// The computer the app is trying to reach, whose kind picks how to start
  /// and reinstall it. Null while the lookup has no answer, or when it failed
  /// (e.g. the phone itself is offline); every way is offered then.
  required final BridgeSummary? bridge,
  required final ComputerSwitchCallback onSwitchComputer,
}) extends StatefulWidget {
  @override
  State<BridgeOfflineView> createState() => _BridgeOfflineViewState();
}

class _BridgeOfflineViewState() extends State<BridgeOfflineView> {
  /// Whether the install disclosure is expanded.
  bool _showInstallCommands = false;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    const desktopCard = _DesktopDownloadCard(surface: OnboardingSurface.bridgeOffline);
    const commandBoxes = _InstallCommandBoxes(surface: OnboardingSurface.bridgeOffline);
    final (String disclosureLabel, List<Widget> installOptions) = switch (widget.bridge) {
      // Sesori Desktop is reinstalled from its download; the CLI installers
      // would install a second, standalone bridge.
      BridgeSummary(kind: BridgeKind.desktop) => (loc.projectsBridgeOfflineReinstallDesktop, const [desktopCard]),
      BridgeSummary(kind: BridgeKind.cli) => (loc.projectsBridgeOfflineInstallCommands, const [commandBoxes]),
      BridgeSummary(kind: null) || null => (
        loc.projectsBridgeOfflineInstallOptions,
        const [desktopCard, SizedBox(height: PregoSpacing.xl), commandBoxes],
      ),
    };
    // maintainState keeps the install boxes mounted while collapsed so the
    // selected install method survives closing and reopening the disclosure.
    final installCommands = Visibility(
      visible: _showInstallCommands,
      maintainState: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: PregoSpacing.lg),
          ...installOptions,
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OtherComputersCard(onSwitchComputer: widget.onSwitchComputer),
          const SizedBox(height: PregoSpacing.x5l),
          // Always visible: the bridge is already installed here, so the common
          // recovery is to (re)start it rather than reinstall.
          _StartBridgeInstructions(bridge: widget.bridge),
          const SizedBox(height: PregoSpacing.xl),
          const _WhyBridgeButton(surface: OnboardingSurface.bridgeOffline),
          const SizedBox(height: PregoSpacing.xs),
          // expanded semantics so screen readers announce the open/closed state
          // of the install-commands disclosure; MergeSemantics folds it onto the
          // button's own node.
          MergeSemantics(
            child: Semantics(
              expanded: _showInstallCommands,
              // A quiet link, the same weight as "Why is this needed?".
              child: Center(
                child: PregoButtonsSolid(
                  label: disclosureLabel,
                  hierarchy: PregoButtonsSolidHierarchy.tertiary,
                  size: PregoButtonsSolidSize.sm,
                  trailingIcon: _showInstallCommands ? TablerRegular.chevron_up : TablerRegular.chevron_down,
                  fullWidth: false,
                  onPressed: () => setState(() => _showInstallCommands = !_showInstallCommands),
                ),
              ),
            ),
          ),
          // Under reduced motion no wrapper at all: a zero-length AnimatedSize
          // would re-dirty itself mid-layout.
          context.isReducedMotion
              ? installCommands
              : AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: installCommands,
                ),
        ],
      ),
    );
  }
}

/// How to start the offline computer's bridge, by how it was installed: Sesori
/// Desktop starts its bundled bridge with the app and puts no `sesori-bridge`
/// command on PATH, so it gets no command box; the command-line bridge gets
/// the start command. When the kind is unknown (no bridge named, a bridge
/// registered before kind existed, or a server that does not report it), both
/// are shown, each labelled.
class const _StartBridgeInstructions({required final BridgeSummary? bridge}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary);
    Widget instruction(String text) => Text(text, textAlign: TextAlign.center, style: style);
    final runCommandBox = _CommandBoxFrame(
      child: _CommandActionRow(
        command: BridgeInstall.runCommand,
        reportCopied: (cubit) => cubit.reportRunCommandCopied(surface: OnboardingSurface.bridgeOffline),
        reportShared: (cubit) => cubit.reportRunCommandShared(surface: OnboardingSurface.bridgeOffline),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (bridge) {
        BridgeSummary(kind: BridgeKind.desktop, :final name) => [
          instruction(loc.projectsBridgeOfflineOpenDesktop(name)),
        ],
        BridgeSummary(kind: BridgeKind.cli) => [
          instruction(loc.projectsBridgeOfflineStartBridge),
          const SizedBox(height: PregoSpacing.md),
          runCommandBox,
        ],
        BridgeSummary(kind: null) || null => [
          instruction(loc.projectsBridgeOfflineDesktopOption),
          const SizedBox(height: PregoSpacing.lg),
          instruction(loc.projectsBridgeOfflineTerminalOption),
          const SizedBox(height: PregoSpacing.md),
          runCommandBox,
        ],
      },
    );
  }
}

/// Opens how to bring the offline computer back, from Sesori's chat: how to
/// start its bridge, the account's other online computers, and help. It
/// closes once it no longer applies: when another computer is picked from it,
/// or when the computer stops being offline (it came back, or the app moved
/// to another one).
Future<void> showComputerOfflineHelp({required BuildContext context}) {
  // The sheet's route may sit above the home's providers.
  final projects = context.read<ProjectListCubit>();
  final computers = context.read<ComputerSwitcherCubit>();
  final identity = context.read<BridgeIdentityCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.sesoriComputerOfflineHowToStart,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider<ProjectListCubit>.value(value: projects),
        BlocProvider<ComputerSwitcherCubit>.value(value: computers),
        BlocProvider<BridgeIdentityCubit>.value(value: identity),
      ],
      child: Builder(
        builder: (context) {
          // Only while this sheet is the route on top, so the pop closes it
          // and not a page opened from it.
          void close() {
            if (ModalRoute.of(context)?.isCurrent ?? false) context.pop();
          }

          return BlocListener<ProjectListCubit, ProjectListState>(
            listenWhen: (_, state) => state is! ProjectListBridgeDisconnected,
            listener: (_, _) => close(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BridgeOfflineView(
                  // The name resolves while the sheet is open, too.
                  bridge: switch (context.watch<BridgeIdentityCubit>().state) {
                    BridgeIdentityNamed(:final bridge) => bridge,
                    BridgeIdentityPending() || BridgeIdentityUnnamed() => null,
                  },
                  onSwitchComputer: ({required bridgeId, required source}) {
                    close();
                    switchComputer(bridgeId: bridgeId, source: source);
                  },
                ),
                // The fix is the command above, so help stays a quiet link.
                const _NeedHelpFooter(surface: OnboardingSurface.bridgeOffline),
              ],
            ),
          );
        },
      ),
    ),
  );
}
