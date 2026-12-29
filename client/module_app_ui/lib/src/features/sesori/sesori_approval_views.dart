part of "sesori_inbox_views.dart";

/// The heading over the approvals pinned on top of the Inbox, with how many
/// wait.
class const _ApprovalsHeading({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final style = prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.md),
      child: Row(
        key: const Key("sesori-approvals-heading"),
        children: [
          Icon(TablerRegular.shield_check, size: PregoIconSize.md, color: prego.colors.fgTertiary),
          const SizedBox(width: PregoSpacing.sm),
          Expanded(child: Text(context.loc.sesoriApprovalsHeading, style: style)),
          Text("$count", style: prego.textTheme.textSm.bold.copyWith(color: prego.colors.textSecondary)),
        ],
      ),
    );
  }
}

/// An open approval in the Inbox: its tags, title, command and, for a
/// secret run, its folder, and its actions right on the card. The card opens
/// the approval in full.
class const _ApprovalCard({
  required final SesoriInboxTodo todo,
  required final SesoriInboxApproval approval,
  required final InboxSend? send,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return _ApprovalCardFrame(
      todo: todo,
      onOpen: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ApprovalTags(todo: todo, approval: approval),
          const SizedBox(height: PregoSpacing.sm),
          Text(
            markdownLinePlainText(line: todo.title),
            style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary),
          ),
          const SizedBox(height: PregoSpacing.md),
          switch (approval) {
            SesoriApprovalSecretRun(:final command, :final folder) ||
            SesoriApprovalSecretSave(:final command, :final folder) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CommandBox(command: command),
                const SizedBox(height: PregoSpacing.xs),
                Row(
                  children: [
                    Icon(TablerRegular.folder, size: PregoIconSize.sm, color: prego.colors.fgTertiary),
                    const SizedBox(width: PregoSpacing.xs),
                    Expanded(
                      child: Text(
                        loc.sesoriApprovalInFolder(_homeRelative(folder: folder)),
                        style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PregoSpacing.lg),
                _ApprovalActions(
                  todo: todo,
                  send: send,
                  blocked: null,
                  alwaysAllowLabel: switch (approval) {
                    SesoriApprovalSecretRun() => loc.sesoriApprovalAlwaysAllowSecret,
                    SesoriApprovalSecretSave() ||
                    SesoriApprovalReplyTokenCommand() ||
                    SesoriApprovalUnknown() ||
                    SesoriApprovalMcpServerSetup() => null,
                  },
                  onSent: null,
                ),
              ],
            ),
            SesoriApprovalReplyTokenCommand(:final command) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CommandBox(command: command),
                const SizedBox(height: PregoSpacing.lg),
                _ApprovalActions(todo: todo, send: send, blocked: null, alwaysAllowLabel: null, onSent: null),
              ],
            ),
            SesoriApprovalUnknown() || SesoriApprovalMcpServerSetup() => const _ApprovalUnsupported(),
          },
        ],
      ),
    );
  }
}

/// The surface of an open approval's card, which opens it.
class const _ApprovalCardFrame({
  required final SesoriInboxTodo todo,
  required final VoidCallback onOpen,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return PregoSelectableTapTarget(
      tappable: true,
      child: Material(
        key: Key("sesori-approval-${todo.id}"),
        color: prego.colors.bgSurface3,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PregoRadius.x2l),
          side: todo.priority == SesoriInboxPriority.urgent
              ? BorderSide(color: prego.colors.fgPrimary, width: 2)
              : BorderSide(color: prego.colors.borderSecondary),
        ),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onOpen,
          child: Padding(padding: const EdgeInsets.all(PregoSpacing.xl), child: child),
        ),
      ),
    );
  }
}

/// An approval's priority, the Approval tag, and who asked: the agent and
/// its session's title.
class const _ApprovalTags({required final SesoriInboxTodo todo, required final SesoriInboxApproval approval})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final from = _approvalFrom(todo: todo, approval: approval);
    return Row(
      children: [
        _PriorityTag(priority: todo.priority),
        const SizedBox(width: PregoSpacing.sm),
        PregoTag(icon: TablerRegular.shield_check, label: context.loc.sesoriApprovalTag, accent: null),
        if (from.isNotEmpty)
          Flexible(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: PregoSpacing.md),
              child: Text(
                from,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
              ),
            ),
          ),
      ],
    );
  }
}

/// "`<agent>` · `<session title>`", leaving out what is unknown.
String _approvalFrom({required SesoriInboxTodo todo, required SesoriInboxApproval approval}) => [
  ?todo.forAgent?.name,
  if (approval
      case SesoriApprovalSecretRun(:final sessionTitle?) ||
          SesoriApprovalSecretSave(:final sessionTitle?) ||
          SesoriApprovalReplyTokenCommand(:final sessionTitle?)
      when sessionTitle.trim().isNotEmpty)
    sessionTitle,
].join(" · ");

