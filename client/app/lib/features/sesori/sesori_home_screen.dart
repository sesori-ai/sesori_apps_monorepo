import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        FailureReporter,
        McpInventoryRequest,
        SesoriInboxAgentTag,
        SesoriInboxPage,
        SesoriInboxTodo,
        SesoriProfileSummary;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/routing/app_router.dart";
import "first_run_hand_off.dart";
import "onboarding/bridge_onboarding.dart";
import "sesori_agents_screen.dart";

/// Sesori's home: connecting a computer while none is connected, the first run
/// on a computer without Sesori, then the chat with the open profile and its
/// Inbox and Pull requests tabs.
///
/// [chatBuilder] builds the chat with a profile's orchestrator session; the
/// router passes the session screen in, so this feature does not import it.
/// It passes in the session list's computer actions the same way.
class const SesoriHomeScreen({
  super.key,
  required final SesoriChatBuilder chatBuilder,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => SesoriHomeCubit(
            profileService: getIt<SesoriProfileService>(),
            inboxRepository: getIt<InboxRepository>(),
            connectionService: getIt<ConnectionService>(),
            setupStore: getIt<SesoriSetupStore>(),
            chatService: getIt<SesoriChatService>(),
            inboxItemOpenService: getIt<InboxItemOpenService>(),
          ),
        ),
        // Installs a tool in the first run, and lives with the home so its page
        // is still there after a lost connection.
        BlocProvider(
          create: (_) => SesoriFirstSetupCubit(
            managementService: getIt<PluginManagementService>(),
            profileService: getIt<SesoriProfileService>(),
            lifecycleSource: getIt<LifecycleSource>(),
          ),
        ),
        // Runs the first setup's sign-in.
        BlocProvider(
          create: (_) => PluginManagementCubit(
            service: getIt<PluginManagementService>(),
            urlLauncher: getIt<UrlLauncher>(),
            textDrafts: getIt<HarnessTextDraftRepository>(),
          ),
        ),
        // Lives with the home, so the profile sheet opens on the counts sent
        // while it was closed.
        BlocProvider(
          create: (_) => ProfileSwitcherCubit(
            profileService: getIt<SesoriProfileService>(),
            inboxRepository: getIt<InboxRepository>(),
            connectionService: getIt<ConnectionService>(),
          ),
        ),
        BlocProvider(
          create: (_) => InboxCubit(
            profileService: getIt<SesoriProfileService>(),
            inboxRepository: getIt<InboxRepository>(),
            connectionService: getIt<ConnectionService>(),
            productAnalyticsService: getIt<ProductAnalyticsService>(),
            noteDrafts: getIt<TodoNoteDraftRepository>(),
            pageDrafts: getIt<PageDraftRepository>(),
            fileReferenceOpener: getIt<FileReferenceOpenService>(),
            failureReporter: getIt<FailureReporter>(),
            notificationCanceller: getIt<NotificationCanceller>(),
          ),
        ),
        // The Pull requests tab, and whether the profile has any for it to
        // show.
        BlocProvider(
          create: (_) => SesoriPullRequestsCubit(
            profileService: getIt<SesoriProfileService>(),
            agentsService: getIt<SesoriAgentsService>(),
            sessionRepository: getIt<SessionRepository>(),
            connectionService: getIt<ConnectionService>(),
          ),
        ),
        // The signed-in account the connect screen names. Created only when
        // that screen first reads it.
        BlocProvider(
          create: (_) => SettingsCubit(
            authSession: getIt<AuthSession>(),
            notificationRegistrationService: getIt<NotificationRegistrationService>(),
            productAnalyticsService: getIt<ProductAnalyticsService>(),
          ),
        ),
        // Asks for notifications after a message sent in the chat.
        BlocProvider(
          create: (_) => NotificationAskCubit(
            service: getIt<NotificationRegistrationService>(),
            drafts: getIt<ComposerDraftRepository>(),
            sessionRepository: getIt<SessionRepository>(),
          ),
        ),
        // Whether the header shows the developer-only voice button.
        BlocProvider(create: (_) => OmnioVoiceSwitchCubit(repository: getIt<OmnioRepository>())),
        // The weekly allowance line under the header.
        BlocProvider(
          create: (_) => WeeklyAllowanceCubit(
            repository: getIt<WeeklyAllowanceRepository>(),
            connectionService: getIt<ConnectionService>(),
          ),
        ),
      ],
      child: SesoriHomeView(
        chatBuilder: chatBuilder,
        onSwitchComputer: onSwitchComputer,
        onManageComputers: onManageComputers,
      ),
    );
  }
}

typedef SesoriChatBuilder = Widget Function({required String projectId, required String sessionId});

const _chatKey = ValueKey("chat");
const _pendingChatKey = ValueKey("pendingChat");

