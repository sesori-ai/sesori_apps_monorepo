import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolGroupId;
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart" show PullRequestMonitorToolGroup;

/// The ids of the tool groups this bridge serves, known before the groups are
/// built: launches, the CLI and scheduled runs read them from settings.
abstract final class SesoriToolGroupIds() {
  static const SesoriToolGroupId tasks = SesoriToolGroupId("tasks");
  static const SesoriToolGroupId pages = SesoriToolGroupId("pages");
  static const SesoriToolGroupId wakeUps = SesoriToolGroupId("wake_ups");
  static const SesoriToolGroupId prMonitor = PullRequestMonitorToolGroup.groupId;
  static const SesoriToolGroupId agents = SesoriToolGroupId("agents");
  static const SesoriToolGroupId messages = SesoriToolGroupId("messages");
  static const SesoriToolGroupId work = SesoriToolGroupId("work");
  static const SesoriToolGroupId duties = SesoriToolGroupId("duties");
  static const SesoriToolGroupId inbox = SesoriToolGroupId("inbox");
  static const SesoriToolGroupId learning = SesoriToolGroupId("learning");
  static const SesoriToolGroupId secrets = SesoriToolGroupId("secrets");

  /// Every group, in the order the server lists their tools. The orchestrator
  /// asserts that its groups match.
  static const List<SesoriToolGroupId> all = [...toggled, agents, messages, work, inbox, duties, learning, secrets];

  /// The groups the settings turn on and off, for every session but Sesori's
  /// own. The others only Sesori's orchestrators and agents use, so they have
  /// no toggle.
  static const List<SesoriToolGroupId> toggled = [tasks, pages, wakeUps, prMonitor];

  /// The groups the session of a Sesori orchestrator or agent gets whatever
  /// the toggles say: every group but [tasks], [pages] and [wakeUps], which
  /// only 1.x sessions use (Sesori's own sessions use duties instead of
  /// wake-ups). Each group a Sesori step adds joins this set.
  static const Set<SesoriToolGroupId> pivot = {
    prMonitor,
    agents,
    messages,
    work,
    inbox,
    duties,
    learning,
    secrets,
  };

  /// The [toggled] group [value] names, or null for any other id.
  static SesoriToolGroupId? parse({required String value}) {
    for (final id in toggled) {
      if (id.value == value) return id;
    }
    return null;
  }
}
