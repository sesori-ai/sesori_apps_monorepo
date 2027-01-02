import "dart:async";
import "dart:ui" show ImageFilter;

import "package:flutter/foundation.dart";
import "package:flutter/services.dart" show LogicalKeyboardKey;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/desktop_file_access_steps_line.dart";
import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/open_on_computer.dart";
import "../../core/widgets/desktop_title_line.dart";
import "desktop_attention_preference_section.dart";
import "desktop_general_settings_screen.dart";
import "desktop_harnesses_settings_screen.dart";
import "desktop_profile_screen.dart";

enum DesktopSettingsTab() {
  general,
  bridge,
  notifications,
  account,
}

/// What the Bridge tab shows: its own settings page, or a page pushed over it.
sealed class _BridgePage();

/// The Bridge tab's own settings page.
final class const _BridgeOwnPage() implements _BridgePage;

/// The Harnesses page, over the Bridge tab's own page, opened on [pluginId]'s
/// page when it names one: raised for that harness alone, its Back closes the
/// window.
final class const _BridgeHarnessesPage({required final String? pluginId}) implements _BridgePage;

/// The Computers page, over the Bridge tab's own page.
final class const _BridgeComputersPage() implements _BridgePage;

/// The Secrets page, over the Bridge tab's own page.
final class const _BridgeSecretsPage() implements _BridgePage;

/// A list the General tab pushes over its own page, whose agent rows open
/// that agent's page over it.
enum _GeneralList() {
  checkIns,
  skills,
}

/// What the General tab shows, from its own page to an agent's page.
sealed class _GeneralPage();

/// The General tab's own settings page.
final class const _GeneralOwnPage() implements _GeneralPage;

/// The issue report editor, over the General tab's own page.
final class const _GeneralReportIssue() implements _GeneralPage;

/// The MCP servers page, over the General tab's own page.
final class const _GeneralMcpServersPage() implements _GeneralPage;

/// Check-ins or Skills, over the General tab's own page.
final class const _GeneralListPage({required final _GeneralList list}) implements _GeneralPage;

/// An agent's page, over the [list] it was opened from.
final class const _GeneralAgentPage({required final _GeneralList list, required final SesoriAgentSummary agent})
    implements _GeneralPage;

/// Root presentation, not a product route: the underlying session stays mounted.
Future<void> showDesktopSettingsModal({
  required BuildContext context,
  required DesktopSettingsTab initialTab,
  required VoidCallback onLogoutCompleted,
}) => _showDesktopSettings(
  context: context,
  initialTab: initialTab,
  bridgePage: const _BridgeOwnPage(),
  checksForUpdates: false,
  onLogoutCompleted: onLogoutCompleted,
);

/// The settings window on the update row, checking for updates. A window that
/// is already open goes there itself.
void showDesktopUpdateSettings({required BuildContext context, required VoidCallback onLogoutCompleted}) {
  if (_DesktopSettingsModalState._open case final open?) {
    open._showUpdates();
    return;
  }
  unawaited(
    _showDesktopSettings(
      context: context,
      initialTab: DesktopSettingsTab.general,
      bridgePage: const _BridgeOwnPage(),
      checksForUpdates: true,
      onLogoutCompleted: onLogoutCompleted,
    ),
  );
}

/// The settings window on its Bridge tab with the Harnesses page already open,
/// or with [pluginId]'s own page open, whose Back leaves the window.
Future<void> showDesktopHarnessSettings({
  required BuildContext context,
  required String? pluginId,
  required VoidCallback onLogoutCompleted,
}) => _showDesktopSettings(
  context: context,
  initialTab: DesktopSettingsTab.bridge,
  bridgePage: _BridgeHarnessesPage(pluginId: pluginId),
  checksForUpdates: false,
  onLogoutCompleted: onLogoutCompleted,
);

/// The settings window on its Bridge tab with the Computers page already open.
Future<void> showDesktopComputersSettings({
  required BuildContext context,
  required VoidCallback onLogoutCompleted,
}) => _showDesktopSettings(
  context: context,
  initialTab: DesktopSettingsTab.bridge,
  bridgePage: const _BridgeComputersPage(),
  checksForUpdates: false,
  onLogoutCompleted: onLogoutCompleted,
);