/// Sesori's home below the cubits [SesoriHomeScreen] provides.
@visibleForTesting
class const SesoriHomeView({
  super.key,
  required final SesoriChatBuilder chatBuilder,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final home = context.watch<SesoriHomeCubit>().state;
    // Only a change of surface rebuilds the home, not every project update.
    final surface = context.select(
      (ProjectListCubit cubit) => SesoriHomeSurface.of(home: home, projects: cubit.state),
    );
    // Only a live connection with an accepted handshake counts: a project
    // list can outlive it, and a refused one still fails the list.
    final computerOnline = context.select(
      (ConnectionOverlayCubit cubit) => switch (cubit.state) {
        ConnectionOverlayHidden(:final connected) => connected,
        ConnectionOverlayReconnecting() ||
        ConnectionOverlayConnectionLost() ||
        ConnectionOverlayBridgeOffline() ||
        ConnectionOverlayBridgeRestarting() => false,
      },
    );
    // The connect screen stays a moment once the computer connects, to say so.
    return ConnectArrivalHold(
      surface: surface,
      computerOnline: computerOnline,
      builder: _home,
    );
  }

  Widget _home({required BuildContext context, required SesoriHomeSurface surface, required bool arrived}) {
    final loc = context.loc;
    // A refused handshake is not the offline case the pages explain, so its
    // banner shows over them too.
    final refused = context.select(
      (ConnectionOverlayCubit cubit) => switch (cubit.state) {
        ConnectionOverlayConnectionLost(:final reason) => reason != ConnectionLostReason.dropped,
        ConnectionOverlayHidden() ||
        ConnectionOverlayReconnecting() ||
        ConnectionOverlayBridgeOffline() ||
        ConnectionOverlayBridgeRestarting() => false,
      },
    );
    void onOpenSettings() => unawaited(context.pushRoute(const AppRoute.settings()));
    void onProfiles() => unawaited(_openProfiles(context: context));
    // While Sesori can't load, the computer switcher and Settings stay one tap
    // away, as they do with no computer connected, so a phone paired to
    // another computer can still move to it.
    Widget underHeader({required Widget child}) => Column(
      key: child.key,
      children: [
        _HomeHeader(onSwitchComputer: onSwitchComputer, onManageComputers: onManageComputers),
        Expanded(child: child),
      ],
    );
    final Widget body = switch (surface) {
      // No computer was ever paired: set one up.
      SesoriHomeSurfaceConnectSetup() => _ConnectSetupHome(
        key: const ValueKey("connectSetup"),
        arrived: arrived,
        onSwitchComputer: onSwitchComputer,
        onManageComputers: onManageComputers,
      ),
      SesoriHomeSurfaceCheckingSetup() => underHeader(
        child: const Center(
          key: ValueKey("checkingSetup"),
          child: PregoActivityIndicator(color: null),
        ),
      ),
      // A paired computer opens on the chat at once, in its placeholder until
      // the computer answers.
      SesoriHomeSurfacePendingChat(:final reason) => _PendingChatShell(
        key: _pendingChatKey,
        reason: reason,
        refused: refused,
        onSwitchComputer: onSwitchComputer,
        onManageComputers: onManageComputers,
        onProfiles: onProfiles,
      ),
      SesoriHomeSurfaceBridgeUpdate(:final bridgeVersion) => underHeader(
        child: SesoriStatusView(
          key: const ValueKey("update"),
          leading: null,
          title: loc.sesoriUpdateTitle,
          body: loc.sesoriUpdateBody(bridgeVersion),
          actions: [
            PregoButtonsSolid(
              label: loc.bridgeUpdateHowTo,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.md,
              onPressed: () => unawaited(showBridgeUpdateSheet(context: context)),
            ),
          ],
        ),
      ),
      // It sits below the banner, which already keeps the status bar's inset.
      SesoriHomeSurfaceFirstRun(:final eligibleHarnesses, :final setup) => MediaQuery.removePadding(
        key: const ValueKey("firstRun"),
        context: context,
        removeTop: true,
        child: SesoriFirstSetupView(
          harnesses: eligibleHarnesses,
          setup: setup,
          computer: switch (context.watch<BridgeIdentityCubit>().state) {
            BridgeIdentityNamed(:final bridge) => bridge,
            BridgeIdentityPending() || BridgeIdentityUnnamed() => null,
          },
          otherTools: SesoriOtherToolsPresentation.sheet,
          onUse: ({required pluginId}) => unawaited(
            context.read<SesoriHomeCubit>().setUp(profileName: loc.sesoriDefaultProfileName, pluginId: pluginId),
          ),
          onOpenHarness: ({required pluginId}) => unawaited(
            _openHarnessSettings(
              context: context,
              route: AppRoute.settingsHarnessDetail(
                pluginId: pluginId,
                presentation: HarnessSettingsPresentation.modal,
                back: HarnessSettingsBack.opener,
              ),
            ),
          ),
          onOpenSettings: onOpenSettings,
        ),
      ),
      SesoriHomeSurfaceChat(:final profile, :final counts) => _SesoriChatShell(
        key: _chatKey,
        profile: profile,
        counts: counts,
        chatBuilder: chatBuilder,
        onSwitchComputer: onSwitchComputer,
        onManageComputers: onManageComputers,
        onProfiles: onProfiles,
      ),
    };
    final reducedMotion = context.isReducedMotion;
    final fade = reducedMotion ? Duration.zero : const Duration(milliseconds: 300);
    // The chat and its placeholder share one shape, so they only cross-fade.
    bool chatShaped(Widget child) => child.key == _chatKey || child.key == _pendingChatKey;
    // The chat and its placeholder show the banner under their header; every
    // other page sits below it, which keeps the status bar's inset.
    final bannerAbove = surface is! SesoriHomeSurfaceChat && surface is! SesoriHomeSurfacePendingChat;
    final statusBarInset = MediaQuery.paddingOf(context).top;
    return Scaffold(
      // The chat insets its own composer for the keyboard, which covers the
      // tab bar the way it covers any bottom bar.
      resizeToAvoidBottomInset: false,
      body: FirstRunHandOff(
        surface: surface,
        arrived: arrived,
        builder: ({required handingOff}) => Column(
          children: [
            // The setup checklist keeps only the status bar's inset, which its
            // header sits below, unless the computer was refused.
            if (bannerAbove)
              SafeArea(
                bottom: false,
                // The animator stays mounted so a refusal grows in rather than jumping.
                child: _AnimatedBanner(show: surface is! SesoriHomeSurfaceConnectSetup || refused),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: handingOff ? FirstRunHandOff.duration : fade,
                // Set once per page as it arrives, so the first chat leaves as quickly as any other.
                reverseDuration: fade,
                switchInCurve: handingOff ? Curves.linear : Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  // The first chat waits for the field to settle into its colour.
                  final opacity = handingOff && child.key == _chatKey
                      ? FirstRunHandOff.chatOpacity(animation: animation)
                      : animation;
                  return FadeTransition(
                    opacity: opacity,
                    // A page not yet visible takes no taps.
                    child: ListenableBuilder(
                      listenable: opacity,
                      builder: (_, child) => IgnorePointer(ignoring: opacity.value == 0, child: child),
                      child: chatShaped(child)
                          ? child
                          : SlideTransition(
                              position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(animation),
                              // A page leaving for the chat keeps the inset the banner gave it, so it stays put.
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(top: bannerAbove ? 0 : statusBarInset),
                                child: child,
                              ),
                            ),
                    ),
                  );
                },
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens harness settings at [route], the list or one harness's page, then
/// loads Sesori again: a harness set up there becomes one Sesori can use.
Future<void> _openHarnessSettings({required BuildContext context, required AppRoute route}) async {
  final cubit = context.read<SesoriHomeCubit>();
  await context.pushRoute<void>(route);
  if (!cubit.isClosed) await cubit.refresh();
}

/// What a tap on something that needs the computer says while Sesori's chat
/// waits for [reason].
String _pendingNote({required AppLocalizations loc, required SesoriChatPendingReason reason}) => switch (reason) {
  SesoriChatPendingReason.connecting => loc.sesoriConnecting,
  SesoriChatPendingReason.offline => loc.sesoriComputerOfflineNote,
  SesoriChatPendingReason.loadFailed => loc.sesoriLoadFailed,
};

/// The profile sheet. [context] is the home's, which outlives the chat's
/// placeholder, so the sheet follows the computer while it is open: New
/// profile says why it waits while the chat does, and opens its own page once
/// the sheet is away when the chat is live.
Future<void> _openProfiles({required BuildContext context}) {
  final home = context.read<SesoriHomeCubit>();
  final projects = context.read<ProjectListCubit>();
  final loc = context.loc;
  return showSesoriProfileSheet(
    context: context,
    cubit: context.read<ProfileSwitcherCubit>(),
    onNewProfile: () {
      if (context.mounted) unawaited(context.pushRoute(const AppRoute.sesoriNewProfile()));
    },
    newProfileBlockedNote: () => switch (SesoriHomeSurface.of(home: home.state, projects: projects.state)) {
      SesoriHomeSurfacePendingChat(:final reason) => _pendingNote(loc: loc, reason: reason),
      SesoriHomeSurfaceChat() ||
      SesoriHomeSurfaceCheckingSetup() ||
      SesoriHomeSurfaceConnectSetup() ||
      SesoriHomeSurfaceFirstRun() ||
      SesoriHomeSurfaceBridgeUpdate() => null,
    },
  );
}

/// The computer switcher and Settings, over every home that is not the chat.
class const _HomeHeader({
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: PregoSpacing.sm,
        children: [
          HomeComputerButton(onSwitchComputer: onSwitchComputer, onManageComputers: onManageComputers),
          SettingsGearButton(
            key: const Key("sesori-open-settings"),
            size: PregoButtonsIconGlassSize.lg,
            onPressed: () => unawaited(context.pushRoute(const AppRoute.settings())),
          ),
        ],
      ),
    );
  }
}

/// The home before any computer was paired: the setup checklist under the
/// computer switcher and Settings. Pulling down reconnects.
class const _ConnectSetupHome({
  super.key,

  /// Whether the computer has just connected; see [ConnectArrivalHold].
  required final bool arrived,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _HomeHeader(onSwitchComputer: onSwitchComputer, onManageComputers: onManageComputers),
        Expanded(
          child: CustomScrollView(
            // The refresh control needs overscroll, as on PregoGlassScaffold.
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              PregoSliverRefreshControl(
                onRefresh: () => context.read<ProjectListCubit>().reconnectBridge(),
                decorate: null,
                onPulledExtentChanged: null,
              ),
              ConnectSetupSlivers(arrived: arrived),
            ],
          ),
        ),
      ],
    );
  }
}

