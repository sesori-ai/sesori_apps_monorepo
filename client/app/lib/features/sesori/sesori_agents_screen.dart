import "dart:async";

import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../core/di/injection.dart";
import "../../core/routing/app_router.dart";

/// Whether a page above Sesori's chat closed to show the chat itself, such as
/// after Ask Sesori; the chat page then switches to its Chat tab.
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
    onOpenAgent: ({required agent}) => unawaited(_openAgent(context: context, agent: agent)),
    onOpenSesori: () => context.pop<SesoriReturnedToChat>(true),
  );

  static Future<void> _openAgent({required BuildContext context, required SesoriAgentSummary agent}) async {
    final toChat = await context.pushRoute<SesoriReturnedToChat>(
      AppRoute.sesoriAgent(agentId: agent.id, name: agent.name),
    );
    if ((toChat ?? false) && context.mounted) context.pop<SesoriReturnedToChat>(true);
  }
}

/// Opens [agent]'s page from outside Sesori's chat, such as from Settings,
/// and shows the chat when the page closes onto it, such as after Ask Sesori.
Future<void> openSesoriAgentAwayFromChat({required BuildContext context, required SesoriAgentSummary agent}) async {
  final toChat = await context.pushRoute<SesoriReturnedToChat>(
    AppRoute.sesoriAgent(agentId: agent.id, name: agent.name),
  );
  if ((toChat ?? false) && context.mounted) context.goRoute(const AppRoute.sesori());
}

/// One agent's page.
class const SesoriAgentScreen({super.key, required final String agentId, required final String? name})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SesoriAgentView(
    createCubit: () => AgentDetailCubit(
      agentId: agentId,
      profileService: getIt<SesoriProfileService>(),
      agentsService: getIt<SesoriAgentsService>(),
      sseEventTracker: getIt<SseEventTracker>(),
      connectionService: getIt<ConnectionService>(),
      composerDraftRepository: getIt<ComposerDraftRepository>(),
    ),
    name: name,
    // The page that opened it shows the chat.
    onAskedSesori: () => context.pop<SesoriReturnedToChat>(true),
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
