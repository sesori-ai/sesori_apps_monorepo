import "package:freezed_annotation/freezed_annotation.dart";

part "record_first_session_request.freezed.dart";
part "record_first_session_request.g.dart";

/// The body of the auth server's `POST /sessions/first-session`, which records
/// the account's first-session activation milestone.
@Freezed(fromJson: false, toJson: true)
sealed class RecordFirstSessionRequest with _$RecordFirstSessionRequest {
  const factory({
    /// Attributes the first session to this computer. Null before the bridge
    /// has registered.
    required String? bridgeId,
  }) = _RecordFirstSessionRequest;
}
