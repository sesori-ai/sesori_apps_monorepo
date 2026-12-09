import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../sesori/sesori_agent_links.dart";
import "transcript_disclosure.dart";
import "transcript_live_row.dart";

/// The transcript's folded line for a run of messages between Sesori and its
/// agents: "Sesori talked with SEO and Billing · 5 messages", a step row like
/// a tool's. In Sesori's chat, a talk with one known agent opens that agent's
/// Messages tab. Otherwise a tap eases the messages open in place below it,
/// one line each, led by who said it, and in Sesori's chat each agent's
/// Messages tab is a link at the end.
class const AgentTalkRow({super.key, required final TranscriptAgentTalkBlock talk}) extends StatefulWidget {
  /// Finds the line that folds the talk open and shut in widget tests.
  static const toggleKey = ValueKey("agentTalk.toggle");

  /// Finds the line that opens the one agent's Messages tab in widget tests.
  static const openKey = ValueKey("agentTalk.open");

  @override
  State<AgentTalkRow> createState() => _AgentTalkRowState();
}

class _AgentTalkRowState() extends State<AgentTalkRow> {
  /// Whether the talk is open in place, so a recipient becoming known doesn't
  /// swap the messages being read for the link.
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final talk = widget.talk;
    final agents = talk.agents;
    final links = SesoriAgentLinks.maybeOf(context);
    final header = TranscriptStepRow(
      leading: Icon(TablerRegular.messages, size: PregoIconSize.sm, color: prego.colors.textTertiary),
      label: agents.isEmpty
          ? loc.sesoriTalkWithAgent
          : loc.sesoriTalkWith(_joined(loc: loc, names: [for (final agent in agents) agent.name])),
      detail: TextSpan(text: "· ${loc.sesoriTalkMessages(talk.lines.length)}"),
      live: talk.lines.any((line) => line is AgentTalkFromSesori && line.status == TranscriptStepStatus.running),
      color: null,
      trailing: null,
    );
    // A message whose recipient the bridge hasn't named yet may be to another
    // agent, so such a talk keeps opening in place. One already open stays
    // open until it has closed.
    final knowsEveryRecipient = talk.lines.every((line) => line is! AgentTalkFromSesori || line.message != null);
    if ((links, agents) case (final links?, [final agent]) when knowsEveryRecipient && !_open) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: TranscriptStepRow.stepGap),
        child: _LinkRow(
          key: AgentTalkRow.openKey,
          onTap: () => links.openAgentMessages(agentId: agent.id, agentName: agent.name),
          child: header,
        ),
      );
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
                  for (final line in talk.lines) _Line(line: line),
                  if (links != null)
                    for (final agent in agents)
                      _LinkRow(
                        key: ValueKey("agentTalk.open.${agent.id}"),
                        onTap: () => links.openAgentMessages(agentId: agent.id, agentName: agent.name),
                        child: Text(
                          loc.sesoriTalkOpenAgent(agent.name),
                          style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
                        ),
                      ),
                ],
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

/// [child] with a chevron after it, opening an agent's page on a tap.
class const _LinkRow({super.key, required final VoidCallback onTap, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      type: MaterialType.transparency,
      child: SelectionContainer.disabled(
        child: InkWell(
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
        ),
      ),
    ),
  );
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
