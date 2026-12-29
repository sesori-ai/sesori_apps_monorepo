import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/account_ended.dart";
import "../foundation/models/page_draft.dart";

/// A page's version last shown here, and its questions that are new or changed
/// since the version shown before it.
typedef _ShownPage = ({PendingPage page, Set<String> updatedQuestionIds});

/// Unsent question-page drafts on this surface, keyed by request id, with the
/// unsent messages of each page's Refine and Reject sheets, and the version of
/// each page they were made on. They live in memory only, so
/// closing and reopening a page keeps the user's picks until the page settles,
/// the user signs out or the app quits.
@lazySingleton
class PageDraftRepository({required final AuthSession _authSession}) {
  late final StreamSubscription<void> _accountEnds;
  final Map<String, PageDraft> _drafts = {};
  final Map<String, String> _refineNotes = {};
  final Map<String, String> _rejectNotes = {};
  final Map<String, _ShownPage> _shown = {};

  this {
    _accountEnds = _authSession.accountEnded.listen((_) {
      _drafts.clear();
      _refineNotes.clear();
      _rejectNotes.clear();
      _shown.clear();
    });
  }

  PageDraft? get({required String requestId}) => _drafts[requestId];

  void save({required String requestId, required PageDraft draft}) => _drafts[requestId] = draft;

  /// Drops the page's draft, leaving its notes.
  void removeDraft({required String requestId}) => _drafts.remove(requestId);

  /// Drops all that is unsent for the page: its draft and both notes.
  void remove({required String requestId}) {
    _drafts.remove(requestId);
    _refineNotes.remove(requestId);
    _rejectNotes.remove(requestId);
  }

  /// The unsent message of the page's Refine sheet.
  String? refineNote({required String requestId}) => _refineNotes[requestId];

  void saveRefineNote({required String requestId, required String note}) => _refineNotes[requestId] = note;

  void removeRefineNote({required String requestId}) => _refineNotes.remove(requestId);

  /// The unsent note of the page's Reject sheet.
  String? rejectNote({required String requestId}) => _rejectNotes[requestId];

  void saveRejectNote({required String requestId, required String note}) => _rejectNotes[requestId] = note;

  void removeRejectNote({required String requestId}) => _rejectNotes.remove(requestId);

  /// Moves on to version [page] of the page [requestId], whose draft keeps
  /// only what still fits it, and returns the questions to mark: those new or
  /// changed since the version shown here before it. None when this is the
  /// first version shown; the same ones again when it was shown already.
  Set<String> showVersion({required String requestId, required PendingPage page}) {
    final last = _shown[requestId];
    if (last?.page == page) return last?.updatedQuestionIds ?? const {};
    final Set<String> updated;
    if (last == null) {
      updated = const {};
    } else {
      final before = {
        for (final section in last.page.sections)
          for (final question in section.questions) question.id: question,
      };
      updated = {
        for (final section in page.sections)
          for (final question in section.questions)
            if (before[question.id] != question) question.id,
      };
    }
    _shown[requestId] = (page: page, updatedQuestionIds: updated);
    if (_drafts[requestId] case final draft?) {
      _drafts[requestId] = draft.fitting(page: page, updatedQuestionIds: updated);
    }
    return updated;
  }

  @disposeMethod
  Future<void> dispose() => _accountEnds.cancel();
}