/// The chat's shape before the computer answers with it: the header, the
/// chat's placeholder and the tab bar, from the first frame. What needs the
/// computer says why it waits instead of doing nothing; the computer switcher
/// and Settings work as ever.
class const _PendingChatShell({
  super.key,
  required final SesoriChatPendingReason reason,

  /// Whether the computer refused the connection, which the banner explains
  /// even over the offline status.
  required final bool refused,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
  required final VoidCallback onProfiles,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final note = _pendingNote(loc: loc, reason: reason);
    final strip = SesoriTabBar.stripOf(context);
    void explain() => PregoPopupAlertPresenter.of(context).show(title: note);
    return PregoTopBarOverlay(
      backgroundColor: context.prego.colors.bgSurface1,
      bar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SesoriHomeHeader(
            profileName: null,
            othersWaiting: context.select<ProfileSwitcherCubit, bool>((cubit) => cubit.state.othersWaiting),
            // The profiles stay a tap away; New profile says why it waits.
            onProfiles: onProfiles,
            onAgents: explain,
            onCalendar: explain,
            onSwitchComputer: onSwitchComputer,
            onManageComputers: onManageComputers,
            subtitle: const WeeklyAllowanceLine(),
            onSettings: () => unawaited(context.pushRoute<void>(const AppRoute.settings())),
            // Voice needs the chat, which waits for the computer.
            onVoice: null,
            onShowChat: explain,
          ),
          // The offline status says the computer is offline itself.
          _AnimatedBanner(show: reason != SesoriChatPendingReason.offline || refused),
        ],
      ),
      child: Builder(
        builder: (context) => Stack(
          children: [
            Positioned.fill(
              child: MediaQuery(
                data: _tabsMedia(media: MediaQuery.of(context), strip: strip),
                child: SesoriChatPlaceholder(
                  blockedNote: note,
                  status: switch (reason) {
                    SesoriChatPendingReason.connecting => null,
                    SesoriChatPendingReason.offline => const _OfflineStatus(key: ValueKey("offline")),
                    SesoriChatPendingReason.loadFailed => const _LoadFailedStatus(key: ValueKey("loadFailed")),
                  },
                  // Only a load shimmers; a status says what is wrong instead.
                  showsRows: reason == SesoriChatPendingReason.connecting,
                  transcriptWidth: double.infinity,
                  composerWidth: double.infinity,
                  appearDelay: PregoShimmer.defaultAppearDelay,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: strip == null ? null : 0,
              bottom: 0,
              child: SesoriTabBar(
                strip: strip,
                selected: SesoriTab.chat,
                counts: null,
                showsPullRequests: false,
                onSelect: (tab) {
                  if (tab != SesoriTab.chat) explain();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The paired computer is offline: which one and since when, a retry, and
/// how to start it. While it restarts into an update, this follows the restart.
class const _OfflineStatus({super.key}) extends StatefulWidget {
  @override
  State<_OfflineStatus> createState() => _OfflineStatusState();
}

class _OfflineStatusState() extends State<_OfflineStatus> {
  late final Timer _ticker;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    // Keeps the computer's last-seen time current.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await context.read<ProjectListCubit>().reconnectBridge();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final bridge = switch (context.watch<BridgeIdentityCubit>().state) {
      BridgeIdentityNamed(:final bridge) => bridge,
      BridgeIdentityPending() || BridgeIdentityUnnamed() => null,
    };
    final restart = switch (context.watch<ConnectionOverlayCubit>().state) {
      final ConnectionOverlayBridgeRestarting restart => restart,
      ConnectionOverlayHidden() ||
      ConnectionOverlayReconnecting() ||
      ConnectionOverlayConnectionLost() ||
      ConnectionOverlayBridgeOffline() => null,
    };
    final status = _ChatStatus(
      key: ValueKey(restart?.step),
      children: [
        if (restart != null)
          ComputerRestartStatus(computerName: restart.computerName, app: restart.app, step: restart.step)
        else ...[
          ComputerOfflineHeading(bridge: bridge),
          const SizedBox(height: PregoSpacing.sm),
          Text(
            loc.sesoriComputerOfflineBody,
            textAlign: TextAlign.center,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
        ],
        // Nothing to press while a restart takes its usual time.
        if (restart?.step != BridgeRestartStep.restarting) ...[
          const SizedBox(height: PregoSpacing.lg),
          PregoButtonsSolid(
            key: const Key("sesori-offline-retry"),
            label: loc.sesoriRetry,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.md,
            fullWidth: false,
            isLoading: _retrying,
            onPressed: _retrying ? null : () => unawaited(_retry()),
          ),
          const SizedBox(height: PregoSpacing.xs),
          PregoButtonsSolid(
            key: const Key("sesori-offline-how-to-start"),
            label: loc.sesoriComputerOfflineHowToStart,
            hierarchy: PregoButtonsSolidHierarchy.tertiary,
            size: PregoButtonsSolidSize.sm,
            fullWidth: false,
            onPressed: () => unawaited(showComputerOfflineHelp(context: context)),
          ),
        ],
      ],
    );
    return AnimatedSwitcher(
      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
      child: status,
    );
  }
}

/// Sesori could not be loaded from the computer: a retry.
class const _LoadFailedStatus({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return _ChatStatus(
      children: [
        Text(
          loc.sesoriLoadFailed,
          textAlign: TextAlign.center,
          style: context.prego.textTheme.textMd.medium.copyWith(color: context.prego.colors.textPrimary),
        ),
        const SizedBox(height: PregoSpacing.lg),
        PregoButtonsSolid(
          label: loc.sesoriRetry,
          hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
          size: PregoButtonsSolidSize.md,
          fullWidth: false,
          onPressed: () {
            unawaited(context.read<SesoriHomeCubit>().refresh());
            // The same outage may have failed the project list too.
            unawaited(context.read<ProjectListCubit>().refreshIfFailed());
          },
        ),
      ],
    );
  }
}

/// A short status centred in the chat, scrolling once it outgrows its room.
class const _ChatStatus({super.key, required final List<Widget> children}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        // The tabs keep several scrolls mounted; none may take the route's.
        primary: false,
        padding: const EdgeInsets.all(PregoSpacing.x2l),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

/// The connection banner, growing in and out rather than pushing the page
/// down in one frame. [show] false keeps the animator mounted with no banner.
class const _AnimatedBanner({required final bool show}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PregoAnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      // Clear of a cutout or, on a foldable, the clock beside the page.
      child: SafeArea(
        top: false,
        bottom: false,
        child: (show ? ConnectionBanner.maybeFor(context) : null) ?? const SizedBox(width: double.infinity),
      ),
    );
  }
}

/// Says why Sesori wants to send notifications, before the system asks.
Future<void> _showNotificationAsk({required BuildContext context}) {
  final loc = context.loc;
  final prego = context.prego;
  return showPregoBottomSheet<void>(
    context: context,
    title: loc.sesoriNotificationAskTitle,
    showCloseButton: false,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.x2l,
        children: [
          Text(
            loc.sesoriNotificationAskBody,
            textAlign: TextAlign.center,
            style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary),
          ),
          PregoButtonsSolid(
            key: const Key("sesori-notification-ask-continue"),
            label: loc.sesoriNotificationAskContinue,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.lg,
            onPressed: () => sheetContext.pop(),
          ),
        ],
      ),
    ),
  );
}

class const _SesoriChatShell({
  super.key,
  required final SesoriProfileSummary profile,
  required final InboxCounts? counts,
  required final SesoriChatBuilder chatBuilder,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
  required final VoidCallback onProfiles,
}) extends StatefulWidget {
  @override
  State<_SesoriChatShell> createState() => _SesoriChatShellState();
}

class _SesoriChatShellState() extends State<_SesoriChatShell> {
  late SesoriTab _tab;

  /// Whether the open profile has shown pull requests since it opened. The
  /// PRs tab stays selected through the last one ending only then; one
  /// carried over from another profile without any gives way to Chat.
  bool _pullRequestsShown = false;

  late final FeedbackPromptCubit _feedbackPrompt;
  late final NotificationAskCubit _notificationAsk;
  late final SesoriHomeCubit _home;
  final _chatHome = SesoriChatHome();
  late final StreamSubscription<void> _chatRequests;
  late final StreamSubscription<InboxItemOpenRequest?> _inboxItemRequests;
  bool _homeInFront = true;

  @override
  void initState() {
    super.initState();
    _feedbackPrompt = context.read();
    _notificationAsk = context.read();
    _home = context.read();
    // A tapped Inbox notification waits for the Inbox rather than the chat.
    _tab = _home.inboxItemRequests.value == null ? SesoriTab.chat : SesoriTab.inbox;
    _inboxItemRequests = _home.inboxItemRequests.listen((request) {
      if (request != null) unawaited(_openRequestedItem(request: request));
    });
    _chatRequests = _home.chatRequests.listen((_) => _select(tab: SesoriTab.chat));
    // A list still loading or failed has shown nothing in this profile yet.
    _pullRequestsShown = switch (context.read<SesoriPullRequestsCubit>().state) {
      SesoriPullRequestsLoaded(:final pullRequests) => pullRequests.isNotEmpty,
      SesoriPullRequestsLoading() || SesoriPullRequestsLoadFailed() => false,
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs again whenever a sheet or page opens over home or closes.
    final wasInFront = _homeInFront;
    _homeInFront = ModalRoute.isCurrentOf(context) ?? true;
    // The user opened something else while a notification's item still loads.
    if (wasInFront && !_homeInFront) _home.dropInboxItem();
    _reportFront();
  }

  @override
  void didUpdateWidget(_SesoriChatShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another profile's chat, or this one's after Sesori restarted.
    _reportFront();
  }

  /// The system prompt follows however the sheet closes, so no tap or swipe on
  /// it goes unanswered.
  Future<void> _askForNotifications() async {
    await _showNotificationAsk(context: context);
    await _notificationAsk.ask();
  }

  void _reportFront() {
    _feedbackPrompt.setInboxInFront(home: _chatHome, isInFront: _homeInFront && _tab == SesoriTab.inbox);
    final chatSession = _tab == SesoriTab.chat ? widget.profile.orchestrator?.sessionId : null;
    _notificationAsk.setChatInFront(home: _chatHome, sessionId: _homeInFront ? chatSession : null);
    // What lies over the home is the notification's own check: the sheet of
    // the chat's question keeps the chat in front.
    _home.setChatInFront(home: _chatHome, sessionId: chatSession);
  }

  @override
  void dispose() {
    _feedbackPrompt.setInboxInFront(home: _chatHome, isInFront: false);
    _notificationAsk.setChatInFront(home: _chatHome, sessionId: null);
    _home.removeHome(home: _chatHome);
    unawaited(_chatRequests.cancel());
    unawaited(_inboxItemRequests.cancel());
    super.dispose();
  }

  void _onPullRequests({required SesoriPullRequestsState state}) {
    switch (state) {
      // Loading starts over for a profile that just opened.
      case SesoriPullRequestsLoading():
        _pullRequestsShown = false;
      case SesoriPullRequestsLoaded(:final pullRequests) when pullRequests.isNotEmpty:
        _pullRequestsShown = true;
      case SesoriPullRequestsLoaded():
        if (_tab == SesoriTab.pullRequests && !_pullRequestsShown) _select(tab: SesoriTab.chat);
      case SesoriPullRequestsLoadFailed():
        break;
    }
  }

  /// Shows the Chat tab when the agents pages close onto the chat.
  Future<void> _openAgents() async {
    final toChat = await context.pushRoute<SesoriReturnedToChat>(const AppRoute.sesoriAgents());
    if ((toChat ?? false) && mounted) _select(tab: SesoriTab.chat);
  }

  Future<void> _openSettings() => context.pushRoute<void>(const AppRoute.settings());

  void _select({required SesoriTab tab}) {
    if (tab == _tab) return;
    if (tab != SesoriTab.inbox) _home.dropInboxItem();
    FocusScope.of(context).unfocus();
    setState(() => _tab = tab);
    _reportFront();
  }

  /// Opens the Inbox a tapped notification asks for, and the item it names, if
  /// any, over it. The Inbox shows its spinner or Retry until it has loaded.
  /// Leaving the Inbox or opening something else meanwhile, or a newer tap,
  /// drops the item.
  Future<void> _openRequestedItem({required InboxItemOpenRequest request}) async {
    _select(tab: SesoriTab.inbox);
    final item = request.item;
    if (item == null) {
      _home.takeInboxItem(request: request);
      return;
    }
    final lookup = await context.read<InboxCubit>().findItem(kind: item.kind, id: item.itemId);
    // A home that goes away leaves the item for the next one.
    if (!mounted || lookup == null || !_home.takeInboxItem(request: request)) return;
    switch (lookup) {
      case InboxItemFound(item: InboxOpenPage(:final page)):
        _openPage(page: page);
      case InboxItemFound(item: InboxOpenTodo(:final todo)):
        _openTodo(todo: todo);
      case InboxItemGone() || InboxItemLookupFailed():
        break;
    }
    final note = inboxItemLookupNote(lookup: lookup, loc: context.loc);
    if (note == null) return;
    PregoPopupAlertPresenter.of(context).show(
      title: note,
      content: const PregoPopupAlertContent(),
      variant: PregoPopupAlertsNotificationsVariant.info,
    );
  }

  /// Opens one of the profile's question pages, and loads the lists again
  /// once it closes, so what the user answered there moves on.
  void _openPage({required SesoriInboxPage page}) {
    final inbox = context.read<InboxCubit>();
    unawaited(
      showInboxQuestionPage(
        context: context,
        createCubit: () => _createPageCubit(pageId: page.page.id),
        createFilePreviewCubit: _createFilePreviewCubit,
        pageId: page.page.id,
        title: page.page.title,
        source: page.forAgent?.name,
        openExternalLink: openExternalLink,
      ).then((_) {
        if (!inbox.isClosed) unawaited(inbox.refresh());
      }),
    );
  }

  PendingPageCubit _createPageCubit({required String pageId}) => PendingPageCubit(
    source: getIt<InboxQuestionPageSource>(param1: widget.profile.id, param2: pageId),
    drafts: getIt<PageDraftRepository>(),
    filePreviews: getIt<FilePreviewRepository>(),
    connectionService: getIt<ConnectionService>(),
    fileReferenceOpener: getIt<FileReferenceOpenService>(),
  );

  void _openAnswered({required List<String> pageIds}) => openAnsweredInboxPages(
    inbox: context.read<InboxCubit>(),
    pageIds: pageIds,
    openPage: _openPage,
    showInbox: () => _select(tab: SesoriTab.inbox),
  );

  void _openTodo({required SesoriInboxTodo todo}) => _showTodo(todo: todo, knownClosed: false);

  /// Shows [todo] in a sheet; [knownClosed] as [SesoriTodoDetail.knownClosed].
  void _showTodo({required SesoriInboxTodo todo, required bool knownClosed}) {
    unawaited(
      showSesoriTodo(
        context: context,
        todo: todo,
        openExternalLink: openExternalLink,
        createFilePreviewCubit: _createFilePreviewCubit,
        knownClosed: knownClosed,
        createMcpSignInCubit: _createMcpSignInCubit,
        createMcpServerSetupCubit: _createMcpServerSetupCubit,
        openIssueReportEditor: _openIssueReportEditor,
        openSender: _openSender,
      ),
    );
  }

  /// Opens a notification's sender: [agent]'s page, or Sesori's chat.
  void _openSender({required SesoriInboxAgentTag? agent}) {
    if (agent case SesoriInboxAgentTag(:final id, :final name)) {
      unawaited(context.pushRoute<void>(AppRoute.sesoriAgent(agentId: id, name: name)));
    } else {
      _select(tab: SesoriTab.chat);
    }
  }

  static McpSignInCubit _createMcpSignInCubit({required McpInventoryRequest inventory, required String serverKey}) =>
      McpSignInCubit(
        authentication: getIt<McpAuthenticationService>(),
        signIns: getIt<McpSignInService>(),
        inventory: inventory,
        serverKey: serverKey,
      );

  static McpServerSetupCubit _createMcpServerSetupCubit({required OnlyComputer computer, required String todoId}) =>
      McpServerSetupCubit(
        inbox: getIt<InboxRepository>(),
        servers: getIt<AddedMcpServersRepository>(),
        signIns: getIt<AddedMcpSignInService>(),
        profiles: getIt<SesoriProfileService>(),
        computer: computer,
        todoId: todoId,
      );

  static Future<void> _openIssueReportEditor({required BuildContext context, required IssueReportFromAgent origin}) =>
      showIssueReportEditor(context: context, origin: origin, createService: getIt.call<IssueReportService>);

  void _openTodoById({required String todoId}) => openInboxTodo(
    inbox: context.read<InboxCubit>(),
    todoId: todoId,
    openTodo: _openTodo,
    showInbox: () => _select(tab: SesoriTab.inbox),
    showGone: () => showSesoriTodoGone(context: context),
  );

  void _openSettledTodos({required List<String> todoIds}) => openSettledInboxTodos(
    inbox: context.read<InboxCubit>(),
    todoIds: todoIds,
    // The card is about its outcome: closed even while the lists catch up.
    openTodo: ({required todo}) => _showTodo(todo: todo, knownClosed: true),
    showInbox: () => _select(tab: SesoriTab.inbox),
    showGone: () => showSesoriTodoGone(context: context),
  );

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final profile = widget.profile;
    final counts = widget.counts;
    final orchestrator = profile.orchestrator;
    // The PRs tab shows once the profile has pull requests. While it is
    // selected it stays, saying so when the last one ends, rather than
    // moving the user to another tab; it goes once they leave it, or as
    // another profile without any opens.
    final showsPullRequests =
        context.select<SesoriPullRequestsCubit, bool>((cubit) => cubit.state.showsTab) ||
        _tab == SesoriTab.pullRequests;
    final tab = _tab;
    final strip = SesoriTabBar.stripOf(context);
    final voiceEnabled = context.select(
      (OmnioVoiceSwitchCubit cubit) => switch (cubit.state) {
        OmnioVoiceSwitchShown(:final enabled) => enabled,
        OmnioVoiceSwitchChecking() || OmnioVoiceSwitchHidden() => false,
      },
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<SesoriPullRequestsCubit, SesoriPullRequestsState>(
          listener: (_, state) => _onPullRequests(state: state),
        ),
        BlocListener<NotificationAskCubit, NotificationAskState>(
          listenWhen: (_, state) => state == NotificationAskState.asking,
          listener: (_, _) => unawaited(_askForNotifications()),
        ),
      ],
      // Sesori's ring, over the header and the chat: centred on the Chat tab
      // while the opening runs, then docked before the title on every tab.
      child: SesoriRingHost(
        sessionId: orchestrator?.sessionId,
        chatInView: tab == SesoriTab.chat,
        child: SesoriChatSearchHost(
          child: PregoTopBarOverlay(
            backgroundColor: context.prego.colors.bgSurface1,
            bar: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SesoriHomeHeader(
                  profileName: profile.name,
                  othersWaiting: context.select<ProfileSwitcherCubit, bool>((cubit) => cubit.state.othersWaiting),
                  onProfiles: widget.onProfiles,
                  onAgents: () => unawaited(_openAgents()),
                  onCalendar: () => unawaited(context.pushRoute(const AppRoute.sesoriCalendar())),
                  onSwitchComputer: widget.onSwitchComputer,
                  onManageComputers: widget.onManageComputers,
                  subtitle: const WeeklyAllowanceLine(),
                  onSettings: () => unawaited(_openSettings()),
                  onVoice: switch ((voiceEnabled, orchestrator)) {
                    (true, final orchestrator?) => () => unawaited(
                      showOmnioVoiceSheet(
                        context: context,
                        createCubit: () => OmnioVoiceCubit(
                          repository: getIt<OmnioRepository>(),
                          summaryRepository: getIt<VoiceSummaryRepository>(),
                          orchestratorService: getIt<OmnioOrchestratorService>(),
                          lifecycleSource: getIt<LifecycleSource>(),
                          sessionId: orchestrator.sessionId,
                        ),
                      ),
                    ),
                    _ => null,
                  },
                  onShowChat: () => _select(tab: SesoriTab.chat),
                ),
                const _AnimatedBanner(show: true),
              ],
            ),
            // The tabs scroll behind the header, which gives them their top safe area.
            child: Builder(
              builder: (context) => Stack(
                children: [
                  Positioned.fill(
                    child: MediaQuery(
                      data: _tabsMedia(media: MediaQuery.of(context), strip: strip),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _TabPage(
                            isSelected: tab == SesoriTab.chat,
                            child: SessionDetailRouteVisibility(
                              isVisible: tab == SesoriTab.chat,
                              // A profile switch cross-fades to the other chat
                              // rather than cutting to it.
                              child: AnimatedSwitcher(
                                duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
                                switchInCurve: Curves.easeOut,
                                switchOutCurve: Curves.easeIn,
                                layoutBuilder: (current, previous) =>
                                    Stack(fit: StackFit.expand, children: [...previous, ?current]),
                                // The chat fading out takes no taps, says nothing
                                // to screen readers and no longer counts as seen.
                                transitionBuilder: (child, animation) => FadeTransition(
                                  opacity: animation,
                                  child: AnimatedBuilder(
                                    animation: animation,
                                    builder: (context, _) {
                                      final leaving = animation.status == AnimationStatus.reverse;
                                      return IgnorePointer(
                                        ignoring: leaving,
                                        child: ExcludeSemantics(
                                          excluding: leaving,
                                          child: SessionDetailRouteVisibility(
                                            isVisible: !leaving && tab == SesoriTab.chat,
                                            child: child,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                child: orchestrator == null
                                    ? SesoriStatusView(
                                        key: ValueKey("restarting-${profile.id}"),
                                        leading: const PregoActivityIndicator(color: null),
                                        title: loc.sesoriRestartingTitle,
                                        body: loc.sesoriRestartingBody,
                                        actions: const [],
                                      )
                                    : KeyedSubtree(
                                        key: ValueKey(orchestrator.sessionId),
                                        child: SesoriChatActions(
                                          openAnsweredPages: _openAnswered,
                                          openTodo: _openTodoById,
                                          openSettledTodos: _openSettledTodos,
                                          undoSkillShare: context.read<SesoriHomeCubit>().undoSkillShare,
                                          createPendingPageCubit: _createPageCubit,
                                          // Focusing would raise the keyboard over the chat.
                                          composerTakesKeyboard: false,
                                          child: widget.chatBuilder(
                                            projectId: orchestrator.projectId,
                                            sessionId: orchestrator.sessionId,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          _TabPage(
                            isSelected: tab == SesoriTab.inbox,
                            // Clear of a cutout or, on a foldable, the clock beside the page.
                            child: SafeArea(
                              top: false,
                              bottom: false,
                              child: SesoriInboxView(onOpenPage: _openPage, onOpenTodo: _openTodo, showsHeading: true),
                            ),
                          ),
                          _TabPage(
                            isSelected: tab == SesoriTab.pullRequests,
                            child: const SafeArea(
                              top: false,
                              bottom: false,
                              child: SesoriPullRequestsView(openExternalLink: openExternalLink),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: strip == null ? null : 0,
                    bottom: 0,
                    child: SesoriTabBar(
                      strip: strip,
                      selected: tab,
                      counts: counts,
                      showsPullRequests: showsPullRequests,
                      onSelect: (tab) => _select(tab: tab),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The tabs run under the floating tab bar, so they treat it as their
/// bottom safe area. The keyboard covers the bar; like the system's own
/// safe area, the padding shrinks as the keyboard grows, so the composer
/// rises smoothly instead of dropping by the bar's height first. In a [strip]
/// the bar is beside the tabs, which then reach down to the edge.
MediaQueryData _tabsMedia({required MediaQueryData media, required GlassVerticalBarData? strip}) {
  if (strip != null) return media;
  final barViewPadding = math.max(media.viewPadding.bottom, SesoriTabBar.extentOf(media: media));
  return media.copyWith(
    padding: media.padding.copyWith(bottom: math.max(0, barViewPadding - media.viewInsets.bottom)),
    viewPadding: media.viewPadding.copyWith(bottom: barViewPadding),
  );
}

/// One tab's page. Every tab stays built, so the chat keeps its scroll and
/// draft; switching cross-fades between them.
class const _TabPage({required final bool isSelected, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !isSelected,
      child: ExcludeFocus(
        excluding: !isSelected,
        child: ExcludeSemantics(
          excluding: !isSelected,
          child: AnimatedOpacity(
            opacity: isSelected ? 1 : 0,
            duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The preview a page's, Question's or To-do's file link opens in when the
/// bridge runs on another computer.
FilePreviewCubit _createFilePreviewCubit({
  required FileReference reference,
  required OnlyComputer computer,
}) => FilePreviewCubit(
  computer: computer,
  repository: getIt<FilePreviewRepository>(),
  largeFiles: getIt<LargeFileLoadService>(),
  videos: getIt<VideoStreamService>(),
  reference: reference,
);
