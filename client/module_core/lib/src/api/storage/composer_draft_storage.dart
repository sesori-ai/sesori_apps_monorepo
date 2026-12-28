import "dart:async";
import "dart:convert";

import "package:freezed_annotation/freezed_annotation.dart";
import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../../foundation/persistence/persistence_keys.dart";
import "../../logging/logging.dart";

part "composer_draft_storage.freezed.dart";
part "composer_draft_storage.g.dart";

/// Every unsent draft as this device stores it, by draft key.
@Freezed(fromJson: true, toJson: true)
sealed class StoredComposerDrafts with _$StoredComposerDrafts {
  const factory({required Map<String, StoredComposerDraft> drafts}) = _StoredComposerDrafts;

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

@Freezed(fromJson: true, toJson: true)
sealed class StoredVoiceSpan with _$StoredVoiceSpan {
  const factory({required int start, required int end}) = _StoredVoiceSpan;

  factory fromJson(Map<String, dynamic> json) => _$StoredVoiceSpanFromJson(json);
}

/// Unsent composer drafts, held in memory for synchronous access and stored
/// after every change, so they survive the app being closed.
///
/// A failure is logged by its type and SQLite's code only: the full text of a
/// database or format error can quote the user's words.
@lazySingleton
class ComposerDraftStorage({required final PersisterRepository _persister}) {
  final Map<String, StoredComposerDraft> _drafts = <String, StoredComposerDraft>{};
  bool _writing = false;
  bool _changed = false;

  /// Reads the stored drafts, once at launch and before a composer opens.
  Future<void> load() async {
    try {
      final value = await _persister.readString(key: StringPreferenceKey.composerDrafts);
      if (value == null) return;
      _drafts.addAll(StoredComposerDrafts.fromJson(jsonDecodeMap(value)).drafts);
    } on Object catch (error, stackTrace) {
      loge("Failed to read the unsent drafts: ${describeStorageError(error: error)}", null, stackTrace);
    }
  }

  StoredComposerDraft? read({required String key}) => _drafts[key];

  void write({required String key, required StoredComposerDraft draft}) {
    if (_drafts[key] == draft) return;
    _drafts[key] = draft;
    _store();
  }

  void clear({required String key}) {
    if (_drafts.remove(key) != null) _store();
  }

  void clearAll() {
    _drafts.clear();
    _store();
  }

  /// Stores the drafts as they are now. One write runs at a time and the next
  /// takes everything that changed meanwhile, so an older draft never lands
  /// after the clear that followed it.
  void _store() {
    _changed = true;
    if (!_writing) unawaited(_writeChanges());
  }

  Future<void> _writeChanges() async {
    _writing = true;
    while (_changed) {
      _changed = false;
      try {
        if (_drafts.isEmpty) {
          await _persister.deleteString(key: StringPreferenceKey.composerDrafts);
        } else {
          await _persister.writeString(
            key: StringPreferenceKey.composerDrafts,
            value: jsonEncode(StoredComposerDrafts(drafts: _drafts).toJson()),
          );
        }
      } on Object catch (error, stackTrace) {
        loge("Failed to store the unsent drafts: ${describeStorageError(error: error)}", null, stackTrace);
      }
    }
    _writing = false;
  }
}

/// [error] without its message, which can quote the user's words.
String describeStorageError({required Object error}) {
  final code = RegExp(r"SqliteException\((\d+)\)").firstMatch(error.toString())?.group(1);
  return "${error.runtimeType.toString()}, SQLite code ${code ?? "none"}";
}
