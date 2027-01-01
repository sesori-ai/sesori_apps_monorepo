// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'desktop_link_email_api.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DesktopLinkEmailApiResponse _$DesktopLinkEmailApiResponseFromJson(Map json) =>
    _DesktopLinkEmailApiResponse(email: json['email'] as String);

_DesktopLinkEmailApiError _$DesktopLinkEmailApiErrorFromJson(Map json) =>
    _DesktopLinkEmailApiError(
      error: $enumDecode(
        _$DesktopLinkEmailApiErrorKindEnumMap,
        json['error'],
        unknownValue: DesktopLinkEmailApiErrorKind.unknown,
      ),
    );

const _$DesktopLinkEmailApiErrorKindEnumMap = {
  DesktopLinkEmailApiErrorKind.accountEmailMissing: 'account_email_missing',
  DesktopLinkEmailApiErrorKind.quotaExceeded: 'quota_exceeded',
  DesktopLinkEmailApiErrorKind.badGateway: 'bad_gateway',
  DesktopLinkEmailApiErrorKind.unknown: 'unknown',
};