/// The tag for a secret kept for [retention]; null for one this app does
/// not know.
String? _retentionTag({required AppLocalizations loc, required PageSecretRetention retention}) => switch (retention) {
  PageSecretRetention.ephemeral => loc.questionPageSecretEphemeralTag,
  PageSecretRetention.persistent => loc.questionPageSecretPersistentTag,
  PageSecretRetention.unknown => null,
};

/// [folder] with the user's home folder as `~`, when the path shows it: the
/// macOS and Linux home folders are `/Users/<name>` and `/home/<name>`.
String _homeRelative({required String folder}) => folder.replaceFirst(RegExp(r"^/(?:Users|home)/[^/]+(?=/|$)"), "~");

/// A command, monospaced, its whitespace as written.
class const _CommandBox({required final String command}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSecondary,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: prego.colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.md),
        child: Text(command, style: prego.textTheme.code.copyWith(color: prego.colors.textPrimary)),
      ),
    );
  }
}

/// In place of the actions on an approval this app does not know.
class const _ApprovalUnsupported() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Text(
      context.loc.sesoriApprovalUnsupported,
      key: const Key("sesori-approval-unsupported"),
      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
    );
  }
}

/// Approve, Deny and, given [alwaysAllowLabel], Always allow, each spinning
/// while it sends, then why the last one did not go through. [onSent] runs
/// once one went through.
class const _ApprovalActions({
  required final SesoriInboxTodo todo,
  required final InboxSend? send,
  required final _Blocked? blocked,
  required final String? alwaysAllowLabel,
  required final VoidCallback? onSent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final sending = switch (send) {
      InboxSending(:final choice) => choice,
      InboxSendFailed() || null => null,
    };
    final enabled = sending == null && blocked == null;
    PregoButtonsSolid button({
      required String key,
      required String label,
      required PregoButtonsSolidHierarchy hierarchy,
      required TodoOutcomeKind kind,
      required SesoriApprovalDecision decision,
    }) => PregoButtonsSolid(
      key: Key("sesori-approval-$key-${todo.id}"),
      label: label,
      hierarchy: hierarchy,
      size: PregoButtonsSolidSize.md,
      isLoading: sending == kind,
      onPressed: enabled ? () => unawaited(_answer(context: context, decision: decision)) : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: PregoSpacing.md,
          runSpacing: PregoSpacing.md,
          children: [
            button(
              key: "approve",
              label: loc.sesoriApprovalApprove,
              hierarchy: PregoButtonsSolidHierarchy.primary,
              kind: TodoOutcomeKind.approve,
              decision: SesoriApprovalDecision.approve,
            ),
            button(
              key: "deny",
              label: loc.sesoriApprovalDeny,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              kind: TodoOutcomeKind.deny,
              decision: SesoriApprovalDecision.deny,
            ),
            if (alwaysAllowLabel case final alwaysAllowLabel?)
              button(
                key: "always-allow",
                label: alwaysAllowLabel,
                hierarchy: PregoButtonsSolidHierarchy.tertiary,
                kind: TodoOutcomeKind.alwaysAllow,
                decision: SesoriApprovalDecision.alwaysAllow,
              ),
          ],
        ),
        _TodoSendFeedback(send: send, blocked: blocked),
      ],
    );
  }

  Future<void> _answer({required BuildContext context, required SesoriApprovalDecision decision}) async {
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    switch (await context.read<InboxCubit>().answerApproval(todoId: todo.id, decision: decision)) {
      case TodoOutcomeResult.sent:
        onSent?.call();
      case TodoOutcomeResult.alreadySettled:
        alerts.show(
          title: loc.sesoriApprovalAlreadyAnswered,
          content: const PregoPopupAlertContent(),
          variant: PregoPopupAlertsNotificationsVariant.info,
        );
      // The actions say so under them.
      case TodoOutcomeResult.failed:
        break;
    }
  }
}

