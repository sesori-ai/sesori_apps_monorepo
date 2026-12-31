// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'file_preview.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FilePreviewRequest _$FilePreviewRequestFromJson(Map json) =>
    _FilePreviewRequest(
      path: json['path'] as String,
      acceptsPdf: json['acceptsPdf'] as bool? ?? false,
      acceptsVideo: json['acceptsVideo'] as bool? ?? false,
    );

Map<String, dynamic> _$FilePreviewRequestToJson(_FilePreviewRequest instance) =>
    <String, dynamic>{
      'path': instance.path,
      'acceptsPdf': instance.acceptsPdf,
      'acceptsVideo': instance.acceptsVideo,
    };

FilePreviewText _$FilePreviewTextFromJson(Map json) => FilePreviewText(
  content: json['content'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$FilePreviewTextToJson(FilePreviewText instance) =>
    <String, dynamic>{'content': instance.content, 'type': instance.$type};

FilePreviewImage _$FilePreviewImageFromJson(Map json) => FilePreviewImage(
  mime: json['mime'] as String,
  base64: json['base64'] as String,
  byteLength: (json['byteLength'] as num).toInt(),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$FilePreviewImageToJson(FilePreviewImage instance) =>
    <String, dynamic>{
      'mime': instance.mime,
      'base64': instance.base64,
      'byteLength': instance.byteLength,
      'type': instance.$type,
    };

FilePreviewPdf _$FilePreviewPdfFromJson(Map json) => FilePreviewPdf(
  base64: json['base64'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$FilePreviewPdfToJson(FilePreviewPdf instance) =>
    <String, dynamic>{'base64': instance.base64, 'type': instance.$type};

FilePreviewVideo _$FilePreviewVideoFromJson(Map json) => FilePreviewVideo(
  base64: json['base64'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$FilePreviewVideoToJson(FilePreviewVideo instance) =>
    <String, dynamic>{'base64': instance.base64, 'type': instance.$type};

FilePreviewMissing _$FilePreviewMissingFromJson(Map json) =>
    FilePreviewMissing($type: json['type'] as String?);

Map<String, dynamic> _$FilePreviewMissingToJson(FilePreviewMissing instance) =>
    <String, dynamic>{'type': instance.$type};

FilePreviewTooLarge _$FilePreviewTooLargeFromJson(Map json) =>
    FilePreviewTooLarge(
      byteLength: (json['byteLength'] as num?)?.toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$FilePreviewTooLargeToJson(
  FilePreviewTooLarge instance,
) => <String, dynamic>{
  'byteLength': ?instance.byteLength,
  'type': instance.$type,
};

FilePreviewUnsupported _$FilePreviewUnsupportedFromJson(Map json) =>
    FilePreviewUnsupported($type: json['type'] as String?);

Map<String, dynamic> _$FilePreviewUnsupportedToJson(
  FilePreviewUnsupported instance,
) => <String, dynamic>{'type': instance.$type};

FilePreviewDenied _$FilePreviewDeniedFromJson(Map json) =>
    FilePreviewDenied($type: json['type'] as String?);

Map<String, dynamic> _$FilePreviewDeniedToJson(FilePreviewDenied instance) =>
    <String, dynamic>{'type': instance.$type};

_FilePartRequest _$FilePartRequestFromJson(Map json) => _FilePartRequest(
  path: json['path'] as String,
  part: (json['part'] as num).toInt(),
);

Map<String, dynamic> _$FilePartRequestToJson(_FilePartRequest instance) =>
    <String, dynamic>{'path': instance.path, 'part': instance.part};

FilePartContent _$FilePartContentFromJson(Map json) => FilePartContent(
  base64: json['base64'] as String,
  byteLength: (json['byteLength'] as num).toInt(),
  changeMark: json['changeMark'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$FilePartContentToJson(FilePartContent instance) =>
    <String, dynamic>{
      'base64': instance.base64,
      'byteLength': instance.byteLength,
      'changeMark': instance.changeMark,
      'type': instance.$type,
    };

FilePartWithinLimit _$FilePartWithinLimitFromJson(Map json) =>
    FilePartWithinLimit($type: json['type'] as String?);

Map<String, dynamic> _$FilePartWithinLimitToJson(
  FilePartWithinLimit instance,
) => <String, dynamic>{'type': instance.$type};

FilePartMissing _$FilePartMissingFromJson(Map json) =>
    FilePartMissing($type: json['type'] as String?);

Map<String, dynamic> _$FilePartMissingToJson(FilePartMissing instance) =>
    <String, dynamic>{'type': instance.$type};

FilePartUnsupported _$FilePartUnsupportedFromJson(Map json) =>
    FilePartUnsupported($type: json['type'] as String?);

Map<String, dynamic> _$FilePartUnsupportedToJson(
  FilePartUnsupported instance,
) => <String, dynamic>{'type': instance.$type};

FilePartDenied _$FilePartDeniedFromJson(Map json) =>
    FilePartDenied($type: json['type'] as String?);

Map<String, dynamic> _$FilePartDeniedToJson(FilePartDenied instance) =>
    <String, dynamic>{'type': instance.$type};
