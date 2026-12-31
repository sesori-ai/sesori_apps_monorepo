// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'issue_report_submit_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_IssueReportSubmitRequest _$IssueReportSubmitRequestFromJson(Map json) =>
    _IssueReportSubmitRequest(
      submissionId: json['submissionId'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      source: $enumDecode(_$IssueReportSourceEnumMap, json['source']),
      platform: $enumDecode(_$DevicePlatformEnumMap, json['platform']),
      contactAllowed: json['contactAllowed'] as bool,
      contactEmail: json['contactEmail'] as String?,
      versions: json['versions'] == null
          ? null
          : IssueReportVersionsAttachment.fromJson(
              Map<String, dynamic>.from(json['versions'] as Map),
            ),
      excerpt: json['excerpt'] as String?,
    );

Map<String, dynamic> _$IssueReportSubmitRequestToJson(
  _IssueReportSubmitRequest instance,
) => <String, dynamic>{
  'submissionId': instance.submissionId,
  'title': instance.title,
  'description': instance.description,
  'source': _$IssueReportSourceEnumMap[instance.source]!,
  'platform': _$DevicePlatformEnumMap[instance.platform]!,
  'contactAllowed': instance.contactAllowed,
  'contactEmail': ?instance.contactEmail,
  'versions': ?instance.versions?.toJson(),
  'excerpt': ?instance.excerpt,
};

const _$IssueReportSourceEnumMap = {
  IssueReportSource.settings: 'settings',
  IssueReportSource.agent: 'agent',
};

const _$DevicePlatformEnumMap = {
  DevicePlatform.ios: 'ios',
  DevicePlatform.android: 'android',
  DevicePlatform.macos: 'macos',
  DevicePlatform.windows: 'windows',
  DevicePlatform.linux: 'linux',
};

_IssueReportVersionsAttachment _$IssueReportVersionsAttachmentFromJson(
  Map json,
) => _IssueReportVersionsAttachment(
  appVersion: json['appVersion'] as String,
  os: json['os'] as String,
  bridgeVersion: json['bridgeVersion'] as String?,
  harness: json['harness'] as String?,
  harnessVersion: json['harnessVersion'] as String?,
);

Map<String, dynamic> _$IssueReportVersionsAttachmentToJson(
  _IssueReportVersionsAttachment instance,
) => <String, dynamic>{
  'appVersion': instance.appVersion,
  'os': instance.os,
  'bridgeVersion': ?instance.bridgeVersion,
  'harness': ?instance.harness,
  'harnessVersion': ?instance.harnessVersion,
};

_IssueReportSubmitResponse _$IssueReportSubmitResponseFromJson(Map json) =>
    _IssueReportSubmitResponse(duplicate: json['duplicate'] as bool);
