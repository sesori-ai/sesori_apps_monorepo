import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../session_detail/widgets/transcript_motion.dart";

/// Why the computer did not add the MCP server [name].
String addedMcpServerProblemText({
  required AppLocalizations loc,
  required AddedMcpServerProblem problem,
  required String name,
}) => switch (problem) {
  AddedMcpServerProblem.invalidName => loc.settingsMcpServersNameMissing,
  AddedMcpServerProblem.nameTaken => loc.settingsMcpServersNameTaken,
  AddedMcpServerProblem.invalidAddress => loc.settingsMcpServersAddressInvalid,
  AddedMcpServerProblem.invalidKey => loc.settingsMcpServersKeyInvalid,
  AddedMcpServerProblem.keyTooLong => loc.settingsMcpServersKeyTooLong,
  AddedMcpServerProblem.noSecretStore => loc.settingsMcpServersNoSecretStore,
  AddedMcpServerProblem.keyRefused => loc.settingsMcpServersKeyNotAccepted(name),
  AddedMcpServerProblem.keyNeeded => loc.settingsMcpServersKeyNeeded(name),
  AddedMcpServerProblem.accessRefused => loc.settingsMcpServersAccessRefused(name),
  AddedMcpServerProblem.unreachable => loc.settingsMcpServersUnreachable,
  AddedMcpServerProblem.timeout => loc.settingsMcpServersTimedOut,
  AddedMcpServerProblem.redirect => loc.settingsMcpServersRedirect,
  AddedMcpServerProblem.notAnMcpServer => loc.settingsMcpServersNotAServer,
  AddedMcpServerProblem.serverError => loc.settingsMcpServersServerError,
  AddedMcpServerProblem.tooLarge => loc.settingsMcpServersTooLarge,
  AddedMcpServerProblem.compressed => loc.settingsMcpServersCompressed,
  AddedMcpServerProblem.cancelled => loc.settingsMcpServersStopped,
  AddedMcpServerProblem.browserSignInUnavailable => loc.settingsMcpServersSignInUnavailable(name),
  AddedMcpServerProblem.signInAddressRefused => loc.settingsMcpServersSignInAddressRefused(name),
  AddedMcpServerProblem.signInDeclined => loc.settingsMcpServersSignInDeclined(name),
  AddedMcpServerProblem.signInExpired => loc.settingsMcpServersSignInExpired,
  AddedMcpServerProblem.signInReturnRefused => loc.settingsMcpServersSignInReturnRefused,
  AddedMcpServerProblem.signInRefused => loc.settingsMcpServersSignInFailed(name),
  AddedMcpServerProblem.signInTooLong => loc.settingsMcpServersSignInTooLong(name),
  AddedMcpServerProblem.serverChanged => loc.settingsMcpServersSignInServerChanged,
  AddedMcpServerProblem.setupClosed || AddedMcpServerProblem.unknown => loc.settingsMcpServersNotAdded,
};

/// Why signing in to the server called [name] in the browser failed.
/// [unconfirmed] is what to say when the computer's answer was lost.
String addedMcpSignInFailureText({
  required AppLocalizations loc,
  required AddedMcpSignInFailure failure,
  required String name,
  required String unconfirmed,
}) => switch (failure) {
  AddedMcpSignInRefused(problem: AddedMcpServerProblem.unknown) => loc.settingsMcpServersSignInFailed(name),
  AddedMcpSignInRefused(:final problem) => addedMcpServerProblemText(loc: loc, problem: problem, name: name),
  AddedMcpSignInUnconfirmed() => unconfirmed,
  AddedMcpSignInBrowserBusy() => loc.mcpSignInBrowserBlocked,
  AddedMcpSignInPageNotOpened() => loc.mcpSignInBrowserFailed,
};

/// What is wrong, below the field it belongs to.
class const AddedMcpServerProblemText({super.key, required final Key textKey, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        key: textKey,
        style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textErrorPrimary),
      ),
    ),
  );
}

/// What goes on while the computer tries a server, or while the user signs in to
/// it: [signIn] is where that stands, null while none runs. Null while the user
/// decides about [AddedMcpSignInHostsBanner].
String? addedMcpServerTryingText({
  required AppLocalizations loc,
  required ({AddedMcpSignInPhase? phase})? signIn,
}) => switch (signIn) {
  (phase: AddedMcpSignInElsewhere()) => null,
  (phase: null) => loc.mcpSignInBrowserOpening,
  (phase: AddedMcpSignInInBrowser()) => loc.mcpSignInStepApprove,
  (phase: AddedMcpSignInFinishing()) || null => loc.settingsMcpServersTrying,
};

