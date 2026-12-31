import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../widgets/markdown_styles.dart";
import "file_preview/file_preview_screen.dart";
import "session_detail_presentation_scope.dart";

/// Creates a Markdown link handler that resolves product policy only when a
/// link is actually activated. Rendering transcript Markdown does not itself
/// exercise a platform capability.
///
/// Web and mail links follow the outbound-link policy. Any other link that
/// reads as a file reference opens in this computer's default app or in the
/// in-app preview. Every other link answers with an alert.
MarkdownTapLinkCallback buildSessionDetailMarkdownLinkTapHandler({required BuildContext context}) {
  // ignore: no_slop_linter/prefer_required_named_parameters, callback signature is defined by MarkdownBody.onTapLink
  return (String text, String? href, String title) {
    if (href == null || !isFileLink(href: href)) {
      buildMarkdownLinkTapHandler(
        context: context,
        openExternalLink: SessionDetailPresentationScope.read(context).openExternalLink,
      )(text, href, title);
      return;
    }
    unawaited(
      openFileLink(
        context: context,
        open: () => context.read<SessionDetailCubit>().openFileReference(raw: href),
        showPreview: ({required reference, required computer}) =>
            showFilePreview(context: context, reference: reference),
        cantOpenReason: null,
      ),
    );
  };
}

/// Whether [href] reads as a file reference rather than a web or mail link.
bool isFileLink({required String href}) => !_isWebOrMailLink(href: href) && looksLikeFileReference(raw: href);

bool _isWebOrMailLink({required String href}) {
  final scheme = Uri.tryParse(href)?.scheme.toLowerCase();
  return scheme == "http" || scheme == "https" || scheme == "mailto";
}

/// Opens a file link through [open]: in this computer's default app, or in
/// [showPreview]. When [open] can't open it, an alert says so, with
/// [cantOpenReason] when there is one.
Future<void> openFileLink({
  required BuildContext context,
  required Future<FileReferenceOpenOutcome?> Function() open,
  required Future<void> Function({required FileReference reference, required OnlyComputer computer}) showPreview,
  required String? cantOpenReason,
}) async {
  final outcome = await open();
  if (!context.mounted) return;
  switch (outcome) {
    case null:
      showLinkCantOpen(context: context, reason: cantOpenReason);
    case FileReferenceOpenedLocally():
      return;
    case FileReferenceNeedsPreview(:final reference, :final computer):
      await showPreview(reference: reference, computer: computer);
  }
}
