import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../sesori/sesori_agent_links.dart";
import "agent_message_sheet.dart";
import "transcript_disclosure.dart";
import "transcript_live_row.dart";

/// The transcript's folded line for a run of messages between Sesori and its
/// agents, named for who sent the first of them: "Sesori messaged SEO and
/// Billing · 5 messages" or "SEO messaged Sesori · 1 message", a step row like
/// a tool's. In Sesori's chat, a talk one message sheet shows
/// whole, a single message or one with its reply, opens that sheet. Otherwise
/// a tap eases the messages open in place below it, one line each, led by who
/// said it, and in Sesori's chat each line opens its message's sheet.
class const AgentTalkRow({super.key, required final TranscriptAgentTalkBlock talk}) extends StatefulWidget {
  /// Finds the line that folds the talk open and shut in widget tests.
  static const toggleKey = ValueKey("agentTalk.toggle");

  /// Finds the line that opens the talk's message sheet in widget tests.
  static const openKey = ValueKey("agentTalk.open");

  @override
  State<AgentTalkRow> createState() => _AgentTalkRowState();
}

class _AgentTalkRowState() extends State<AgentTalkRow> {
  /// Whether the talk is open in place, so a line arriving doesn't swap the
  /// messages being read for the sheet's link.
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final talk = widget.talk;
    final links = SesoriAgentLinks.maybeOf(context);
    final header = TranscriptStepRow(
      leading: Icon(TablerRegular.messages, size: PregoIconSize.sm, color: prego.colors.textTertiary),
      label: _label(loc: loc, lines: talk.lines),
      detail: TextSpan(text: "· ${loc.sesoriTalkMessages(talk.lines.length)}"),
      live: talk.lines.any((line) => line is AgentTalkFromSesori && line.status == TranscriptStepStatus.running),
      color: null,
      trailing: null,
    );
    // A message Sesori is still sending, or whose recipient the bridge hasn't
    // named, shows in place until it is known.
    if ((links, talk.lines) case (final links?, [final first, ...final rest])
        when !_open && (rest.isEmpty || (rest.length == 1 && talk.repliesByLineId[first.id]?.id == rest.single.id))) {
      if (agentMessageOf(line: first) case final message?) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
          child: _LinkRow(
            key: AgentTalkRow.openKey,
            selectableText: false,
            onTap: () => _openMessage(links: links, line: first, message: message),
            child: header,
          ),
        );
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
      child: TranscriptDisclosure(
        toggleKey: AgentTalkRow.toggleKey,
        onOpenChanged: (open) => setState(() => _open = open),
        headerBuilder: ({required expanded}) => header,
        // A message that arrives, or a line that changes (Sending becoming the
        // sent text), while the talk is open eases the panel to its new
        // height, so the lines above it hold still.
        panelContentKey: ValueKey(
          Object.hashAll([
            for (final line in talk.lines)
              switch (line) {
                AgentTalkFromAgent(:final text) => text,
                AgentTalkFromSesori(:final message, :final status) => (message?.text, status),
              },
          ]),
        ),
        panel: Padding(
          padding: EdgeInsetsDirectional.only(top: prego.spacing.xs),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: prego.spacing.md, vertical: prego.spacing.sm),
            decoration: BoxDecoration(
              color: prego.colors.bgSecondary,
              border: Border.all(color: prego.colors.borderSecondary),
              borderRadius: BorderRadius.circular(PregoRadius.xs),
            ),
            child: PregoReadableSelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: prego.spacing.sm,
                children: [
                  for (final line in talk.lines)
                    switch ((links, agentMessageOf(line: line))) {
                      (final links?, final message?) => _LinkRow(
                        key: ValueKey("agentTalk.line.${line.id}"),
                        selectableText: true,
                        onTap: () => _openMessage(links: links, line: line, message: message),
                        child: _Line(line: line),
                      ),
                      _ => _Line(line: line),
                    },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openMessage({required SesoriAgentLinks links, required AgentTalkLine line, required AgentMessage message}) {
    final reply = widget.talk.repliesByLineId[line.id];
    unawaited(
      showAgentMessageSheet(
        context: context,
        message: message,
        reply: reply == null ? null : agentMessageOf(line: reply),
        openAgent: links.openAgent,
      ),
    );
  }

  /// Named for who sent the talk's first message, joining only the agents on
  /// that side: the ones who messaged Sesori, or the ones Sesori messaged. A
  /// first message Sesori failed to send says so rather than read as sent.
  static String _label({required AppLocalizations loc, required List<AgentTalkLine> lines}) {
    switch (lines.firstOrNull) {
      case AgentTalkFromSesori(status: TranscriptStepStatus.failed):
        return loc.sesoriTalkNotSent;
      case AgentTalkFromAgent():
        final senders = {
          for (final line in lines)
            if (line case AgentTalkFromAgent(:final agentName)) agentName,
        };
        return loc.sesoriTalkToSesori(_joined(loc: loc, names: senders.toList()));
      case AgentTalkFromSesori() || null:
        final recipients = {
          for (final line in lines)
            if (line case AgentTalkFromSesori(
              message: (agentId: _, :final agentName, text: _)?,
              status: != TranscriptStepStatus.failed,
            ))
              agentName,
        };
        // Only a message Sesori is still sending, or whose recipient the
        // bridge didn't name, leaves the talk without a name.
        if (recipients.isEmpty) return loc.sesoriTalkFromSesoriToAgent;
        return loc.sesoriTalkFromSesori(_joined(loc: loc, names: recipients.toList()));
    }
  }

  /// "SEO", "SEO and Billing", "SEO, Dev and Billing".
  static String _joined({required AppLocalizations loc, required List<String> names}) {
    var joined = names.last;
    if (names.length > 1) joined = loc.sesoriTalkNamesPair(names[names.length - 2], joined);
    for (final name in names.reversed.skip(2)) {
      joined = loc.sesoriTalkNamesList(name, joined);
    }
    return joined;
  }
}

/// [child] with a chevron after it, opening a message's sheet on a tap. A
/// message line's text is worth copying, so it stays selectable under a
/// pointer when [selectableText].
class const _LinkRow({
  super.key,
  required final bool selectableText,
  required final VoidCallback onTap,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final target = InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      borderRadius: BorderRadius.circular(PregoRadius.xs),
      onTap: onTap,
      // A button's minimum tap target, which the step row already has.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            Expanded(child: child),
            Icon(TablerRegular.chevron_right, size: PregoIconSize.md, color: context.prego.colors.textSecondary),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: selectableText
            ? PregoSelectableTapTarget(tappable: true, child: target)
            : SelectionContainer.disabled(child: target),
      ),
    );
  }
}

class const _Line({required final AgentTalkLine line}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final (speaker, text) = switch (line) {
      AgentTalkFromAgent(:final agentName, :final text) => (agentName, text),
      // A failed call says so even when it carries the text it tried to send.
      AgentTalkFromSesori(status: TranscriptStepStatus.failed) => (loc.sesoriTalkSesori, loc.sesoriTalkNotSent),
      AgentTalkFromSesori(message: (agentId: _, agentName: _, :final text)?) => (loc.sesoriTalkSesori, text),
      AgentTalkFromSesori(message: null, :final status) => (
        loc.sesoriTalkSesori,
        switch (status) {
          TranscriptStepStatus.running => loc.sesoriTalkSending,
          TranscriptStepStatus.finished => loc.sesoriTalkSent,
          TranscriptStepStatus.failed => loc.sesoriTalkNotSent,
        },
      ),
    };
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: speaker,
            style: prego.textTheme.textSm.bold.copyWith(color: prego.colors.textPrimary),
          ),
          TextSpan(text: " · $text"),
        ],
      ),
      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
    );
  }
}