/// Opens above the button when the page to sign in on is not on the MCP server's
/// own host: where it is, and who gets the access. Neither host is ever cut.
class const AddedMcpSignInHostsBanner({
  super.key,

  /// As for [addedMcpServerTryingText].
  required final ({AddedMcpSignInPhase? phase})? signIn,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return AnimatedBanner(
      banner: switch (signIn?.phase) {
        AddedMcpSignInElsewhere(:final signInHost, :final serverHost) => Padding(
          padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.loc.mcpSignInAt,
                  style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary),
                ),
                Text(
                  signInHost,
                  key: const Key("added-mcp-sign-in-host"),
                  style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary),
                ),
                const SizedBox(height: PregoSpacing.md),
                Text(
                  context.loc.mcpSignInElsewhere(signInHost, serverHost),
                  style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        AddedMcpSignInInBrowser() || AddedMcpSignInFinishing() || null => null,
      },
    );
  }
}

/// Opens below the button while the computer tries a server or the user signs in
/// to it: what goes on, and Cancel.
class const AddedMcpServerTryingBanner({
  super.key,
  required final bool isRunning,

  /// What goes on, when that is not said elsewhere.
  required final String? text,
  required final Key cancelKey,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = this.text;
    return AnimatedBanner(
      banner: isRunning
          ? Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PregoSpacing.lg,
                children: [
                  if (text != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: context.prego.textTheme.textSm.regular.copyWith(
                          color: context.prego.colors.textSecondary,
                        ),
                      ),
                    ),
                  PregoButtonsSolid(
                    key: cancelKey,
                    label: context.loc.settingsMcpServersCancel,
                    hierarchy: PregoButtonsSolidHierarchy.secondary,
                    size: PregoButtonsSolidSize.lg,
                    fullWidth: true,
                    onPressed: onCancel,
                  ),
                ],
              ),
            )
          : null,
    );
  }
}

/// The line above the button: [idle], or [running] in its place while something
/// goes on. It always has the room of [idle].
class const AddedMcpServerTryLine({super.key, required final String idle, required final String? running})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final running = this.running;
    final style = context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary);
    return Stack(
      children: [
        Visibility.maintain(
          visible: false,
          child: ExcludeSemantics(child: Text(idle, style: style)),
        ),
        AnimatedSwitcher(
          duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
          child: SizedBox(
            key: ValueKey(running),
            width: double.infinity,
            child: Semantics(
              liveRegion: running != null,
              child: Text(running ?? idle, style: style),
            ),
          ),
        ),
      ],
    );
  }
}

/// The button that starts a try or sign-in: busy while it runs, and the way to
/// the sign-in page, first or back, while that waits for the user.
class const AddedMcpServerStartButton({
  super.key,
  required final String label,
  required final bool isRunning,

  /// As for [addedMcpServerTryingText].
  required final ({AddedMcpSignInPhase? phase})? signIn,
  required final VoidCallback? onStart,
  required final VoidCallback onOpenPage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final openLabel = switch (signIn?.phase) {
      AddedMcpSignInElsewhere() => context.loc.mcpSignInOpen,
      AddedMcpSignInInBrowser() => context.loc.mcpSignInOpenAgain,
      AddedMcpSignInFinishing() || null => null,
    };
    return PregoButtonsSolid(
      label: openLabel ?? label,
      hierarchy: PregoButtonsSolidHierarchy.primary,
      size: PregoButtonsSolidSize.lg,
      fullWidth: true,
      labelWraps: true,
      isLoading: isRunning && openLabel == null,
      onPressed: openLabel != null
          ? onOpenPage
          : isRunning
          ? null
          : onStart,
    );
  }
}

/// Scrolls [target] into sight once what appears in it has its full height.
Future<void> revealGrown({required BuildContext context, required GlobalKey? target}) async {
  final duration = context.isReducedMotion ? Duration.zero : transcriptMotionDuration;
  // The growth starts with the next frame, so it ends a little later.
  await Future<void>.delayed(duration + const Duration(milliseconds: 50));
  for (final policy in [
    ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    ScrollPositionAlignmentPolicy.keepVisibleAtStart,
  ]) {
    final shown = target?.currentContext;
    if (shown == null || !shown.mounted) return;
    await Scrollable.ensureVisible(
      shown,
      duration: duration,
      curve: transcriptMotionCurve,
      alignmentPolicy: policy,
    );
  }
}
