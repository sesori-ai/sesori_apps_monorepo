// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'host_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HostUpdateIdle _$HostUpdateIdleFromJson(Map json) =>
    HostUpdateIdle($type: json['status'] as String?);

Map<String, dynamic> _$HostUpdateIdleToJson(HostUpdateIdle instance) =>
    <String, dynamic>{'status': instance.$type};

HostUpdateChecking _$HostUpdateCheckingFromJson(Map json) =>
    HostUpdateChecking($type: json['status'] as String?);

Map<String, dynamic> _$HostUpdateCheckingToJson(HostUpdateChecking instance) =>
    <String, dynamic>{'status': instance.$type};

HostUpdateUpToDate _$HostUpdateUpToDateFromJson(Map json) =>
    HostUpdateUpToDate($type: json['status'] as String?);

Map<String, dynamic> _$HostUpdateUpToDateToJson(HostUpdateUpToDate instance) =>
    <String, dynamic>{'status': instance.$type};

HostUpdateInstalled _$HostUpdateInstalledFromJson(Map json) =>
    HostUpdateInstalled(
      version: json['version'] as String,
      restartable: json['restartable'] as bool? ?? false,
      $type: json['status'] as String?,
    );

Map<String, dynamic> _$HostUpdateInstalledToJson(
  HostUpdateInstalled instance,
) => <String, dynamic>{
  'version': instance.version,
  'restartable': instance.restartable,
  'status': instance.$type,
};

HostUpdateSystemManaged _$HostUpdateSystemManagedFromJson(Map json) =>
    HostUpdateSystemManaged($type: json['status'] as String?);

Map<String, dynamic> _$HostUpdateSystemManagedToJson(
  HostUpdateSystemManaged instance,
) => <String, dynamic>{'status': instance.$type};

HostUpdateCannotUpdate _$HostUpdateCannotUpdateFromJson(Map json) =>
    HostUpdateCannotUpdate(
      reason: $enumDecode(
        _$HostUpdateBlockerEnumMap,
        json['reason'],
        unknownValue: HostUpdateBlocker.unknown,
      ),
      $type: json['status'] as String?,
    );

Map<String, dynamic> _$HostUpdateCannotUpdateToJson(
  HostUpdateCannotUpdate instance,
) => <String, dynamic>{
  'reason': _$HostUpdateBlockerEnumMap[instance.reason]!,
  'status': instance.$type,
};

const _$HostUpdateBlockerEnumMap = {
  HostUpdateBlocker.developmentBuild: 'development_build',
  HostUpdateBlocker.notManagedInstall: 'not_managed_install',
  HostUpdateBlocker.npmPackagePayload: 'npm_package_payload',
  HostUpdateBlocker.unknown: 'unknown',
};

HostUpdateNeedsActionOnComputer _$HostUpdateNeedsActionOnComputerFromJson(
  Map json,
) => HostUpdateNeedsActionOnComputer($type: json['status'] as String?);

Map<String, dynamic> _$HostUpdateNeedsActionOnComputerToJson(
  HostUpdateNeedsActionOnComputer instance,
) => <String, dynamic>{'status': instance.$type};

HostUpdateFailed _$HostUpdateFailedFromJson(Map json) => HostUpdateFailed(
  detail: json['detail'] as String,
  $type: json['status'] as String?,
);

Map<String, dynamic> _$HostUpdateFailedToJson(HostUpdateFailed instance) =>
    <String, dynamic>{'detail': instance.detail, 'status': instance.$type};

HostUpdateUnknown _$HostUpdateUnknownFromJson(Map json) =>
    HostUpdateUnknown($type: json['status'] as String?);

Map<String, dynamic> _$HostUpdateUnknownToJson(HostUpdateUnknown instance) =>
    <String, dynamic>{'status': instance.$type};