/// An approval in full: who asked, what for, the command, what running it
/// means, and its actions while it is open; or how it ended.
class const _ApprovalDetail({
  required final SesoriInboxTodo todo,
  required final SesoriInboxApproval approval,
  required final InboxSend? send,
  required final _Blocked? blocked,

  /// As [SesoriTodoDetail.knownClosed].
  required final bool knownClosed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final outcome = _todoOutcome(todo: todo, loc: loc);
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final from = _approvalFrom(todo: todo, approval: approval);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _ApprovalTags(todo: todo, approval: approval),
          ),
          const SizedBox(height: PregoSpacing.md),
          PregoReadableSelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  markdownLinePlainText(line: todo.title),
                  style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary),
                ),
                const SizedBox(height: PregoSpacing.lg),
                switch (approval) {
                  SesoriApprovalSecretRun(
                    :final command,
                    :final folder,
                    :final secretTitle,
                    :final form,
                    :final retention,
                  ) =>
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ApprovalFacts(
                          facts: [
                            if (from.isNotEmpty) (loc.sesoriApprovalFrom, from),
                            (
                              loc.sesoriApprovalSecret,
                              [
                                secretTitle,
                                ?switch (form) {
                                  PageSecretForm.key => loc.sesoriSecretFormKey,
                                  PageSecretForm.usernamePassword => loc.sesoriSecretFormLogin,
                                  PageSecretForm.unknown => null,
                                },
                                ?_retentionTag(loc: loc, retention: retention),
                              ].join(" · "),
                            ),
                            (loc.sesoriApprovalFolder, _homeRelative(folder: folder)),
                          ],
                        ),
                        const SizedBox(height: PregoSpacing.lg),
                        Text(
                          loc.sesoriApprovalCommand,
                          style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                        ),
                        const SizedBox(height: PregoSpacing.sm),
                        _CommandBox(command: command),
                        const SizedBox(height: PregoSpacing.lg),
                        _InfoLine(text: loc.sesoriApprovalRunsAsYou),
                        if (outcome == null) ...[
                          const SizedBox(height: PregoSpacing.sm),
                          _InfoLine(text: loc.sesoriApprovalRunsOnce),
                        ],
                      ],
                    ),
                  SesoriApprovalSecretSave(:final command, :final folder, :final secretTitle, :final retention) =>
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ApprovalFacts(
                          facts: [
                            if (from.isNotEmpty) (loc.sesoriApprovalFrom, from),
                            (
                              loc.sesoriApprovalSecret,
                              [
                                secretTitle,
                                loc.sesoriSecretFormKey,
                                ?_retentionTag(loc: loc, retention: retention),
                              ].join(" · "),
                            ),
                            (loc.sesoriApprovalFolder, _homeRelative(folder: folder)),
                          ],
                        ),
                        const SizedBox(height: PregoSpacing.lg),
                        Text(
                          loc.sesoriApprovalCommand,
                          style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                        ),
                        const SizedBox(height: PregoSpacing.sm),
                        _CommandBox(command: command),
                        const SizedBox(height: PregoSpacing.lg),
                        _InfoLine(text: loc.sesoriApprovalSecretSaveRunsAsYou),
                      ],
                    ),
                  SesoriApprovalReplyTokenCommand(:final command) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ApprovalFacts(
                        facts: [
                          if (from.isNotEmpty) (loc.sesoriApprovalFrom, from),
                          (loc.sesoriApprovalUsedFor, loc.sesoriApprovalReplyTokenUse),
                        ],
                      ),
                      const SizedBox(height: PregoSpacing.lg),
                      Text(
                        loc.sesoriApprovalCommand,
                        style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                      ),
                      const SizedBox(height: PregoSpacing.sm),
                      _CommandBox(command: command),
                      const SizedBox(height: PregoSpacing.lg),
                      _InfoLine(text: loc.sesoriApprovalReplyTokenRunsAsYou),
                      if (outcome == null) ...[
                        const SizedBox(height: PregoSpacing.sm),
                        _InfoLine(text: loc.sesoriApprovalReplyTokenEachReply),
                      ],
                    ],
                  ),
                  // The bridge describes an action, or a setup request with a part,
                  // this app does not know.
                  SesoriApprovalUnknown() || SesoriApprovalMcpServerSetup() => QuestionPageMarkdown(
                    data: todo.details,
                    textStyle: null,
                    linkStyle: null,
                  ),
                },
              ],
            ),
          ),
          if (outcome != null) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(
              [outcome.tag, ?outcome.detail].join(" · "),
              key: const Key("sesori-todo-outcome"),
              style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
            ),
          ] else if (blocked == _Blocked.gone) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(loc.sesoriTodoGone, key: const Key("sesori-todo-gone"), style: secondaryStyle),
          ] else if (knownClosed) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(loc.sesoriTodoKnownClosed, key: const Key("sesori-todo-known-closed"), style: secondaryStyle),
          ] else if (approval is SesoriApprovalUnknown || approval is SesoriApprovalMcpServerSetup) ...[
            const SizedBox(height: PregoSpacing.lg),
            const _ApprovalUnsupported(),
          ] else if (todo.state is SesoriInboxTodoOpen) ...[
            const SizedBox(height: PregoSpacing.x2l),
            Builder(
              builder: (context) {
                final route = ModalRoute.of(context);
                return _ApprovalActions(
                  todo: todo,
                  send: send,
                  blocked: blocked,
                  alwaysAllowLabel: switch (approval) {
                    SesoriApprovalSecretRun() => loc.sesoriApprovalAlwaysAllow,
                    SesoriApprovalSecretSave() ||
                    SesoriApprovalReplyTokenCommand() ||
                    SesoriApprovalUnknown() ||
                    SesoriApprovalMcpServerSetup() => null,
                  },
                  onSent: () => _closeRoute(route: route),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Labelled facts in a box, one per row.
class const _ApprovalFacts({required final List<(String, String)> facts}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSurface3,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: prego.colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.lg),
        child: Column(
          spacing: PregoSpacing.md,
          children: [
            for (final (label, value) in facts)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 76,
                    child: Text(label, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textTertiary)),
                  ),
                  Expanded(
                    child: Text(value, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class const _InfoLine({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 1),
          child: Icon(TablerRegular.info_circle, size: PregoIconSize.sm, color: prego.colors.fgTertiary),
        ),
        const SizedBox(width: PregoSpacing.sm),
        Expanded(
          child: Text(text, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
        ),
      ],
    );
  }
}
