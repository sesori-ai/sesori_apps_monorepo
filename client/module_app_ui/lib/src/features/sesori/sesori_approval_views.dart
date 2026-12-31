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

/// The frame around an approval's row, which sets it apart from the list.
class const _ApprovalFrame({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.md, 0, PregoSpacing.md, PregoSpacing.lg),
      child: Material(
        color: colors.bgSurface3,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PregoRadius.x2l),
          side: BorderSide(color: colors.borderSecondary),
        ),
        child: PregoGroupedRowPosition(isLast: true, child: child),
      ),
    );
  }
}

/// The command [todo] asks to run; null when it is no approval, or one this
/// app does not know.
String? _approvalCommand({required SesoriInboxTodo todo}) => switch (todo.kind) {
  SesoriApprovalSecretRun(:final command) ||
  SesoriApprovalSecretSave(:final command) ||
  SesoriApprovalReplyTokenCommand(:final command) => command,
  SesoriApprovalUnknown() ||
  SesoriApprovalMcpServerSetup() ||
  SesoriInboxIssueReport() ||
  SesoriInboxTodoOrdinary() ||
  SesoriInboxTodoMcpSignIn() ||
  SesoriInboxTodoNotification() => null,
};

/// An approval's priority, the Approval tag, and who asked: the agent and
/// its session's title.
class const _ApprovalTags({required final SesoriInboxTodo todo, required final SesoriInboxApproval approval})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final from = _approvalFrom(todo: todo, approval: approval);
    return Wrap(
      spacing: PregoSpacing.sm,
      runSpacing: PregoSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _PriorityTag(priority: todo.priority),
        PregoTag(icon: TablerRegular.shield_check, label: context.loc.sesoriApprovalTag, accent: null),
        if (from.isNotEmpty)
          Text(
            from,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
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

/// What an approval's answers cover, then the answers, each spinning while it
/// sends, then why the last one did not go through. The first is the main one;
/// the other ways to allow stand below it, side by side where they fit; Deny
/// stands apart. [onSent] runs once one went through.
class const _ApprovalActions({
  required final SesoriInboxTodo todo,
  required final SesoriInboxApproval approval,
  required final InboxSend? send,
  required final _Blocked? blocked,
  required final VoidCallback onSent,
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
      required Future<void> Function() onPressed,
    }) => PregoButtonsSolid(
      key: Key("sesori-approval-$key-${todo.id}"),
      label: label,
      hierarchy: hierarchy,
      size: PregoButtonsSolidSize.md,
      fullWidth: true,
      labelWraps: true,
      labelColor: context.prego.colors.textPrimary,
      isLoading: sending == kind,
      onPressed: enabled ? () => unawaited(onPressed()) : null,
    );
    PregoButtonsSolid once({required String label, required PregoButtonsSolidHierarchy hierarchy}) => button(
      key: "approve",
      label: label,
      hierarchy: hierarchy,
      kind: TodoOutcomeKind.approve,
      onPressed: () => _answer(context: context, decision: SesoriApprovalDecision.approve, allowFor: null),
    );
    PregoButtonsSolid always() => button(
      key: "always-allow",
      label: loc.sesoriApprovalAlwaysAllow,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      kind: TodoOutcomeKind.alwaysAllow,
      onPressed: () => _answer(context: context, decision: SesoriApprovalDecision.alwaysAllow, allowFor: null),
    );

    final (covers, main, others) = switch (approval) {
      SesoriApprovalSecretRun(:final timeOffer) => switch (_timeOffer(offer: timeOffer)) {
        _NoTimeOffered() => (
          loc.sesoriApprovalRunsOnce,
          once(label: loc.sesoriApprovalAllowOnce, hierarchy: PregoButtonsSolidHierarchy.primary),
          [always()],
        ),
        _TimeAsked(:final time) => (
          [
            loc.sesoriApprovalCoversTime(
              secretTimeLabel(time: time, loc: loc),
              // No agent stands for Sesori itself.
              todo.forAgent?.name ?? loc.sesoriApprovalFromSesori,
            ),
            if (!_hasLargeText(context)) loc.sesoriApprovalStopInSettings,
          ].join(" "),
          button(
            key: "allow-for-time",
            label: loc.sesoriApprovalAllowFor(secretTimeLabel(time: time, loc: loc)),
            hierarchy: PregoButtonsSolidHierarchy.primary,
            kind: TodoOutcomeKind.allowForTime,
            onPressed: () => _answer(context: context, decision: SesoriApprovalDecision.allowForTime, allowFor: time),
          ),
          [once(label: loc.sesoriApprovalAllowOnce, hierarchy: PregoButtonsSolidHierarchy.secondary), always()],
        ),
        _TimeChoices(:final deletedAt) => (
          loc.sesoriApprovalRunsOnceOrTime,
          once(label: loc.sesoriApprovalAllowOnce, hierarchy: PregoButtonsSolidHierarchy.primary),
          [
            button(
              key: "allow-for-time",
              label: loc.sesoriApprovalAllowForATime,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              kind: TodoOutcomeKind.allowForTime,
              onPressed: () => _chooseTime(context: context, deletedAt: deletedAt),
            ),
            always(),
          ],
        ),
      },
      SesoriApprovalSecretSave() => (
        null,
        once(label: loc.sesoriApprovalAllowOnce, hierarchy: PregoButtonsSolidHierarchy.primary),
        <Widget>[],
      ),
      SesoriApprovalReplyTokenCommand() => (
        loc.sesoriApprovalReplyTokenEachReply,
        once(label: loc.sesoriApprovalApprove, hierarchy: PregoButtonsSolidHierarchy.primary),
        <Widget>[],
      ),
      SesoriApprovalUnknown() || SesoriApprovalMcpServerSetup() => (
        null,
        const _ApprovalUnsupported(),
        <Widget>[],
      ),
    };
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        PregoSpacing.xl,
        PregoSpacing.xs,
        PregoSpacing.xl,
        // The screen's own bottom inset is room enough, and leaves the request more.
        MediaQuery.viewPaddingOf(context).bottom > 0 ? 0 : PregoSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (covers != null) ...[_InfoLine(text: covers), const SizedBox(height: PregoSpacing.md)],
          main,
          if (others.isNotEmpty) ...[
            const SizedBox(height: PregoSpacing.md),
            _SideBySide(children: others),
          ],
          if (approval is! SesoriApprovalUnknown && approval is! SesoriApprovalMcpServerSetup) ...[
            const SizedBox(height: PregoSpacing.xl),
            button(
              key: "deny",
              label: loc.sesoriApprovalDeny,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              kind: TodoOutcomeKind.deny,
              onPressed: () => _answer(context: context, decision: SesoriApprovalDecision.deny, allowFor: null),
            ),
          ],
          _TodoSendFeedback(send: send, blocked: blocked),
        ],
      ),
    );
  }

  Future<void> _chooseTime({required BuildContext context, required int? deletedAt}) async {
    final choices = secretTimeChoices(deletedAt: deletedAt, now: clock.now());
    if (choices.isEmpty) return;
    final time = await showSecretTimeSheet(context: context, choices: choices);
    if (time == null || !context.mounted) return;
    await _answer(context: context, decision: SesoriApprovalDecision.allowForTime, allowFor: time);
  }

  Future<void> _answer({
    required BuildContext context,
    required SesoriApprovalDecision decision,
    required Duration? allowFor,
  }) async {
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    switch (await context.read<InboxCubit>().answerApproval(todoId: todo.id, decision: decision, allowFor: allowFor)) {
      case TodoOutcomeResult.sent:
        onSent();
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

/// The time a secret run's request can be allowed for.
sealed class const _TimeOffer();

/// The computer can't allow a time, or the secret is about to be deleted.
final class const _NoTimeOffered() extends _TimeOffer;

/// The agent asked for [time], cut to the secret's life.
final class const _TimeAsked({required final Duration time}) extends _TimeOffer;

/// The agent named no time, so the user picks one.
final class const _TimeChoices({required final int? deletedAt}) extends _TimeOffer;

_TimeOffer _timeOffer({required SesoriSecretTimeOffer? offer}) {
  if (offer == null) return const _NoTimeOffered();
  final asked = cutSecretTime(
    wanted: Duration(minutes: offer.askedMinutes ?? 1),
    deletedAt: offer.secretExpiresAt,
    now: clock.now(),
  );
  if (asked == null) return const _NoTimeOffered();
  return offer.askedMinutes == null ? _TimeChoices(deletedAt: offer.secretExpiresAt) : _TimeAsked(time: asked);
}

/// Text so large that an approval shows its command first and its answers in one
/// column.
bool _hasLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(10) > 13;

/// [children] side by side in equal width where each fits its label on one
/// line, else in one column.
class const _SideBySide({required final List<Widget> children}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < MediaQuery.textScalerOf(context).scale(10) * 29
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PregoSpacing.md,
            children: children,
          )
        : Row(
            spacing: PregoSpacing.md,
            children: [for (final child in children) Expanded(child: child)],
          ),
  );
}

