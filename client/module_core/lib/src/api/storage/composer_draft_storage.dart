import "dart:async";
import "dart:convert";

import "package:freezed_annotation/freezed_annotation.dart";
import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show PageAnswer, jsonDecodeMap;

import "../../foundation/persistence/persistence_keys.dart";
import "../../foundation/persistence/storage_error_description.dart";
import "../../logging/logging.dart";

part "composer_draft_storage.freezed.dart";
part "composer_draft_storage.g.dart";

/// Every unsent draft as this device stores it, by draft key.
@Freezed(fromJson: true, toJson: true)
sealed class StoredComposerDrafts with _$StoredComposerDrafts {
  const factory({
    required Map<String, StoredComposerDraft> drafts,

    /// What is unsent in the Inbox, by page or To-do id.
    // COMPATIBILITY 2026-12-31 (v2.0.2): Drafts stored by older apps lack it.
    // Require it once no install can upgrade from one of those directly.
    @Default(<String, StoredInboxDraft>{}) Map<String, StoredInboxDraft> inbox,
  }) = _StoredComposerDrafts;

  factory fromJson(Map<String, dynamic> json) => _$StoredComposerDraftsFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class StoredComposerDraft with _$StoredComposerDraft {
  const factory({
    required String text,
    required List<StoredVoiceSpan> voiceSpans,
  }) = _StoredComposerDraft;

  factory fromJson(Map<String, dynamic> json) => _$StoredComposerDraftFromJson(json);
}

/// What the user wrote for one Inbox item and has not sent. [savedAt] is when
/// they last changed it, in epoch milliseconds.
@Freezed(unionKey: "type", fromJson: true, toJson: true, toStringOverride: false)
sealed class StoredInboxDraft with _$StoredInboxDraft {
  const factory page({
    /// A fingerprint of each question the page had, by question id. It tells
    /// which ones changed without keeping what they say.
    required Map<String, String> questions,

    /// Never holds an answer to a secret question.
    required List<PageAnswer> answers,
    required String? note,
    required String? refineNote,
    required String? rejectNote,
    required int savedAt,
  }) = StoredPageDraft;

  const factory todo({required String note, required int savedAt}) = StoredTodoDraft;

  factory fromJson(Map<String, dynamic> json) => _$StoredInboxDraftFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class StoredVoiceSpan with _$StoredVoiceSpan {
  const factory({required int start, required int end}) = _StoredVoiceSpan;

  factory fromJson(Map<String, dynamic> json) => _$StoredVoiceSpanFromJson(json);
}

/// Unsent composer and Inbox drafts, held in memory for synchronous access and
/// stored after every change, so they survive the app being closed.
///
/// A failure is logged by its type and SQLite's code only: the full text of a
/// database or format error can quote the user's words.
@lazySingleton
class ComposerDraftStorage({required final PersisterRepository _persister}) {
  final Map<String, StoredComposerDraft> _drafts = <String, StoredComposerDraft>{};
  final Map<String, StoredInboxDraft> _inbox = <String, StoredInboxDraft>{};
  Future<bool> _lastWrite = Future<bool>.value(true);

  /// The write that has yet to start, which takes every change until then.
  Future<bool>? _nextWrite;

  /// Reads the stored drafts, once at launch and before a composer opens.
  Future<void> load() async {
    try {
      final value = await _persister.readString(key: StringPreferenceKey.composerDrafts);
      if (value == null) return;
      final StoredComposerDrafts(:drafts, :inbox) = StoredComposerDrafts.fromJson(jsonDecodeMap(value));
      _drafts.addAll(drafts);
      _inbox.addAll(inbox);
    } on Object catch (error, stackTrace) {
      loge("Failed to read the unsent drafts: ${describeStorageError(error: error)}", null, stackTrace);
    }
  }

  StoredComposerDraft? read({required String key}) => _drafts[key];

  /// Returns whether the draft reached the device.
  Future<bool> write({required String key, required StoredComposerDraft draft}) {
    if (_drafts[key] == draft) return _unchanged();
    _drafts[key] = draft;
    return _store();
  }

  Future<bool> clear({required String key}) => _drafts.remove(key) == null ? _unchanged() : _store();

  Map<String, StoredInboxDraft> get inbox => Map.unmodifiable(_inbox);

  /// A [draft] that says the same as the stored one keeps that one's time.
  Future<bool> writeInbox({required String id, required StoredInboxDraft draft}) {
    if (_inbox[id]?.copyWith(savedAt: draft.savedAt) == draft) return _unchanged();
    _inbox[id] = draft;
    return _store();
  }

  Future<bool> clearInbox({required Set<String> ids}) {
    final before = _inbox.length;
    _inbox.removeWhere((id, _) => ids.contains(id));
    return _inbox.length == before ? _unchanged() : _store();
  }

  /// Writes again only when the last write failed.
  Future<bool> _unchanged() async => await _lastWrite || await _store();

  /// Clears every draft, those of the Inbox too. Returns whether that reached
  /// the device.
  Future<bool> clearAll() {
    _drafts.clear();
    _inbox.clear();
    return _store();
  }

  /// Stores the drafts as they are now. One write runs at a time and the next
  /// takes everything that changed meanwhile, so an older draft never lands
  /// after the clear that followed it.
  Future<bool> _store() {
    if (_nextWrite case final next?) return next;
    final write = _lastWrite.then((_) {
      _nextWrite = null;
      return _writeCurrent();
    });
    _nextWrite = write;
    return _lastWrite = write;
  }

  Future<bool> _writeCurrent() async {
    try {
      if (_drafts.isEmpty && _inbox.isEmpty) {
        await _persister.deleteString(key: StringPreferenceKey.composerDrafts);
      } else {
        await _persister.writeString(
          key: StringPreferenceKey.composerDrafts,
          value: jsonEncode(StoredComposerDrafts(drafts: _drafts, inbox: _inbox).toJson()),
        );
      }
      return true;
    } on Object catch (error, stackTrace) {
      loge("Failed to store the unsent drafts: ${describeStorageError(error: error)}", null, stackTrace);
      return false;
    }
  }
}
