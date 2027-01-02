import "dart:async";

import "package:flutter/rendering.dart" show RenderAbstractViewport;
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../../widgets/secret_input.dart";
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
  AddedMcpServerProblem.keyNeeded ||
  AddedMcpServerProblem.browserSignInUnavailable => loc.settingsMcpServersKeyNeeded(name),
  AddedMcpServerProblem.accessRefused => loc.settingsMcpServersAccessRefused(name),
  AddedMcpServerProblem.unreachable => loc.settingsMcpServersUnreachable,
  AddedMcpServerProblem.timeout => loc.settingsMcpServersTimedOut,
  AddedMcpServerProblem.redirect => loc.settingsMcpServersRedirect,
  AddedMcpServerProblem.notAnMcpServer => loc.settingsMcpServersNotAServer,
  AddedMcpServerProblem.serverError => loc.settingsMcpServersServerError,
  AddedMcpServerProblem.tooLarge => loc.settingsMcpServersTooLarge,
  AddedMcpServerProblem.compressed => loc.settingsMcpServersCompressed,
  AddedMcpServerProblem.cancelled => loc.settingsMcpServersStopped,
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

/// Where the user types the key of an MCP server, marked as a secret.
class const AddedMcpServerKeyField({
  super.key,
  required final Key inputKey,
  required final SecretInputController controller,
  required final FocusNode? focusNode,
  required final String label,
  required final bool enabled,
  required final VoidCallback onChanged,
  required final TextInputAction textInputAction,
  required final VoidCallback? onSubmitted,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PregoSpacing.sm,
      children: [
        Wrap(
          spacing: PregoSpacing.md,
          runSpacing: PregoSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ExcludeSemantics(
              child: Text(label, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary)),
            ),
            PregoTag(icon: TablerRegular.lock, label: loc.questionPageSecretPersistentTag, accent: null),
          ],
        ),
        SecretInput(
          key: inputKey,
          controller: controller,
          focusNode: focusNode,
          label: label,
          hint: loc.questionPageSecretKeyHint,
          obscures: true,
          multiline: false,
          enabled: enabled,
          isFlagged: false,
          onChanged: onChanged,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
        ),
        SecretHelperLine(
          textKey: const Key("mcp-server-key-helper"),
          text: secretStorageText(
            context: context,
            safe: loc.sesoriSetupKeyPrivacy,
            plain: loc.sesoriSetupKeyOnComputer,
          ),
        ),
      ],
    );
  }
}

/// Opens or closes the [AddedMcpServerKeyField].
class const AddedMcpServerKeyToggle({
  super.key,
  required final bool isWithKey,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    // The label alone is too low to tap well.
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedSwitcher(
              duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [...previous, ?current],
              ),
              child: PregoButtonsSolid(
                key: Key(isWithKey ? "mcp-server-no-key" : "mcp-server-use-key"),
                label: isWithKey ? context.loc.settingsMcpServersNoKey : context.loc.settingsMcpServersUseKey,
                hierarchy: PregoButtonsSolidHierarchy.link,
                size: PregoButtonsSolidSize.sm,
                contentAtStart: true,
                labelWraps: true,
                onPressed: onTap,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// What is wrong, below the field it belongs to, or what the server wants next.
class const AddedMcpServerProblemText({
  super.key,
  required final Key textKey,
  required final String text,

  /// False for what only comes next and is nobody's mistake.
  required final bool isError,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        key: textKey,
        style: context.prego.textTheme.textSm.regular.copyWith(
          color: isError ? context.prego.colors.textErrorPrimary : context.prego.colors.textPrimary,
        ),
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

/// Scrolls [target] into sight, clear of the sheet's header, once what appears in
/// it has its full height. When it is taller than the screen, shows its end with
/// [showsEnd], else its start.
Future<void> revealGrown({required BuildContext context, required GlobalKey? target, required bool showsEnd}) async {
  final duration = context.isReducedMotion ? Duration.zero : transcriptMotionDuration;
  // The growth starts with the next frame, so it ends a little later.
  await Future<void>.delayed(duration + const Duration(milliseconds: 50));
  for (final atEnd in showsEnd ? [false, true] : [true, false]) {
    final shown = target?.currentContext;
    if (shown == null || !shown.mounted) return;
    if (atEnd) {
      await Scrollable.ensureVisible(
        shown,
        duration: duration,
        curve: transcriptMotionCurve,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
      continue;
    }
    final box = shown.findRenderObject();
    final position = Scrollable.maybeOf(shown)?.position;
    if (box == null || position == null) return;
    final start =
        RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset - PregoBottomSheet.topInsetAround(shown);
    if (position.pixels > start) await position.moveTo(start, duration: duration, curve: transcriptMotionCurve);
  }
}
