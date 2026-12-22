import "package:freezed_annotation/freezed_annotation.dart";

part "hermes_gateway_dto.freezed.dart";
part "hermes_gateway_dto.g.dart";

/// The `state` of `hermes gateway attach --json`.
enum HermesGatewayState() {
  ready,
  incompatible,
  draining,
  inaccessible,
  conflict,
  starting,
  absent,
  unrecognized,
}

/// A session's `execution_state` on the gateway.
enum HermesExecutionState() {
  idle,
  running,
  waiting,
  unknown,
  terminal,
  unrecognized,
}

/// A listed session's `status`. Only `idle` runs no turn.
enum HermesActiveSessionStatus() {
  idle,
  starting,
  working,

  /// The turn waits for an answer from the user.
  waiting,
  unrecognized,
}

enum HermesGatewayEventType() {
  @JsonValue("session.info")
  sessionInfo,

  /// The connection fell behind and gets no more events of its session, though
  /// it stays open.
  @JsonValue("session.replay_gap")
  sessionReplayGap,
  unrecognized,
}

/// Why the gateway refused a request, as far as a stop has to tell.
enum HermesRefusalReason(final String? _wireName) {
  notFound("not_found"),
  staleGeneration("stale_generation"),
  unrecognized(null);

  static HermesRefusalReason parse({required String? reason}) =>
      values.firstWhere((value) => value._wireName == reason, orElse: () => unrecognized);
}

/// Reply of `hermes gateway attach --json`. [url] and [protocols] carry the
/// gateway's address and a login ticket, so this type prints none of its fields.
@Freezed(toStringOverride: false)
sealed class HermesGatewayAttachDto with _$HermesGatewayAttachDto {
  const factory({
    @JsonKey(unknownEnumValue: HermesGatewayState.unrecognized) required HermesGatewayState state,
    required String? url,
    required List<String>? protocols,
  }) = _HermesGatewayAttachDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesGatewayAttachDtoFromJson(json);
}

/// One JSON-RPC frame. Results carry transcripts, so it prints none of its fields.
@Freezed(toStringOverride: false)
sealed class HermesGatewayFrameDto with _$HermesGatewayFrameDto {
  const factory({
    required String? id,
    required Map<String, dynamic>? result,
    required HermesGatewayErrorDto? error,

    /// Of an event. A session's requests to its clients carry others.
    required HermesGatewayEventDto? params,
  }) = _HermesGatewayFrameDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesGatewayFrameDtoFromJson(json);
}

/// [payload] may carry a transcript, so it prints none of its fields.
@Freezed(toStringOverride: false)
sealed class HermesGatewayEventDto with _$HermesGatewayEventDto {
  const factory({
    @JsonKey(unknownEnumValue: HermesGatewayEventType.unrecognized) required HermesGatewayEventType? type,

    /// Its shape depends on [type]; a [HermesSessionInfoDto] for `session.info`.
    required Object? payload,
  }) = _HermesGatewayEventDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesGatewayEventDtoFromJson(json);
}

/// The part of a `session.info` event that tells a turn's end. Some events of
/// this type only carry other fields.
@freezed
sealed class HermesSessionInfoDto with _$HermesSessionInfoDto {
  const factory({
    required bool? running,
    @JsonKey(name: "execution_generation") required int? executionGeneration,
  }) = _HermesSessionInfoDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesSessionInfoDtoFromJson(json);
}

/// The answer to `session.active_list`.
@freezed
sealed class HermesActiveSessionsDto with _$HermesActiveSessionsDto {
  const factory({required List<HermesActiveSessionDto> sessions}) = _HermesActiveSessionsDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesActiveSessionsDtoFromJson(json);
}

@freezed
sealed class HermesActiveSessionDto with _$HermesActiveSessionDto {
  const factory({
    required String id,
    @JsonKey(unknownEnumValue: HermesActiveSessionStatus.unrecognized) required HermesActiveSessionStatus status,
  }) = _HermesActiveSessionDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesActiveSessionDtoFromJson(json);
}

@freezed
sealed class HermesGatewayErrorDto with _$HermesGatewayErrorDto {
  const factory({required int code, required HermesGatewayErrorDataDto? data}) = _HermesGatewayErrorDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesGatewayErrorDtoFromJson(json);
}

@freezed
sealed class HermesGatewayErrorDataDto with _$HermesGatewayErrorDataDto {
  const factory({required String? reason}) = _HermesGatewayErrorDataDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesGatewayErrorDataDtoFromJson(json);
}

/// The part of a `session.resume` snapshot that following or stopping a turn needs.
@freezed
sealed class HermesGatewaySessionDto with _$HermesGatewaySessionDto {
  const factory({
    @JsonKey(name: "session_id") required String sessionId,
    @JsonKey(name: "subscription_id") required String subscriptionId,
    required bool running,
    @JsonKey(name: "execution_generation") required int executionGeneration,

    /// Null on a gateway that predates `hold_queue`, which must not be sent it.
    @JsonKey(name: "queue_held") required bool? queueHeld,
  }) = _HermesGatewaySessionDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesGatewaySessionDtoFromJson(json);
}

/// The answer to `session.interrupt`.
@freezed
sealed class HermesGatewayInterruptDto with _$HermesGatewayInterruptDto {
  const factory({
    @JsonKey(name: "execution_state", unknownEnumValue: HermesExecutionState.unrecognized)
    required HermesExecutionState executionState,
  }) = _HermesGatewayInterruptDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesGatewayInterruptDtoFromJson(json);
}
