import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        PageAnswer,
        PageChoiceAnswer,
        PageChoicesAnswer,
        PageMultipleChoice,
        PageSection,
        PageSingleChoice,
        PageTextAnswer,
        PendingPage,
        SesoriInboxPriority,
        SesoriInboxSentPart,
        SesoriOpeningPage,
        jsonDecodeListMap,
        jsonDecodeMap;

import "../api/database/daos/sesori_question_page_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/sesori_question_pages_table.dart";
import "models/inbox_settled_cursor.dart";
import "models/question_page.dart";
import "random_hex_id.dart";

/// The question pages Sesori files for the user, per profile. They never
/// block a session: the orchestrator stays promptable while one waits.
class QuestionPageRepository({required final SesoriQuestionPageDao _dao, required final Clock _clock}) {
  static final Random _secureRandom = Random.secure();

  /// Stores a new pending page that the orchestrator session [sessionId]
  /// filed in [profileId], or that the bridge filed for it with [action].
  Future<QuestionPage> add({
    required String profileId,
    required String sessionId,
    required String title,
    required String? intro,
    required List<PageSection> sections,
    required SesoriInboxPriority priority,
    required String? forAgentId,
    required QuestionPageAction? action,
    required SesoriOpeningPage? opening,
  }) async {
    final id = generateRandomHexId(secureRandom: _secureRandom, prefix: "question-page-", byteLength: 16);
    final row = SesoriQuestionPageDto(
      id: id,
      profileId: profileId,
      pageJson: PendingPage(
        id: id,
        sessionId: sessionId,
        displaySessionId: null,
        title: title,
        intro: intro,
        sections: sections,
      ),
      priority: priority,
      forAgentId: forAgentId,
      status: SesoriQuestionPageStatus.pending,
      outcomeJson: null,
      createdAt: _clock.now().millisecondsSinceEpoch,
      openedAt: null,
      settledAt: null,
      notifiedAt: null,
      updatedAt: null,
      revision: 0,
      actionJson: action == null ? null : jsonEncode(action.toJson()),
      readAt: null,
      lastReadAt: null,
      snoozedUntil: null,
      returnedAt: null,
      announcedAt: null,
      handedOverAt: null,
      result: null,
      sentParts: null,
      refineNote: null,
      opening: opening,
    );
    await _dao.insertPage(row: row);
    return _fromRow(row: row);
  }

  Future<QuestionPage?> find({required String id}) async {
    final row = await _dao.getPage(id: id);
    return row == null ? null : _fromRow(row: row);
  }

  /// [profileId]'s waiting pages that mention [query] (see [_mentions]), or
  /// all of them when it is null, oldest first.
  Future<List<QuestionPage>> pending({required String profileId, required String? query}) async {
    final needle = query?.toLowerCase();
    return [
      for (final row in await _dao.listPending(profileId: profileId))
        if (_fromRow(row: row) case final page when needle == null || _mentions(page: page, needle: needle)) page,
    ];
  }

