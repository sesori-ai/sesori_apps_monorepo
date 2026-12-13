import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show HostIdentity, HostIdentityProvider, KeyedParallelLock, bridgeVersion;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/models/todo.dart";
import "../repositories/project_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/todo_repository.dart";
import "inbox_service.dart";
import "plugin_lifecycle_service.dart";

/// What [IssueReportService.file] did.
sealed class const IssueReportFileResult();

final class const IssueReportFiled({required final Todo todo}) extends IssueReportFileResult;

final class const IssueReportRefused({required final IssueReportRefusal reason}) extends IssueReportFileResult;

/// Why [IssueReportService.file] filed nothing.
sealed class const IssueReportRefusal();

/// The caller is neither Sesori's orchestrator nor one of its agents.
final class const IssueReportNotSesori() extends IssueReportRefusal;

final class const IssueReportTooLong({required final IssueReportField field, required final int maxLength})
    extends IssueReportRefusal;

/// [IssueReportService.maxWaiting] reports already wait for the user.
final class const IssueReportTooManyWaiting() extends IssueReportRefusal;

/// [IssueReportService.maxPerDay] reports were filed in the last 24 hours.
final class const IssueReportTooManyToday() extends IssueReportRefusal;

/// The report [todoId] has the same title and waits for the user, or the
/// user discarded it in the last [IssueReportService.discardedDuplicateWindow].
final class const IssueReportDuplicate({required final String todoId, required final bool discarded})
    extends IssueReportRefusal;

enum IssueReportField() {
  title,
  description,
  excerpt,
}

/// Files the issue reports Sesori and its agents draft about Sesori itself,
/// as report To-dos the user reviews and sends or discards. It keeps their
/// number in check and removes sensitive data before anything is stored.
/// The bridge never sends a report; only the app does, on the user's tap.
class IssueReportService({
  required final SesoriAgentRepository _agents,
  required final TodoRepository _todos,
  required final ProjectRepository _projects,
  required final HostIdentityProvider _host,
  required final PluginLifecycleService _plugins,
  required final InboxService _inbox,
}) {
  static const int maxTitleLength = InboxService.maxTodoTitleLength;
  static const int maxDescriptionLength = 8000;
  static const int maxExcerptLength = 16000;

  /// How many reports may wait for the user in one profile.
  static const int maxWaiting = 3;

  /// How many reports one profile may file in 24 hours.
  static const int maxPerDay = 5;

  /// How long a discarded report's title stays refused.
  static const Duration discardedDuplicateWindow = Duration(days: 7);

  static final RegExp _whitespace = RegExp(r"\s+");

  /// Runs one profile's limit checks and insert at a time, so two filings
  /// at once cannot both pass them.
  final KeyedParallelLock<String> _filing = KeyedParallelLock<String>();

  /// Files the report [title], [description] and optional [excerpt] that
  /// [caller] drafted, redacted, with the versions in play.
  Future<IssueReportFileResult> file({
    required SesoriToolCaller caller,
    required String title,
    required String description,
    required String? excerpt,
    required SesoriInboxPriority priority,
  }) async {
    final reporter = await _agents.agentForSession(sessionId: caller.sessionId);
    if (reporter == null) return const IssueReportRefused(reason: IssueReportNotSesori());
    // Limits apply to the redacted text, which is what gets stored; a
    // placeholder can be longer than what it replaced.
    final host = _host.read();
    final redactor = IssueReportRedactor(context: await _redactionContext(host: host));
    final redactedTitle = redactor.redact(text: title);
    final redactedDescription = redactor.redact(text: description);
    final redactedExcerpt = switch (excerpt) {
      final excerpt? => redactor.redact(text: excerpt),
      null => null,
    };
    final tooLong = switch ((redactedTitle.length, redactedDescription.length, redactedExcerpt?.length ?? 0)) {
      (> maxTitleLength, _, _) => const IssueReportTooLong(field: IssueReportField.title, maxLength: maxTitleLength),
      (_, > maxDescriptionLength, _) => const IssueReportTooLong(
        field: IssueReportField.description,
        maxLength: maxDescriptionLength,
      ),
      (_, _, > maxExcerptLength) => const IssueReportTooLong(
        field: IssueReportField.excerpt,
        maxLength: maxExcerptLength,
      ),
      _ => null,
    };
    if (tooLong != null) return IssueReportRefused(reason: tooLong);

    final report = SesoriInboxIssueReport(
      excerpt: redactedExcerpt,
      versions: IssueReportVersions(
        bridgeVersion: bridgeVersion,
        harness: reporter.pluginId,
        harnessVersion: _plugins.runtimeVersion(pluginId: reporter.pluginId),
        os: host.os,
      ),
    );
    return await _filing.use(
      key: reporter.profileId,
      operation: () async {
        final profileId = reporter.profileId;
        final duplicate = await _duplicateOf(profileId: profileId, title: redactedTitle);
        if (duplicate != null) return IssueReportRefused(reason: duplicate);
        if (await _todos.countOpenIssueReports(profileId: profileId) >= maxWaiting) {
          return const IssueReportRefused(reason: IssueReportTooManyWaiting());
        }
        final filedToday = await _todos.countIssueReportsFiledWithin(
          profileId: profileId,
          window: const Duration(days: 1),
        );
        if (filedToday >= maxPerDay) return const IssueReportRefused(reason: IssueReportTooManyToday());

        final todo = await _inbox.fileIssueReport(
          reporter: reporter,
          title: redactedTitle,
          description: redactedDescription,
          priority: priority,
          report: report,
        );
        return IssueReportFiled(todo: todo);
      },
    );
  }

  /// The waiting report titled [title] after normalizing, or the one the
  /// user discarded recently; null when there is none.
  Future<IssueReportDuplicate?> _duplicateOf({required String profileId, required String title}) async {
    final normalized = _normalized(title: title);
    final reports = await _todos.openOrRecentlyDiscardedIssueReports(
      profileId: profileId,
      discardedWithin: discardedDuplicateWindow,
    );
    for (final report in reports) {
      if (_normalized(title: report.title) == normalized) {
        return IssueReportDuplicate(todoId: report.id, discarded: report.state is! TodoOpen);
      }
    }
    return null;
  }

  static String _normalized({required String title}) => title.trim().replaceAll(_whitespace, " ").toLowerCase();

  /// What the redactor replaces: this computer's home, user and host, and
  /// every project the bridge has stored, hidden ones included, with its git
  /// remote, since a profile holds no projects of its own.
  Future<IssueReportRedactionContext> _redactionContext({required HostIdentity host}) async {
    final projects = await _projects.getAllStoredProjects();
    final slugs = await Future.wait([for (final project in projects) _remoteSlug(projectId: project.id)]);
    return IssueReportRedactionContext(
      homeDirectory: host.homeDirectory,
      userNames: [?host.userName],
      hostName: host.hostName,
      projects: [
        for (final project in projects) IssueReportRedactionProject(root: project.path, name: project.name),
      ],
      repositorySlugs: {...slugs.nonNulls}.toList(),
    );
  }

  /// [projectId]'s git remote `owner/repo`; null when it has none or git
  /// could not tell. The patterns still redact what a missed slug leaves.
  Future<String?> _remoteSlug({required String projectId}) async {
    try {
      return (await _projects.getRemoteIdentity(projectId: projectId))?.slug;
    } on Object catch (error, stackTrace) {
      Log.w("Could not read project $projectId's git remote for issue-report redaction", error, stackTrace);
      return null;
    }
  }
}
