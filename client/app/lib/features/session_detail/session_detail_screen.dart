import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show McpInventoryRequest, McpSessionScope, Session;
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/routing/app_router.dart";
import "widgets/session_detail_composer_controls.dart";

class const SessionDetailScreen({
  super.key,
  required final String projectId,
  required final String? projectName,
  required final String sessionId,
  final String? sessionTitle,
  final bool readOnly = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _SessionDetailProviders(
      sessionId: sessionId,
      projectId: projectId,
      expectedDetailRoute: AppRouteDef.sessionDetail,
      child: _MobileSessionDetailBody(
        projectId: projectId,
        projectName: projectName,
        sessionId: sessionId,
        sessionTitle: sessionTitle,
        readOnly: readOnly,
        pageChrome: null,
      ),
    );
  }
}

/// Sesori's chat: the orchestrator's session inside Sesori's home, under the
/// home's own header, so it has no bar of its own.
class const SesoriChatSession({
  super.key,
  required final String projectId,
  required final String sessionId,
}) extends StatelessWidget {
  static const _chrome = SessionDetailPageChrome(
    headerBuilder: _noHeader,
    // The phone's full width, like any session page.
    columnWidths: SessionDetailColumnWidths(transcript: double.infinity, composer: double.infinity),
    isSesoriChat: true,
    searchChipSize: PregoFilterChipSize.regular,
  );

  static Widget _noHeader({
    required BuildContext context,
    required String title,
    required bool isBusy,
    required Session? session,
    required void Function({required Offset origin})? onShowPrompts,
  }) => const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    // Until the user acts here, the chat shows Sesori's opening.
    return BlocProvider(
      create: (_) => SesoriOpeningCubit(repository: getIt<SesoriOpeningRepository>(), sessionId: sessionId),
      child: SesoriOpening(
        sessionId: sessionId,
        transcriptWidth: double.infinity,
        child: _chat(context: context),
      ),
    );
  }

  Widget _chat({required BuildContext context}) {
    return _SessionDetailProviders(
      sessionId: sessionId,
      projectId: projectId,
      expectedDetailRoute: AppRouteDef.sesori,
      child: SesoriAgentLinks(
        openAgent: ({required agentId, required agentName}) =>
            unawaited(context.pushRoute<void>(AppRoute.sesoriAgent(agentId: agentId, name: agentName))),
        child: _MobileSessionDetailBody(
          projectId: projectId,
          projectName: null,
          sessionId: sessionId,
          sessionTitle: null,
          readOnly: false,
          pageChrome: _chrome,
        ),
      ),
    );
  }
}

class const _SessionDetailProviders({
  required final String sessionId,
  required final String projectId,
  required final AppRouteDef expectedDetailRoute,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => createSessionDetailCubit(
            locator: getIt,
            sessionId: sessionId,
            projectId: projectId,
          ),
        ),
      ],
      child: SessionDetailActivityOwner(
        routeSource: getIt<RouteSource>(),
        lifecycleSource: getIt<LifecycleSource>(),
        productAnalyticsService: getIt<ProductAnalyticsService>(),
        sesoriFunnelAnalyticsService: getIt<SesoriFunnelAnalyticsService>(),
        expectedDetailRoute: expectedDetailRoute,
        // The page holds its keyboard while a side chat covers it.
        child: SideChatKeyboardHold(child: child),
      ),
    );
  }
}

void _openSideChat({
  required BuildContext context,
  required String sessionId,
  required String pluginId,
  required SideQuestionAvailability availability,
  required bool isArchived,
  required String? initialQuestion,
}) {
  final computer = context.read<SessionDetailCubit>().computer;
  showSideChatSheet(
    context: context,
    pluginId: pluginId,
    createCubit: () => SideChatCubit(
      repository: getIt<SideChatRepository>(),
      computer: computer,
      productAnalyticsService: getIt<ProductAnalyticsService>(),
      sessionId: sessionId,
      pluginId: pluginId,
      availability: availability,
      isArchived: isArchived,
      initialQuestion: initialQuestion,
    ),
  );
}

