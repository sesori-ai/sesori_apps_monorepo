import "dart:async";
import "dart:convert";

import "package:cryptography/dart.dart";
import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/storage/composer_draft_storage.dart";
import "../capabilities/server_connection/connection_service.dart" show ClockProvider;
import "../foundation/models/page_draft.dart";

/// A page's version last shown here, a fingerprint of each of its questions,
/// and those new or changed since the version shown before it. [page] is null
/// for a version shown before the app was last started.
typedef _ShownPage = ({PendingPage? page, Map<String, String> questions, Set<String> updatedQuestionIds});

/// Unsent question-page drafts on this device, keyed by page id, which is
/// unique across accounts, profiles and computers, with the unsent messages of
/// each page's Refine and Reject sheets, and the version of each page they were
/// made on. They are stored after every change, so closing the page or the app
/// keeps them until the page settles or the user signs out. Nothing of a secret
/// question is ever stored.
@lazySingleton
class PageDraftRepository({
  required final ComposerDraftStorage _storage,
  required final AuthSession _authSession,
  @ignoreParam @visibleForTesting final ClockProvider _clock = const ClockProvider(),
}) {
  /// How long an unsent Inbox draft nobody touches stays on the device, should
  /// the Inbox never show its item as closed.
  static const _lifetime = Duration(days: 30);

  late final StreamSubscription<void> _accountEnds;
  final Map<String, PageDraft> _drafts = {};
  final Map<String, String> _refineNotes = {};
  final Map<String, String> _rejectNotes = {};
  final Map<String, _ShownPage> _shown = {};

  /// How many open screens show each page.
  final Map<String, int> _holds = {};

  /// Pages with a send on its way or failed, so nobody knows if it arrived.
  final Set<String> _unconfirmed = {};

  this {
    _accountEnds = _authSession.accountEnded.listen((_) {
      _drafts.clear();
      _refineNotes.clear();
      _rejectNotes.clear();
      _shown.clear();
      unawaited(
        _storage.clearInbox(
          ids: {
            for (final MapEntry(key: id, value: draft) in _storage.inbox.entries)
              if (draft is StoredPageDraft) id,
          },
        ),
      );
    });
  }

  /// Takes over what earlier launches stored, once at launch, after
  /// [ComposerDraftStorage] read it and before a page opens. Drops every Inbox
  /// draft that is too old.
  void restore() {
    final oldest = _clock().subtract(_lifetime).millisecondsSinceEpoch;
    unawaited(
      _storage.clearInbox(
        ids: {
          for (final MapEntry(key: id, value: draft) in _storage.inbox.entries)
            if (draft.savedAt < oldest) id,
        },
      ),
    );
    for (final MapEntry(key: id, value: draft) in _storage.inbox.entries) {
      switch (draft) {
        case StoredPageDraft(:final questions, :final answers, :final note, :final refineNote, :final rejectNote):
          _drafts[id] = PageDraft(answers: {for (final answer in answers) answer.questionId: answer}, note: note);
          if (refineNote != null) _refineNotes[id] = refineNote;
          if (rejectNote != null) _rejectNotes[id] = rejectNote;
          _shown[id] = (page: null, questions: questions, updatedQuestionIds: const {});
        case StoredTodoDraft():
          break;
      }
    }
  }

  PageDraft? get({required String requestId}) => _drafts[requestId];

  void save({required String requestId, required PageDraft draft}) {
    _drafts[requestId] = draft;
    _store(requestId: requestId);
  }

  /// Drops the page's draft, leaving its notes.
  void removeDraft({required String requestId}) {
    _drafts.remove(requestId);
    _store(requestId: requestId);
  }

  /// Drops all that is unsent for the page: its draft and both notes.
  void remove({required String requestId}) {
    _drafts.remove(requestId);
    _refineNotes.remove(requestId);
    _rejectNotes.remove(requestId);
    _store(requestId: requestId);
  }

  /// Keeps [removeClosed] from the page while it is open.
  void hold({required String requestId}) => _holds.update(requestId, (count) => count + 1, ifAbsent: () => 1);

  void release({required String requestId}) => _holds.update(requestId, (count) => count - 1);

  /// Keeps [removeClosed] from the page until [sendAnswered], so also after a
  /// send that failed.
  void sendStarted({required String requestId}) => _unconfirmed.add(requestId);

  void sendAnswered({required String requestId}) => _unconfirmed.remove(requestId);

  /// Drops all that is unsent for pages closed meanwhile, such as on another
  /// device. An open page learns itself how it closed.
  void removeClosed({required Set<String> requestIds}) {
    for (final requestId in requestIds) {
      if ((_holds[requestId] ?? 0) == 0 && !_unconfirmed.contains(requestId)) remove(requestId: requestId);
    }
  }

  /// Stores what is unsent for the page, or nothing when nothing is.
  void _store({required String requestId}) {
    final draft = (_drafts[requestId] ?? PageDraft.empty).withoutSecretValues();
    final refineNote = _refineNotes[requestId];
    final rejectNote = _rejectNotes[requestId];
    unawaited(
      draft.hasInput || refineNote != null || rejectNote != null
          ? _storage.writeInbox(
              id: requestId,
              draft: StoredPageDraft(
                questions: _shown[requestId]?.questions ?? const {},
                answers: draft.answers.values.toList(),
                note: draft.note,
                refineNote: refineNote,
                rejectNote: rejectNote,
                savedAt: _clock().millisecondsSinceEpoch,
              ),
            )
          : _storage.clearInbox(ids: {requestId}),
    );
  }

  /// The unsent message of the page's Refine sheet.
  String? refineNote({required String requestId}) => _refineNotes[requestId];

  void saveRefineNote({required String requestId, required String note}) {
    _refineNotes[requestId] = note;
    _store(requestId: requestId);
  }

  void removeRefineNote({required String requestId}) {
    _refineNotes.remove(requestId);
    _store(requestId: requestId);
  }

  /// The unsent note of the page's Reject sheet.
  String? rejectNote({required String requestId}) => _rejectNotes[requestId];

  void saveRejectNote({required String requestId, required String note}) {
    _rejectNotes[requestId] = note;
    _store(requestId: requestId);
  }

  void removeRejectNote({required String requestId}) {
    _rejectNotes.remove(requestId);
    _store(requestId: requestId);
  }

  /// Moves on to version [page] of the page [requestId], whose draft keeps
  /// only what still fits it, and returns the questions to mark: those new or
  /// changed since the version shown here before it. None when this is the
  /// first version shown; the same ones again when it was shown already.
  Set<String> showVersion({required String requestId, required PendingPage page}) {
    final last = _shown[requestId];
    if (last?.page == page) return last?.updatedQuestionIds ?? const {};
    final questions = {
      for (final section in page.sections)
        for (final question in section.questions) question.id: _fingerprint(question: question),
    };
    final updated = {
      if (last != null)
        for (final MapEntry(key: id, value: fingerprint) in questions.entries)
          if (last.questions[id] != fingerprint) id,
    };
    _shown[requestId] = (page: page, questions: questions, updatedQuestionIds: updated);
    if (_drafts[requestId] case final draft?) {
      _drafts[requestId] = draft.fitting(page: page, updatedQuestionIds: updated);
    }
    _store(requestId: requestId);
    return updated;
  }

  static String _fingerprint({required PageQuestion question}) =>
      base64Encode(const DartSha256().hashSync(utf8.encode(jsonEncode(question.toJson()))).bytes);

  @disposeMethod
  Future<void> dispose() => _accountEnds.cancel();
}
