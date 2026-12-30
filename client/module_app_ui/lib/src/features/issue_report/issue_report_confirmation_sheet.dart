import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "issue_report_versions_preview.dart";

/// Shows [request], the exact payload a confirm sends, in a sheet on touch
/// and a dialog under a pointer. True when the user tapped **Send**.
Future<bool> showIssueReportConfirmation({
  required BuildContext context,
  required IssueReportSubmitRequest request,
  required bool accountHasNoEmail,
}) async {
  final confirmed = await showPregoModal<bool>(
    context: context,
    title: context.loc.issueReportConfirmTitle,
    bodySize: PregoBottomSheetBodySize.seventyPercent,
    builder: (sheetContext) => SingleChildScrollView(
      child: IssueReportConfirmation(
        request: request,
        accountHasNoEmail: accountHasNoEmail,
        onSend: () => sheetContext.popModal(true),
        onBack: () => sheetContext.popModal(false),
      ),
    ),
  );
  return confirmed ?? false;
}

/// Every field of the payload as it will be sent, then **Send** and
/// **Keep editing**.
class const IssueReportConfirmation({
  super.key,
  required final IssueReportSubmitRequest request,
  required final bool accountHasNoEmail,
  required final VoidCallback onSend,
  required final VoidCallback onBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final headingStyle = prego.textTheme.textSm.medium.copyWith(color: prego.colors.textTertiary);
    final bodyStyle = prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary);
    final versions = request.versions;
    final excerpt = request.excerpt;

    Widget field({required String heading, required Widget child}) => Padding(
      padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.xs,
        children: [
          Text(heading, style: headingStyle),
          child,
        ],
      ),
    );

    return Padding(
      key: const Key("issue-report-confirmation"),
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            loc.issueReportConfirmIntro,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
          PregoReadableSelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                field(
                  heading: loc.issueReportTitleLabel,
                  child: Text(request.title, style: bodyStyle),
                ),
                field(
                  heading: loc.issueReportDescriptionLabel,
                  child: Text(request.description, style: bodyStyle),
                ),
                if (excerpt != null)
                  field(
                    heading: loc.issueReportExcerpt,
                    child: Text(excerpt, style: prego.textTheme.textSm.regular.monospace),
                  ),
                if (versions != null)
                  field(
                    heading: loc.issueReportVersions,
                    child: IssueReportVersionsPreview(versions: versions),
                  ),
                field(
                  heading: loc.issueReportConfirmPlatform,
                  child: Text(_platformName(platform: request.platform), style: bodyStyle),
                ),
                field(
                  heading: loc.issueReportConfirmContact,
                  child: Text(
                    switch ((request.contactAllowed, request.contactEmail)) {
                      (false, _) => loc.issueReportConfirmContactDenied,
                      (true, final email?) => loc.issueReportConfirmContactAllowedAt(email),
                      (true, null) =>
                        accountHasNoEmail ? loc.issueReportConfirmContactNoEmail : loc.issueReportConfirmContactAllowed,
                    },
                    style: bodyStyle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PregoSpacing.lg),
          Text(
            loc.issueReportAccountNote,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.xl),
          PregoButtonsSolid(
            key: const Key("issue-report-confirm-send"),
            label: loc.issueReportSend,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: onSend,
          ),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("issue-report-confirm-back"),
            label: loc.issueReportConfirmBack,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: onBack,
          ),
        ],
      ),
    );
  }
}

String _platformName({required DevicePlatform platform}) => switch (platform) {
  DevicePlatform.ios => "iOS",
  DevicePlatform.android => "Android",
  DevicePlatform.macos => "macOS",
  DevicePlatform.windows => "Windows",
  DevicePlatform.linux => "Linux",
};
