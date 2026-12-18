import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/routing/app_router.dart";

/// Whether the agents page closed to show Sesori's chat itself, after the user
/// opened Sesori from it; the chat page then switches to its Chat tab.
typedef SesoriReturnedToChat = bool;

/// The open profile's Sesori and agents, above Sesori's chat.
class const SesoriAgentsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SesoriAgentsView(
    createCubit: () => AgentsCubit(
      profileService: getIt<SesoriProfileService>(),
      agentsService: getIt<SesoriAgentsService>(),
      sseEventTracker: getIt<SseEventTracker>(),
      connectionService: getIt<ConnectionService>(),
    ),
    onOpenAgent: ({required agent}) => unawaited(openSesoriAgent(context: context, agent: agent)),
    onOpenSesori: () => context.pop<SesoriReturnedToChat>(true),
    onOpenSesoriWork: () => unawaited(context.pushRoute<void>(const AppRoute.sesoriWork())),
  );
}

/// Opens [agent]'s page.
Future<void> openSesoriAgent({required BuildContext context, required SesoriAgentSummary agent}) =>
    context.pushRoute<void>(AppRoute.sesoriAgent(agentId: agent.id, name: agent.name));

/// One agent's page, with the pull requests cubit its pull request cards
/// follow, since this route is outside Sesori's home.
class const SesoriAgentScreen({super.key, required final String agentId, required final String? name})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    // Loads while the page shows, so a card opens on a loaded list.
    lazy: false,
    create: (_) => SesoriPullRequestsCubit(
      profileService: getIt<SesoriProfileService>(),
      agentsService: getIt<SesoriAgentsService>(),
      sessionRepository: getIt<SessionRepository>(),
      connectionService: getIt<ConnectionService>(),
    ),
    child: SesoriAgentView(
      createCubit: () => AgentDetailCubit(
        agentId: agentId,
        profileService: getIt<SesoriProfileService>(),
        agentsService: getIt<SesoriAgentsService>(),
        sseEventTracker: getIt<SseEventTracker>(),
        connectionService: getIt<ConnectionService>(),
        abortService: getIt<SessionAbortService>(),
        aiWriteService: getIt<SesoriAiWriteService>(),
      ),
      aiWrites: getIt<SesoriAiWriteService>().of(target: agentId),
      loadModels: getIt<SesoriAgentsService>().loadModels,
      name: name,
      openExternalLink: openExternalLink,
      openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) => unawaited(
        context.pushRoute<void>(
          AppRoute.sessionDetail(
            projectId: projectId,
            projectName: null,
            sessionId: sessionId,
            sessionTitle: sessionTitle,
            readOnly: readOnly,
          ),
        ),
      ),
    ),
  );
}

/// The open profile's Sesori's own work list, read-only.
class const SesoriWorkScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SesoriWorkView(
    createCubit: () => SesoriWorkCubit(
      profileService: getIt<SesoriProfileService>(),
      agentsRepository: getIt<AgentsRepository>(),
      sseEventTracker: getIt<SseEventTracker>(),
      connectionService: getIt<ConnectionService>(),
    ),
  );
}

/// The open profile's calendar.
class const SesoriCalendarScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SesoriCalendarView(
    createCubit: () => CalendarCubit(
      profileService: getIt<SesoriProfileService>(),
      agentsService: getIt<SesoriAgentsService>(),
      connectionService: getIt<ConnectionService>(),
    ),
  );
}
