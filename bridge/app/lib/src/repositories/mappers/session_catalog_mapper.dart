import "package:sesori_shared/sesori_shared.dart";

import "../../api/database/tables/session_table.dart";

class const SessionCatalogMapper() {
  Session map({
    required SessionDto row,
    required bool unseen,
  }) {
    return Session(
      branchName: row.branchName,
      id: row.sessionId,
      pluginId: row.pluginId,
      projectID: row.projectId,
      directory: row.directory,
      parentID: row.parentSessionId,
      title: row.title ?? row.catalogTitle,
      time: SessionTime(created: row.createdAt, updated: _latestActivityAt(row), archived: row.archivedAt),
      promptDefaults: row.lastAgent == null && row.lastAgentModel == null && !row.fastMode
          ? null
          : SessionPromptDefaults(agent: row.lastAgent, model: row.lastAgentModel, fastMode: row.fastMode),
      hasWorktree: row.worktreePath != null,
      unseen: unseen,
      lastUserActivityAt: row.lastUserMessageAt,
      autoContinuation: null,
      approvalOverride: row.approvalOverride,
      pinOrder: row.pinOrder,
      scheduledTask: null,
      interruption: null,
      forkedFrom: _forkOrigin(row),
      accountId: row.accountId,
    );
  }

  /// A fork whose untitled origin was deleted has neither column left, and
  /// reads as an ordinary session: there is nothing left to name or open.
  static SessionForkOrigin? _forkOrigin(SessionDto row) => switch ((row.forkedFromSessionId, row.forkedFromTitle)) {
    (null, null) => null,
    (final sessionId, final title) => SessionForkOrigin(sessionId: sessionId, title: title),
  };

  /// The newest instant the bridge knows about for this session.
  ///
  /// `updated_at` includes backend observations, bridge-owned metadata changes,
  /// and live turn completion (including Stop). `last_user_message_at` is
  /// written live for every plugin, so folding it in also shows fresh prompts
  /// before the turn settles, even without a backend `session.updated` event.
  /// Catalog import tracks backend history freshness separately from this
  /// displayed recency (see CatalogImportRepository).
  ///
  /// `last_activity_at` is deliberately excluded even though it covers more
  /// events: it is an unseen-formula token, not a recency one. "Mark as
  /// Unread" synthesizes it from the current clock (SessionDao.forceUnseen),
  /// which would make an untouched session claim it just changed, and
  /// SessionUnseenService coalesces it to the FIRST event of an unseen streak,
  /// so it would not follow a long response anyway.
  static int _latestActivityAt(SessionDto row) {
    if (row.lastUserMessageAt case final at? when at > row.updatedAt) return at;
    return row.updatedAt;
  }
}
