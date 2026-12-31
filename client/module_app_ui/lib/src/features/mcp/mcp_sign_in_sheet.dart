import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../widgets/sesori_logo.dart";
import "../sesori/sesori_agent_parts.dart" show sesoriName;

/// Creates the cubit that signs an MCP sign-in To-do's server in, as each
/// shell composes it.
typedef McpSignInCubitFactory = McpSignInCubit Function({
  required McpInventoryRequest inventory,
  required String serverKey,
});

/// Sends the details of a failed sign-in to Sesori as a refine request on
/// the To-do.
typedef McpSignInHelpRequester = Future<void> Function({required String note});

/// Signs [signIn]'s server in, for [agentName] or Sesori itself, in one sheet
/// that opens at once on the user's tap and opens the sign-in page by itself
/// once the computer is ready. Answers whether the server is signed in once
/// the sheet closed.
Future<bool> showMcpSignIn({
  required BuildContext context,
  required SesoriInboxTodoMcpSignIn signIn,
  required String? agentName,
  required McpSignInCubitFactory createCubit,
  required McpSignInHelpRequester askForHelp,
}) async {
  // The provider owns the cubit, so it starts with the sheet and closes after its last frame.
  var connected = false;
  // Keys are shown as they are when the harness named no display name.
  final serverName = signIn.serverName ?? signIn.serverKey;
  await showPregoModal<void>(
    context: context,
    title: context.loc.mcpSignInTitle(serverName),
    width: PregoModalWidth.regular,
    bodySize: PregoBottomSheetBodySize.natural,
    builder: (_) => BlocProvider(
      create: (_) => createCubit(inventory: signIn.inventory, serverKey: signIn.serverKey),
      child: BlocListener<McpSignInCubit, McpSignInState>(
        listener: (_, state) => connected = state is McpSignInConnected,
        child: McpSignInView(
          serverName: serverName,
          pluginId: signIn.inventory.pluginId,
          agentName: agentName ?? sesoriName,
          askForHelp: askForHelp,
        ),
      ),
    ),
  );
  return connected;
}

/// The sign-in sheet's body: the server and agent, then three steps while
/// the sign-in runs, or how it ended with what to do next. Every button acts
/// or says why it can't.
class const McpSignInView({
  super.key,
  required final String serverName,
  required final String pluginId,
  required final String agentName,
  required final McpSignInHelpRequester askForHelp,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<McpSignInCubit>().state;
    final names = _Names(server: serverName, agent: agentName, harness: PregoBrandLogo.displayNameFor(pluginId));
    final loc = context.loc;
    final body = switch (state) {
      McpSignInPreparing() || McpSignInApproving() || McpSignInFinishing() => _Progress(
        key: const ValueKey(_Layout.progress),
        state: state,
        names: names,
      ),
      McpSignInConnected() => _Outcome(
        key: const ValueKey(_Layout.connected),
        connected: true,
        title: loc.mcpSignInConnected(names.server),
        message: loc.mcpSignInConnectedDetail(names.agent, names.server),
        details: null,
        askForHelp: askForHelp,
        server: names.server,
      ),
      McpSignInStopped(:final reason) => _Outcome(
        key: const ValueKey(_Layout.stopped),
        connected: false,
        title: loc.mcpSignInStopped,
        message: switch (reason) {
          McpSignInStopReason.cancelled => loc.mcpSignInCancelledDetail(names.server),
          McpSignInStopReason.declined => loc.mcpSignInDeclinedDetail(names.server),
          McpSignInStopReason.expired => loc.mcpSignInExpiredDetail(names.server),
        },
        details: null,
        askForHelp: askForHelp,
        server: names.server,
      ),
      McpSignInFailed(:final problem) => _Outcome(
        key: const ValueKey(_Layout.failed),
        connected: false,
        title: loc.mcpSignInFailed(names.server),
        message: _problemMessage(problem: problem, names: names, loc: loc),
        // Plain enough for Sesori to act on when the user asks it for help.
        details: [names.harness, names.server, problem.name].join(" · "),
        askForHelp: askForHelp,
        server: names.server,
      ),
      McpSignInSessionRefused(:final message) => _Outcome(
        key: const ValueKey(_Layout.failed),
        connected: false,
        title: loc.mcpSignInFailed(names.server),
        message: loc.mcpSignInProblemSessionNotStarted(names.agent),
        details: [names.harness, names.server, message].join(" · "),
        askForHelp: askForHelp,
        server: names.server,
      ),
    };
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
      child: PregoAnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
          layoutBuilder: (current, previous) =>
              Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
          child: body,
        ),
      ),
    );
  }
}

