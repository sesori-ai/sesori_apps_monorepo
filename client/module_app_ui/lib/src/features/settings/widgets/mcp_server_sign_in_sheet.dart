import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../session_detail/widgets/transcript_motion.dart";
import "added_mcp_server_try.dart";

/// Signs the user in to the added MCP server [serverName] and closes once
/// that worked. Closing it first stops the sign-in. Needs a
/// [McpServerSignInCubit] above it.
class const McpServerSignInSheet({
  super.key,
  required final String serverName,

  /// False for a server that worked without a sign-in until now.
  required final bool wasSignedIn,
}) extends StatelessWidget {
  void _onState({required BuildContext context, required McpServerSignInState state}) {
    if (state is! McpServerSignInDone) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    // Something may have opened over the sheet, which stays then.
    route.isCurrent ? context.popModal() : route.navigator?.removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.read<McpServerSignInCubit>();
    final state = context.watch<McpServerSignInCubit>().state;
    final isRunning = switch (state) {
      McpServerSignInRunning() => true,
      McpServerSignInReady() || McpServerSignInDone() => false,
    };
    final signIn = switch (state) {
      McpServerSignInRunning(:final phase) => (phase: phase),
      McpServerSignInReady() || McpServerSignInDone() => null,
    };
    return BlocListener<McpServerSignInCubit, McpServerSignInState>(
      listener: (context, state) => _onState(context: context, state: state),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            wasSignedIn
                ? loc.settingsMcpServersSignInEnded(serverName)
                : loc.settingsMcpServersSignInStarted(serverName),
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
          AnimatedBanner(
            banner: switch (state) {
              McpServerSignInReady(failure: final failure?) => Padding(
                padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xl),
                child: AddedMcpServerProblemText(
                  textKey: const Key("mcp-server-sign-in-problem"),
                  isError: true,
                  text: addedMcpSignInFailureText(
                    loc: loc,
                    failure: failure,
                    name: serverName,
                    unconfirmed: loc.settingsMcpServersSignInUnconfirmed,
                  ),
                ),
              ),
              McpServerSignInReady() || McpServerSignInRunning() || McpServerSignInDone() => null,
            },
          ),
          const SizedBox(height: PregoSpacing.xl),
          AddedMcpSignInHostsBanner(signIn: signIn),
          AddedMcpServerStartButton(
            key: const Key("mcp-server-sign-in"),
            label: loc.settingsMcpServersSignIn,
            isRunning: isRunning,
            signIn: signIn,
            onStart: () => unawaited(cubit.signIn()),
            onOpenPage: cubit.openPage,
          ),
          AddedMcpServerTryingBanner(
            text: isRunning ? addedMcpServerTryingText(loc: loc, signIn: signIn) : null,
          ),
          const SizedBox(height: PregoSpacing.lg),
          // Closing the sheet stops the sign-in.
          AddedMcpServerCancelButton(
            key: const Key("mcp-server-sign-in-cancel"),
            onCancel: () => context.popModal(),
          ),
          const SizedBox(height: PregoSpacing.xl),
        ],
      ),
    );
  }
}
