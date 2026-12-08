/// The kind of resident work a `system/task_started` frame announces.
///
/// Sub-agents report as child sessions and shell commands as background
/// commands; every other kind (workflows) matters solely because it lives
/// inside the resident process.
enum ClaudeTaskType() {
  subAgent,

  /// A shell the `Bash` or `Monitor` tool runs (`local_bash`). The CLI
  /// announces foreground shells with the same frame.
  command,
  other;

  static ClaudeTaskType parse(Object? raw) => switch (raw) {
    "local_agent" => subAgent,
    "local_bash" => command,
    _ => other,
  };
}