Future<void> _showDesktopSettings({
  required BuildContext context,
  required DesktopSettingsTab initialTab,

  /// What the Bridge tab opens on.
  required _BridgePage bridgePage,

  /// Whether the General tab scrolls to its update row and checks.
  required bool checksForUpdates,
  required VoidCallback onLogoutCompleted,
}) async {
  final authGate = context.read<AuthGateCubit>();
  final bridgeIdentity = context.read<BridgeIdentityCubit>();
  // A shortcut is answered at once; only a click gets the entrance.
  final instant =
      prefersReducedMotion(context) || GlassAccessibilityData.of(context).reduceMotion || pregoActivatedByKeyboard;
  // A desktop-only full-window surface above the router's own pages.
  // ignore: no_slop_linter/avoid_navigator_of, no_slop_linter/avoid_raw_go_router
  await Navigator.of(context, rootNavigator: true).push<void>(
    _DesktopSettingsRoute(
      barrierDismissible: true,
      barrierLabel: context.loc.settingsClose,
      barrierColor: Colors.transparent,
      transitionDuration: instant ? Duration.zero : pregoPointerEnterDuration,
      reverseDuration: instant ? Duration.zero : const Duration(milliseconds: 90),
      // The scrim and the panel fade apart: see the window's build.
      transitionBuilder: (_, _, _, child) => child,
      pageBuilder: (dialogContext, _, _) {
        void close() {
          // Logout can finish after the user has dismissed the dialog.
          if (!dialogContext.mounted) return;
          final route = ModalRoute.of(dialogContext);
          final navigator = route?.navigator;
          if (route?.isActive != true || navigator == null) return;
          if (route is _DesktopSettingsRoute && pregoActivatedByKeyboard) route.leaveAtOnce();
          // Owned authentication/setting sheets leave with their dialog.
          navigator.popUntil((candidate) => candidate == route);
          navigator.pop();
        }

        return MultiBlocProvider(
          providers: [
            BlocProvider.value(value: authGate),
            BlocProvider.value(value: bridgeIdentity),
          ],
          child: BlocListener<AuthGateCubit, AuthGateState>(
            // A definitive token-refresh rejection can sign out while this root
            // overlay is above the gated cockpit; dismiss its owned UI as well.
            listenWhen: (_, state) => state is AuthGateSignedOut,
            listener: (_, _) => close(),
            // Its text is selectable as a desktop page's is.
            child: PregoReadableSelectionArea(
              page: true,
              child: _DesktopSettingsModal(
                initialTab: initialTab,
                initialBridgePage: bridgePage,
                checksForUpdates: checksForUpdates,
                onClose: close,
                onLogoutCompleted: () {
                  close();
                  onLogoutCompleted();
                },
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// A dialog route that leaves faster than it arrives, which [showGeneralDialog]
/// cannot express.
class _DesktopSettingsRoute({
  required super.barrierDismissible,
  required super.barrierLabel,
  required super.barrierColor,
  required super.transitionDuration,
  required final Duration reverseDuration,
  required super.transitionBuilder,
  required super.pageBuilder,
}) extends RawDialogRoute<void> {
  this : super(settings: null);

  @override
  Duration get reverseTransitionDuration => reverseDuration;

  /// For a close from the keyboard, which is answered at once however the window opened.
  void leaveAtOnce() => controller?.reverseDuration = Duration.zero;
}

class const _DesktopSettingsModal({
  required final DesktopSettingsTab initialTab,
  required final _BridgePage initialBridgePage,
  required final bool checksForUpdates,
  required final VoidCallback onClose,
  required final VoidCallback onLogoutCompleted,
}) extends StatefulWidget {
  @override
  State<_DesktopSettingsModal> createState() => _DesktopSettingsModalState();
}

class _DesktopSettingsModalState() extends State<_DesktopSettingsModal> {
  /// The window on screen, for [showDesktopUpdateSettings].
  static _DesktopSettingsModalState? _open;

  /// Counts the checks the update row was opened for, until another tab is
  /// picked, so coming back to it doesn't check again.
  late int _updateRequests = widget.checksForUpdates ? 1 : 0;

  late DesktopSettingsTab _tab = widget.initialTab;

  /// What the Bridge tab shows. Picking any tab, including the Bridge tab
  /// again, returns it to its own page.
  late _BridgePage _bridgePage = widget.initialBridgePage;

  /// What the General tab shows. Picking any tab returns it to its own page,
  /// like [_bridgePage].
  _GeneralPage _generalPage = const _GeneralOwnPage();

  @override
  void initState() {
    super.initState();
    _open = this;
  }

  @override
  void dispose() {
    if (_open == this) _open = null;
    super.dispose();
  }

  void _showUpdates() => setState(() {
    _tab = DesktopSettingsTab.general;
    _generalPage = const _GeneralOwnPage();
    _updateRequests++;
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    // Match Prego's macOS backdrop policy: native AppKit indicators cannot be
    // sampled by Flutter blur. Keep them native and use the stronger scrim.
    // Honor the library's accessibility and adaptive-quality gates too.
    final blur =
        glassEffectsEnabled() &&
        defaultTargetPlatform != TargetPlatform.macOS &&
        !GlassAccessibilityData.of(context).reduceTransparency &&
        GlassAdaptiveScopeData.maybeOf(context)?.effectiveQuality != GlassQuality.minimal;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scrim = ColoredBox(color: Colors.black.withValues(alpha: dark ? 0.45 : 0.14));
    // The scrim fades; the panel also settles into place, except under reduced motion.
    final routeAnimation = ModalRoute.of(context)?.animation;
    final settle = routeAnimation == null || prefersReducedMotion(context)
        ? null
        : routeAnimation.drive(Tween<double>(begin: 0.98, end: 1).chain(CurveTween(curve: pregoPointerEnterCurve)));
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): widget.onClose},
      child: Focus(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: FadeTransition(
                  opacity: switch (routeAnimation) {
                    null => kAlwaysCompleteAnimation,
                    // Dims with the panel's arrival, and lifts the moment it leaves.
                    final route => CurvedAnimation(
                      parent: route,
                      curve: const Interval(0, 0.4),
                      reverseCurve: Curves.easeOut,
                    ),
                  },
                  child: blur ? BackdropFilter(filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), child: scrim) : scrim,
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: _windowMargins(windowHeight: MediaQuery.sizeOf(context).height),
                // Solid in the first frames and gone in the last ones, so the page behind
                // never reads through it.
                child: FadeTransition(
                  opacity: routeAnimation == null
                      ? kAlwaysCompleteAnimation
                      : CurvedAnimation(
                          parent: routeAnimation,
                          curve: const Interval(0, 0.07, curve: Curves.easeOut),
                          reverseCurve: const Interval(0.65, 1, curve: Curves.easeIn),
                        ),
                  child: ScaleTransition(
                    scale: settle ?? kAlwaysCompleteAnimation,
                    child: SizedBox(
                      width: 780,
                      height: _windowHeight,
                      child: Material(
                        key: const Key("desktop-settings-modal"),
                        color: colors.bgSecondary,
                        elevation: 24,
                        shadowColor: Colors.black.withValues(alpha: colors.brightness == .dark ? 1 : 0.3),
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(PregoRadius.xl),
                          side: BorderSide(color: colors.borderSecondary),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 188,
                              // A Material, not a ColoredBox: the tabs' selected Ink paints on it.
                              child: Material(
                                color: colors.bgSurface2,
                                shape: BorderDirectional(end: BorderSide(color: colors.borderSecondary)),
                                child: SingleChildScrollView(
                                  primary: false,
                                  padding: const EdgeInsets.all(PregoSpacing.md),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    spacing: PregoSpacing.xxs,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsetsDirectional.fromSTEB(
                                          _tabInset,
                                          // On the line of the page's own title beside it.
                                          PregoSpacing.sm - 1.5,
                                          _tabInset,
                                          PregoSpacing.lg + 1.5,
                                        ),
                                        child: Text(
                                          context.loc.settingsTitle,
                                          style: context.prego.textTheme.textMd.medium,
                                        ),
                                      ),
                                      for (final tab in DesktopSettingsTab.values)
                                        _SettingsTabRow(
                                          key: ValueKey("desktop-settings-tab-${tab.name}"),
                                          icon: _tabIcon(tab: tab),
                                          label: _tabLabel(context: context, tab: tab),
                                          selected: tab == _tab,
                                          onPressed: () => setState(() {
                                            _tab = tab;
                                            _bridgePage = const _BridgeOwnPage();
                                            _generalPage = const _GeneralOwnPage();
                                            _updateRequests = 0;
                                          }),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Stack(
                                children: [
                                  KeyedSubtree(key: ValueKey(_tab), child: _page()),
                                  // The page's name, at one height on every tab, with the page
                                  // scrolling beneath it. A pushed page brings its own bar.
                                  if (_bridgePage is _BridgeOwnPage && _generalPage is _GeneralOwnPage)
                                    PositionedDirectional(
                                      start: 0,
                                      end: 0,
                                      top: 0,
                                      height: SettingsWindowPage.topInset,
                                      child: ColoredBox(
                                        color: colors.bgSecondary,
                                        child: Padding(
                                          padding: const EdgeInsetsDirectional.only(start: PregoSpacing.xl),
                                          child: Align(
                                            alignment: AlignmentDirectional.centerStart,
                                            child: Text(
                                              _tabLabel(context: context, tab: _tab),
                                              style: context.prego.textTheme.textMd.medium.copyWith(
                                                color: colors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  // The page visibly carries on below the fold.
                                  PositionedDirectional(
                                    start: 0,
                                    end: 0,
                                    bottom: 0,
                                    height: 32,
                                    child: IgnorePointer(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [colors.bgSecondary.withValues(alpha: 0), colors.bgSecondary],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  // One small plain close for every page; Esc closes too.
                                  PositionedDirectional(
                                    top: _closeInset,
                                    end: _closeInset,
                                    child: PregoButtonsSolid.iconOnly(
                                      key: const Key("desktop-settings-close"),
                                      leadingIcon: TablerRegular.x,
                                      semanticLabel: context.loc.settingsClose,
                                      showsTooltip: true,
                                      hierarchy: PregoButtonsSolidHierarchy.tertiary,
                                      size: PregoButtonsSolidSize.sm,
                                      onPressed: widget.onClose,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page() => switch (_tab) {
    DesktopSettingsTab.general => _DesktopGeneralSettingsTab(
      onClose: widget.onClose,
      page: _generalPage,
      updateRequests: _updateRequests,
      onShowPage: ({required page}) => setState(() => _generalPage = page),
    ),
    DesktopSettingsTab.bridge => MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => BridgeSettingsCubit(
            service: getIt<BridgeSettingsService>(),
            connectionService: getIt<ConnectionService>(),
          ),
        ),
        BlocProvider(
          create: (_) => ComputerSwitcherCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            connectionService: getIt<ConnectionService>(),
            selectedComputerService: getIt<SelectedComputerService>(),
            activeBridgeLocality: getIt<ActiveBridgeLocality>(),
            sesoriRepository: getIt<SesoriRepository>(),
          ),
        ),
        BlocProvider(
          create: (_) => ComputerListCubit(registeredBridgesService: getIt<RegisteredBridgesService>()),
        ),
        BlocProvider(
          create: (_) => ComputersCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            selectedComputerService: getIt<SelectedComputerService>(),
          ),
        ),
      ],
      child: _DesktopBridgeSettingsTab(
        onClose: widget.onClose,
        page: _bridgePage,
        onShowPage: ({required page}) => setState(() => _bridgePage = page),
      ),
    ),
    DesktopSettingsTab.notifications => BlocProvider(
      create: (_) => DesktopAttentionPreferenceCubit(service: getIt<DesktopAttentionService>()),
      child: const _DesktopNotificationSettingsPage(),
    ),
    DesktopSettingsTab.account => DesktopProfileScreen(onLogoutCompleted: widget.onLogoutCompleted),
  };
}

String _tabLabel({required BuildContext context, required DesktopSettingsTab tab}) => switch (tab) {
  DesktopSettingsTab.general => context.loc.desktopSettingsGeneral,
  DesktopSettingsTab.bridge => context.loc.settingsSectionBridge,
  DesktopSettingsTab.notifications => context.loc.settingsNotificationsTitle,
  DesktopSettingsTab.account => context.loc.settingsSectionAccount,
};

IconData _tabIcon({required DesktopSettingsTab tab}) => switch (tab) {
  DesktopSettingsTab.general => TablerRegular.settings,
  DesktopSettingsTab.bridge => TablerRegular.server,
  DesktopSettingsTab.notifications => TablerRegular.bell,
  DesktopSettingsTab.account => TablerRegular.user,
};

const double _windowHeight = 724;

/// What the settings window keeps clear around it. On macOS it starts below the
/// traffic lights, still centred when the space below allows it.
EdgeInsetsDirectional _windowMargins({required double windowHeight}) {
  final top = defaultTargetPlatform == TargetPlatform.macOS
      ? DesktopTitleLineInset.trafficLightsBottom + PregoSpacing.md
      : PregoSpacing.lg;
  return EdgeInsetsDirectional.fromSTEB(
    PregoSpacing.lg,
    top,
    PregoSpacing.lg,
    (windowHeight - _windowHeight - top).clamp(PregoSpacing.lg, top),
  );
}

/// How far the window's close button sits from the page's top and end edges.
const double _closeInset = PregoSpacing.md;

/// What a page's top-end corner keeps clear for the window's close button: its
/// inset and its hit area.
const double _closeClearance = _closeInset + 44;

/// Start inset of the sidebar's title and tab row content.
const double _tabInset = PregoSpacing.md;

/// A settings tab row: 13 medium, inset, with the
/// selected row filled.
class const _SettingsTabRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final bool selected,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final color = selected ? prego.colors.textPrimary : prego.colors.textSecondary;
    return SelectionContainer.disabled(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onPressed,
          borderRadius: BorderRadius.circular(PregoRadius.sm),
          hoverColor: prego.colors.bgSecondaryHover.withValues(alpha: 0.5),
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? prego.colors.pointerSelectionFill : null,
              borderRadius: BorderRadius.circular(PregoRadius.sm),
            ),
            padding: const EdgeInsets.symmetric(horizontal: _tabInset, vertical: 5),
            child: Row(
              spacing: PregoSpacing.md,
              children: [
                Icon(icon, size: 16, color: color),
                Expanded(
                  child: Text(label, style: prego.textTheme.textSm.medium.copyWith(color: color)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The General tab: its settings page, with the issue report editor, MCP
/// servers, Check-ins or Skills pushed over it from their rows, and an agent's page over Check-ins
/// or Skills from its row there.
class const _DesktopGeneralSettingsTab({
  required final VoidCallback onClose,
  required final _GeneralPage page,

  /// See [DesktopUpdateSection.requests].
  required final int updateRequests,
  required final void Function({required _GeneralPage page}) onShowPage,
}) extends StatelessWidget {
  static const _reportIssueKey = ValueKey("report-issue");
  static const _mcpServersKey = ValueKey("mcp-servers");
  static const _agentKey = ValueKey("agent");

  void _back() => onShowPage(page: const _GeneralOwnPage());

  /// Steps back from the page under [key] when it is the one on top: a page
  /// the tab already left needs nothing.
  void _onRemoved({required LocalKey? key}) {
    switch (page) {
      case _GeneralAgentPage(:final list) when key == _agentKey:
        onShowPage(page: _GeneralListPage(list: list));
      case _GeneralListPage(:final list) when key == ValueKey(list):
        _back();
      case _GeneralReportIssue() when key == _reportIssueKey:
        _back();
      case _GeneralMcpServersPage() when key == _mcpServersKey:
        _back();
      case _GeneralOwnPage() ||
          _GeneralReportIssue() ||
          _GeneralMcpServersPage() ||
          _GeneralListPage() ||
          _GeneralAgentPage():
        break;
    }
  }

  Widget _listPage({required BuildContext context, required _GeneralList list}) {
    void openAgent({required SesoriAgentSummary agent}) => onShowPage(
      page: _GeneralAgentPage(list: list, agent: agent),
    );
    return BlocProvider(
      create: (_) => _createSettingsCubit(),
      child: switch (list) {
        _GeneralList.checkIns => CheckInsSettingsView(
          chrome: SettingsPageInWindowSubpage(title: context.loc.settingsCheckInsTitle, onBack: _back),
          onOpenAgent: openAgent,
        ),
        _GeneralList.skills => SkillsSettingsView(
          chrome: SettingsPageInWindowSubpage(title: context.loc.settingsSkillsTitle, onBack: _back),
          onOpenAgent: openAgent,
        ),
      },
    );
  }

  /// [agent]'s page, its bar's actions kept clear of the window's close
  /// button through the end inset the bar honours.
  Widget _agentPage({required BuildContext context, required SesoriAgentSummary agent}) {
    final media = MediaQuery.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          left: rtl ? _closeClearance : media.padding.left,
          right: rtl ? media.padding.right : _closeClearance,
        ),
      ),
      child: BlocProvider(
        // Its pull request cards follow this, as on the agent's own page.
        lazy: false,
        create: (_) => SesoriPullRequestsCubit(
          profileService: getIt<SesoriProfileService>(),
          agentsService: getIt<SesoriAgentsService>(),
          sessionRepository: getIt<SessionRepository>(),
          connectionService: getIt<ConnectionService>(),
        ),
        child: SesoriAgentView(
          createCubit: () => AgentDetailCubit(
            agentId: agent.id,
            profileService: getIt<SesoriProfileService>(),
            agentsService: getIt<SesoriAgentsService>(),
            sseEventTracker: getIt<SseEventTracker>(),
            connectionService: getIt<ConnectionService>(),
            stopService: getIt<AgentStopService>(),
            aiWriteService: getIt<SesoriAiWriteService>(),
          ),
          name: agent.name,
          openExternalLink: openDesktopExternalLink,
          openSession: _openSession,
          aiWrites: getIt<SesoriAiWriteService>().of(target: agent.id),
          loadModels: getIt<SesoriAgentsService>().loadModels,
        ),
      ),
    );
  }

  /// A session opened from an agent's page takes the main window, as a
  /// notification's does, so the window steps aside for it.
  void _openSession({
    required String projectId,
    required String sessionId,
    required String? sessionTitle,
    required bool readOnly,
  }) {
    onClose();
    final dispatcher = getIt<RouteDispatcher>();
    final session = AppRoute.sessionDetail(
      projectId: projectId,
      projectName: null,
      sessionId: sessionId,
      sessionTitle: sessionTitle,
      readOnly: readOnly,
    );
    dispatcher.replaceStack(stack: RouteStack(paths: [dispatcher.homePath, session.buildPath()]));
  }

  SesoriSettingsCubit _createSettingsCubit() => SesoriSettingsCubit(
    profileService: getIt<SesoriProfileService>(),
    bridgeSettings: getIt<BridgeSettingsService>(),
    agentsService: getIt<SesoriAgentsService>(),
    connectionService: getIt<ConnectionService>(),
    sseEventTracker: getIt<SseEventTracker>(),
  );

  @override
  Widget build(BuildContext context) => _FadeThroughPages(
    child: Navigator(
      onDidRemovePage: (removed) => _onRemoved(key: removed.key),
      pages: [
        MaterialPage<void>(
          child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => DesktopUpdateCubit(service: getIt<DesktopUpdateService>())),
              BlocProvider(create: (_) => _createSettingsCubit()),
            ],
            child: DesktopGeneralSettingsScreen(
              updateRequests: updateRequests,
              onReportIssue: () => onShowPage(page: const _GeneralReportIssue()),
              onOpenCheckIns: () => onShowPage(page: const _GeneralListPage(list: _GeneralList.checkIns)),
              onOpenSkills: () => onShowPage(page: const _GeneralListPage(list: _GeneralList.skills)),
              onOpenMcpServers: () => onShowPage(page: const _GeneralMcpServersPage()),
              aiWritesOf: ({required agentId}) => getIt<SesoriAiWriteService>().of(target: agentId),
              loadModels: getIt<SesoriAgentsService>().loadModels,
            ),
          ),
        ),
        ...switch (page) {
          _GeneralOwnPage() => const <Page<void>>[],
          _GeneralReportIssue() => [
            MaterialPage<void>(
              key: _reportIssueKey,
              child: BlocProvider(
                create: (_) => IssueReportCubit(
                  service: getIt<IssueReportService>(),
                  origin: const IssueReportFromSettings(),
                ),
                child: IssueReportEditorView(
                  chrome: SettingsPageInWindowSubpage(title: context.loc.issueReportPageTitle, onBack: _back),
                  onDone: _back,
                ),
              ),
            ),
          ],
          _GeneralMcpServersPage() => [
            MaterialPage<void>(
              key: _mcpServersKey,
              child: BlocProvider(
                create: (_) => AddedMcpServersCubit(
                  repository: getIt<AddedMcpServersRepository>(),
                  profileService: getIt<SesoriProfileService>(),
                  connectionService: getIt<ConnectionService>(),
                ),
                child: McpServersSettingsView(
                  chrome: SettingsPageInWindowSubpage(title: context.loc.settingsMcpServersTitle, onBack: _back),
                  createAddCubit: ({required profileId}) => AddMcpServerCubit(
                    computer: getIt<ConnectionService>().currentComputer,
                    repository: getIt<AddedMcpServersRepository>(),
                    signIns: getIt<AddedMcpSignInService>(),
                    profileId: profileId,
                  ),
                  createSignInCubit: ({required serverId}) => McpServerSignInCubit(
                    computer: getIt<ConnectionService>().currentComputer,
                    signIns: getIt<AddedMcpSignInService>(),
                    serverId: serverId,
                  ),
                ),
              ),
            ),
          ],
          _GeneralListPage(:final list) => [
            MaterialPage<void>(
              key: ValueKey(list),
              child: _listPage(context: context, list: list),
            ),
          ],
          _GeneralAgentPage(:final list, :final agent) => [
            MaterialPage<void>(
              key: ValueKey(list),
              child: _listPage(context: context, list: list),
            ),
            MaterialPage<void>(
              key: _agentKey,
              child: _agentPage(context: context, agent: agent),
            ),
          ],
        },
      ],
    ),
  );
}

/// The Bridge tab: its settings page, with the Harnesses page pushed over it
/// from its Harnesses row, or the Computers page from the computer entry's
/// menu.
class const _DesktopBridgeSettingsTab({
  required final VoidCallback onClose,
  required final _BridgePage page,
  required final void Function({required _BridgePage page}) onShowPage,
}) extends StatelessWidget {
  /// The key of the page pushed over the tab's own page.
  static const _subpageKey = ValueKey<Type>(_BridgePage);

  /// A switch lands on the new computer's Sesori page, so the window steps
  /// aside for it.
  void _switchComputer({required String bridgeId, required ComputerSwitchSource source}) {
    onClose();
    unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source));
  }

  void _back() => onShowPage(page: const _BridgeOwnPage());

  @override
  Widget build(BuildContext context) {
    final subpage = switch (page) {
      _BridgeOwnPage() => null,
      _BridgeHarnessesPage(:final pluginId) => _DesktopHarnessSettingsPage(
        initialPluginId: pluginId,
        onClose: onClose,
        onBack: _back,
      ),
      _BridgeComputersPage() => ComputersView(
        chrome: SettingsPageInWindowSubpage(title: context.loc.computersTitle, onBack: _back),
        onSwitchComputer: _switchComputer,
        localBridgeTurnOffActionBuilder: (_) => const _TurnOffLocalBridgeAction(),
        onConnectComputer: null,
      ),
      _BridgeSecretsPage() => BlocProvider(
        create: (_) => SecretsCubit(
          repository: getIt<SecretsRepository>(),
          connectionService: getIt<ConnectionService>(),
        ),
        child: SecretsSettingsView(
          chrome: SettingsPageInWindowSubpage(title: context.loc.settingsSecretsTitle, onBack: _back),
        ),
      ),
    };
    return _FadeThroughPages(
      child: Navigator(
        onDidRemovePage: (removed) {
          if (removed.key == _subpageKey) _back();
        },
        pages: [
          MaterialPage<void>(
            child: _DesktopBridgeSettingsPage(
              onOpenHarnesses: () => onShowPage(page: const _BridgeHarnessesPage(pluginId: null)),
              onOpenSecrets: () => onShowPage(page: const _BridgeSecretsPage()),
              onSwitchComputer: _switchComputer,
              onManageComputers: () => onShowPage(page: const _BridgeComputersPage()),
            ),
          ),
          if (subpage != null) MaterialPage<void>(key: _subpageKey, child: subpage),
        ],
      ),
    );
  }
}

/// Turns off this computer's own bridge from the dialog that explains why this
/// computer cannot be removed. Nothing while the bridge is off or on its way
/// off.
class const _TurnOffLocalBridgeAction() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocBuilder<BridgeControlCubit, BridgeControlState>(
    builder: (context, state) => switch (state.toggleTarget) {
      BridgeProcessDesiredState.on => const SizedBox(width: double.infinity),
      BridgeProcessDesiredState.off => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.md),
        child: PregoButtonsSolid(
          key: const Key("desktop-computers-turn-off-bridge"),
          label: context.loc.computersTurnOffBridge,
          hierarchy: PregoButtonsSolidHierarchy.primary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: state.activity.locksCommands
              ? null
              : () => unawaited(context.read<BridgeControlCubit>().stopBridge()),
        ),
      ),
    },
  );
}

class const _DesktopBridgeSettingsPage({
  required final VoidCallback onOpenHarnesses,
  required final VoidCallback onOpenSecrets,
  required final ComputerSwitchCallback onSwitchComputer,
  required final VoidCallback onManageComputers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final control = context.watch<BridgeControlCubit>();
    final access = context.watch<FileAccessCubit>();
    return SettingsWindowPage(
      onRefresh: null,
      slivers: [
        SliverPadding(
          // A section heading leads this page, so its top matches the cards' on others.
          padding: const EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.xl,
            PregoSpacing.md,
            PregoSpacing.xl,
            PregoSpacing.xl,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PregoSpacing.xl,
              children: [
                BridgeSettingsSection(
                  title: loc.desktopSettingsConnectedBridge,
                  description: loc.desktopSettingsConnectedBridgeDescription,
                  onOpenHarnesses: onOpenHarnesses,
                  onOpenSecrets: onOpenSecrets,
                  onSwitchComputer: onSwitchComputer,
                  onManageComputers: onManageComputers,
                ),
                SettingsSection(
                  title: loc.desktopSettingsThisComputer,
                  child: PregoGroupedRows(
                    children: [
                      if (access.state != FileAccessState.unsupported)
                        PregoGroupedRow(
                          iconDot: null,
                          icon: TablerRegular.shield,
                          title: Text(loc.desktopFileAccessTitle),
                          subtitle: Text(switch (access.state) {
                            FileAccessState.justGranted || FileAccessState.granted => loc.desktopFileAccessGranted,
                            FileAccessState.denied || FileAccessState.waiting || FileAccessState.dismissed =>
                              "${loc.desktopFileAccessDenied}\n${loc.desktopFileAccessStepsLine(steps: access.steps)}",
                            FileAccessState.unknown || FileAccessState.unsupported => loc.desktopFileAccessUnknown,
                          }),
                          trailing: Tooltip(
                            message: loc.desktopFileAccessOpenSettings,
                            child: const Icon(TablerRegular.external_link),
                          ),
                          onTap: () =>
                              unawaited(openFileAccessSettings(context: context, open: access.openSystemSettings)),
                        ),
                      PregoGroupedRow(
                        iconDot: null,
                        icon: TablerRegular.server,
                        title: Text(loc.desktopLocalBridgeTitle),
                        subtitle: Text(control.state.statusLabel),
                      ),
                      PregoGroupedRow(
                        iconDot: null,
                        icon: TablerRegular.file_text,
                        title: Text(loc.desktopBridgeOpenLogs),
                        trailing: const Icon(TablerRegular.external_link),
                        onTap: () => unawaited(openLogsFolder(context: context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class const _DesktopNotificationSettingsPage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SettingsWindowPage(
    onRefresh: null,
    slivers: [
      SliverPadding(
        padding: EdgeInsets.all(PregoSpacing.xl),
        sliver: SliverToBoxAdapter(child: DesktopAttentionPreferenceSection()),
      ),
    ],
  );
}

/// The harness overview and its detail pages, inside the Bridge tab.
class const _DesktopHarnessSettingsPage({
  /// The harness whose page opens at once, raised for it alone: its Back
  /// closes the window like Close. Null opens on the overview.
  required final String? initialPluginId,
  required final VoidCallback onClose,

  /// Returns from the overview to the Bridge tab's own page.
  required final VoidCallback onBack,
}) extends StatefulWidget {
  @override
  State<_DesktopHarnessSettingsPage> createState() => _DesktopHarnessSettingsPageState();
}

class _DesktopHarnessSettingsPageState() extends State<_DesktopHarnessSettingsPage> {
  late String? _pluginId = widget.initialPluginId;

  @override
  Widget build(BuildContext context) => DesktopHarnessesSettingsScreen(
    // The Bridge tab's fade-through moves these pages too.
    child: Navigator(
      onDidRemovePage: (page) {
        if (page.key case ValueKey<String>(:final value) when value == _pluginId) {
          setState(() => _pluginId = null);
        }
      },
      pages: [
        MaterialPage<void>(
          child: HarnessesSettingsView(
            chrome: HarnessSettingsChrome.window,
            connectionBanner: null,
            onClose: widget.onClose,
            onBack: widget.onBack,
            onOpenHarness: ({required pluginId}) => setState(() => _pluginId = pluginId),
          ),
        ),
        if (_pluginId case final pluginId?)
          MaterialPage<void>(
            key: ValueKey(pluginId),
            child: HarnessSettingsDetailView(
              pluginId: pluginId,
              onShowMcp: () => showMcpInventory(
                context: context,
                request: McpInventoryRequest(pluginId: pluginId, scope: const McpHarnessScope()),
                createService: getIt.call<McpService>,
                authenticationService: getIt.call<McpAuthenticationService>,
                mutationsAllowed: true,
              ),
              chrome: HarnessSettingsChrome.window,
              onBack: pluginId == widget.initialPluginId ? widget.onClose : () => setState(() => _pluginId = null),
              onClose: widget.onClose,
              connectionBanner: null,
            ),
          ),
      ],
    ),
  );
}

/// Pages pushed inside a settings tab have no background of their own, so a
/// slide or cross-fade would show both at once; the old page fades out before
/// the new one fades in.
class const _FadeThroughPages({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: _FadeThrough(
              transitionDuration: prefersReducedMotion(context) || GlassAccessibilityData.of(context).reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
            ),
        },
      ),
    ),
    child: child,
  );
}

class const _FadeThrough({@override required final Duration transitionDuration}) extends PageTransitionsBuilder {
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: const Interval(0.5, 1)),
    child: FadeTransition(
      opacity: ReverseAnimation(CurvedAnimation(parent: secondaryAnimation, curve: const Interval(0, 0.5))),
      // Each page in a tab selects on its own, as a routed page does: the
      // window's area never reaches a page hidden under the current one.
      child: SelectionContainer.disabled(
        child: PregoRouteSelectionArea(route: route, child: child),
      ),
    ),
  );
}
