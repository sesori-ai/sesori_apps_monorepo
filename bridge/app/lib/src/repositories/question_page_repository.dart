import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart"
    show PageAnswer, PageSection, PendingPage, SesoriInboxPriority, jsonDecodeMap;

import "../api/database/daos/sesori_question_page_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/sesori_question_pages_table.dart";
import "models/question_page.dart";
import "random_hex_id.dart";

/// The question pages Sesori files for the user, per profile. They never
/// block a session: the orchestrator stays promptable while one waits.
class QuestionPageRepository({required final SesoriQuestionPageDao _dao, required final Clock _clock}) {
  static final Random _secureRandom = Random.secure();

  /// Stores a new pending page that the orchestrator session [sessionId]
  /// filed in [profileId].
  Future<QuestionPage> add({
    required String profileId,
    required String sessionId,
    required String title,
    required String? intro,
    required List<PageSection> sections,
    required SesoriInboxPriority priority,
    required String? forAgentId,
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
    );
    await _dao.insertPage(row: row);
    return _fromRow(row: row);
  }

  Future<QuestionPage?> find({required String id}) async {
    final row = await _dao.getPage(id: id);
    return row == null ? null : _fromRow(row: row);
  }

  /// [profileId]'s waiting pages, oldest first.
  Future<List<QuestionPage>> pending({required String profileId}) async {
    return [for (final row in await _dao.listPending(profileId: profileId)) _fromRow(row: row)];
  }

  /// [profileId]'s [limit] most recently answered pages, newest first.
  Future<List<QuestionPage>> settled({required String profileId, required int limit}) async {
    return [for (final row in await _dao.listSettled(profileId: profileId, limit: limit)) _fromRow(row: row)];
  }

  Future<int> countPending({required String profileId}) => _dao.countPending(profileId: profileId);

  /// [profileId]'s answered pages its orchestrator has not been told about,
  /// in the order they were answered.
  Future<List<QuestionPage>> unnotified({required String profileId}) async {
    return [for (final row in await _dao.listUnnotified(profileId: profileId)) _fromRow(row: row)];
  }

  /// The profiles whose orchestrator has an answered page to hear about.
  Future<Set<String>> profileIdsWithUnnotified() async => {...await _dao.listUnnotifiedProfileIds()};

  /// Records that the orchestrator was told about the answered pages [ids].
  Future<void> markNotified({required List<String> ids}) async {
    if (ids.isEmpty) return;
    await _dao.markNotified(ids: ids, notifiedAt: _clock.now().millisecondsSinceEpoch);
  }

  /// Appends [sections] to page [id] while it is pending and unopened.
  Future<QuestionPageExtension> addSections({required String id, required List<PageSection> sections}) {
    return _dao.transaction(() async {
      final row = await _dao.getPage(id: id);
      if (row == null) return QuestionPageExtension.missing;
      if (row.status != SesoriQuestionPageStatus.pending) return QuestionPageExtension.settled;
      if (row.openedAt != null) return QuestionPageExtension.opened;
      final current = row.pageJson;
      final replaced = await _dao.replaceUnopenedPage(
        id: id,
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

  /// Answers the pending page [id] and returns it. Null when the page is
  /// missing or already answered, so of concurrent submits only one wins.
  Future<QuestionPage?> answer({
    required String id,
    required List<PageAnswer> answers,
    required String? note,
  }) async {
    final row = await _dao.answerPending(
      id: id,
      outcomeJson: jsonEncode(QuestionPageAnswers(answers: answers, note: note).toJson()),
      settledAt: _clock.now().millisecondsSinceEpoch,
    );
    return row == null ? null : _fromRow(row: row);
  }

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
      state: switch ((row.outcomeJson, row.settledAt)) {
        (final json?, final settledAt?) => QuestionPageAnswered(
          answers: QuestionPageAnswers.fromJson(jsonDecodeMap(json)),
          settledAt: _time(settledAt),
        ),
        // The table's checks keep the outcome and settledAt null together.
        _ => const QuestionPagePending(),
      },
    );
  }

  static DateTime _time(int milliseconds) => DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
}
