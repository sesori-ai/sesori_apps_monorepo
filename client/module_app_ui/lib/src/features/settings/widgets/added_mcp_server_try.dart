import "package:material_ui/material_ui.dart";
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
  AddedMcpServerProblem.unknown => loc.settingsMcpServersNotAdded,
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

/// Opens below the buttons while the computer tries a server: that it does,
/// and Cancel.
class const AddedMcpServerTryingBanner({
  super.key,
  required final bool isTrying,
  required final Key cancelKey,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBanner(
    banner: isTrying
        ? Padding(
            padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PregoSpacing.lg,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.loc.settingsMcpServersTrying,
                    textAlign: TextAlign.center,
                    style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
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
