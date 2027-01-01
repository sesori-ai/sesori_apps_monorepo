// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_deletion.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AccountDeletionBrowserResponse _$AccountDeletionBrowserResponseFromJson(
  Map json,
) => _AccountDeletionBrowserResponse(
  authUrl: json['authUrl'] as String,
  expiresIn: (json['expiresIn'] as num).toInt(),
);

AccountDeletionBrowserPending _$AccountDeletionBrowserPendingFromJson(
  Map json,
) => AccountDeletionBrowserPending($type: json['status'] as String?);

AccountDeletionBrowserComplete _$AccountDeletionBrowserCompleteFromJson(
  Map json,
) => AccountDeletionBrowserComplete(
  deletionPass: json['deletionPass'] as String,
  $type: json['status'] as String?,
);

AccountDeletionBrowserDifferentAccount _$AccountDeletionBrowserDifferentAccountFromJson(Map json) =>
    AccountDeletionBrowserDifferentAccount($type: json['status'] as String?);

AccountDeletionBrowserDenied _$AccountDeletionBrowserDeniedFromJson(Map json) =>
    AccountDeletionBrowserDenied($type: json['status'] as String?);

AccountDeletionBrowserExpired _$AccountDeletionBrowserExpiredFromJson(
  Map json,
) => AccountDeletionBrowserExpired($type: json['status'] as String?);

AccountDeletionBrowserError _$AccountDeletionBrowserErrorFromJson(Map json) =>
    AccountDeletionBrowserError($type: json['status'] as String?);

Map<String, dynamic> _$AccountDeletionAppleRequestToJson(
  _AccountDeletionAppleRequest instance,
) => <String, dynamic>{
  'idToken': instance.idToken,
  'nonce': instance.nonce,
  'authorizationCode': ?instance.authorizationCode,
};

Map<String, dynamic> _$AccountDeletionPasswordRequestToJson(
  _AccountDeletionPasswordRequest instance,
) => <String, dynamic>{'password': instance.password};

_AccountDeletionPassResponse _$AccountDeletionPassResponseFromJson(Map json) =>
    _AccountDeletionPassResponse(deletionPass: json['deletionPass'] as String);

Map<String, dynamic> _$DeleteAccountRequestToJson(
  _DeleteAccountRequest instance,
) => <String, dynamic>{'deletionPass': instance.deletionPass};

_DeleteAccountResponse _$DeleteAccountResponseFromJson(Map json) => _DeleteAccountResponse(
  appleAccess: $enumDecode(
    _$AppleAccessEnumMap,
    json['appleAccess'],
    unknownValue: AppleAccess.unknown,
  ),
);

const _$AppleAccessEnumMap = {
  AppleAccess.removed: 'removed',
  AppleAccess.notRemoved: 'not_removed',
  AppleAccess.notApplicable: 'not_applicable',
  AppleAccess.unknown: 'unknown',
};

_AccountDeletionErrorResponse _$AccountDeletionErrorResponseFromJson(
  Map json,
) => _AccountDeletionErrorResponse(
  error: $enumDecode(
    _$AccountDeletionErrorCodeEnumMap,
    json['error'],
    unknownValue: AccountDeletionErrorCode.unknown,
  ),
);

const _$AccountDeletionErrorCodeEnumMap = {
  AccountDeletionErrorCode.differentAccount: 'different_account',
  AccountDeletionErrorCode.proofRejected: 'proof_rejected',
  AccountDeletionErrorCode.deletionPassInvalid: 'deletion_pass_invalid',
  AccountDeletionErrorCode.unknown: 'unknown',
};
