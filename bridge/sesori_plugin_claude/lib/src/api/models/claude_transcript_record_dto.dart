import "package:freezed_annotation/freezed_annotation.dart";

import "../../models/claude_compact_metadata.dart";
import "../../models/claude_message_origin_kind.dart";
import "../../models/claude_tool_use_result.dart";

part "claude_transcript_record_dto.freezed.dart";
part "claude_transcript_record_dto.g.dart";

/// Tolerant wire shape shared by the transcript record variants.
///
/// Claude adds record types independently of the bridge. A flat boundary DTO
/// lets generated JSON decoding absorb missing and wrong-typed catalog fields;
/// the repository maps it into the smaller sealed variants the catalog actually
/// consumes.
@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class ClaudeTranscriptRecordDto with _$ClaudeTranscriptRecordDto {
  const factory({
    @JsonKey(fromJson: _stringOrNull) required String? type,
    @JsonKey(fromJson: _stringOrNull) required String? sessionId,
    @JsonKey(fromJson: _stringOrNull) required String? cwd,
    @JsonKey(fromJson: _timestampOrNull) required DateTime? timestamp,
    @JsonKey(fromJson: _boolOrNull) required bool? isSidechain,

    /// The sub-agent that wrote the record; null on a root session's records.
    @JsonKey(fromJson: _stringOrNull) required String? agentId,
    @JsonKey(fromJson: _stringOrNull) required String? aiTitle,

    /// The name a user gave the session with `/rename`.
    @JsonKey(fromJson: _stringOrNull) required String? customTitle,
    @JsonKey(fromJson: _stringOrNull) required String? uuid,

    /// The record this one continues; null on a conversation's first record
    /// and on a `compact_boundary`. A transcript is a tree: a rewind appends a
    /// new branch beside the old one instead of rewriting the file.
    @JsonKey(fromJson: _stringOrNull) required String? parentUuid,

    /// The record before a `compact_boundary`, which has no [parentUuid].
    @JsonKey(fromJson: _stringOrNull) required String? logicalParentUuid,

    /// On a tool result, the assistant record holding its `tool_use`, which is
    /// also its [parentUuid]. Parallel tool calls therefore hang their results
    /// off different records of the same assistant message.
    @JsonKey(name: "sourceToolAssistantUUID", fromJson: _stringOrNull) required String? sourceToolAssistantUuid,

    /// The conversation's newest record, on a `last-prompt` record.
    @JsonKey(fromJson: _stringOrNull) required String? leafUuid,

    /// The uuid of the stdin message a record answers to. The CLI stamps it on
    /// a turn the host submitted, never on a record it writes on its own.
    @JsonKey(fromJson: _stringOrNull) required String? turnAttributionKey,

    /// The uuids of the prompts the CLI joined into this one, oldest first. They
    /// have no record of their own; this record's [uuid] is the last prompt's.
    @JsonKey(fromJson: _stringList) required List<String> mergedSendUuids,

    /// How the writing CLI ran: `sdk-cli` in SDK mode, `cli` in the terminal UI.
    @JsonKey(fromJson: _stringOrNull) required String? entrypoint,
    @JsonKey(fromJson: _boolOrNull) required bool? isMeta,
    @JsonKey(fromJson: _boolOrNull) required bool? isVisibleInTranscriptOnly,

    /// Marks the continuation summary the CLI injects after a compaction.
    @JsonKey(fromJson: _boolOrNull) required bool? isCompactSummary,
    @JsonKey(fromJson: _boolOrNull) required bool? isApiErrorMessage,
    @JsonKey(fromJson: _intOrNull) required int? apiErrorStatus,
    @JsonKey(fromJson: _stringOrNull) required String? effort,
    @JsonKey(fromJson: _messageOrNull) required ClaudeTranscriptMessageDto? message,

    /// The typed result persisted beside a `user` record's tool result.
    @JsonKey(fromJson: ClaudeToolUseResult.parse) required ClaudeToolUseResult toolUseResult,

    /// Host-stamped provenance, independent of the record's `user` role.
    /// Unknown provenance never promotes ordinary user input to automation.
    @JsonKey(name: "origin", fromJson: _originKind) required ClaudeMessageOriginKind originKind,

    /// `host_synthetic` on the record of a message sent with `isSynthetic`.
    @JsonKey(fromJson: _stringOrNull) required String? turnOrigin,

    /// The payload of an `attachment` record.
    @JsonKey(fromJson: _attachmentOrNull) required ClaudeTranscriptAttachmentDto? attachment,

    /// Distinguishes `system` records, such as `compact_boundary`.
    @JsonKey(fromJson: _stringOrNull) required String? subtype,

    /// The details of a `compact_boundary` record.
    @JsonKey(fromJson: _compactMetadataOrNull) required ClaudeCompactMetadata? compactMetadata,
  }) = _ClaudeTranscriptRecordDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeTranscriptRecordDtoFromJson(json);
}

/// The payload of an `attachment` record. Only the fields of a
/// `queued_command`, a command Claude queued while a turn was running, are
/// modelled.
@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class ClaudeTranscriptAttachmentDto with _$ClaudeTranscriptAttachmentDto {
  const factory({
    @JsonKey(fromJson: _stringOrNull) required String? type,

    /// The queued content: a string or content blocks, like a user message's.
    required Object? prompt,
    @JsonKey(fromJson: _stringOrNull) required String? commandMode,

    /// The id the live stream gave the command; older CLIs omit it.
    @JsonKey(name: "source_uuid", fromJson: _stringOrNull) required String? sourceUuid,
    @JsonKey(fromJson: _boolOrNull) required bool? isMeta,
    @JsonKey(name: "origin", fromJson: _originKind) required ClaudeMessageOriginKind originKind,
  }) = _ClaudeTranscriptAttachmentDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeTranscriptAttachmentDtoFromJson(json);
}

/// The nested Anthropic message persisted by `user` and `assistant` records.
@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class ClaudeTranscriptMessageDto with _$ClaudeTranscriptMessageDto {
  const factory({
    @JsonKey(fromJson: _stringOrNull) required String? id,
    @JsonKey(fromJson: _stringOrNull) required String? model,
    required Object? content,
  }) = _ClaudeTranscriptMessageDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeTranscriptMessageDtoFromJson(json);
}

String? _stringOrNull(Object? value) => value is String ? value : null;

List<String> _stringList(Object? value) => value is List ? value.whereType<String>().toList(growable: false) : const [];

bool? _boolOrNull(Object? value) => value is bool ? value : null;

int? _intOrNull(Object? value) => value is num ? value.toInt() : null;

ClaudeMessageOriginKind _originKind(Object? value) =>
    ClaudeMessageOriginKind.parse(kind: value is Map ? value["kind"] : null);

ClaudeTranscriptMessageDto? _messageOrNull(Object? value) =>
    value is Map ? ClaudeTranscriptMessageDto.fromJson(value.cast<String, dynamic>()) : null;

ClaudeTranscriptAttachmentDto? _attachmentOrNull(Object? value) =>
    value is Map ? ClaudeTranscriptAttachmentDto.fromJson(value.cast<String, dynamic>()) : null;

ClaudeCompactMetadata? _compactMetadataOrNull(Object? value) => ClaudeCompactMetadata.fromJsonOrNull(json: value);

DateTime? _timestampOrNull(Object? value) => value is String ? DateTime.tryParse(value)?.toUtc() : null;
