import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriApprovalMcpServerSetup, SesoriInboxPriority;

import "../api/database/daos/sesori_todo_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/sesori_todos_table.dart";
import "models/added_mcp_server.dart";
import "models/approval_answer.dart";
import "models/inbox_settled_cursor.dart";
import "models/todo.dart";
import "random_hex_id.dart";

/// The To-dos Sesori files for the user, per profile.
class TodoRepository({required final SesoriTodoDao _dao, required final Clock _clock}) {
  static final Random _secureRandom = Random.secure();

  /// An id for a To-do still to be filed, for a caller that needs it before.
  static String newId() => generateRandomHexId(secureRandom: _secureRandom, prefix: "todo-", byteLength: 16);

  /// Files a To-do under [id], or under a new one when it is null.
  Future<Todo> add({
    required String? id,
    required String profileId,
    required String title,
    required String details,
    required String? summary,
    required SesoriInboxPriority priority,
    required String? forAgentId,
    required TodoKind kind,
  }) async {
    final row = SesoriTodoDto(
      id: id ?? newId(),
      profileId: profileId,
      title: title,
      details: details,
      summary: summary,
      priority: priority,
      forAgentId: forAgentId,
      status: SesoriTodoStatus.open,
      note: null,
      createdAt: _clock.now().millisecondsSinceEpoch,
      settledAt: null,
      notifiedAt: null,
      updatedAt: null,
      question: null,
      askedAt: null,
      questionNotifiedAt: null,
      answeredAt: null,
      reply: null,
      withdrawReason: null,
      mcpServerKey: switch (kind) {
        TodoMcpSignIn(:final serverKey) => serverKey,
        TodoOrdinary() || TodoIssueReport() || TodoNotification() || TodoApproval() => null,
      },
      mcpServerName: switch (kind) {
        TodoMcpSignIn(:final serverName) => serverName,
        TodoOrdinary() || TodoIssueReport() || TodoNotification() || TodoApproval() => null,
      },
      issueReport: switch (kind) {
        TodoIssueReport(:final report) => report,
        TodoOrdinary() || TodoMcpSignIn() || TodoNotification() || TodoApproval() => null,
      },
      notification: switch (kind) {
        TodoNotification(:final notification) => notification,
        TodoOrdinary() || TodoMcpSignIn() || TodoIssueReport() || TodoApproval() => null,
      },
      approval: switch (kind) {
        TodoApproval(:final approval) => approval,
        TodoOrdinary() || TodoMcpSignIn() || TodoIssueReport() || TodoNotification() => null,
      },
      readAt: null,
      lastReadAt: null,
      snoozedUntil: null,
      returnedAt: null,
      announcedAt: null,
      handedOverAt: null,
      result: null,
    );
    await _dao.insertTodo(row: row);
    return _fromRow(row: row);
  }

  /// Files the MCP server setup request [setup] and withdraws, for [reason],
  /// those of the same name open in [profileId], in one transaction: of requests
  /// filed at the same moment only the last stays open.
  Future<({Todo filed, List<Todo> replaced})> addSetup({
    required String profileId,
    required String title,
    required String details,
    required SesoriInboxPriority priority,
    required SesoriApprovalMcpServerSetup setup,
    required String reason,
  }) => _dao.transaction(() async {
    final replaced = <Todo>[];
    for (final row in await _dao.listOpenApprovals()) {
      if (row.profileId != profileId) continue;
      if (row.approval
          case SesoriApprovalMcpServerSetup(
            :final serverName,
          )
          when isSameAddedMcpServerName(name: serverName, other: setup.serverName)) {
        if (await withdraw(id: row.id, reason: reason) case final withdrawn?) replaced.add(withdrawn);
      }
    }
    final filed = await add(
      id: null,
      profileId: profileId,
      title: title,
      details: details,
      summary: null,
      priority: priority,
      forAgentId: null,
      kind: TodoApproval(approval: setup),
    );
    return (filed: filed, replaced: replaced);
  });

  Future<Todo?> find({required String id}) async {
    final row = await _dao.getTodo(id: id);
    return row == null ? null : _fromRow(row: row);
  }

  /// Every open To-do asking the user to sign in to the MCP server [serverKey].
  Future<List<Todo>> openMcpSignIns({required String serverKey}) async {
    return [for (final row in await _dao.listOpenMcpSignIns(serverKey: serverKey)) _fromRow(row: row)];
  }