  /// [profileId]'s [limit] most recently settled pages older than [before],
  /// or the newest when it is null, newest first.
  Future<SettledSlice<QuestionPage>> settled({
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

  /// [profileId]'s [limit] most recently settled pages that mention [query]
  /// (see [_mentions]), or of all its settled pages when it is null, newest
  /// first, with how many there are in all.
  Future<QuestionPageMatches> settledMatching({
    required String profileId,
    required String? query,
    required int limit,
  }) async {
    if (query == null) {
      final (pages, total) = await (
        settled(profileId: profileId, before: null, limit: limit),
        countSettled(profileId: profileId),
      ).wait;
      return (pages: pages.items, total: total);
    }
    final needle = query.toLowerCase();
    final matches = [
      for (final row in await _dao.listSettled(profileId: profileId, before: null, limit: null))
        if (_fromRow(row: row) case final page when _mentions(page: page, needle: needle)) page,
    ];
    return (pages: matches.take(limit).toList(), total: matches.length);
  }

  /// Whether [page]'s title, question titles, chosen option labels, text
  /// answers, notes or withdraw reason contain [needle], which is lower case.
  static bool _mentions({required QuestionPage page, required String needle}) {
    final outcome = switch (page.state) {
      QuestionPageAnswered(:final answers) => [?answers.note],
      QuestionPageRejected(:final note) => [?note],
      QuestionPageWithdrawn(:final reason) => [reason],
      QuestionPagePending() => const <String>[],
    };
    return [
      page.page.title,
      for (final question in page.questions) question.title,
      for (final SesoriInboxSentPart(:question, :answer) in page.allSentParts) ...[
        question.title,
        ?answer.note,
        ...switch ((question.kind, answer.value)) {
          (PageSingleChoice(:final options), PageChoiceAnswer(:final optionId)) => [
            for (final option in options)
              if (option.id == optionId) option.label,
          ],
          (PageMultipleChoice(:final options), PageChoicesAnswer(:final optionIds)) => [
            for (final option in options)
              if (optionIds.contains(option.id)) option.label,
          ],
          (_, PageTextAnswer(:final text)) => [text],
          _ => const <String>[],
        },
      ],
      ?page.refineNote,
      ...outcome,
    ].any((text) => text.toLowerCase().contains(needle));
  }

  Future<int> countPending({required String profileId}) => _dao.countPending(profileId: profileId);

  /// How many of [profileId]'s pending pages are unread and not snoozed.
  Future<int> countUnread({required String profileId}) => _dao.countUnread(profileId: profileId);

  /// Marks the page [id] read now, or unread. Null when there is no such page.
  Future<QuestionPage?> setRead({required String id, required bool read}) async {
    final row = await _dao.setReadAt(id: id, readAt: read ? _clock.now().millisecondsSinceEpoch : null);
    return row == null ? null : _fromRow(row: row);
  }

  /// Snoozes the page [id] until [until]. Null when there is no such page.
  Future<QuestionPage?> snooze({required String id, required DateTime until}) async {
    final row = await _dao.setSnoozedUntil(id: id, snoozedUntil: until.millisecondsSinceEpoch);
    return row == null ? null : _fromRow(row: row);
  }

  /// Ends every snooze that is due and marks those pages unread. Returns them.
  Future<List<QuestionPage>> wakeSnoozed() async {
    return [for (final row in await _dao.wakeSnoozed(now: _clock.now().millisecondsSinceEpoch)) _fromRow(row: row)];
  }

  /// [profileId]'s pages the user acted on that its orchestrator has not been
  /// told about, in the order they settled.
  Future<List<QuestionPage>> unnotified({required String profileId}) async {
    return [for (final row in await _dao.listUnnotified(profileId: profileId)) _fromRow(row: row)];
  }

  /// The profiles whose orchestrator has a page to hear about.
  Future<Set<String>> profileIdsWithUnnotified() async => {...await _dao.listUnnotifiedProfileIds()};

  /// Records that the orchestrator was told about the pages [ids], as sent
  /// back when [pending], otherwise how they settled, and returns how many were
  /// not recorded told before. One that settled since it was told as sent back
  /// is left out, as its outcome is still to tell.
  Future<int> markNotified({required List<String> ids, required bool pending}) async {
    if (ids.isEmpty) return 0;
    return await _dao.markNotified(ids: ids, pending: pending, notifiedAt: _clock.now().millisecondsSinceEpoch);
  }

  /// Appends [sections] to page [id] while it is pending, unopened and still
  /// at [revision], the content [sections] were checked against, and moves
  /// it to the next revision.
  Future<QuestionPageExtension> addSections({
    required String id,
    required int revision,
    required List<PageSection> sections,
  }) {
    return _dao.transaction(() async {
      final row = await _dao.getPage(id: id);
      if (row == null) return QuestionPageExtension.missing;
      if (row.status != SesoriQuestionPageStatus.pending) return QuestionPageExtension.settled;
      if (row.openedAt != null) return QuestionPageExtension.opened;
      if (row.revision != revision) return QuestionPageExtension.changed;
      final current = row.pageJson;
      final replaced = await _dao.replaceUnopenedPage(
        id: id,
        revision: revision,
        page: PendingPage(
          id: current.id,
          sessionId: current.sessionId,
          displaySessionId: current.displaySessionId,
          title: current.title,
          intro: current.intro,
          sections: [...current.sections, ...sections],
        ),
      );
      return replaced ? QuestionPageExtension.added : QuestionPageExtension.opened;
    });
  }

  /// Stamps when the user first opened page [id], after which Sesori can no
  /// longer add questions. Later opens keep the first stamp.
  Future<void> markOpened({required String id}) {
    return _dao.markOpened(id: id, openedAt: _clock.now().millisecondsSinceEpoch);
  }

  /// Replaces the title, intro and sections of the page [id] while it is
  /// pending, even once opened, or handed over; marks it updated and moves it
  /// to the next revision, with [whatChanged] as the line on it for the user. A
  /// handed-over one waits for the user again and keeps what they answered in
  /// [QuestionPage.sentParts]. Returns the page with the sections it replaced,
  /// read in the same transaction, or null when it is missing or neither. With
  /// [onlyHandedOver] it refuses a page that already waits for the user.
  Future<QuestionPageReplacement?> replace({
    required String id,
    required String title,
    required String? intro,
    required List<PageSection> sections,
    required String? whatChanged,
    required bool onlyHandedOver,
  }) {
    return _dao.transaction(() async {
      final row = await _dao.getPage(id: id);
      if (row == null) return null;
      final now = _clock.now().millisecondsSinceEpoch;
      final givenBack = row.handedOverAt != null;
      if (!givenBack && (onlyHandedOver || row.status != SesoriQuestionPageStatus.pending)) return null;
      if (givenBack) {
        await _dao.reopenHandedOver(
          id: id,
          sentParts: _encodeSentParts(parts: _fromRow(row: row).allSentParts),
          announcedAt: now,
        );
      }
      final current = row.pageJson;
      final replaced = await _dao.replacePage(
        id: id,
        revision: row.revision,
        page: PendingPage(
          id: current.id,
          sessionId: current.sessionId,
          displaySessionId: current.displaySessionId,
          title: title,
          intro: intro,
          sections: sections,
        ),
        result: whatChanged,
        updatedAt: now,
      );
      if (!replaced) return null;
      return switch (await _dao.getPage(id: id)) {
        final updated? => (
          page: _fromRow(row: updated),
          replaced: current.sections,
          givenBack: givenBack,
        ),
        null => null,
      };
    });
  }

  /// Answers the pending page [id] while its content is still at [revision],
  /// the [QuestionPage.revision] the user answered, and returns it. Null when
  /// the page is missing, already settled or changed since, so of concurrent
  /// settles only one wins and answers never land on content the user did
  /// not see.
  Future<QuestionPage?> answer({
    required String id,
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) async {
    final row = await _dao.answerPendingAt(
      id: id,
      revision: revision,
      outcomeJson: jsonEncode(QuestionPageAnswers(answers: answers, note: note).toJson()),
      settledAt: _clock.now().millisecondsSinceEpoch,
    );
    return row == null ? null : _fromRow(row: row);
  }

  /// Stores [answers] and [note], which the user sent on the page [id] while
  /// it waited for them with its content at [revision], and returns it still
  /// pending. Null when the page is missing, settled, handed over or changed
  /// since.
  Future<QuestionPage?> storeSent({
    required String id,
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) => _dao.transaction(() async {
    final row = await _dao.getPage(id: id);
    if (row == null) return null;
    final updated = await _dao.storeSentAt(
      id: id,
      revision: revision,
      sentParts: _encodeSentParts(
        parts: _fromRow(row: row).sentPartsWith(answers: answers),
      ),
      refineNote: note,
    );
    return updated == null ? null : _fromRow(row: updated);
  });

  /// Withdraws the pending page [id], waiting for the user or handed over, for
  /// [reason], as Sesori asked, and returns it. One the user answered in part
  /// ends as answered instead (see [_close]). Null when the page is missing or
  /// already settled.
  Future<QuestionPage?> withdraw({required String id, required String reason}) => _dao.transaction(() async {
    final row = await _dao.getPage(id: id);
    if (row == null || row.status != SesoriQuestionPageStatus.pending) return null;
    if (row.handedOverAt != null) return await settleHandedOver(id: id, result: reason);
    return await _close(row: row, reason: reason);
  });

  /// Ends the pending page [row] for [reason]: with any answer sent, in this
  /// round or an earlier one, as answered with [reason] as its result,
  /// otherwise as withdrawn. It is stamped as told, except when it is handed
  /// over with answers its orchestrator has not heard yet.
  Future<QuestionPage?> _close({required SesoriQuestionPageDto row, required String reason}) {
    final page = _fromRow(row: row);
    if (page.sentParts.isEmpty) {
      return _settle(
        id: row.id,
        status: SesoriQuestionPageStatus.withdrawn,
        outcome: QuestionPageWithdrawal(reason: reason).toJson(),
        toldSesori: true,
        result: null,
      );
    }
    return _settle(
      id: row.id,
      status: SesoriQuestionPageStatus.answered,
      outcome: QuestionPageAnswers(answers: page.sentNow, note: page.refineNote).toJson(),
      toldSesori: row.handedOverAt == null || row.notifiedAt != null,
      result: reason,
    );
  }

  /// The user rejected the whole pending page [id]. Null when the page is
  /// missing or already settled.
  Future<QuestionPage?> reject({required String id, required String? note}) => _settle(
    id: id,
    status: SesoriQuestionPageStatus.rejected,
    outcome: QuestionPageRejection(note: note).toJson(),
    toldSesori: false,
    result: null,
  );

  Future<QuestionPage?> _settle({
    required String id,
    required SesoriQuestionPageStatus status,
    required Map<String, dynamic> outcome,
    required bool toldSesori,
    required String? result,
  }) async {
    final now = _clock.now().millisecondsSinceEpoch;
    final row = await _dao.settlePending(
      id: id,
      status: status,
      outcomeJson: jsonEncode(outcome),
      settledAt: now,
      notifiedAt: toldSesori ? now : null,
      result: result,
    );
    return row == null ? null : _fromRow(row: row);
  }

  /// Marks the page [id], which the user acted on, as handed to its owner,
  /// who has to settle it with [settleHandedOver], and returns it. Null when
  /// there is no such page.
  Future<QuestionPage?> handOver({required String id}) async {
    final row = await _dao.setHandedOver(id: id, handedOverAt: _clock.now().millisecondsSinceEpoch);
    return row == null ? null : _fromRow(row: row);
  }

  /// Every page its owner has not settled yet, in [profileId] or, when it is
  /// null, in every profile.
  Future<List<QuestionPage>> handedOver({required String? profileId}) async => [
    for (final row in await _dao.listHandedOver(profileId: profileId)) _fromRow(row: row),
  ];

  /// The owner of the page [id] settled it with [result], what was done about
  /// the user's answer, which makes it the newest settled one, and returns it.
  /// One they answered in part, in this round or an earlier one, ends as
  /// answered with that; one only sent back to refine as withdrawn. Null, and
  /// nothing changes, when it is not handed over.
  Future<QuestionPage?> settleHandedOver({required String id, required String result}) => _dao.transaction(() async {
    final row = await _dao.getPage(id: id);
    if (row == null || row.handedOverAt == null) return null;
    if (row.status == SesoriQuestionPageStatus.pending) await _close(row: row, reason: result);
    await _dao.settleHandedOver(id: id, result: result, settledAt: _clock.now().millisecondsSinceEpoch);
    return await find(id: id);
  });

  static String? _encodeSentParts({required List<SesoriInboxSentPart> parts}) =>
      parts.isEmpty ? null : jsonEncode([for (final part in parts) part.toJson()]);

  static QuestionPage _fromRow({required SesoriQuestionPageDto row}) {
    return QuestionPage(
      profileId: row.profileId,
      page: row.pageJson,
      priority: row.priority,
      forAgentId: row.forAgentId,
      createdAt: _time(row.createdAt),
      openedAt: switch (row.openedAt) {
        final openedAt? => _time(openedAt),
        null => null,
      },
      updatedAt: switch (row.updatedAt) {
        final updatedAt? => _time(updatedAt),
        null => null,
      },
      revision: row.revision,
      state: _state(row: row),
      action: switch (row.actionJson) {
        final actionJson? => QuestionPageAction.fromJson(jsonDecodeMap(actionJson)),
        null => null,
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
      sentParts: switch (row.sentParts) {
        final sentParts? => [for (final part in jsonDecodeListMap(sentParts)) SesoriInboxSentPart.fromJson(part)],
        null => const [],
      },
      refineNote: row.refineNote,
      opening: row.opening,
    );
  }

  static QuestionPageState _state({required SesoriQuestionPageDto row}) {
    final (outcomeJson, settledAtMilliseconds) = (row.outcomeJson, row.settledAt);
    // The table's checks set both exactly when the page is not pending.
    if (outcomeJson == null || settledAtMilliseconds == null) return const QuestionPagePending();
    final json = jsonDecodeMap(outcomeJson);
    final settledAt = _time(settledAtMilliseconds);
    return switch (row.status) {
      SesoriQuestionPageStatus.pending => const QuestionPagePending(),
      SesoriQuestionPageStatus.answered => QuestionPageAnswered(
        answers: QuestionPageAnswers.fromJson(json),
        settledAt: settledAt,
      ),
      SesoriQuestionPageStatus.withdrawn => QuestionPageWithdrawn(
        reason: QuestionPageWithdrawal.fromJson(json).reason,
        settledAt: settledAt,
      ),
      SesoriQuestionPageStatus.rejected => QuestionPageRejected(
        note: QuestionPageRejection.fromJson(json).note,
        settledAt: settledAt,
      ),
    };
  }

  static DateTime _time(int milliseconds) => DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
}
