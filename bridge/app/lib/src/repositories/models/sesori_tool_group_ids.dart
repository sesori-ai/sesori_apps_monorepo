import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolGroupId;
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart" show PullRequestMonitorToolGroup;

/// The ids of the tool groups this bridge serves, known before the groups are
/// built.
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
  static const SesoriToolGroupId addedTools = SesoriToolGroupId("added_tools");

  /// Every group, in the order the server lists their tools. The orchestrator
  /// asserts that its groups match.
  static const List<SesoriToolGroupId> all = [
    ...toggled,
    agents,
    messages,
    work,
    inbox,
    duties,
    learning,
    secrets,
    addedTools,
  ];

  /// The groups every session but Sesori's own gets. The others only Sesori's
  /// orchestrators and agents use.
  static const List<SesoriToolGroupId> toggled = [tasks, pages, wakeUps, prMonitor];

  /// The groups the session of a Sesori orchestrator or agent gets:
  /// every group but [tasks], [pages] and [wakeUps], which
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
    addedTools,
  };

  /// The [toggled] group [value] names, or null for any other id.
  static SesoriToolGroupId? parse({required String value}) {
    for (final id in toggled) {
      if (id.value == value) return id;
    }
    return null;
  }
}
