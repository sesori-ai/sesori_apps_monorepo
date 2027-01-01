import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginFormDeclineReason;
import "package:sesori_shared/sesori_shared.dart" show SesoriDeclinedForm, SesoriFormDeclineReason, SesoriNotice;

import "../repositories/models/session_notice.dart";
import "session_notice_service.dart";

/// Tells a chat which forms were declined without showing them: the user, who
/// would never know, and the agent, which would take it for the user's no.
///
/// A turn gets one line per server and reason, and what is declined before a
/// notice goes out shares it. A harness that takes no message into a running
/// turn starts one for the notice. That turn gets no line for what the notice
/// said, so an agent that sends the form again can't loop.
///
/// In memory only: a restart ends the turns whose forms these were.
class DeclinedFormService({required final SessionNoticeService _notices}) {
  static const String guidance =
      "Sesori declined this form, not the user. Don't send it again, and don't ask for keys or passwords in the "
      "chat. Tell the user what you couldn't do.";

  static const int _maxServerNameLength = 60;

  final Map<String, _TurnForms> _turns = {};

  void noteDeclined({
    required String sessionId,
    required String? serverName,
    required PluginFormDeclineReason reason,
  }) {
    final form = SesoriDeclinedForm(
      serverName: _shortName(name: serverName),
      reason: switch (reason) {
        PluginFormDeclineReason.secret => SesoriFormDeclineReason.secret,
        PluginFormDeclineReason.unsupported => SesoriFormDeclineReason.unsupported,
      },
    );
    final turn = _turns.putIfAbsent(sessionId, _TurnForms.new);
    if (!turn.told.add(form)) return;
    turn.waiting.add(form);
    if (!turn.isDelivering) unawaited(_deliver(sessionId: sessionId, turn: turn));
  }

  /// Notes that a turn of [sessionId] ended. While a notice is on its way, the
  /// next turn may be its own.
  void noteTurnEnded({required String sessionId}) {
    if (_turns[sessionId]?.isDelivering == false) _turns.remove(sessionId);
  }

  Future<void> _deliver({required String sessionId, required _TurnForms turn}) async {
    turn.isDelivering = true;
    while (turn.waiting.isNotEmpty) {
      var delivered = const <SesoriDeclinedForm>[];
      await _notices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.derived,
        // Runs again for each try, so the forms stay until the delivery is over.
        build: () => _notice(forms: delivered = turn.waiting.toList()),
        onSent: null,
      );
      if (delivered.isEmpty) {
        // The chat takes no notice, as an archived one.
        turn.waiting.clear();
      } else {
        turn.waiting.removeWhere(delivered.contains);
      }
    }
    turn.isDelivering = false;
  }

  static SessionNotice _notice({required List<SesoriDeclinedForm> forms}) => SessionNotice(
    summary: [for (final form in forms) _line(form: form)].join("\n"),
    guidance: guidance,
    reference: null,
    detail: SesoriNotice.formsDeclined(forms: forms),
  );

  static String _line({required SesoriDeclinedForm form}) => switch (form.reason) {
    SesoriFormDeclineReason.secret =>
      "Sesori declined a form: ${form.serverName ?? "A tool"} asked for something secret.",
    SesoriFormDeclineReason.unsupported || SesoriFormDeclineReason.unknown =>
      "Sesori declined a form: It can't show what ${form.serverName ?? "a tool"} asked for.",
  };

  /// [name] as a short single line, since it goes into the agent's prompt.
  static String? _shortName({required String? name}) {
    final line = name?.replaceAll(RegExp(r"\s+"), " ").trim() ?? "";
    if (line.isEmpty) return null;
    return line.length <= _maxServerNameLength ? line : "${line.substring(0, _maxServerNameLength)}…";
  }
}

class _TurnForms() {
  /// Every form declined this turn, so each server and reason is told once.
  final Set<SesoriDeclinedForm> told = {};

  /// Those of [told] whose notice isn't delivered yet.
  final List<SesoriDeclinedForm> waiting = [];
  bool isDelivering = false;
}
