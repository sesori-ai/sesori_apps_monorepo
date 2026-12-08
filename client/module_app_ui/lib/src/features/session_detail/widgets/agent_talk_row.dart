import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "transcript_disclosure.dart";
import "transcript_live_row.dart";

/// The transcript's folded line for a run of messages between Sesori and its
/// agents: "Sesori talked with SEO and Billing · 5 messages", a step row like
/// a tool's. A tap eases the messages open in place below it, one line each,
/// led by who said it.
class const AgentTalkRow({super.key, required final TranscriptAgentTalkBlock talk}) extends StatelessWidget {
  /// Finds the line that folds the talk open and shut in widget tests.
  static const toggleKey = ValueKey("agentTalk.toggle");

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final names = talk.agentNames;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
      child: TranscriptDisclosure(
        toggleKey: toggleKey,
        headerBuilder: ({required expanded}) => TranscriptStepRow(
          leading: Icon(TablerRegular.messages, size: PregoIconSize.sm, color: prego.colors.textTertiary),
          label: names.isEmpty ? loc.sesoriTalkWithAgent : loc.sesoriTalkWith(_joined(loc: loc, names: names)),
          detail: TextSpan(text: "· ${loc.sesoriTalkMessages(talk.lines.length)}"),
          live: talk.lines.any((line) => line is AgentTalkFromSesori && line.status == TranscriptStepStatus.running),
          color: null,
          trailing: null,
        ),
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
                children: [for (final line in talk.lines) _Line(line: line)],
              ),
            ),
          ),
        ),
      ),
    );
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

class const _Line({required final AgentTalkLine line}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final (speaker, text) = switch (line) {
      AgentTalkFromAgent(:final agentName, :final text) => (agentName, text),
      // A failed call says so even when it carries the text it tried to send.
      AgentTalkFromSesori(status: TranscriptStepStatus.failed) => (loc.sesoriTalkSesori, loc.sesoriTalkNotSent),
      AgentTalkFromSesori(message: (agentName: _, :final text)?) => (loc.sesoriTalkSesori, text),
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
