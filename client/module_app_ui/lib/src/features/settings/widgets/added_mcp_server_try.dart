import "dart:async";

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
                  context.loc.mcpSignInElsewhere(serverHost),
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
/// to it: what goes on. Null [text] closes it.
class const AddedMcpServerTryingBanner({super.key, required final String? text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBanner(
    banner: switch (text) {
      final text? => Padding(
        padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
        child: Semantics(
          liveRegion: true,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
        ),
      ),
      null => null,
    },
  );
}

/// How long a line or button takes to fade as a try starts or ends.
Duration addedMcpServerFadeDuration({required BuildContext context}) =>
    context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);

/// Fades [child] in and out, and keeps its room while it can't be seen.
class const FadedInPlace({super.key, required final bool isShown, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    excluding: !isShown,
    child: AnimatedOpacity(
      opacity: isShown ? 1 : 0,
      duration: addedMcpServerFadeDuration(context: context),
      child: child,
    ),
  );
}

/// Says what goes on while the computer tries a server or the user signs in to
/// it. Has the room of a line also while [text] is null.
class const AddedMcpServerTryingLine({super.key, required final String? text, required final TextAlign textAlign})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final text = this.text;
    return AnimatedSwitcher(
      duration: addedMcpServerFadeDuration(context: context),
      layoutBuilder: (current, previous) => Stack(children: [...previous, ?current]),
      child: ExcludeSemantics(
        key: ValueKey(text),
        excluding: text == null,
        child: Opacity(
          opacity: text == null ? 0 : 1,
          child: SizedBox(
            width: double.infinity,
            child: Semantics(
              liveRegion: true,
              child: Text(
                text ?? context.loc.settingsMcpServersTrying,
                textAlign: textAlign,
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stops a try or sign-in.
class const AddedMcpServerCancelButton({super.key, required final VoidCallback onCancel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoButtonsSolid(
    label: context.loc.settingsMcpServersCancel,
    hierarchy: PregoButtonsSolidHierarchy.secondary,
    size: PregoButtonsSolidSize.lg,
    fullWidth: true,
    labelWraps: true,
    labelColor: context.prego.colors.textPrimary,
    onPressed: onCancel,
  );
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
}) extends StatefulWidget {
  @override
  State<AddedMcpServerStartButton> createState() => _AddedMcpServerStartButtonState();
}

class _AddedMcpServerStartButtonState() extends State<AddedMcpServerStartButton> {
  /// How long the button stays busy once it opens the page, or opens it again.
  /// So the second tap of a double tap never opens a page the user hasn't seen
  /// the host of, nor the same page twice.
  static const Duration _busyFor = Duration(seconds: 1);

  /// Runs while the button has only just changed what it opens.
  Timer? _changed;

  @override
  void didUpdateWidget(AddedMcpServerStartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasChanged = switch (widget.signIn?.phase) {
      AddedMcpSignInElsewhere() => oldWidget.signIn?.phase is! AddedMcpSignInElsewhere,
      AddedMcpSignInInBrowser() => oldWidget.signIn?.phase is! AddedMcpSignInInBrowser,
      AddedMcpSignInFinishing() || null => false,
    };
    if (!hasChanged) return;
    _changed?.cancel();
    _changed = Timer(_busyFor, () => setState(() {}));
  }

  @override
  void dispose() {
    _changed?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AddedMcpServerStartButton(:label, :isRunning, :signIn, :onStart, :onOpenPage) = widget;
    final openLabel = switch (signIn?.phase) {
      AddedMcpSignInElsewhere() => context.loc.mcpSignInOpen,
      AddedMcpSignInInBrowser() => context.loc.mcpSignInOpenAgain,
      AddedMcpSignInFinishing() || null => null,
    };
    final isBusy = isRunning && (openLabel == null || (_changed?.isActive ?? false));
    return PregoButtonsSolid(
      label: openLabel ?? label,
      hierarchy: PregoButtonsSolidHierarchy.primary,
      size: PregoButtonsSolidSize.lg,
      fullWidth: true,
      labelWraps: true,
      isLoading: isBusy,
      onPressed: isBusy
          ? null
          : openLabel != null
          ? onOpenPage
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