class const _MobileSessionDetailBody({
  required final String projectId,
  required final String? projectName,
  required final String sessionId,
  required final String? sessionTitle,
  required final bool readOnly,

  /// The frame of a session shown inside another page, such as Sesori's chat;
  /// null for a session page of its own, with the floating glass bar.
  required final SessionDetailPageChrome? pageChrome,
}) extends StatelessWidget {
  /// The page for a session this one links to, such as a handoff's or a
  /// fork's origin.
  AppRoute _linkedSessionRoute({
    required String projectId,
    required String sessionId,
    required String? sessionTitle,
    required bool readOnly,
  }) {
    // A handoff can name a session in another project, whose name this screen doesn't know.
    final linkedProjectName = projectId == this.projectId ? projectName : null;
    return AppRoute.sessionDetail(
      projectId: projectId,
      projectName: linkedProjectName,
      sessionId: sessionId,
      readOnly: readOnly,
      sessionTitle: sessionTitle,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SessionDetailPresentationScope(
      messageImageRepository: getIt.get<MessageImageRepository>,
      sessionRepository: getIt.get<SessionRepository>,
      createPendingFormCubit: ({required computer, required requestId, required sessionId}) => PendingFormCubit(
        computer: computer,
        service: getIt<PendingFormService>(),
        connectionService: getIt<ConnectionService>(),
        requestId: requestId,
        sessionId: sessionId,
      ),
      createPendingPageCubit: ({required requestId, required sessionId}) => PendingPageCubit(
        source: getIt<AgentQuestionPageSource>(param1: requestId, param2: sessionId),
        drafts: getIt<PageDraftRepository>(),
        filePreviews: getIt<FilePreviewRepository>(),
        connectionService: getIt<ConnectionService>(),
        fileReferenceOpener: getIt<FileReferenceOpenService>(),
      ),
      createExternalActionCubit: ({required computer, required requestId, required sessionId}) =>
          SessionExternalActionCubit(
            computer: computer,
            service: getIt<SessionExternalActionService>(),
            connectionService: getIt<ConnectionService>(),
            urlLauncher: getIt<UrlLauncher>(),
            requestId: requestId,
            sessionId: sessionId,
          ),
      createFilePreviewCubit: ({required reference}) => FilePreviewCubit(
        computer: context.read<SessionDetailCubit>().computer,
        repository: getIt<FilePreviewRepository>(),
        largeFiles: getIt<LargeFileLoadService>(),
        videos: getIt<VideoStreamService>(),
        reference: reference,
      ),
      openExternalLink: openExternalLink,
      openBridgeSettings: () => context.pushRoute(const AppRoute.settings()),
      openSideChat: _openSideChat,
      openHarnessSettings: () => context.pushRoute(
        const AppRoute.settingsHarnesses(presentation: HarnessSettingsPresentation.modal),
      ),
      openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
          context.pushRoute(
            _linkedSessionRoute(
              projectId: projectId,
              sessionId: sessionId,
              sessionTitle: sessionTitle,
              readOnly: readOnly,
            ),
          ),
      returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
          returnToSessionRoute(
            context: context,
            projectId: projectId,
            sessionId: sessionId,
            route: _linkedSessionRoute(
              projectId: projectId,
              sessionId: sessionId,
              sessionTitle: sessionTitle,
              readOnly: readOnly,
            ),
          ),
      child: SessionDetailBody(
        projectId: projectId,
        sessionId: sessionId,
        sessionTitle: sessionTitle,
        readOnly: readOnly,
        // A page inside another one leaves the connection banner and the way
        // back to that page.
        banner: pageChrome == null ? ConnectionBanner.maybeFor(context) : null,
        onBack: pageChrome != null
            ? null
            : () => context.canPop() ? context.pop() : context.goRoute(const AppRoute.sesori()),
        pageChrome: pageChrome,
        // Read-only views retain read-only inventory without session mutations.
        menuEntriesBuilder: ({required context, required session, required isBusy}) => [
          if (context.read<SessionDetailCubit>().state.offersMcp)
            PregoMenuItem(
              leadingIcon: TablerRegular.plug,
              title: context.loc.mcpMenuLabel,
              subtitle: null,
              isSelected: false,
              shortcutLabel: null,
              onTap: () async {
                final state = context.read<SessionDetailCubit>().state;
                await showMcpInventory(
                  context: context,
                  request: McpInventoryRequest(
                    pluginId: session.pluginId,
                    scope: McpSessionScope(sessionId: session.id),
                  ),
                  createService: getIt.call<McpService>,
                  authenticationService: getIt.call<McpAuthenticationService>,
                  mutationsAllowed: !readOnly && session.parentID == null && !state.sessionArchived(session: session),
                );
              },
            ),
        ],
        bottomControlsBuilder: ({required context, required projectId, required sessionId, required source}) =>
            MobileSessionDetailComposerControls(
              projectId: projectId,
              sessionId: sessionId,
              source: source,
            ),
      ),
    );
  }
}
