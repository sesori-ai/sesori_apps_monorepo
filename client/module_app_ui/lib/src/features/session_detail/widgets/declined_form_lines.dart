import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "transcript_live_row.dart";

/// The quiet lines that say which forms Sesori declined without showing them,
/// one per form, in the look of a settled step row.
class const DeclinedFormLines({super.key, required final List<SesoriDeclinedForm> forms}) extends StatelessWidget {
  static const EdgeInsets _replyPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 4);

  /// Enough for every word at the largest text size on a small phone.
  static const int _maxLines = 12;

  @override
  Widget build(BuildContext context) {
    final color = context.prego.colors.textSecondary;
    return Padding(
      padding: _replyPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final form in forms)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
              child: TranscriptStepRow(
                maxLines: _maxLines,
                leading: Icon(TablerRegular.forms, size: PregoIconSize.sm, color: color),
                label: context.loc.sessionDetailFormDeclined,
                detail: switch (_reason(context: context, form: form)) {
                  final reason? => TextSpan(text: "· $reason"),
                  null => null,
                },
                live: false,
                color: null,
                trailing: null,
              ),
            ),
        ],
      ),
    );
  }

  /// Why [form] was declined, or null for a reason this app doesn't know.
  static String? _reason({required BuildContext context, required SesoriDeclinedForm form}) {
    final loc = context.loc;
    return switch ((form.reason, form.serverName)) {
      (SesoriFormDeclineReason.secret, final server?) => loc.sessionDetailFormDeclinedSecret(server),
      (SesoriFormDeclineReason.secret, null) => loc.sessionDetailFormDeclinedSecretUnnamed,
      (SesoriFormDeclineReason.unsupported, final server?) => loc.sessionDetailFormDeclinedUnsupported(server),
      (SesoriFormDeclineReason.unsupported, null) => loc.sessionDetailFormDeclinedUnsupportedUnnamed,
      (SesoriFormDeclineReason.unknown, _) => null,
    };
  }
}
