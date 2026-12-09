part of "session_list_action_dispatcher.dart";

String _sessionName({required AppLocalizations loc, required Session session}) =>
    session.title ?? loc.sessionDetailTitle;

/// Whether the user confirmed archiving [session], which is running or
/// pinned. One question covers a pinned session that is also running; only a
/// pinned session's question marks Archive destructive, since it drops the pin.
Future<bool> _confirmArchive({
  required BuildContext context,
  required Session session,
  required bool isRunning,
}) async {
  final loc = context.loc;
  final name = _sessionName(loc: loc, session: session);
  final pinned = session.pinned;
  final confirmed = await showPregoModal<bool>(
    context: context,
    title: pinned ? loc.sessionListArchivePinnedTitle : loc.sessionListArchiveRunningTitle,
    builder: (sheetContext) {
      final bodyStyle = context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary);
      return Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              pinned ? loc.sessionListArchivePinnedMessage(name) : loc.sessionListArchiveRunningMessage(name),
              style: bodyStyle,
            ),
            if (pinned && isRunning) ...[
              const SizedBox(height: PregoSpacing.md),
              Text(loc.sessionListArchivePinnedRunningNotice, style: bodyStyle),
            ],
            const SizedBox(height: PregoSpacing.x2l),
            PregoSheetActions(
              secondary: PregoButtonsSolid(
                label: loc.sessionListDeleteConfirmCancel,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: () => sheetContext.pop(false),
              ),
              primary: PregoButtonsSolid(
                label: loc.sessionListArchiveConfirmAction,
                hierarchy: PregoButtonsSolidHierarchy.primary,
                type: pinned ? PregoButtonsSolidType.destructive : PregoButtonsSolidType.regular,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: () => sheetContext.pop(true),
              ),
            ),
          ],
        ),
      );
    },
  );
  return confirmed ?? false;
}

/// Names what the refusal would cost and offers to force the cleanup anyway.
///
/// This alert is itself the confirmation, so it asks once: Cancel, the safe
/// default that dismissing or Escape also gives, or a destructive Delete
/// anyway. Keeping the worktree is not on offer — the refusals that reach here
/// are the user's own uncommitted work, commits no branch keeps, or an
/// unexpected branch, which only older bridges report.
Future<bool> showSessionArchiveRefusedAlert({
  required BuildContext context,
  required SessionCleanupRejection rejection,
}) async {
  final loc = context.loc;
  final forced = await showPregoModal<bool>(
    context: context,
    title: loc.sessionListArchiveRefusedTitle,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final issue in rejection.issues)
            Text(
              _describeCleanupIssue(loc: loc, issue: issue),
              style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
          const SizedBox(height: PregoSpacing.x2l),
          PregoSheetActions(
            secondary: PregoButtonsSolid(
              label: loc.sessionListDeleteConfirmCancel,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => sheetContext.pop(),
            ),
            primary: PregoButtonsSolid(
              label: loc.sessionListCleanupDeleteAnyway,
              hierarchy: PregoButtonsSolidHierarchy.primary,
              type: PregoButtonsSolidType.destructive,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => sheetContext.pop(true),
            ),
          ),
        ],
      ),
    ),
  );
  return forced ?? false;
}

String _describeCleanupIssue({required AppLocalizations loc, required CleanupIssue issue}) => switch (issue) {
  CleanupIssueUnstagedChanges() => loc.sessionListCleanupIssueUnstagedChanges,
  CleanupIssueBranchMismatch(:final expected, :final actual) => loc.sessionListCleanupIssueBranchMismatch(
    actual,
    expected,
  ),
  CleanupIssueSharedWorktree() => loc.sessionListCleanupIssueSharedWorktree,
  CleanupIssueCommitsOnNoBranch() => loc.sessionListCleanupIssueCommitsOnNoBranch,
};
