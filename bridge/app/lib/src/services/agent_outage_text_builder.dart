import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

import "../repositories/models/agent_outage.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";

/// What follows once a used-up allowance is back.
enum AgentOutageEnd() {
  /// The agent goes on by itself after the reset.
  continuesByItself,

  /// It would, but the user turned that off.
  continuingIsOff,

  /// The harness gave a reset time, but the bridge never continues it by itself.
  cannotContinue,

  /// The harness gave no reset time, so nothing can be scheduled.
  resetUnknown,
}

/// Words an agent's outage for Sesori. Times are this computer's.
class const AgentOutageTextBuilder() {
  static const _days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
  static const _months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

  /// The outage in list_agents.
  String status({required AgentOutage outage, required DateTime now}) => switch (outage) {
    AgentOutageUsedUp(:final resetAt, :final limitedModel) => outOfUsage(
      resetAt: resetAt,
      limitedModel: limitedModel,
      now: now,
    ),
    AgentOutageFailed() => "last turn failed",
  };

  /// "out of usage until 20:20", with the day when that is not today, and
  /// "out of Opus usage" when only [limitedModel] is used up.
  String outOfUsage({required DateTime? resetAt, required String? limitedModel, required DateTime now}) {
    final usage = limitedModel == null ? "usage" : "$limitedModel usage";
    return switch (resetAt) {
      final resetAt? => "out of $usage until ${_time(at: resetAt.toLocal(), now: now.toLocal())}",
      null => "out of $usage, reset time unknown",
    };
  }

  /// Offers [agent] only the ways out it has. With only [limitedModel] used
  /// up, another model is always left.
  SessionNotice usedUp({
    required SesoriAgent agent,
    required String harness,
    required String account,
    required DateTime? resetAt,
    required String? limitedModel,
    required AgentOutageEnd end,
    required bool hasOtherAccount,
    required bool hasOtherHarness,
    required DateTime now,
  }) {
    final name = agent.name;
    return _notice(
      summary:
          "$name is ${outOfUsage(resetAt: resetAt, limitedModel: limitedModel, now: now)}.\n\n"
          "${switch (end) {
            AgentOutageEnd.continuesByItself => "$name goes on by itself after the reset.",
            AgentOutageEnd.continuingIsOff || AgentOutageEnd.cannotContinue => "After the reset, Sesori has to message $name.",
            AgentOutageEnd.resetUnknown => "Once there is usage again, Sesori has to message $name.",
          }}",
      needsAction: end != AgentOutageEnd.continuesByItself,
      guidance:
          "The ${limitedModel ?? harness} allowance of $account is used up"
          "${limitedModel == null ? "" : "; other models still work"}. Affected: ${_nameWithId(agent: agent)}. "
          "${switch (end) {
            AgentOutageEnd.continuesByItself => "$name continues by itself after the reset, so don't message $name about it.",
            AgentOutageEnd.continuingIsOff => "Continuing after a reset is turned off in Settings › Check-ins, so message $name after it to go on.",
            AgentOutageEnd.cannotContinue => "$name does not continue by itself, so message $name after the reset to go on.",
            AgentOutageEnd.resetUnknown => "$harness gave no reset time, so nothing continues by itself: message $name once the allowance is back.",
          }}"
          "${_waysOut(name: name, hasOtherModel: limitedModel != null, hasOtherAccount: hasOtherAccount, hasOtherHarness: hasOtherHarness)}",
    );
  }

  static String _waysOut({
    required String name,
    required bool hasOtherModel,
    required bool hasOtherAccount,
    required bool hasOtherHarness,
  }) {
    // After these the agent waits for a message; on another harness it goes on by itself.
    final sameHarness = [if (hasOtherModel) "model", if (hasOtherAccount) "account"];
    if (sameHarness.isEmpty && !hasOtherHarness) return "";
    final targets = [...sameHarness, if (hasOtherHarness) "harness"];
    final offered = targets.length == 1
        ? targets.single
        : "${targets.sublist(0, targets.length - 1).join(", ")} or ${targets.last}";
    final after = switch ((sameHarness.isNotEmpty, hasOtherHarness)) {
      (_, false) => ", then message $name to go on.",
      (false, true) => ". On another harness $name goes on by itself.",
      (true, true) =>
        ". On another harness $name goes on by itself; after a new ${sameHarness.join(" or ")}, message $name to go on.",
    };
    return " To go on sooner, move $name to another $offered with set_agent_model$after";
  }

  SessionNotice failed({required SesoriAgent agent, required String harness, required String account}) => _notice(
    summary:
        "${agent.name}'s last turn failed.\n\n"
        "It won't try again by itself. Sesori can message ${agent.name} to try again.",
    needsAction: true,
    guidance:
        "The last turn of ${_nameWithId(agent: agent)} on $harness, with $account, ended in an error. "
        "That turn is not retried by itself: message ${agent.name} to try again. If it fails again, tell the user.",
  );

  SessionNotice worksAgain({required SesoriAgent agent}) => _notice(
    summary: "${agent.name} works again",
    needsAction: false,
    guidance: "${_nameWithId(agent: agent)} finished a turn normally again.",
  );

  /// What message_agent adds when [name] is out of usage.
  String messageWaits({
    required String name,
    required DateTime? resetAt,
    required String? limitedModel,
    required DateTime now,
  }) =>
      "$name is ${outOfUsage(resetAt: resetAt, limitedModel: limitedModel, now: now)}. ${resetAt == null ? "Your message waits and goes out by itself once $name works again; until then, one waiting notice is tried every "
                "30 minutes. Don't send it again." : "Your message waits and goes out by itself after the reset, so don't send it again."}";

  /// The phone notification when Sesori itself is out of usage; its sender,
  /// Sesori, stands before [title].
  ({String title, String body}) sesoriUsedUp({
    required DateTime? resetAt,
    required String? limitedModel,
    required AgentOutageEnd end,
    required DateTime now,
  }) => (
    title: outOfUsage(resetAt: resetAt, limitedModel: limitedModel, now: now),
    body: switch (end) {
      AgentOutageEnd.continuesByItself => "Sesori continues by itself after the reset.",
      AgentOutageEnd.continuingIsOff || AgentOutageEnd.cannotContinue => "Message Sesori after the reset to go on.",
      AgentOutageEnd.resetUnknown => "Message Sesori once the allowance is back.",
    },
  );

  /// Shown as a failure only when Sesori or the user has to act.
  static SessionNotice _notice({required String summary, required bool needsAction, required String guidance}) =>
      SessionNotice(
        summary: summary,
        guidance: guidance,
        reference: null,
        detail: needsAction ? const SesoriNotice.failure() : null,
      );

  static String _nameWithId({required SesoriAgent agent}) => "${agent.name} (agent_id: ${agent.id})";

  static String _time({required DateTime at, required DateTime now}) {
    final time = "${_twoDigits(value: at.hour)}:${_twoDigits(value: at.minute)}";
    final days = DateTime.utc(at.year, at.month, at.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    final weekday = _days[at.weekday - 1];
    return switch (days) {
      0 => time,
      // From a week on, the weekday alone would name an earlier day.
      > 0 && < 7 => "$weekday $time",
      _ => "$weekday ${at.day} ${_months[at.month - 1]} $time",
    };
  }

  static String _twoDigits({required int value}) => "$value".padLeft(2, "0");
}
