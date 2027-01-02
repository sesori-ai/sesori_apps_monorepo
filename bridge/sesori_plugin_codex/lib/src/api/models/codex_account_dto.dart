import "package:freezed_annotation/freezed_annotation.dart";

part "codex_account_dto.freezed.dart";
part "codex_account_dto.g.dart";

enum CodexAccountLoginType() {
  @JsonValue("chatgptDeviceCode")
  chatgptDeviceCode,
  @JsonValue("chatgpt")
  chatgpt,
}

enum CodexAccountLoginCancelStatus() {
  @JsonValue("canceled")
  canceled,
  @JsonValue("notFound")
  notFound,
  unknown,
}

@Freezed(fromJson: false, toJson: true)
sealed class CodexDeviceLoginStartParamsDto with _$CodexDeviceLoginStartParamsDto {
  const factory({
    required CodexAccountLoginType type,
  }) = _CodexDeviceLoginStartParamsDto;
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexDeviceLoginStartResponseDto with _$CodexDeviceLoginStartResponseDto {
  const factory({
    required CodexAccountLoginType type,
    required String loginId,
    required String verificationUrl,
    required String userCode,
  }) = _CodexDeviceLoginStartResponseDto;

  factory fromJson(
    Map<String, dynamic> json,
  ) => _$CodexDeviceLoginStartResponseDtoFromJson(json);
}

/// When [useHostedLoginSuccessPage] is false, Codex ends on its own local page.
/// Codex before 0.144.0 doesn't know the field and always does.
@Freezed(fromJson: false, toJson: true)
sealed class CodexBrowserLoginStartParamsDto with _$CodexBrowserLoginStartParamsDto {
  const factory({
    required CodexAccountLoginType type,
    required bool useHostedLoginSuccessPage,
  }) = _CodexBrowserLoginStartParamsDto;
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexBrowserLoginStartResponseDto with _$CodexBrowserLoginStartResponseDto {
  const factory({
    required CodexAccountLoginType type,
    required String loginId,
    required String authUrl,
  }) = _CodexBrowserLoginStartResponseDto;

  factory fromJson(
    Map<String, dynamic> json,
  ) => _$CodexBrowserLoginStartResponseDtoFromJson(json);
}

@Freezed(fromJson: false, toJson: true)
sealed class CodexAccountLoginCancelParamsDto with _$CodexAccountLoginCancelParamsDto {
  const factory({
    required String loginId,
  }) = _CodexAccountLoginCancelParamsDto;
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexAccountLoginCancelResponseDto with _$CodexAccountLoginCancelResponseDto {
  const factory({
    @JsonKey(unknownEnumValue: CodexAccountLoginCancelStatus.unknown) required CodexAccountLoginCancelStatus status,
  }) = _CodexAccountLoginCancelResponseDto;

  factory fromJson(
    Map<String, dynamic> json,
  ) => _$CodexAccountLoginCancelResponseDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexAccountLoginCompletedNotificationDto with _$CodexAccountLoginCompletedNotificationDto {
  const factory({
    required String? loginId,
    required bool success,
    required String? error,
  }) = _CodexAccountLoginCompletedNotificationDto;

  factory fromJson(
    Map<String, dynamic> json,
  ) => _$CodexAccountLoginCompletedNotificationDtoFromJson(json);
}

/// `account/read`. [account] is null when the home has no login.
@Freezed(fromJson: true, toJson: false)
sealed class CodexAccountReadResponseDto with _$CodexAccountReadResponseDto {
  const factory({
    required CodexAccountDto? account,
  }) = _CodexAccountReadResponseDto;

  factory fromJson(
    Map<String, dynamic> json,
  ) => _$CodexAccountReadResponseDtoFromJson(json);
}

/// The signed-in account. Only a ChatGPT login carries an [email].
@Freezed(fromJson: true, toJson: false)
sealed class CodexAccountDto with _$CodexAccountDto {
  const factory({
    required String? email,
  }) = _CodexAccountDto;

  factory fromJson(
    Map<String, dynamic> json,
  ) => _$CodexAccountDtoFromJson(json);
}
