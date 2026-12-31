import "dart:async";
import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart"
    show FailureReporter, SesoriInboxAgentTag, SesoriInboxPage, SesoriInboxTodo, SesoriProfileSummary;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/open_on_computer.dart";
import "../../core/widgets/desktop_bridge_recovery_card.dart";
import "../../core/widgets/desktop_command_palette.dart";
import "../../core/widgets/desktop_connection_pill_slot.dart";
import "../../core/widgets/desktop_expansion.dart";
import "../../core/widgets/desktop_page_toolbar.dart";
import "../../core/widgets/desktop_panel_resize_handle.dart";
import "../../core/widgets/desktop_title_line.dart";
import "../../core/widgets/desktop_transcript_width.dart";
import "desktop_disconnected_status.dart";
import "desktop_file_access_card.dart";
import "desktop_file_access_setup_view.dart";
import "desktop_sesori_side_panel.dart";
import "desktop_todo_openers.dart";

/// Builds Sesori's chat with a profile's orchestrator session; the router
/// passes the session page in, so this feature does not import it.
typedef DesktopSesoriChatBuilder = Widget Function({required String projectId, required String sessionId});

/// The product's name, which is not translated.

/// Sesori's home on desktop: connecting a computer while none is connected,
/// the first run on a computer without Sesori, then
/// the open profile's chat in the middle and its Inbox, Calendar, Agents and
/// Pull requests in a panel at the trailing edge.
class const DesktopSesoriScreen({
  super.key,
  required final DesktopSesoriChatBuilder chatBuilder,

  /// Opens Settings, from the first run.
  required final VoidCallback onOpenSettings,

  /// Account settings, where a signed-out bridge's account is sorted out.
  required final VoidCallback onOpenAccountSettings,

  /// Opens one harness's settings page, completing once it closes.
  required final Future<void> Function({required String pluginId}) onOpenHarness,
  required final VoidCallback onNewProfile,

  /// Opens a session, such as an agent's from its page.
  required final SessionDetailSessionOpener onOpenSession,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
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
      // Installs a tool in the first run, and lives with the page so its setup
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
      // The panel's Pull requests tab, and whether the profile has any for it
      // to show.
      BlocProvider(
        create: (_) => SesoriPullRequestsCubit(
          profileService: getIt<SesoriProfileService>(),
          agentsService: getIt<SesoriAgentsService>(),
          sessionRepository: getIt<SessionRepository>(),
          connectionService: getIt<ConnectionService>(),
        ),
      ),
      // The panel's Agents tab, and the command palette's agents. Not lazy, so
      // the palette has them before the tab first opens.
      BlocProvider(
        lazy: false,
        create: (_) => AgentsCubit(
          profileService: getIt<SesoriProfileService>(),
          agentsService: getIt<SesoriAgentsService>(),
          sseEventTracker: getIt<SseEventTracker>(),
          connectionService: getIt<ConnectionService>(),
        ),
      ),
      // The weekly allowance line in the toolbar.
      BlocProvider(
        create: (_) => WeeklyAllowanceCubit(
          repository: getIt<WeeklyAllowanceRepository>(),
          connectionService: getIt<ConnectionService>(),
        ),
      ),
      // Whether Sesori's opening is done in each chat, for the toolbar's ring dock.
      BlocProvider(create: (_) => SesoriOpeningFlagsCubit(repository: getIt<SesoriOpeningRepository>())),
    ],
    child: DesktopSesoriView(
      chatBuilder: chatBuilder,
      onOpenSettings: onOpenSettings,
      onOpenAccountSettings: onOpenAccountSettings,
      onOpenHarness: onOpenHarness,
      onNewProfile: onNewProfile,
      createPendingPageCubit: ({required profileId, required pageId}) => PendingPageCubit(
        source: getIt<InboxQuestionPageSource>(param1: profileId, param2: pageId),
        drafts: getIt<PageDraftRepository>(),
        filePreviews: getIt<FilePreviewRepository>(),
        connectionService: getIt<ConnectionService>(),
        fileReferenceOpener: getIt<FileReferenceOpenService>(),
      ),
      panelContent: DesktopSesoriPanelContent(
        createFilePreviewCubit: ({required reference, required computer}) => FilePreviewCubit(
          computer: computer,
          repository: getIt<FilePreviewRepository>(),
          largeFiles: getIt<LargeFileLoadService>(),
          videos: getIt<VideoStreamService>(),
          reference: reference,
        ),
        createAgentCubit: ({required agentId}) => AgentDetailCubit(
          agentId: agentId,
          profileService: getIt<SesoriProfileService>(),
          agentsService: getIt<SesoriAgentsService>(),
          sseEventTracker: getIt<SseEventTracker>(),
          connectionService: getIt<ConnectionService>(),
          abortService: getIt<SessionAbortService>(),
          aiWriteService: getIt<SesoriAiWriteService>(),
        ),
        aiWritesOf: ({required agentId}) => getIt<SesoriAiWriteService>().of(target: agentId),
        loadAgentModels: getIt<SesoriAgentsService>().loadModels,
        createCalendarCubit: () => CalendarCubit(
          profileService: getIt<SesoriProfileService>(),
          agentsService: getIt<SesoriAgentsService>(),
          connectionService: getIt<ConnectionService>(),
        ),
        createSesoriWorkCubit: () => SesoriWorkCubit(
          profileService: getIt<SesoriProfileService>(),
          agentsRepository: getIt<AgentsRepository>(),
          sseEventTracker: getIt<SseEventTracker>(),
          connectionService: getIt<ConnectionService>(),
        ),
        openSession: onOpenSession,
      ),
    ),
  );
}