enum _Layout() {
  progress,
  connected,
  stopped,
  failed,
}

final class const _Names({required final String server, required final String agent, required final String harness});

class const _Progress({super.key, required final McpSignInState state, required final _Names names})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final cubit = context.read<McpSignInCubit>();
    final browser = switch (state) {
      McpSignInApproving(:final browser) => browser,
      McpSignInPreparing() ||
      McpSignInFinishing() ||
      McpSignInConnected() ||
      McpSignInStopped() ||
      McpSignInFailed() ||
      McpSignInSessionRefused() => null,
    };
    final computerAway = switch (state) {
      McpSignInFinishing(:final computerAway) => computerAway,
      McpSignInPreparing() ||
      McpSignInApproving() ||
      McpSignInConnected() ||
      McpSignInStopped() ||
      McpSignInFailed() ||
      McpSignInSessionRefused() => false,
    };
    final step = switch (state) {
      McpSignInApproving() => 2,
      McpSignInFinishing() => 3,
      McpSignInPreparing() ||
      McpSignInConnected() ||
      McpSignInStopped() ||
      McpSignInFailed() ||
      McpSignInSessionRefused() => 1,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Header(names: names),
        const SizedBox(height: PregoSpacing.lg),
        Text(
          loc.mcpSignInPurpose(names.agent, names.server),
          style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary),
        ),
        const SizedBox(height: PregoSpacing.xl),
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PregoSpacing.lg,
            children: [
              _Step(
                number: 1,
                current: step,
                label: step == 1 ? loc.mcpSignInStepPreparing : loc.mcpSignInStepReady,
                detail: loc.mcpSignInStepPreparingDetail(names.agent),
              ),
              _Step(
                number: 2,
                current: step,
                label: loc.mcpSignInStepApprove,
                detail: switch (browser) {
                  McpSignInBrowser.opening => loc.mcpSignInBrowserOpening,
                  McpSignInBrowser.blocked => loc.mcpSignInBrowserBlocked,
                  McpSignInBrowser.failed => loc.mcpSignInBrowserFailed,
                  McpSignInBrowser.lost => loc.mcpSignInBrowserLost,
                  McpSignInBrowser.closed || McpSignInBrowser.open || null => loc.mcpSignInStepApproveDetail(
                    names.harness,
                    names.agent,
                  ),
                },
              ),
              _Step(
                number: 3,
                current: step,
                label: loc.mcpSignInStepFinish,
                detail: computerAway ? loc.mcpSignInProblemOffline : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: PregoSpacing.x2l),
        if (browser != null) ...[
          PregoButtonsSolid(
            key: const Key("mcp-sign-in-open-again"),
            label: loc.mcpSignInOpenAgain,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => unawaited(cubit.openBrowser()),
          ),
          const SizedBox(height: PregoSpacing.md),
        ],
        // The computer finishes on its own once the provider answered; the
        // sheet's close button leaves it to. One that is away may never do.
        if (state is! McpSignInFinishing || computerAway)
          PregoButtonsSolid(
            key: const Key("mcp-sign-in-cancel"),
            label: loc.mcpSignInCancel,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () {
              if (!cubit.canCancel) {
                PregoPopupAlertPresenter.of(context).show(
                  title: loc.mcpSignInCannotCancel(names.harness),
                  content: PregoPopupAlertContent(message: loc.mcpSignInCannotCancelDetail),
                );
                return;
              }
              unawaited(cubit.cancel());
              context.popModal();
            },
          ),
      ],
    );
  }
}

