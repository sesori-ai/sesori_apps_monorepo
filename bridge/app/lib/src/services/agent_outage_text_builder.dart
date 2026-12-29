import "../repositories/models/agent_outage.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";

/// What follows once a used-up allowance is back.
enum AgentOutageEnd() {
  /// The agent goes on by itself after the reset.
  continuesByItself,

  /// It would, but the user turned that off.
  continuingIsOff,

  /// The harness gave no reset time, so nothing can be scheduled.
  resetUnknown,
}

/// Words an agent's outage for Sesori. Times are this computer's.
class const AgentOutageTextBuilder() {
  static const _days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
  static const _months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

  /// The outage in list_agents.
  String status({required AgentOutage outage, required DateTime now}) => switch (outage) {
    AgentOutageUsedUp(:final resetAt) => outOfUsage(resetAt: resetAt, now: now),
    AgentOutageFailed() => "last turn failed",
  };

  /// "out of usage until 20:20", with the day when that is not today.
  String outOfUsage({required DateTime? resetAt, required DateTime now}) => switch (resetAt) {
    final resetAt? => "out of usage until ${_time(at: resetAt.toLocal(), now: now.toLocal())}",
    null => "out of usage, reset time unknown",
  };

  /// [agents] share [account] and its used-up allowance; [canMove] says whether
  /// they have another account or harness to go to.
  SessionNotice usedUp({
    required List<SesoriAgent> agents,
    required String harness,
    required String account,
    required DateTime? resetAt,
    required AgentOutageEnd end,
    required bool canMove,
    required DateTime now,
  }) {
    final many = agents.length > 1;
    final them = many ? "them" : agents.first.name;
    return _notice(
      summary: "${_names(agents: agents)} ${many ? "are" : "is"} ${outOfUsage(resetAt: resetAt, now: now)}",
      guidance:
          "The $harness allowance of $account is used up. Affected: ${_namesWithIds(agents: agents)}. "
          "${switch (end) {
            AgentOutageEnd.continuesByItself => "${many ? "They continue by themselves" : "$them continues by itself"} after the reset, so don't message $them about it.",
            AgentOutageEnd.continuingIsOff => "Continuing after a reset is turned off in Settings › Check-ins, so message $them after it to go on.",
            AgentOutageEnd.resetUnknown => "$harness gave no reset time, so nothing continues by itself: message $them once the allowance is back.",
          }}"
          "${canMove ? " To go on sooner, move $them to another account or harness with set_agent_model." : ""}",
    );
  }

  SessionNotice failed({required SesoriAgent agent, required String harness, required String account}) => _notice(
    summary: "${agent.name}'s last turn failed",
    guidance:
        "The last turn of ${_namesWithIds(agents: [agent])} on $harness, with $account, ended in an error. "
        "That turn is not retried by itself: message ${agent.name} to try again. If it fails again, tell the user.",
  );

  SessionNotice worksAgain({required List<SesoriAgent> agents}) => _notice(
    summary: "${_names(agents: agents)} ${agents.length > 1 ? "work" : "works"} again",
    guidance: "${_namesWithIds(agents: agents)} finished a turn normally again.",
  );

  /// What message_agent adds when [name] is out of usage.
  String messageWaits({
    required String name,
    required DateTime? resetAt,
    required AgentOutageEnd end,
    required DateTime now,
  }) =>
      "$name is ${outOfUsage(resetAt: resetAt, now: now)}. Your message still goes into its conversation now and waits "
      "there: $name can't act on it before the allowance is back. ${switch (end) {
        AgentOutageEnd.continuesByItself => "It continues by itself after the reset, so don't send the message again.",
        AgentOutageEnd.continuingIsOff => "Continuing after a reset is turned off in Settings › Check-ins, so send $name one short message after it.",
        AgentOutageEnd.resetUnknown => "It does not continue by itself, so send $name one short message then.",
      }}";

  /// The phone notification when Sesori itself is out of usage; its sender,
  /// Sesori, stands before [title].
  ({String title, String body}) sesoriUsedUp({
    required DateTime? resetAt,
    required AgentOutageEnd end,
    required DateTime now,
  }) => (
    title: outOfUsage(resetAt: resetAt, now: now),
    body: switch (end) {
      AgentOutageEnd.continuesByItself => "Sesori continues by itself after the reset.",
      AgentOutageEnd.continuingIsOff => "Message Sesori after the reset to go on.",
      AgentOutageEnd.resetUnknown => "Message Sesori once the allowance is back.",
    },
  );

  static SessionNotice _notice({required String summary, required String guidance}) =>
      SessionNotice(summary: summary, guidance: guidance, reference: null, detail: null);

  static String _names({required List<SesoriAgent> agents}) => _joined(items: [for (final agent in agents) agent.name]);

  static String _namesWithIds({required List<SesoriAgent> agents}) => _joined(
    items: [for (final agent in agents) "${agent.name} (agent_id: ${agent.id})"],
  );

  static String _joined({required List<String> items}) =>
      items.length == 1 ? items.single : "${items.take(items.length - 1).join(", ")} and ${items.last}";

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
