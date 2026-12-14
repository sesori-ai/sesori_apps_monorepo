/// Which Claude Code command a login attempt runs.
enum ClaudeLoginCommand() {
  /// `claude auth login --claudeai`: stores the computer's own login.
  authLogin,

  /// `claude setup-token`: prints a one-year token for an added account and
  /// stores nothing. Needs a terminal.
  setupToken,
}