/// An approval in full: who asked, what for, the command and what running it
/// means, or how it ended. While it is open its answers stay in place below,
/// and the rest scrolls behind them, fading while more follows.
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
    final outcome = _todoOutcome(todo: todo, loc: loc);
    final open = outcome == null && blocked != _Blocked.gone && !knownClosed && todo.state is SesoriInboxTodoOpen;
    final route = ModalRoute.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        // In a sheet of set height the answers stand at its bottom.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: MoreBelowFade(
              child: SingleChildScrollView(
                child: _buildRequest(context: context, outcome: outcome),
              ),
            ),
          ),
          // The largest text sizes scroll here too, leaving room for the command.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.8),
            child: SingleChildScrollView(
              child: AnimatedSize(
                duration: prefersReducedMotion(context) ? Duration.zero : const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: open
                    ? _ApprovalActions(
                        todo: todo,
                        approval: approval,
                        send: send,
                        blocked: blocked,
                        onSent: () => _closeRoute(route: route),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequest({required BuildContext context, required _Outcome? outcome}) {
    final loc = context.loc;
    final prego = context.prego;
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final labelStyle = prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary);
    String secret({required String title, required String? form, required PageSecretRetention retention}) =>
        [title, ?form, ?_retentionTag(loc: loc, retention: retention)].join(" · ");
    final (facts, runsAsYou) = switch (approval) {
      SesoriApprovalSecretRun(
        :final folder,
        :final secretTitle,
        :final form,
        :final retention,
        :final reason,
        :final timeOffer,
      ) =>
        (
          [
            if (_nonBlank(text: reason) case final reason?) (loc.sesoriApprovalReason, reason),
            (
              loc.sesoriApprovalSecret,
              secret(
                title: secretTitle,
                form: switch (form) {
                  PageSecretForm.key => loc.sesoriSecretFormKey,
                  PageSecretForm.usernamePassword => loc.sesoriSecretFormLogin,
                  PageSecretForm.unknown => null,
                },
                retention: retention,
              ),
            ),
            (loc.sesoriApprovalFolder, _homeRelative(folder: folder)),
          ],
          [
            // At large text it stands here, so the sentence over the answers stays short.
            if (_hasLargeText(context) && timeOffer?.askedMinutes != null) loc.sesoriApprovalStopInSettings,
            loc.sesoriApprovalRunsAsYou,
          ],
        ),
      SesoriApprovalSecretSave(:final folder, :final secretTitle, :final retention) => (
        [
          (
            loc.sesoriApprovalSecret,
            secret(title: secretTitle, form: loc.sesoriSecretFormKey, retention: retention),
          ),
          (loc.sesoriApprovalFolder, _homeRelative(folder: folder)),
        ],
        [loc.sesoriApprovalSecretSaveRunsAsYou],
      ),
      SesoriApprovalReplyTokenCommand() => (
        [(loc.sesoriApprovalUsedFor, loc.sesoriApprovalReplyTokenUse)],
        [loc.sesoriApprovalReplyTokenRunsAsYou],
      ),
      SesoriApprovalUnknown() || SesoriApprovalMcpServerSetup() => (const <(String, String)>[], const <String>[]),
    };
    final command = switch (_approvalCommand(todo: todo)) {
      null => const <Widget>[],
      final command => [
        Text(loc.sesoriApprovalCommand, style: labelStyle),
        const SizedBox(height: PregoSpacing.sm),
        _CommandBox(command: command),
        const SizedBox(height: PregoSpacing.md),
      ],
    };
    final commandFirst = _hasLargeText(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (commandFirst) PregoReadableSelectionArea(child: _column(children: command)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _ApprovalTags(todo: todo, approval: approval),
          ),
          const SizedBox(height: PregoSpacing.sm),
          PregoReadableSelectionArea(
            child: _column(
              children: [
                Text(
                  markdownLinePlainText(line: todo.title),
                  style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary),
                ),
                const SizedBox(height: PregoSpacing.md),
                if (facts.isNotEmpty) ...[_ApprovalFacts(facts: facts), const SizedBox(height: PregoSpacing.md)],
                if (!commandFirst) ...command,
                for (final (index, text) in runsAsYou.indexed) ...[
                  if (index > 0) const SizedBox(height: PregoSpacing.sm),
                  _InfoLine(text: text),
                ],
                // The bridge describes an action this app does not know.
                if (approval is SesoriApprovalUnknown || approval is SesoriApprovalMcpServerSetup)
                  QuestionPageMarkdown(data: todo.details, textStyle: null, linkStyle: null),
              ],
            ),
          ),
          if (outcome != null) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(
              [outcome.tag, ?outcome.detail].join(" · "),
              key: const Key("sesori-todo-outcome"),
              style: labelStyle,
            ),
          ] else if (blocked == _Blocked.gone) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(loc.sesoriTodoGone, key: const Key("sesori-todo-gone"), style: secondaryStyle),
          ] else if (knownClosed) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(loc.sesoriTodoKnownClosed, key: const Key("sesori-todo-known-closed"), style: secondaryStyle),
          ],
        ],
      ),
    );
  }

  static Widget _column({required List<Widget> children}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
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
        padding: const EdgeInsets.all(PregoSpacing.md),
        child: Column(
          spacing: PregoSpacing.sm,
          children: [
            for (final (label, value) in facts)
              _Fact(
                label: Text(label, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textTertiary)),
                value: Text(value, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary)),
              ),
          ],
        ),
      ),
    );
  }
}

/// A fact's label beside its value, or above it at large text, where a column
/// of its own would break the label's word.
class const _Fact({required final Widget label, required final Widget value}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _hasLargeText(context)
      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [label, value])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 76, child: label),
            Expanded(child: value),
          ],
        );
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
