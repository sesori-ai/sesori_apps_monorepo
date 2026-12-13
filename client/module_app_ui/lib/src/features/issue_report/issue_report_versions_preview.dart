import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";

/// The versions attachment as label and value lines, or a reading note while
/// [versions] is null.
class const IssueReportVersionsPreview({super.key, required final IssueReportVersionsAttachment? versions})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final valueStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary);
    final versions = this.versions;
    if (versions == null) {
      return Text(loc.issueReportVersionsLoading, style: valueStyle.copyWith(color: prego.colors.textTertiary));
    }
    final harness = [?versions.harness, ?versions.harnessVersion].join(" ");
    return IssueReportFieldLines(
      lines: [
        (label: loc.issueReportVersionApp, value: versions.appVersion),
        (label: loc.issueReportVersionOs, value: versions.os),
        if (versions.bridgeVersion case final bridgeVersion?)
          (label: loc.issueReportVersionBridge, value: bridgeVersion),
        if (harness.isNotEmpty) (label: loc.issueReportVersionHarness, value: harness),
      ],
    );
  }
}

/// Short label and value pairs, one pair per line.
class const IssueReportFieldLines({super.key, required final List<({String label, String value})> lines})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final labelStyle = prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary);
    final valueStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary);
    return Text.rich(
      TextSpan(
        children: [
          for (final (index, line) in lines.indexed) ...[
            if (index > 0) const TextSpan(text: "\n"),
            TextSpan(text: "${line.label}  ", style: labelStyle),
            TextSpan(text: line.value, style: valueStyle),
          ],
        ],
      ),
    );
  }
}