  /// Every open approval To-do, in every profile.
  Future<List<Todo>> openApprovals() async {
    return [for (final row in await _dao.listOpenApprovals()) _fromRow(row: row)];
  }

  /// How many of [profileId]'s issue reports wait for the user.
  Future<int> countOpenIssueReports({required String profileId}) => _dao.countOpenIssueReports(profileId: profileId);

  /// How many issue reports [profileId] got in the last [window], whatever
  /// became of them.
  Future<int> countIssueReportsFiledWithin({required String profileId, required Duration window}) {
    return _dao.countIssueReportsCreatedSince(
      profileId: profileId,
      since: _clock.now().subtract(window).millisecondsSinceEpoch,
    );
  }

  /// Whether the agent [forAgentId], or Sesori when it is null, filed an
  /// urgent notification in [profileId] in the last [window].
  Future<bool> hasUrgentNotificationWithin({
    required String profileId,
    required String? forAgentId,
    required Duration window,
  }) async {
    final count = await _dao.countUrgentNotificationsCreatedSince(
      profileId: profileId,
      forAgentId: forAgentId,
      since: _clock.now().subtract(window).millisecondsSinceEpoch,
    );
    return count > 0;
  }

  /// [profileId]'s issue reports that wait for the user, and those the user
  /// discarded (marked can't do) in the last [discardedWithin].
  Future<List<Todo>> openOrRecentlyDiscardedIssueReports({
    required String profileId,
    required Duration discardedWithin,
  }) async {
    final rows = await _dao.listOpenOrRecentlyCantDoIssueReports(
      profileId: profileId,
      cantDoSince: _clock.now().subtract(discardedWithin).millisecondsSinceEpoch,
    );
    return [for (final row in rows) _fromRow(row: row)];
  }

  /// [profileId]'s open To-dos, those the user sent back to refine included,
  /// oldest first.
  Future<List<Todo>> open({required String profileId}) async {
    return [for (final row in await _dao.listOpen(profileId: profileId)) _fromRow(row: row)];
  }

  /// [profileId]'s [limit] most recently settled To-dos older than [before],
  /// or the newest when it is null, newest first.
  Future<SettledSlice<Todo>> settled({
    required String profileId,
    required InboxSettledCursor? before,
    required int limit,
  }) async {
    final rows = await _dao.listSettled(profileId: profileId, before: before?.key, limit: limit + 1);
    return settledSlice(
      rows: rows,
      limit: limit,
      item: (row) => _fromRow(row: row),
      settledAt: (row) => row.settledAt,
      id: (row) => row.id,
    );
  }

  Future<int> countSettled({required String profileId}) => _dao.countSettled(profileId: profileId);

  /// How many of [profileId]'s To-dos wait for the user, issue reports left
  /// out: they are an agent's bug report for Sesori, not the user's work.
  Future<int> countOpen({required String profileId}) => _dao.countOpen(profileId: profileId);

  /// How many of [profileId]'s open To-dos are unread and not snoozed, issue
  /// reports left out as in [countOpen].
  Future<int> countUnread({required String profileId}) => _dao.countUnread(profileId: profileId);

  /// Marks the To-do [id] read now, or unread. Null when there is no such To-do.
  Future<Todo?> setRead({required String id, required bool read}) async {
    final row = await _dao.setReadAt(id: id, readAt: read ? _clock.now().millisecondsSinceEpoch : null);
    return row == null ? null : _fromRow(row: row);
  }

  /// Snoozes the To-do [id] until [until]. Null when there is no such To-do.
  Future<Todo?> snooze({required String id, required DateTime until}) async {
    final row = await _dao.setSnoozedUntil(id: id, snoozedUntil: until.millisecondsSinceEpoch);
    return row == null ? null : _fromRow(row: row);
  }

  /// Ends every snooze that is due and marks those To-dos unread. Returns them.
  Future<List<Todo>> wakeSnoozed() async {
    return [for (final row in await _dao.wakeSnoozed(now: _clock.now().millisecondsSinceEpoch)) _fromRow(row: row)];
  }

  /// [profileId]'s settled To-dos its orchestrator has not been told about,
  /// in the order they were settled. Notifications are never told.
  Future<List<Todo>> unnotified({required String profileId}) async {
    return [for (final row in await _dao.listUnnotified(profileId: profileId)) _fromRow(row: row)];
  }