/// The server's initial beside Sesori's mark, with its name and who it is for.
class const _Header({required final _Names names}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final initial = names.server.characters.take(1).toString().toUpperCase();
    return Row(
      spacing: PregoSpacing.md,
      children: [
        const ExcludeSemantics(child: SesoriLogo(squareSize: 44)),
        ExcludeSemantics(child: Icon(TablerRegular.arrow_right, size: 18, color: prego.colors.fgQuaternary)),
        ExcludeSemantics(
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: prego.colors.bgBrandSolid,
              borderRadius: BorderRadius.circular(PregoRadius.lg),
            ),
            child: Text(initial, style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textWhite)),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(names.server, style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary)),
              Text(
                context.loc.mcpSignInForAgent(names.agent),
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One of the three steps: done, under way with its [detail], or to come.
class const _Step({
  required final int number,
  required final int current,
  required final String label,
  required final String? detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final done = number < current;
    final active = number == current;
    final detail = this.detail;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: PregoSpacing.md,
      children: [
        SizedBox.square(
          dimension: 24,
          child: switch ((done, active)) {
            (true, _) => DecoratedBox(
              decoration: BoxDecoration(color: colors.bgSuccessSolid, shape: BoxShape.circle),
              child: Icon(TablerRegular.check, size: 16, color: colors.textWhite),
            ),
            (false, true) => PregoActivityIndicator(color: colors.fgBrandPrimary),
            (false, false) => DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.borderPrimary),
              ),
              child: Center(
                child: Text(
                  "$number",
                  style: prego.textTheme.textXs.medium.copyWith(color: colors.textTertiary),
                ),
              ),
            ),
          },
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: active
                    ? prego.textTheme.textMd.bold.copyWith(color: colors.textPrimary)
                    : prego.textTheme.textMd.regular.copyWith(
                        color: done ? colors.textPrimary : colors.textTertiary,
                      ),
              ),
              if (active && detail != null)
                Text(detail, style: prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}

/// How the sign-in ended, with what to do next: Done once [connected], else
/// Try again and Not now, and Ask Sesori for help when there are [details].
class const _Outcome({
  super.key,
  required final bool connected,
  required final String title,
  required final String message,
  required final String? details,
  required final McpSignInHelpRequester askForHelp,
  required final String server,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final colors = prego.colors;
    final details = this.details;
    final cubit = context.read<McpSignInCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: PregoSpacing.lg),
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: connected ? colors.bgSuccessSolid : colors.bgWarningSolid,
              shape: BoxShape.circle,
            ),
            child: Icon(
              connected ? TablerRegular.check : TablerRegular.exclamation_mark,
              size: 36,
              color: colors.textWhite,
            ),
          ),
        ),
        const SizedBox(height: PregoSpacing.xl),
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            key: const Key("mcp-sign-in-outcome"),
            textAlign: TextAlign.center,
            style: prego.textTheme.textLg.bold.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: PregoSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: prego.textTheme.textMd.regular.copyWith(color: colors.textSecondary),
        ),
        if (details != null) ...[
          const SizedBox(height: PregoSpacing.lg),
          DecoratedBox(
            key: const Key("mcp-sign-in-details"),
            decoration: BoxDecoration(
              color: colors.bgSurface3,
              borderRadius: BorderRadius.circular(PregoRadius.lg),
            ),
            child: Padding(
              padding: const EdgeInsets.all(PregoSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.mcpSignInDetailsLabel,
                    style: prego.textTheme.textSm.regular.copyWith(color: colors.textTertiary),
                  ),
                  Text(details, style: prego.textTheme.textSm.regular.copyWith(color: colors.textPrimary)),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: PregoSpacing.x2l),
        if (connected)
          PregoButtonsSolid(
            key: const Key("mcp-sign-in-done"),
            label: loc.mcpSignInDone,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => context.popModal(),
          )
        else ...[
          PregoButtonsSolid(
            key: const Key("mcp-sign-in-retry"),
            label: loc.mcpSignInTryAgain,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => unawaited(cubit.retry()),
          ),
          if (details != null) ...[
            const SizedBox(height: PregoSpacing.md),
            PregoButtonsSolid(
              key: const Key("mcp-sign-in-ask-sesori"),
              label: loc.mcpSignInAskSesori,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () {
                unawaited(askForHelp(note: loc.mcpSignInHelpNote(server, details)));
                context.popModal();
              },
            ),
          ],
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("mcp-sign-in-not-now"),
            label: loc.mcpSignInNotNow,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => context.popModal(),
          ),
        ],
      ],
    );
  }
}

String _problemMessage({required McpSignInProblem problem, required _Names names, required AppLocalizations loc}) =>
    switch (problem) {
      McpSignInProblem.sessionNotStarted => loc.mcpSignInProblemSessionNotStarted(names.agent),
      McpSignInProblem.computerLeft => loc.mcpSignInProblemComputerLeft,
      McpSignInProblem.otherSignInRunning => loc.mcpSignInProblemOtherSignIn,
      McpSignInProblem.serverNotFound => loc.mcpSignInProblemServerNotFound(names.agent, names.server),
      McpSignInProblem.notSupported => loc.mcpSignInProblemNotSupported(names.harness, names.server),
      McpSignInProblem.bridgeTooOld => loc.mcpSignInProblemBridgeTooOld,
      McpSignInProblem.offline => loc.mcpSignInProblemOffline,
      McpSignInProblem.failedOnComputer => loc.mcpSignInProblemFailedOnComputer(names.server),
      McpSignInProblem.unknown => loc.mcpSignInProblemUnknown,
    };
