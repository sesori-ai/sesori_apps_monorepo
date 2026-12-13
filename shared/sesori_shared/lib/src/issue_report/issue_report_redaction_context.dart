/// The values `IssueReportRedactor` replaces with placeholders, beyond the
/// patterns it always applies. A caller passes what it knows: the bridge knows
/// the computer, the app knows the connected computer's projects and the
/// sign-in. An unknown value is null or an empty list.
final class const IssueReportRedactionContext({
  /// Becomes `~`.
  required final String? homeDirectory,

  /// The OS user name and the sign-in provider user name; each becomes `<user>`.
  required final List<String> userNames,

  /// Becomes `<host>`, as does its first label (`alex-mbp` of `alex-mbp.local`).
  required final String? hostName,

  /// In a stable order: the N-th project's root becomes `<project-N>` (so a
  /// path under it reads `<project-N>/lib/...`), and its name `<project-N>`.
  required final List<IssueReportRedactionProject> projects,

  /// Git remote `owner/repo` slugs, in a stable order: the N-th becomes
  /// `<repo-N>`.
  required final List<String> repositorySlugs,
});

/// A project the reporter has open: its root directory and its name.
final class const IssueReportRedactionProject({required final String root, required final String? name});
