part of "bridge_onboarding.dart";

/// "Email me the link" on the connect screen: the server emails the Sesori
/// Desktop link to the account's own address. The button waits while sending,
/// and every answer shows inline under it: the address it went to, or why it
/// did not go.
class const DesktopLinkEmailAction({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DesktopLinkEmailCubit(service: getIt<DesktopLinkEmailService>()),
      child: const _DesktopLinkEmailBody(),
    );
  }
}

class const _DesktopLinkEmailBody() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final state = context.watch<DesktopLinkEmailCubit>().state;
    final notice = switch (state) {
      DesktopLinkEmailIdle() || DesktopLinkEmailSending() => null,
      DesktopLinkEmailSentState(:final email) => (
        type: PregoInlineAlertsNotificationsType.success,
        title: loc.projectsOnboardingEmailLinkSentTitle,
        body: loc.projectsOnboardingEmailLinkSentBody(email),
      ),
      DesktopLinkEmailNotSentState(:final reason) => switch (reason) {
        DesktopLinkEmailNotSentReason.accountEmailMissing => (
          type: PregoInlineAlertsNotificationsType.warning,
          title: loc.projectsOnboardingEmailLinkNoEmailTitle,
          body: loc.projectsOnboardingEmailLinkNoEmailBody,
        ),
        DesktopLinkEmailNotSentReason.dailyLimitReached => (
          type: PregoInlineAlertsNotificationsType.warning,
          title: loc.projectsOnboardingEmailLinkLimitTitle,
          body: loc.projectsOnboardingEmailLinkLimitBody,
        ),
        DesktopLinkEmailNotSentReason.sendFailed => (
          type: PregoInlineAlertsNotificationsType.error,
          title: loc.projectsOnboardingEmailLinkFailedTitle,
          body: loc.projectsOnboardingEmailLinkFailedBody,
        ),
      },
    };

    final shown = switch (notice) {
      final notice? => Padding(
        key: ValueKey(state),
        padding: const EdgeInsets.only(top: PregoSpacing.md),
        child: Semantics(
          liveRegion: true,
          child: PregoInlineAlertsNotifications(type: notice.type, title: notice.title, supportingText: notice.body),
        ),
      ),
      null => const SizedBox(width: double.infinity),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PregoButtonsSolid(
          fullWidth: true,
          leadingIcon: TablerRegular.mail,
          label: loc.projectsOnboardingEmailLink,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.xl,
          isLoading: state is DesktopLinkEmailSending,
          onPressed: () => unawaited(context.read<DesktopLinkEmailCubit>().send()),
        ),
        // Under reduced motion no wrapper at all: a zero-length AnimatedSize
        // would re-dirty itself mid-layout.
        if (context.isReducedMotion)
          shown
        else
          AnimatedSize(
            duration: PregoMotion.standard,
            curve: PregoMotion.standardCurve,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(duration: PregoMotion.standard, child: shown),
          ),
      ],
    );
  }
}
