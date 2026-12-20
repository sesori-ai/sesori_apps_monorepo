/// Whether this process runs inside an SSH session, from the variables sshd
/// sets for the login: `SSH_CONNECTION`, `SSH_CLIENT` and, with a TTY,
/// `SSH_TTY`.
bool isSshSession({required Map<String, String> environment}) =>
    (environment["SSH_CONNECTION"] ?? "").isNotEmpty ||
    (environment["SSH_CLIENT"] ?? "").isNotEmpty ||
    (environment["SSH_TTY"] ?? "").isNotEmpty;
