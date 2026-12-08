import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriMessageDirection;

part "sesori_message.freezed.dart";
part "sesori_message.g.dart";

/// One message between a profile's orchestrator and one of its agents, kept
/// with the agent's session.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriMessage with _$SesoriMessage {
  const factory({
    required String id,
    required SesoriMessageDirection direction,
    required String text,
    required DateTime createdAt,

    /// When its notice reached the recipient; null while it waits in the
    /// outbox.
    required DateTime? sentAt,
  }) = _SesoriMessage;

  factory fromJson(Map<String, dynamic> json) => _$SesoriMessageFromJson(json);
}
