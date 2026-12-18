part of "bridge_onboarding.dart";

void switchComputer({required String bridgeId, required ComputerSwitchSource source}) =>
    unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source));

/// Opens the Computers page from a computer menu. Settings goes under it so
/// Back from Computers lands there.
void manageComputers({required BuildContext context}) {
  context.pushRoute(const AppRoute.settings());
  context.pushRoute(const AppRoute.settingsComputers());
}

/// Sesori's home before any computer was paired: the connect screen. "Need
/// help?" closes it in the space left below: pinned to the bottom while the
/// body is shorter than the viewport, and right after it once the body grows
/// taller, so it never covers the body.
class const ConnectSetupSlivers({
  super.key,

  /// Whether the computer has just connected; see [ConnectArrivalHold].
  required final bool arrived,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: ConnectBridgeChecklist(arrived: arrived)),
        const SliverFillRemaining(
          hasScrollBody: false,
          child: _NeedHelpFooter(surface: OnboardingSurface.connectSetup),
        ),
      ],
    );
  }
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
