import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:go_router/go_router.dart";
import "package:markdown/markdown.dart" as md;
import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../platform/external_link_opener.dart";
import "../../../platform/go_router_route_source.dart";
import "../../../utils/copy_text_to_clipboard.dart";
import "../../../utils/markdown_plain_text.dart";
import "../../../widgets/markdown_styles.dart";
import "diff_theme.dart";
import "pending_request_auto_dismiss.dart";
import "permission_field_change.dart";

// Shared by the touch and pointer layouts so integration tests find a
// decision whichever layout the platform shows.
const _allowKey = Key("permission-allow");
const _alwaysKey = Key("permission-always");
const _rejectKey = Key("permission-reject");

/// Presents every supported tool permission using the shared Prego action sheet.
/// The backend's tool and description remain intact; this surface does not infer
/// permission kinds or offer reply scopes the request cannot accept.
class const PermissionModal({
  super.key,
  required final SesoriPermissionAsked permission,

  /// The harness and session asking, for a surface watching several; null when
  /// not known.
  required final String? requestedBy,

  /// The harness asking, named where Always approve says where its rule lives;
  /// null when not known.
  required final String? harnessId,
  required final void Function({
    required String requestId,
    required String sessionId,
    required PermissionReply reply,
  })
  onReply,

  /// Status-bar inset captured before the modal route removes it.
  required final double topInset,
  required final ExternalLinkOpener openExternalLink,
}) extends StatelessWidget {
  /// Scrim and swipe dismissal leave the request pending. Only an explicit
  /// decision answers it; external settlement closes it without another reply.
  static Future<void> show(
    BuildContext context, {
    required SesoriPermissionAsked permission,
    required String? requestedBy,
    required String? harnessId,
    required void Function({
      required String requestId,
      required String sessionId,
      required PermissionReply reply,
    })
    onReply,
    required Stream<bool> isPendingStream,
    required bool Function() isPending,
    required ExternalLinkOpener openExternalLink,
  }) {
    final topInset = MediaQuery.paddingOf(context).top;
    return showPregoModalRoute<void>(
      context: context,
      routeSettings: GoRouterRouteSource.sessionRequestSheet,
      builder: (_) => PendingRequestAutoDismiss(
        isPendingStream: isPendingStream,
        isPending: isPending,
        onResolved: null,
        child: PermissionModal(
          permission: permission,
          requestedBy: requestedBy,
          harnessId: harnessId,
          onReply: onReply,
          topInset: topInset,
          openExternalLink: openExternalLink,
        ),
      ),
    );
  }

  void _reply(BuildContext context, {required PermissionReply reply}) {
    context.pop();
    onReply(
      requestId: permission.requestID,
      sessionId: permission.sessionID,
      reply: reply,
    );
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: variant
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final copy = PregoCopyIconButton(
      onCopy: () => copyTextToClipboard(
        text: markdownPlainText(markdown: permission.description, nameImage: null),
        operation: "permission description",
      ),
      tooltip: context.loc.sessionDetailCopy,
    );
    // Only what runs is code, and harnesses send it as a code block.
    final paragraphStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary);
    final styleSheet =
        buildSessionMarkdownStyleSheet(
          prego: prego,
          paragraphStyle: paragraphStyle,
        ).copyWith(
          // Struck text, styled like a task update's old values. Set whole,
          // or the platform fallback's font and size win.
          del: oldValueStyle(prego: prego, style: paragraphStyle),
          codeblockDecoration: BoxDecoration(
            color: prego.colors.bgSurface1,
            borderRadius: BorderRadius.circular(prego.radius.md),
            border: Border.all(color: prego.colors.borderSecondary),
          ),
        );
    final description = MarkdownBody(
      data: permission.description,
      selectable: true,
      onTapLink: buildMarkdownLinkTapHandler(context: context, openExternalLink: openExternalLink),
      builders: {
        "pre": _WrappingCodeBlockBuilder(
          padding: prego.spacing.md,
          style: prego.textTheme.code.copyWith(color: prego.colors.textPrimary),
        ),
        PermissionFieldChangeBuilder.tag: PermissionFieldChangeBuilder(),
      },
      blockSyntaxes: [PermissionFieldChangeSyntax()],
      styleSheet: styleSheet,
      bulletBuilder: buildMarkdownBulletBuilder(styleSheet: styleSheet),
    );
    return _AlwaysStep(
      builder: (context, confirmingAlways, setConfirmingAlways) => PregoActionSheet(
        title: confirmingAlways ? loc.diffPermissionAlwaysTitle : loc.diffPermissionRequestTitle,
        topInset: topInset,
        // No keyboard default: a stray Return must never approve a command.
        actions: pointer
            ? _PointerPermissionActions(
                allowAlways: permission.allowAlways,
                harnessId: harnessId,
                confirmingAlways: confirmingAlways,
                onConfirmingAlwaysChanged: setConfirmingAlways,
                onReply: (reply) => _reply(context, reply: reply),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: prego.spacing.xl,
                children: [
                  PregoButtonsSolid(
                    key: _allowKey,
                    label: context.loc.diffPermissionOnce,
                    hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                    size: PregoButtonsSolidSize.lg,
                    fullWidth: true,
                    onPressed: () => _reply(context, reply: PermissionReply.once),
                  ),
                  if (permission.allowAlways)
                    PregoButtonsSolid(
                      key: _alwaysKey,
                      label: context.loc.diffPermissionAlwaysAllow,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.lg,
                      fullWidth: true,
                      onPressed: () => _reply(context, reply: PermissionReply.always),
                    ),
                  PregoButtonsSolid(
                    key: _rejectKey,
                    label: context.loc.diffPermissionReject,
                    hierarchy: PregoButtonsSolidHierarchy.tertiary,
                    size: PregoButtonsSolidSize.lg,
                    fullWidth: true,
                    onPressed: () => _reply(context, reply: PermissionReply.reject),
                  ),
                ],
              ),
        child: Container(
          key: const Key("permission-request-detail"),
          padding: EdgeInsets.all(prego.spacing.lg),
          decoration: BoxDecoration(
            color: prego.colors.bgSurface2,
            borderRadius: BorderRadius.circular(prego.radius.xl),
            border: Border.all(color: prego.colors.borderPrimary),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: pointer
                ? [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: prego.spacing.md,
                      children: [
                        Expanded(child: description),
                        copy,
                      ],
                    ),
                    SizedBox(height: prego.spacing.sm),
                    Text(
                      [permission.tool, ?requestedBy].join(" · "),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textSecondary),
                    ),
                  ]
                : [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            permission.tool,
                            style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                          ),
                        ),
                        copy,
                      ],
                    ),
                    SizedBox(height: prego.spacing.md),
                    description,
                  ],
          ),
        ),
      ),
    );
  }
}