  /// The profiles whose orchestrator has a settled To-do to hear about.
  Future<Set<String>> profileIdsWithUnnotified() async => {...await _dao.listUnnotifiedProfileIds()};

  /// Records that the orchestrator was told about the settled To-dos [ids].
  Future<void> markNotified({required List<String> ids}) async {
    if (ids.isEmpty) return;
    await _dao.markNotified(ids: ids, notifiedAt: _clock.now().millisecondsSinceEpoch);
  }

  /// Settles the open To-do [id] and returns it. Null when it is missing or
  /// already settled, so of concurrent settles only one wins.
  Future<Todo?> settle({required String id, required TodoOutcome outcome}) async {
    final (status, note) = switch (outcome) {
      TodoOutcomeDone(:final note) => (SesoriTodoStatus.done, note),
      TodoOutcomeCantDo(:final note) => (SesoriTodoStatus.cantDo, note),
    };
    final row = await _dao.settleOpen(
      id: id,
      status: status,
      note: note,
      withdrawReason: null,
      settledAt: _clock.now().millisecondsSinceEpoch,
      notifiedAt: null,
    );
    return row == null ? null : _fromRow(row: row);
  }

  /// The note a denied approval settles with: Can't do needs one, and the
  /// user gives none.
  static const String deniedApprovalNote = "Approval denied.";

  /// The note of an approval another answer covered, so its card says why it
  /// closed without one of its own.
  static const String coveredApprovalNote = "Covered by your answer to another request for this secret.";

  /// The same for one the user's choice in Settings › Secrets covered.
  static const String coveredInSettingsNote = "Covered by what you allowed for this secret in Settings.";

  /// Settles the open approval To-do [id] with [answer], as approved (done) or
  /// denied (can't do, noted [deniedApprovalNote]). Its outcome goes to the
  /// asking session, not Sesori, so it is stamped told at once. Null when it is
  /// missing or already settled.
  Future<Todo?> settleApproval({required String id, required ApprovalAnswer answer}) async {
    final (status, note) = switch (answer) {
      ApprovalApproved() || ApprovalAlwaysAllowed() || ApprovalAllowedForTime() => (SesoriTodoStatus.done, null),
      ApprovalCovered(:final inSettings) => (
        SesoriTodoStatus.done,
        inSettings ? coveredInSettingsNote : coveredApprovalNote,
      ),
      ApprovalDenied() => (SesoriTodoStatus.cantDo, deniedApprovalNote),
    };
    final now = _clock.now().millisecondsSinceEpoch;
    final row = await _dao.settleOpen(
      id: id,
      status: status,
      note: note,
      withdrawReason: null,
      settledAt: now,
      notifiedAt: now,
    );
    return row == null ? null : _fromRow(row: row);
  }

  /// Withdraws the open To-do [id] for [reason], as Sesori asked. Sesori
  /// needs no telling, so it is stamped as told. Null when it is missing or
  /// already settled.
  Future<Todo?> withdraw({required String id, required String reason}) async {
    final now = _clock.now().millisecondsSinceEpoch;
    final row = await _dao.settleOpen(
      id: id,
      status: SesoriTodoStatus.withdrawn,
      note: null,
      withdrawReason: reason,
      settledAt: now,
      notifiedAt: now,
    );
    return row == null ? null : _fromRow(row: row);
  }

  /// The user asked [question] about the open To-do [id]; it replaces any
  /// earlier question and its answer. Null when the To-do is missing or
  /// settled.
  Future<Todo?> ask({required String id, required String question}) async {
    final row = await _dao.askOpen(id: id, question: question, askedAt: _clock.now().millisecondsSinceEpoch);
    return row == null ? null : _fromRow(row: row);
  }