/// Sesori's home under [SesoriHomeCubit], [ProfileSwitcherCubit],
/// [InboxCubit], [SesoriPullRequestsCubit], [AgentsCubit] and the cockpit's
/// [DesktopSidePanelCubit] and [DesktopPageCommands].
@visibleForTesting
class const DesktopSesoriView({
  super.key,
  required final DesktopSesoriChatBuilder chatBuilder,
  required final VoidCallback onOpenSettings,

  /// Account settings, where a signed-out bridge's account is sorted out.
  required final VoidCallback onOpenAccountSettings,
  required final Future<void> Function({required String pluginId}) onOpenHarness,
  required final VoidCallback onNewProfile,
  required final PendingPageCubit Function({required String profileId, required String pageId}) createPendingPageCubit,
  required final DesktopSesoriPanelContent panelContent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final home = context.watch<SesoriHomeCubit>().state;
    // Only a change of surface rebuilds the page, not every project update.
    final surface = context.select(
      (ProjectListCubit cubit) => SesoriHomeSurface.of(home: home, projects: cubit.state),
    );
    Future<void> openHarness({required String pluginId}) async {
      final cubit = context.read<SesoriHomeCubit>();
      await onOpenHarness(pluginId: pluginId);
      // A harness set up there becomes one Sesori can use.
      if (!cubit.isClosed) await cubit.refresh();
    }

    // The chat opens at once, in its placeholder until the computer answers;
    // an offline computer says so in place of the placeholder's rows.
    String noteFor({required SesoriChatPendingReason reason}) => switch (reason) {
      SesoriChatPendingReason.connecting => loc.sesoriConnecting,
      SesoriChatPendingReason.offline => loc.sesoriComputerOfflineNote,
      SesoriChatPendingReason.loadFailed => loc.sesoriLoadFailed,
    };
    // This computer's own bridge is set up by the supervised recovery, so a
    // computer never paired is offline like any other here.
    // While the first setup may still be ahead, this computer's bridge starting
    // is no more known to end in the chat than one that has not answered.
    final checksSetup =
        surface is SesoriHomeSurfaceCheckingSetup ||
        (home is SesoriHomeLoading &&
            home.setupUnconfirmed &&
            DesktopDisconnectedStatus.startsThisComputer(context: context));
    SesoriChatPendingReason? pendingReasonOf({required SesoriHomeSurface surface}) => switch (surface) {
      SesoriHomeSurfacePendingChat(:final reason) => reason,
      SesoriHomeSurfaceConnectSetup() => SesoriChatPendingReason.offline,
      SesoriHomeSurfaceCheckingSetup() ||
      SesoriHomeSurfaceChat() ||
      SesoriHomeSurfaceFirstRun() ||
      SesoriHomeSurfaceBridgeUpdate() => null,
    };
    final pendingReason = checksSetup ? null : pendingReasonOf(surface: surface);
    final showsFileAccessSetup = context.select((FileAccessCubit cubit) => cubit.state.showsSetup);
    final fileAccessGranted = context.select(
      (FileAccessCubit cubit) => cubit.state == FileAccessState.justGranted || cubit.state == FileAccessState.granted,
    );
    final viewsThisComputer = context.select((ComputerSwitcherCubit cubit) => cubit.state.viewsThisComputer);
    // New profile reads the page's state when tapped, not when its menu
    // opened, so a menu left open across a reconnect lets it through.
    void newProfile() {
      final current = SesoriHomeSurface.of(
        home: context.read<SesoriHomeCubit>().state,
        projects: context.read<ProjectListCubit>().state,
      );
      switch (pendingReasonOf(surface: current)) {
        case final reason?:
          PregoPopupAlertPresenter.of(context).show(title: noteFor(reason: reason));
        case null:
          onNewProfile();
      }
    }

    Widget pendingChat({required SesoriChatPendingReason reason}) => _ChatWithPanel(
      key: const ValueKey("pendingChat"),
      // The panel keeps its place and tabs, which say why they wait.
      panel: TopBarLeadingClearance.remove(
        child: DesktopSesoriPendingPanel(note: noteFor(reason: reason)),
      ),
      onLayout: ({required autoHidden}) {},
      chat: SesoriChatPlaceholder(
        blockedNote: noteFor(reason: reason),
        status: switch (reason) {
          SesoriChatPendingReason.connecting => null,
          SesoriChatPendingReason.offline => DesktopDisconnectedStatus(
            key: const ValueKey("offline"),
            onOpenAccountSettings: onOpenAccountSettings,
          ),
          SesoriChatPendingReason.loadFailed => SesoriStatusView(
            key: const ValueKey("failed"),
            leading: null,
            title: loc.sesoriLoadFailed,
            body: null,
            actions: [
              PregoButtonsSolid(
                label: loc.sesoriRetry,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.md,
                onPressed: () {
                  unawaited(context.read<SesoriHomeCubit>().refresh());
                  // The same outage may have failed the project list too.
                  unawaited(context.read<ProjectListCubit>().refreshIfFailed());
                },
              ),
            ],
          ),
        },
        // A load shimmers on; a status saying what is wrong takes its place.
        showsRows: switch (reason) {
          SesoriChatPendingReason.connecting => true,
          SesoriChatPendingReason.offline => DesktopDisconnectedStatus.startsThisComputer(context: context),
          SesoriChatPendingReason.loadFailed => false,
        },
        transcriptWidth: desktopTranscriptWidth,
        composerWidth: desktopComposerWidth,
        appearDelay: PregoShimmer.defaultAppearDelay,
      ),
    );

    const checkingSetup = DesktopSetupCheckView(key: ValueKey("checkingSetup"));
    final Widget body = switch (surface) {
      SesoriHomeSurfaceCheckingSetup() => checkingSetup,
      _ when checksSetup => checkingSetup,
      SesoriHomeSurfacePendingChat(:final reason) => pendingChat(reason: reason),
      SesoriHomeSurfaceConnectSetup() => pendingChat(reason: SesoriChatPendingReason.offline),
      SesoriHomeSurfaceBridgeUpdate(:final bridgeVersion) => SesoriStatusView(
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
      // Full Disk Access comes first, while no pick is setting up: the pick's
      // setup decides where Sesori looks for projects. Only for this Mac's own
      // bridge, since access granted here does nothing for another computer.
      SesoriHomeSurfaceFirstRun(:final setup)
          when showsFileAccessSetup && viewsThisComputer && setup is! SesoriFirstRunSettingUp =>
        DesktopFileAccessSetupView(
          key: Key(fileAccessGranted ? "desktop-file-access-setup-granted" : "desktop-file-access-setup"),
          granted: fileAccessGranted,
          waiting: context.select((FileAccessCubit cubit) => cubit.state == FileAccessState.waiting),
          steps: context.read<FileAccessCubit>().steps,
          onOpenSettings: () => unawaited(
            openFileAccessSettings(context: context, open: context.read<FileAccessCubit>().openSystemSettingsAndWait),
          ),
          // Puts the screen away for this run, the docked card with it.
          onNotNow: context.read<FileAccessCubit>().dismiss,
          onGone: context.read<FileAccessCubit>().stopWaiting,
        ),
      SesoriHomeSurfaceFirstRun(:final eligibleHarnesses, :final setup) => SesoriFirstSetupView(
        key: const ValueKey("firstRun"),
        harnesses: eligibleHarnesses,
        setup: setup,
        computer: switch (context.watch<BridgeIdentityCubit>().state) {
          BridgeIdentityNamed(:final bridge) => bridge,
          BridgeIdentityPending() || BridgeIdentityUnnamed() => null,
        },
        otherTools: SesoriOtherToolsPresentation.menu,
        onUse: ({required pluginId}) => unawaited(
          context.read<SesoriHomeCubit>().setUp(profileName: loc.sesoriDefaultProfileName, pluginId: pluginId),
        ),
        onOpenHarness: ({required pluginId}) => unawaited(openHarness(pluginId: pluginId)),
        onOpenSettings: onOpenSettings,
      ),
      SesoriHomeSurfaceChat(:final profile, :final counts) => _SesoriChat(
        key: const ValueKey("chat"),
        profile: profile,
        counts: counts,
        chatBuilder: chatBuilder,
        onNewProfile: onNewProfile,
        createPendingPageCubit: createPendingPageCubit,
        panelContent: panelContent,
      ),
    };
    // The shell leaves a lost bridge to this page, which keeps the chat
    // while it is gone, so the recovery card docks under it.
    final chatWithoutComputer =
        surface is SesoriHomeSurfaceChat &&
        context.select((ProjectListCubit cubit) => cubit.state is ProjectListBridgeDisconnected);
    final chatState = surface is SesoriHomeSurfaceChat ? surface : null;
    final fade = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    Widget switcher({required Widget child}) => AnimatedSwitcher(
      duration: fade,
      layoutBuilder: (current, previous) =>
          Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
      child: child,
    );
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final autoHidden = _isPanelAutoHidden(pageWidth: constraints.maxWidth);
          void togglePanel() {
            if (!autoHidden) unawaited(context.read<DesktopSidePanelCubit>().toggleHidden());
          }

          return CallbackShortcuts(
            bindings: {
              if (chatState != null || pendingReason != null) ...{
                _panelShortcut: togglePanel,
                _panelShortcutWithAlt: togglePanel,
              },
            },
            child: Column(
              children: [
                Expanded(
                  // Sesori's ring, over the toolbar and the chat, docks before the title.
                  child: SesoriRingHost(
                    sessionId: chatState?.profile.orchestrator?.sessionId,
                    chatInView: chatState != null,
                    child: SesoriChatSearchHost(
                      child:
                          // The page scrolls under the toolbar, which fades it out there.
                          // The toolbar stays while the page under it changes; only what it
                          // shows fades.
                          PregoTopBarOverlay(
                            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                            bar: _SesoriToolbar(
                              sessionId: chatState?.profile.orchestrator?.sessionId,
                              title: switcher(
                                child: switch ((chatState, pendingReason)) {
                                  (SesoriHomeSurfaceChat(:final profile), _) => _ProfileSwitcher(
                                    key: const ValueKey("profile"),
                                    name: profile.name,
                                    openProfileId: profile.id,
                                    onNewProfile: newProfile,
                                  ),
                                  // The switcher keeps its place and its menu until the chat loads;
                                  // New profile says why it waits.
                                  (null, _?) => _ProfileSwitcher(
                                    key: const ValueKey("pendingProfile"),
                                    name: sesoriName,
                                    openProfileId: null,
                                    onNewProfile: newProfile,
                                  ),
                                  (null, null) => const _PlainTitle(key: ValueKey("plain")),
                                },
                              ),
                              trailing: switcher(
                                child: switch ((chatState, pendingReason)) {
                                  (SesoriHomeSurfaceChat(:final counts), _) => _PanelToggle(
                                    key: const ValueKey("toggle"),
                                    autoHidden: autoHidden,
                                    waiting: switch (counts) {
                                      final counts? => counts.badge > 0,
                                      null => false,
                                    },
                                    onPressed: togglePanel,
                                  ),
                                  (null, _?) => _PanelToggle(
                                    key: const ValueKey("toggle"),
                                    autoHidden: autoHidden,
                                    waiting: false,
                                    onPressed: togglePanel,
                                  ),
                                  (null, null) => const SizedBox.shrink(),
                                },
                              ),
                            ),
                            child: AnimatedSwitcher(
                              duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 300),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
                              child: body,
                            ),
                          ),
                    ),
                  ),
                ),
                // Docked under the page rather than over it, so they never
                // cover the composer.
                DesktopBridgeRecoveryCard(shown: chatWithoutComputer),
                // The first run asks in its own words, and while the page still
                // loads nothing says yet whether it is one.
                DesktopFileAccessCard(
                  shown:
                      !checksSetup &&
                      surface is! SesoriHomeSurfaceFirstRun &&
                      pendingReasonOf(surface: surface) != SesoriChatPendingReason.connecting,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Hides and shows the panel: Cmd-B on macOS, Ctrl+B elsewhere, which the
/// sidebar it replaced answered to.
SingleActivator get _panelShortcut => SingleActivator(
  LogicalKeyboardKey.keyB,
  meta: defaultTargetPlatform == TargetPlatform.macOS,
  control: defaultTargetPlatform != TargetPlatform.macOS,
  includeRepeats: false,
);

/// The panel's first shortcut, Option-Cmd-B (Ctrl+Alt+B elsewhere), kept.
SingleActivator get _panelShortcutWithAlt => SingleActivator(
  LogicalKeyboardKey.keyB,
  meta: defaultTargetPlatform == TargetPlatform.macOS,
  control: defaultTargetPlatform != TargetPlatform.macOS,
  alt: true,
  includeRepeats: false,
);

/// A page too narrow for the chat and the panel hides the panel, without
/// changing the user's choice.
bool _isPanelAutoHidden({required double pageWidth}) => pageWidth < _minChatWidth + DesktopSidePanelCubit.minWidth;

/// The width the chat keeps beside the panel. A page narrower than this and the
/// panel's minimum hides the panel until the room returns.
const double _minChatWidth = 360;

class const _SesoriChat({
  super.key,
  required final SesoriProfileSummary profile,
  required final InboxCounts? counts,
  required final DesktopSesoriChatBuilder chatBuilder,
  required final VoidCallback onNewProfile,
  required final PendingPageCubit Function({required String profileId, required String pageId}) createPendingPageCubit,
  required final DesktopSesoriPanelContent panelContent,
}) extends StatefulWidget {
  @override
  State<_SesoriChat> createState() => _SesoriChatState();
}

class _SesoriChatState() extends State<_SesoriChat> {
  final _chatFocus = FocusScopeNode(debugLabel: "Sesori chat");
  final _panel = GlobalKey<DesktopSesoriSidePanelState>();

  /// Whether the page was last laid out too narrow for the panel.
  bool _panelAutoHidden = false;

  /// Held, as the chat clears its commands while it is torn down.
  late final DesktopPageCommands _pageCommands;
  late final SesoriHomeCubit _home;
  final _chatHome = SesoriChatHome();

  @override
  void initState() {
    super.initState();
    _pageCommands = context.read()..provide(by: this, commands: _paletteCommands);
    _home = context.read();
    _reportFront();
  }

  @override
  void didUpdateWidget(_SesoriChat oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another profile's chat, or this one's after Sesori restarted.
    _reportFront();
  }

  void _reportFront() => _home.setChatInFront(home: _chatHome, sessionId: widget.profile.orchestrator?.sessionId);

  @override
  void dispose() {
    _home.removeHome(home: _chatHome);
    _pageCommands.release(by: this);
    _chatFocus.dispose();
    super.dispose();
  }

  /// What the command palette jumps to: the panel's tabs, the agents on the
  /// roster and the other profiles.
  List<DesktopCommand> _paletteCommands() {
    final loc = context.loc;
    final showsPullRequests = context.read<SesoriPullRequestsCubit>().state.showsTab;
    final agents = switch (context.read<AgentsCubit>().state) {
      AgentsLoaded(:final agents) => agents,
      AgentsLoading() || AgentsLoadFailed() => const <AgentsRow>[],
    };
    final otherProfiles = switch (context.read<ProfileSwitcherCubit>().state) {
      ProfileSwitcherReady(:final profiles, :final openProfileId) => [
        for (final profile in profiles)
          if (profile.id != openProfileId) profile,
      ],
      ProfileSwitcherUnavailable() => const <SesoriProfileSummary>[],
    };
    return [
      for (final tab in DesktopSidePanelTab.values)
        // Only the Inbox shows over the chat while the page is too narrow for
        // the panel.
        if ((tab != DesktopSidePanelTab.pullRequests || showsPullRequests) &&
            (!_panelAutoHidden || tab == DesktopSidePanelTab.inbox))
          DesktopCommand(
            section: DesktopCommandSection.panel,
            label: desktopSidePanelTabLabel(loc: loc, tab: tab),
            icon: switch (tab) {
              DesktopSidePanelTab.inbox => TablerRegular.inbox,
              DesktopSidePanelTab.calendar => TablerRegular.calendar,
              DesktopSidePanelTab.agents => TablerRegular.users,
              DesktopSidePanelTab.pullRequests => TablerRegular.git_pull_request,
            },
            shortcut: null,
            run: () => switch (tab) {
              DesktopSidePanelTab.inbox => _showInbox(),
              DesktopSidePanelTab.calendar ||
              DesktopSidePanelTab.agents ||
              DesktopSidePanelTab.pullRequests => unawaited(context.read<DesktopSidePanelCubit>().selectTab(tab: tab)),
            },
          ),
      for (final AgentsRow(:agent) in agents)
        DesktopCommand(
          section: DesktopCommandSection.agents,
          label: agent.name,
          detail: agent.label,
          icon: TablerRegular.robot,
          shortcut: null,
          run: () => _openAgent(agentId: agent.id, agentName: agent.name),
        ),
      for (final profile in otherProfiles)
        DesktopCommand(
          section: DesktopCommandSection.profiles,
          label: profile.name,
          icon: TablerRegular.user_circle,
          shortcut: null,
          run: () => unawaited(context.read<ProfileSwitcherCubit>().select(profileId: profile.id)),
        ),
    ];
  }

  /// Opens one of the profile's question pages, and loads the lists again once
  /// it closes, so what the user answered there moves on.
  void _openPage({required SesoriInboxPage page}) {
    final inbox = context.read<InboxCubit>();
    final profileId = widget.profile.id;
    unawaited(
      showInboxQuestionPage(
        context: context,
        createCubit: () => widget.createPendingPageCubit(profileId: profileId, pageId: page.page.id),
        createFilePreviewCubit: widget.panelContent.createFilePreviewCubit,
        pageId: page.page.id,
        title: page.page.title,
        source: page.forAgent?.name,
        openExternalLink: openDesktopExternalLink,
      ).then((_) {
        if (!inbox.isClosed) unawaited(inbox.refresh());
      }),
    );
  }

  void _openAnswered({required List<String> pageIds}) => openAnsweredInboxPages(
    inbox: context.read<InboxCubit>(),
    pageIds: pageIds,
    openPage: _openPage,
    showInbox: _showInbox,
  );

  /// Opens the To-do [todoId] from a card in the chat: in the panel, beside
  /// the chat, or over it when the page is too narrow for the panel.
  void _openTodo({required String todoId}) => openInboxTodo(
    inbox: context.read<InboxCubit>(),
    todoId: todoId,
    openTodo: ({required todo}) => _showTodo(todo: todo, knownClosed: false),
    showInbox: _showInbox,
    showGone: () => showSesoriTodoGone(context: context),
  );

  /// Opens the To-dos [todoIds] the user settled, from a card in the chat.
  void _openSettledTodos({required List<String> todoIds}) => openSettledInboxTodos(
    inbox: context.read<InboxCubit>(),
    todoIds: todoIds,
    // The card is about its outcome: closed even while the lists catch up.
    openTodo: ({required todo}) => _showTodo(todo: todo, knownClosed: true),
    showInbox: _showInbox,
    showGone: () => showSesoriTodoGone(context: context),
  );

  /// Shows [todo] in the panel, beside the chat, or over it when the page is
  /// too narrow for the panel; [knownClosed] as [SesoriTodoDetail.knownClosed].
  void _showTodo({required SesoriInboxTodo todo, required bool knownClosed}) {
    if (!_panelAutoHidden) {
      _panel.currentState?.openTodo(todo: todo, knownClosed: knownClosed);
      return;
    }
    unawaited(
      showSesoriTodo(
        context: context,
        todo: todo,
        openExternalLink: openDesktopExternalLink,
        createFilePreviewCubit: widget.panelContent.createFilePreviewCubit,
        knownClosed: knownClosed,
        createMcpSignInCubit: createDesktopMcpSignInCubit,
        createMcpServerSetupCubit: createDesktopMcpServerSetupCubit,
        openIssueReportEditor: openDesktopIssueReportEditor,
        openSender: _openSender,
      ),
    );
  }

  /// Shows the Inbox tab, or the list over the chat when the page is too
  /// narrow for the panel.
  void _showInbox() {
    if (!_panelAutoHidden) {
      _panel.currentState?.showInbox();
      return;
    }
    unawaited(
      showSesoriInbox(
        context: context,
        onOpenPage: _openPage,
        // Over the list, wherever the panel is by then: the list sits over the chat.
        onOpenTodo: ({required todo, required closeList}) => unawaited(
          showSesoriTodo(
            context: context,
            todo: todo,
            openExternalLink: openDesktopExternalLink,
            createFilePreviewCubit: widget.panelContent.createFilePreviewCubit,
            knownClosed: false,
            createMcpSignInCubit: createDesktopMcpSignInCubit,
            createMcpServerSetupCubit: createDesktopMcpServerSetupCubit,
            openIssueReportEditor: openDesktopIssueReportEditor,
            // The list would still cover the chat the sender's chat opens over.
            openSender: ({required agent}) {
              closeList();
              _openSender(agent: agent);
            },
          ),
        ),
      ),
    );
  }

  /// Opens a notification's sender: [agent]'s page as [_openAgent] does;
  /// Sesori's chat is already in view.
  void _openSender({required SesoriInboxAgentTag? agent}) {
    if (agent case SesoriInboxAgentTag(:final id, :final name)) _openAgent(agentId: id, agentName: name);
  }

  /// Opens an agent's page from a talk in the chat: in the
  /// panel, beside the chat, or over the chat when the page is too narrow for
  /// the panel.
  void _openAgent({required String agentId, required String agentName}) {
    if (!_panelAutoHidden) {
      _panel.currentState?.openAgent(agentId: agentId, agentName: agentName);
      return;
    }
    // The route sits above Sesori's cubits, so its pull request cards get
    // this one handed on.
    final pullRequests = context.read<SesoriPullRequestsCubit>();
    // ignore: no_slop_linter/avoid_navigator_of, no_slop_linter/avoid_raw_go_router, a transient page over the chat, which stays open under it
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        // The page runs under the title line, whose controls stay on top.
        builder: (_) => DesktopTitleLineInset.clearPregoBar(
          child: BlocProvider.value(
            value: pullRequests,
            child: SesoriAgentView(
              createCubit: () => widget.panelContent.createAgentCubit(agentId: agentId),
              name: agentName,
              openExternalLink: openDesktopExternalLink,
              openSession: widget.panelContent.openSession,
              aiWrites: widget.panelContent.aiWritesOf(agentId: agentId),
              loadModels: widget.panelContent.loadAgentModels,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final profile = widget.profile;
    final orchestrator = profile.orchestrator;
    // A profile switch cross-fades to the other chat rather than cutting to it.
    final chat = FocusScope(
      node: _chatFocus,
      child: AnimatedSwitcher(
        duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
        // The chat fading out takes no clicks, says nothing to screen readers
        // and no longer counts as seen.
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
                    isVisible: !leaving && SessionDetailRouteVisibility.isVisibleOf(context: context),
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
                child: SesoriAgentLinks(
                  openAgent: _openAgent,
                  child: SesoriChatActions(
                    openAnsweredPages: _openAnswered,
                    openTodo: _openTodo,
                    openSettledTodos: _openSettledTodos,
                    undoSkillShare: context.read<SesoriHomeCubit>().undoSkillShare,
                    createPendingPageCubit: ({required pageId}) =>
                        widget.createPendingPageCubit(profileId: widget.profile.id, pageId: pageId),
                    // The user types next: text that lands in the composer leaves the caret there.
                    composerTakesKeyboard: true,
                    child: widget.chatBuilder(projectId: orchestrator.projectId, sessionId: orchestrator.sessionId),
                  ),
                ),
              ),
      ),
    );
    // The panel sits at the window's trailing edge, away from the title line's
    // controls, so its pages' top bars need no room for them.
    final panel = TopBarLeadingClearance.remove(
      child: DesktopSesoriSidePanel(
        key: _panel,
        counts: widget.counts,
        onOpenPage: _openPage,
        // The chat is already in view beside the panel: it takes the keyboard.
        onOpenSesori: _chatFocus.requestFocus,
        content: widget.panelContent,
      ),
    );
    return _ChatWithPanel(
      chat: chat,
      panel: panel,
      onLayout: ({required autoHidden}) => _panelAutoHidden = autoHidden,
    );
  }
}

/// Sesori's chat with its side panel beside it, resizable and hideable, as
/// the live chat and its placeholder share it.
class const _ChatWithPanel({
  super.key,
  required final Widget chat,
  required final Widget panel,

  /// Told on each layout whether the page is too narrow for the panel.
  required final void Function({required bool autoHidden}) onLayout,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final panelCubit = context.read<DesktopSidePanelCubit>();
    return LayoutBuilder(
      builder: (context, constraints) {
        final autoHidden = _isPanelAutoHidden(pageWidth: constraints.maxWidth);
        onLayout(autoHidden: autoHidden);
        bool hidden(BuildContext context) =>
            context.select((DesktopSidePanelCubit cubit) => cubit.state.hidden) || autoHidden;
        // Only the animation follows a toggle: the chat and the panel are not
        // rebuilt to start one.
        return DesktopExpansionAnimator(
          target: hidden(context) ? 0 : 1,
          duration: DesktopExpansionAnimator.slideDuration(context: context, toShown: !hidden(context)),
          curve: DesktopExpansionAnimator.slideCurve,
          builder: (expansion) => Builder(
            builder: (context) {
              final saved = context.select((DesktopSidePanelCubit cubit) => cubit.state.width);
              // A narrow page keeps the chat its room; the saved width returns
              // with the room for it.
              final width = math.max(
                DesktopSidePanelCubit.minWidth,
                math.min(saved, constraints.maxWidth - _minChatWidth),
              );
              return _PanelLayout(
                expansion: expansion,
                width: width,
                chat: chat,
                panel: panel,
                resizeHandle: Builder(
                  builder: (context) => hidden(context)
                      ? const SizedBox.shrink()
                      : DesktopPanelResizeHandle(
                          gestureKey: const Key("desktop-sesori-panel-resize"),
                          tooltip: loc.desktopSesoriPanelResize,
                          width: width,
                          savedWidth: saved,
                          minWidth: DesktopSidePanelCubit.minWidth,
                          onResize: panelCubit.resize,
                          onResizeEnd: () => unawaited(panelCubit.saveLayout()),
                          onHideFromDrag: ({required reopenWidth}) =>
                              unawaited(panelCubit.hideFromDrag(reopenWidth: reopenWidth)),
                          onTap: () => unawaited(panelCubit.toggleHidden()),
                        ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// The chat with the panel at the page's trailing edge. The panel moves by
/// transform and the chat's trailing edge follows it frame by frame, as the
/// cockpit's panels do. It tells the shell how much of the edge the
/// panel covers, so the connection pill moves aside with it.
class const _PanelLayout({
  required final Animation<double> expansion,
  required final double width,
  required final Widget chat,
  required final Widget panel,
  required final Widget resizeHandle,
}) extends StatefulWidget {
  /// How far the handle reaches each side of the edge's middle.
  static const double handleReach = 4.5;

  @override
  State<_PanelLayout> createState() => _PanelLayoutState();
}

class _PanelLayoutState() extends State<_PanelLayout> {
  late final DesktopTrailingPanelCover _cover;

  /// Whether the page is on top, and so the one the pill keeps clear of.
  bool _isCurrentPage = true;

  @override
  void initState() {
    super.initState();
    // Held, as the page clears it while it is torn down.
    _cover = context.read();
    widget.expansion.addListener(_coverPage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isCurrentPage = ModalRoute.isCurrentOf(context) ?? true;
    _coverPage();
  }

  @override
  void didUpdateWidget(_PanelLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expansion != widget.expansion) {
      oldWidget.expansion.removeListener(_coverPage);
      widget.expansion.addListener(_coverPage);
    }
    _coverPage();
  }

  @override
  void dispose() {
    widget.expansion.removeListener(_coverPage);
    _cover.release(by: this);
    super.dispose();
  }

  void _coverPage() {
    if (_isCurrentPage) {
      _cover.cover(by: this, width: widget.width, shown: widget.expansion.value);
    } else {
      _cover.release(by: this);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final expansion = widget.expansion;
    final width = widget.width;
    const reach = _PanelLayout.handleReach;
    final extent = width + reach;
    final towardEnd = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    // The chat scrolls under the window's toolbar; the panel starts below it.
    final panel = SafeArea(
      left: false,
      right: false,
      bottom: false,
      child: SizedBox(
        width: extent,
        child: Stack(
          children: [
            PositionedDirectional(
              end: 0,
              top: 0,
              bottom: 0,
              width: width,
              child: DecoratedBox(
                key: const Key("desktop-sesori-panel"),
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: BorderDirectional(start: BorderSide(color: prego.colors.borderSecondary)),
                ),
                child: Material(color: prego.colors.pointerPanelFill, child: widget.panel),
              ),
            ),
            PositionedDirectional(start: 0.5, top: 0, bottom: 0, width: reach * 2, child: widget.resizeHandle),
          ],
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        DesktopExpansionBuilder(
          expansion: expansion,
          builder: (expansion, chat) => Padding(
            padding: EdgeInsetsDirectional.only(end: width * expansion),
            child: chat,
          ),
          child: widget.chat,
        ),
        PositionedDirectional(
          end: 0,
          top: 0,
          bottom: 0,
          child: DesktopExpansionSelector<bool>(
            expansion: expansion,
            select: (expansion) => expansion > 0,
            // Hidden, it keeps its tabs and scroll offsets but leaves the focus
            // order and the screen reader.
            builder: (context, shown) => Visibility(
              visible: shown,
              maintainState: true,
              child: DesktopExpansionBuilder(
                expansion: expansion,
                builder: (expansion, panel) => Transform.translate(
                  offset: Offset(towardEnd * extent * (1 - expansion), 0),
                  child: panel,
                ),
                child: panel,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Sesori's toolbar band: what the page shows on the left, the panel's toggle
/// on the right.
class const _SesoriToolbar({
  /// Sesori's chat in view, if any.
  required final String? sessionId,
  required final Widget title,
  required final Widget trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DesktopToolbarBand(
    child: Row(
      spacing: PregoSpacing.md,
      children: [
        Expanded(
          child: _ToolbarLead(sessionId: sessionId, title: title),
        ),
        // Bounded rather than flexible, so the title keeps the rest of the
        // band whether or not there is a line.
        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: const WeeklyAllowanceLine()),
        // Brings its own space after it, so it costs the row nothing while away.
        Row(mainAxisSize: MainAxisSize.min, children: [const _SearchButton(), trailing]),
      ],
    ),
  );
}

/// Opens the search over the chat while the chat offers it.
class const _SearchButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final offered = SesoriChatSearchHost.maybeOf(context);
    if (offered == null) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: offered,
      builder: (context, open, _) => SessionDetailActionSwitcher(
        surface: SessionDetailActionSurface.plain,
        gapAfter: PregoSpacing.md,
        child: open == null
            ? null
            : SizedBox.square(
                key: const ValueKey("search"),
                dimension: DesktopTitleLineInset.buttonSize,
                child: IconButton(
                  key: const Key("desktop-sesori-search"),
                  tooltip: context.loc.sesoriHomeSearch,
                  padding: EdgeInsets.zero,
                  onPressed: () => open(origin: sesoriChatSearchOriginOf(context: context)),
                  icon: const Icon(TablerLight.search, size: 16),
                ),
              ),
      ),
    );
  }
}

/// The toolbar's start: where Sesori's ring docks, then the [title].
///
/// While chat [sessionId]'s opening still runs, the dock takes no room until
/// the ring docks, and the title makes room as the ring flies in. A chat whose
/// opening is done keeps the room, so a return visit never moves the title.
/// Until the chat's flag is read, both are laid out but not painted, so a late
/// read never shows the title jumping.
class const _ToolbarLead({required final String? sessionId, required final Widget title}) extends StatefulWidget {
  @override
  State<_ToolbarLead> createState() => _ToolbarLeadState();
}

class _ToolbarLeadState() extends State<_ToolbarLead> {
  /// Whether the chat in view's opening was done when it came into view. The
  /// user acting there later leaves it be, so their first flight still opens
  /// the dock; the ring docking keeps it open from then on.
  bool? _doneOnArrival;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(_ToolbarLead oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sessionId == oldWidget.sessionId) return;
    _doneOnArrival = null;
    _read();
  }

  void _read() {
    if (widget.sessionId case final sessionId?) {
      unawaited(context.read<SesoriOpeningFlagsCubit>().read(sessionId: sessionId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionId = widget.sessionId;
    final read = context.select<SesoriOpeningFlagsCubit, bool?>(
      (cubit) => sessionId == null ? null : cubit.state[sessionId],
    );
    final done = _doneOnArrival ??= read;
    return Opacity(
      // A chat whose flag is not read yet shows nothing here until it is.
      opacity: sessionId != null && done == null ? 0 : 1,
      child: Row(
        children: [
          SesoriRingDock(collapses: done == false, gap: PregoSpacing.md),
          Expanded(
            child: Align(alignment: AlignmentDirectional.centerStart, child: widget.title),
          ),
        ],
      ),
    );
  }
}

class const _PlainTitle({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Semantics(
      header: true,
      child: Text(
        sesoriName,
        maxLines: 1,
        style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary),
      ),
    );
  }
}

/// The open profile's name, which opens a menu of the computer's profiles with
/// what waits in each, then New profile. A dot says another profile waits.
class const _ProfileSwitcher({
  super.key,
  required final String name,

  /// The open profile, once its chat has loaded.
  required final String? openProfileId,
  required final VoidCallback onNewProfile,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final othersWaiting = context.select<ProfileSwitcherCubit, bool>((cubit) => cubit.state.othersWaiting);
    return PregoAnchorMenu(
      flat: true,
      menuWidth: 264,
      triggerBuilder: (context, toggle) =>
          _ProfileSwitcherFace(name: name, othersWaiting: othersWaiting, onTap: toggle),
      entriesBuilder: () {
        final state = context.read<ProfileSwitcherCubit>().state;
        final (profiles, openProfileId) = switch (state) {
          ProfileSwitcherReady(:final profiles, :final openProfileId) => (profiles, openProfileId),
          ProfileSwitcherUnavailable() => (const <SesoriProfileSummary>[], this.openProfileId),
        };
        return [
          for (final other in profiles)
            PregoMenuItem(
              key: ValueKey("desktop-sesori-profile-${other.id}"),
              title: other.name,
              subtitle: null,
              isSelected: other.id == openProfileId,
              shortcutLabel: null,
              trailing: other.id != openProfileId && other.openCount > 0
                  ? SesoriCountBadge(count: other.openCount)
                  : null,
              onTap: () {
                if (other.id != openProfileId) {
                  unawaited(context.read<ProfileSwitcherCubit>().select(profileId: other.id));
                }
              },
            ),
          if (profiles.isNotEmpty) const PregoMenuDivider(),
          PregoMenuItem(
            key: const ValueKey("desktop-sesori-profile-new"),
            leadingIcon: TablerRegular.plus,
            title: loc.sesoriNewProfile,
            subtitle: null,
            isSelected: false,
            shortcutLabel: null,
            onTap: onNewProfile,
          ),
        ];
      },
    );
  }
}

/// The profile switcher's face: the profile's name and a chevron, with a dot
/// while another profile waits.
class const _ProfileSwitcherFace({
  required final String name,
  required final bool othersWaiting,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return SelectionContainer.disabled(
      child: Semantics(
        header: true,
        child: Tooltip(
          message: context.loc.sesoriProfilesTitle,
          child: InkWell(
            key: const Key("desktop-sesori-profile-switcher"),
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: onTap,
            borderRadius: BorderRadius.circular(PregoRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xs, vertical: PregoSpacing.xxs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: PregoSpacing.xs,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary),
                    ),
                  ),
                  Icon(TablerLight.selector, size: PregoIconSize.sm, color: prego.colors.textTertiary),
                  AnimatedOpacity(
                    opacity: othersWaiting ? 1 : 0,
                    duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
                    child: _Dot(key: const Key("desktop-sesori-others-waiting"), color: prego.colors.waitingDot),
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

/// Hides and shows the panel. While the panel is out of sight, a dot says
/// questions or To-dos wait in it.
class const _PanelToggle({
  super.key,
  required final bool autoHidden,
  required final bool waiting,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final hidden = context.select((DesktopSidePanelCubit cubit) => cubit.state.hidden) || autoHidden;
    final label = hidden ? loc.desktopSesoriPanelShow : loc.desktopSesoriPanelHide;
    return SizedBox.square(
      dimension: DesktopTitleLineInset.buttonSize,
      child: IconButton(
        key: const Key("desktop-sesori-panel-toggle"),
        // A page too narrow for the panel keeps it hidden.
        tooltip: autoHidden
            ? label
            : loc.desktopShortcutHint(label, defaultTargetPlatform == TargetPlatform.macOS ? "⌘B" : "Ctrl+B"),
        padding: EdgeInsets.zero,
        onPressed: autoHidden ? null : onPressed,
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              hidden ? TablerLight.layout_sidebar_right_expand : TablerLight.layout_sidebar_right_collapse,
              size: 16,
              color: autoHidden ? prego.colors.textDisabled : null,
            ),
            if (hidden && waiting)
              PositionedDirectional(
                top: -2,
                end: -2,
                child: _Dot(key: const Key("desktop-sesori-panel-waiting"), color: prego.colors.waitingDot),
              ),
          ],
        ),
      ),
    );
  }
}

class const _Dot({super.key, required final Color color}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

/// A new Sesori profile's own first run. It closes once the profile is added,
/// back onto Sesori's home, which then shows the new profile's chat.
class const DesktopSesoriNewProfileScreen({
  super.key,
  required final VoidCallback onBack,

  /// Opens harness settings, completing once they close.
  required final Future<void> Function() onOpenHarnessSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SesoriNewProfileCubit(profileService: getIt<SesoriProfileService>()),
    child: Builder(
      builder: (context) => Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        // The page scrolls under its toolbar, which fades it out there.
        child: PregoTopBarOverlay(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          bar: DesktopPageToolbar(
            breadcrumb: (label: sesoriName, onPressed: onBack),
            status: null,
            title: context.loc.sesoriNewProfile,
            titleDetail: null,
            subtitle: null,
            keptSuffix: null,
            actions: const [],
          ),
          child: CustomScrollView(
            slivers: [
              SliverSafeArea(
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: SesoriNewProfileView(
                    onOpenHarnessSettings: () async {
                      final cubit = context.read<SesoriNewProfileCubit>();
                      await onOpenHarnessSettings();
                      // A harness set up there becomes one the profile can use.
                      if (!cubit.isClosed) await cubit.refresh();
                    },
                    onAdded: onBack,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