/// Renders a code block (such as the command being approved) wrapped instead
/// of side-scrolling, so no part of what the user approves sits off-screen. A
/// long block grows the sheet's own scrollable detail area.
class _WrappingCodeBlockBuilder({required final double padding, required final TextStyle style})
    extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final raw = element.textContent;
    final code = raw.endsWith("\n") ? raw.substring(0, raw.length - 1) : raw;
    final isDiff = element.children?.any(
      (child) => child is md.Element && child.tag == "code" && child.attributes["class"] == "language-diff",
    );
    if (isDiff ?? false) {
      return _DiffBlock(
        diff: code,
        changedWords: _changedWords(metadata: element.attributes["data-metadata"]),
        padding: padding,
        style: style,
      );
    }
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: SelectableText(code, style: style),
      ),
    );
  }
}

/// A character range of a diff line's text, [end] exclusive.
typedef _Span = ({int start, int end});

/// The changed words a diff fence's info string lists after its language, as
/// `words=<line>:<start>-<end>,…;…`, keyed by line index. Malformed entries
/// are left out, so their lines show only their line tint.
Map<int, List<_Span>> _changedWords({required String? metadata}) {
  final words = <int, List<_Span>>{};
  if (metadata == null || !metadata.startsWith("words=")) return words;
  for (final entry in metadata.substring("words=".length).split(";")) {
    if (entry.split(":") case [final line, final ranges]) {
      if (int.tryParse(line) case final index?) {
        words[index] = [
          for (final range in ranges.split(","))
            if (range.split("-") case [final start, final end])
              if ((int.tryParse(start), int.tryParse(end)) case (final start?, final end?)) (start: start, end: end),
        ];
      }
    }
  }
  return words;
}

/// A unified diff, such as the prompt change of a task update: removed lines
/// red, added lines green, and the words a changed line changed in a stronger
/// tint. A wrapped line keeps its
/// text clear of the `-`/`+` marker.
class const _DiffBlock({
  required final String diff,
  required final Map<int, List<_Span>> changedWords,
  required final double padding,
  required final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = DiffTheme.of(context);
    const barWidth = 2.0;
    Widget row({required int index, required String line}) {
      final (Color, Color, Color)? tint = switch (line.isEmpty ? null : line[0]) {
        "-" => (theme.removedBg, theme.removedBar, theme.removedWordBg),
        "+" => (theme.addedBg, theme.addedBar, theme.addedWordBg),
        " " => (theme.contextBg, Colors.transparent, Colors.transparent),
        _ => null,
      };
      if (tint case (final background, final bar, final wordBackground)) {
        final text = line.substring(1);
        final spans = <TextSpan>[];
        var shown = 0;
        for (final (:start, :end) in changedWords[index] ?? const <_Span>[]) {
          // Ranges arrive in order and inside the line; skip any that are not.
          if (start < shown || end <= start || end > text.length) continue;
          if (start > shown) spans.add(TextSpan(text: text.substring(shown, start)));
          spans.add(
            TextSpan(
              text: text.substring(start, end),
              style: TextStyle(backgroundColor: wordBackground),
            ),
          );
          shown = end;
        }
        spans.add(TextSpan(text: text.substring(shown)));
        return DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            border: BorderDirectional(
              start: BorderSide(color: bar, width: barWidth),
            ),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: padding - barWidth, end: padding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line[0], style: style?.copyWith(color: theme.prefixText)),
                Expanded(
                  child: Text.rich(TextSpan(children: spans), style: style),
                ),
              ],
            ),
          ),
        );
      }
      // A hunk header, such as the "@@" line for unchanged lines left out.
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: padding),
        child: Text(line, style: style?.copyWith(color: theme.hunkHeaderText)),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: padding),
      child: PregoReadableSelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final (index, line) in diff.split("\n").indexed) row(index: index, line: line)],
        ),
      ),
    );
  }
}