  /// Changes the To-do [id] in place while it is open or handed over, and
  /// marks it updated; a handed-over one waits for the user again. With
  /// [onlyHandedOver] it refuses one that already does. It sets its title
  /// and summary when [title] and [summary] are given, its details by
  /// [details], and answers its open
  /// question, with [reply] when given. While a question is open the update
  /// must name it by [questionRevision], so an answer Sesori wrote for an
  /// earlier question leaves a newer one open; with none open it names none,
  /// or the one already answered, but then appends nothing, so a retried
  /// answer does not append twice.
  /// The details stay within [maxDetailsLength]. All is checked against the
  /// row this transaction writes, so concurrent updates cannot pass the
  /// checks together. No earlier version is kept.
  Future<TodoUpdateResult> update({
    required String id,
    required String? title,
    required TodoDetailsChange? details,
    required String? summary,
    required String? reply,
    required int? questionRevision,
    required int maxDetailsLength,
    required bool onlyHandedOver,
  }) {
    return _dao.transaction(() async {
      final row = await _dao.getTodo(id: id);
      final isOpen = row?.status == SesoriTodoStatus.open;
      if (row == null || (row.handedOverAt == null && (onlyHandedOver || !isOpen))) {
        return const TodoUpdateRefused(reason: TodoUpdateRefusal.notOpen);
      }
      final unanswered = row.answeredAt == null ? row.questionRevision : null;
      // Doing or rejecting the To-do overtook the question.
      final openRevision = isOpen ? unanswered : null;
      if (reply != null && openRevision == null) {
        return const TodoUpdateRefused(reason: TodoUpdateRefusal.noOpenQuestion);
      }
      switch ((openRevision, questionRevision)) {
        case (final open?, final named) when named != open:
          return const TodoUpdateRefused(reason: TodoUpdateRefusal.questionChanged);
        // Naming the question already answered changes nothing about it.
        case (null, final named?) when named != row.questionRevision:
          return const TodoUpdateRefused(reason: TodoUpdateRefusal.questionNotOpen);
        // A retried answer whose first try landed would append its text
        // twice.
        case (null, _?) when details is TodoDetailsAppended:
          return const TodoUpdateRefused(reason: TodoUpdateRefusal.questionAnswered);
        case _:
          break;
      }
      final newDetails = switch (details) {
        TodoDetailsReplaced(:final details) => details,
        TodoDetailsAppended(:final text) => _appendDetails(details: row.details, text: text),
        null => null,
      };
      if (newDetails != null && newDetails.length > maxDetailsLength) {
        return const TodoUpdateRefused(reason: TodoUpdateRefusal.detailsTooLong);
      }
      final now = _clock.now().millisecondsSinceEpoch;
      final givenBack = row.handedOverAt != null;
      if (givenBack) await _dao.reopenHandedOver(id: id, announcedAt: now);
      final written = await _dao.updateContent(
        id: id,
        title: title,
        details: newDetails,
        summary: summary,
        updatedAt: now,
        answeredAt: unanswered == null ? null : now,
        reply: reply,
      );
      final updated = written ? await _dao.getTodo(id: id) : null;
      return switch (updated) {
        final updated? => TodoUpdated(
          todo: _fromRow(row: updated),
          givenBack: givenBack,
        ),
        null => const TodoUpdateRefused(reason: TodoUpdateRefusal.notOpen),
      };
    });
  }

  /// [profileId]'s open To-dos with a question Sesori has not heard yet,
  /// oldest question first.
  Future<List<Todo>> unnotifiedQuestions({required String profileId}) async {
    return [for (final row in await _dao.listUnnotifiedQuestions(profileId: profileId)) _fromRow(row: row)];
  }

  /// The profiles whose orchestrator has a To-do question to hear about.
  Future<Set<String>> profileIdsWithUnnotifiedQuestions() async => {
    ...await _dao.listUnnotifiedQuestionProfileIds(),
  };

  /// Records that the orchestrator was told [question], unless the user has
  /// asked a newer one since.
  Future<void> markQuestionNotified({required String id, required TodoQuestion question}) async {
    await _dao.markQuestionNotified(
      id: id,
      questionRevision: question.revision,
      notifiedAt: _clock.now().millisecondsSinceEpoch,
    );
  }

  /// [details] with [text] after it, separated by a blank line.
  static String _appendDetails({required String details, required String text}) => "${details.trimRight()}\n\n$text";

  /// Marks the To-do [id], which the user settled or sent back to refine, as
  /// handed to its owner, who has to settle it with [settleHandedOver].
  Future<void> handOver({required String id}) =>
      _dao.setHandedOver(id: id, handedOverAt: _clock.now().millisecondsSinceEpoch);

  /// Hands over the To-dos whose open question an earlier bridge handed to no
  /// one.
  Future<void> handOverAsked() async {
    for (final id in await _dao.listAskedNotHandedOver()) {
      await handOver(id: id);
    }
  }

