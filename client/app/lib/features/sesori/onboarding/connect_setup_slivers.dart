part of "bridge_onboarding.dart";

void switchComputer({required String bridgeId, required ComputerSwitchSource source}) =>
    unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source));

/// Opens the Computers page from a computer menu. Settings goes under it so
/// Back from Computers lands there.
void manageComputers({required BuildContext context}) {
  context.pushRoute(const AppRoute.settings());
  context.pushRoute(const AppRoute.settingsComputers());
}

/// Sesori's home before any computer was paired: the setup checklist. "Need
/// help?" closes it in the space left below: pinned to the bottom while the
/// body is shorter than the viewport, and right after it once the body grows
/// taller, so it never covers the body.
class const ConnectSetupSlivers({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: ConnectBridgeChecklist()),
        SliverFillRemaining(hasScrollBody: false, child: _NeedHelpFooter(surface: OnboardingSurface.connectSetup)),
      ],
    );
  }
}

/// Opens how to bring the offline computer [bridge] back, from Sesori's chat:
/// how to start its bridge, the account's other online computers, and help.
Future<void> showComputerOfflineHelp({required BuildContext context, required BridgeSummary? bridge}) {
  // The sheet's route may sit above the home's providers.
  final projects = context.read<ProjectListCubit>();
  final computers = context.read<ComputerSwitcherCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.sesoriComputerOfflineHowToStart,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider<ProjectListCubit>.value(value: projects),
        BlocProvider<ComputerSwitcherCubit>.value(value: computers),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BridgeOfflineView(bridge: bridge, onSwitchComputer: switchComputer),
          // The fix is the command above, so help stays a quiet link.
          const _NeedHelpFooter(surface: OnboardingSurface.bridgeOffline),
        ],
      ),
    ),
  );
}

/// The quiet "Need help?" support menu closing an onboarding body, at the
/// bottom of the room it is given.
class const _NeedHelpFooter({required final OnboardingSurface surface}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PregoCentredSafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: PregoSpacing.xl),
          child: NeedHelpMenu(surface: surface, quiet: surface == OnboardingSurface.bridgeOffline),
        ),
      ),
    );
  }
}