/// Whether a request is on its Always approve step.
class const _AlwaysStep({
  required final Widget Function(BuildContext context, bool confirmingAlways, ValueChanged<bool> set) builder,
}) extends StatefulWidget {
  @override
  State<_AlwaysStep> createState() => _AlwaysStepState();
}

class _AlwaysStepState() extends State<_AlwaysStep> {
  bool _confirmingAlways = false;

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _confirmingAlways, (value) => setState(() => _confirmingAlways = value));
}

/// A desktop permission request's decisions: Allow leads, and Always approve is a
/// deliberate second step that first says what it hands over.
class const _PointerPermissionActions({
  required final bool allowAlways,
  required final String? harnessId,
  required final bool confirmingAlways,
  required final ValueChanged<bool> onConfirmingAlwaysChanged,
  required final ValueChanged<PermissionReply> onReply,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    Widget button({
      required Key key,
      required String label,
      required PregoButtonsSolidHierarchy hierarchy,
      PregoButtonsSolidType type = PregoButtonsSolidType.regular,
      required VoidCallback onPressed,
    }) => PregoButtonsSolid(
      key: key,
      label: label,
      hierarchy: hierarchy,
      type: type,
      size: PregoButtonsSolidSize.md,
      onPressed: onPressed,
    );
    final Widget step;
    if (confirmingAlways) {
      step = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: prego.spacing.lg,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: prego.spacing.xs,
            children: [
              Text(
                loc.diffPermissionAlwaysConsequence,
                style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
              ),
              Text(
                switch (harnessId) {
                  final id? when id == Harness.claude.name => loc.diffPermissionAlwaysHintThisChat(
                    PregoBrandLogo.displayNameFor(id),
                  ),
                  // Codex keeps a command's or file change's for the chat, and
                  // that of a server's tool in its settings.
                  final id? when id == Harness.codex.name => loc.diffPermissionAlwaysHintMatching(
                    PregoBrandLogo.displayNameFor(id),
                  ),
                  final id? => loc.diffPermissionAlwaysHintNamed(PregoBrandLogo.displayNameFor(id)),
                  null => loc.diffPermissionAlwaysHint,
                },
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: prego.spacing.md,
            runSpacing: prego.spacing.md,
            children: [
              button(
                key: const Key("permission-always-back"),
                label: loc.diffPermissionAlwaysBack,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                onPressed: () => onConfirmingAlwaysChanged(false),
              ),
              button(
                key: const Key("permission-always-confirm"),
                label: loc.diffPermissionAlwaysAllow,
                hierarchy: PregoButtonsSolidHierarchy.primary,
                type: PregoButtonsSolidType.warning,
                onPressed: () => onReply(PermissionReply.always),
              ),
            ],
          ),
        ],
      );
    } else {
      step = Wrap(
        alignment: WrapAlignment.end,
        spacing: prego.spacing.md,
        runSpacing: prego.spacing.md,
        children: [
          if (allowAlways)
            button(
              key: _alwaysKey,
              label: loc.diffPermissionAlwaysAllowEllipsis,
              hierarchy: PregoButtonsSolidHierarchy.tertiary,
              onPressed: () => onConfirmingAlwaysChanged(true),
            ),
          button(
            key: _rejectKey,
            label: loc.diffPermissionReject,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            onPressed: () => onReply(PermissionReply.reject),
          ),
          button(
            key: _allowKey,
            label: loc.diffPermissionOnce,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            onPressed: () => onReply(PermissionReply.once),
          ),
        ],
      );
    }
    // A shortcut or reduced motion changes step at once. The new step's words
    // arrive as the room for them opens below what is being reviewed.
    // A shortcut's resize takes a millisecond rather than none: a zero-length
    // AnimatedSize re-dirties itself mid-layout, and dropping the wrapper only
    // while a key is held would rebuild the step under it.
    final instant = prefersReducedMotion(context) || pregoActivatedByKeyboard;
    const shortcutResize = Duration(milliseconds: 1);
    return PregoAnimatedSize(
      duration: pregoActivatedByKeyboard ? shortcutResize : pregoPointerEnterDuration,
      reverseDuration: pregoActivatedByKeyboard ? shortcutResize : pregoPointerExitDuration,
      curve: pregoPointerEnterCurve,
      alignment: Alignment.topCenter,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(confirmingAlways),
        tween: Tween(begin: instant ? 1 : 0, end: 1),
        duration: instant ? Duration.zero : const Duration(milliseconds: 120),
        curve: pregoPointerEnterCurve,
        builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
        child: step,
      ),
    );
  }
}