  /// Every To-do its owner has not settled yet, in [profileId] or, when it is
  /// null, in every profile.
  Future<List<Todo>> handedOver({required String? profileId}) async => [
    for (final row in await _dao.listHandedOver(profileId: profileId)) _fromRow(row: row),
  ];

  /// The owner of the To-do [id] settled it with [result], what was done about
  /// the user's answer, which makes it the newest settled one; one only sent
  /// back to refine is withdrawn. Does nothing when it is not handed over.
  Future<void> settleHandedOver({required String id, required String result}) => _dao.transaction(() async {
    final row = await _dao.getTodo(id: id);
    if (row == null) return;
    final now = _clock.now().millisecondsSinceEpoch;
    final (status, withdrawReason, notifiedAt) = switch (row.status) {
      // Its owner withdrew it, so nobody is told.
      SesoriTodoStatus.open => (SesoriTodoStatus.withdrawn, result, now),
      SesoriTodoStatus.done ||
      SesoriTodoStatus.cantDo ||
      SesoriTodoStatus.withdrawn => (row.status, row.withdrawReason, row.notifiedAt),
    };
    await _dao.settleHandedOver(
      id: id,
      status: status,
      withdrawReason: withdrawReason,
      notifiedAt: notifiedAt,
      result: result,
      settledAt: now,
    );
  });

  static Todo _fromRow({required SesoriTodoDto row}) {
    return Todo(
      id: row.id,
      profileId: row.profileId,
      title: row.title,
      details: row.details,
      summary: row.summary,
      priority: row.priority,
      forAgentId: row.forAgentId,
      createdAt: _time(row.createdAt),
      updatedAt: switch (row.updatedAt) {
        final updatedAt? => _time(updatedAt),
        null => null,
      },
      question: switch ((row.question, row.askedAt, row.questionRevision, row.answeredAt)) {
        (final text?, final askedAt?, final revision?, final answeredAt?) => TodoQuestionAnswered(
          text: text,
          askedAt: _time(askedAt),
          revision: revision,
          reply: row.reply,
          answeredAt: _time(answeredAt),
        ),
        (final text?, final askedAt?, final revision?, null) => TodoQuestionOpen(
          text: text,
          askedAt: _time(askedAt),
          revision: revision,
        ),
        // The table's checks set the question, its time and its revision
        // together.
        _ => null,
      },
      state: switch ((row.status, row.note, row.withdrawReason, row.settledAt)) {
        (SesoriTodoStatus.done, final note, _, final settledAt?) => TodoDone(note: note, settledAt: _time(settledAt)),
        (SesoriTodoStatus.cantDo, final note?, _, final settledAt?) => TodoCantDo(
          note: note,
          settledAt: _time(settledAt),
        ),
        (SesoriTodoStatus.withdrawn, _, final reason?, final settledAt?) => TodoWithdrawn(
          reason: reason,
          settledAt: _time(settledAt),
        ),
        // The table's checks keep settled rows stamped and Can't do noted;
        // the repository always withdraws with a reason.
        _ => const TodoOpen(),
      },
      kind: switch ((row.mcpServerKey, row.issueReport, row.notification, row.approval)) {
        (final serverKey?, _, _, _) => TodoMcpSignIn(serverKey: serverKey, serverName: row.mcpServerName),
        (null, final report?, _, _) => TodoIssueReport(report: report),
        (null, null, final notification?, _) => TodoNotification(notification: notification),
        (null, null, null, final approval?) => TodoApproval(approval: approval),
        (null, null, null, null) => const TodoOrdinary(),
      },
      readAt: switch (row.readAt) {
        final readAt? => _time(readAt),
        null => null,
      },
      lastReadAt: switch (row.lastReadAt) {
        final lastReadAt? => _time(lastReadAt),
        null => null,
      },
      snoozedUntil: switch (row.snoozedUntil) {
        final snoozedUntil? => _time(snoozedUntil),
        null => null,
      },
      returnedAt: switch (row.returnedAt) {
        final returnedAt? => _time(returnedAt),
        null => null,
      },
      announcedAt: switch (row.announcedAt) {
        final announcedAt? => _time(announcedAt),
        null => null,
      },
      handedOverAt: switch (row.handedOverAt) {
        final handedOverAt? => _time(handedOverAt),
        null => null,
      },
      result: row.result,
    );
  }

  static DateTime _time(int milliseconds) => DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
}
