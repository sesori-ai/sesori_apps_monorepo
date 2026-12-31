// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'file_preview.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FilePreviewRequest {

 String get path; bool get acceptsPdf; bool get acceptsVideo;
/// Create a copy of FilePreviewRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePreviewRequestCopyWith<FilePreviewRequest> get copyWith => _$FilePreviewRequestCopyWithImpl<FilePreviewRequest>(this as FilePreviewRequest, _$identity);

  /// Serializes this FilePreviewRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FilePreviewRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewRequest&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.acceptsPdf, _this.acceptsPdf) || other.acceptsPdf == _this.acceptsPdf)&&(identical(other.acceptsVideo, _this.acceptsVideo) || other.acceptsVideo == _this.acceptsVideo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FilePreviewRequest;
  return Object.hash(runtimeType,_this.path,_this.acceptsPdf,_this.acceptsVideo);
}

@override
String toString() {
  final _this = this as FilePreviewRequest;
  return 'FilePreviewRequest(path: ${_this.path}, acceptsPdf: ${_this.acceptsPdf}, acceptsVideo: ${_this.acceptsVideo})';
}


}

/// @nodoc
abstract mixin class $FilePreviewRequestCopyWith<$Res>  {
  factory $FilePreviewRequestCopyWith(FilePreviewRequest value, $Res Function(FilePreviewRequest) _then) = _$FilePreviewRequestCopyWithImpl;
@useResult
$Res call({
 String path, bool acceptsPdf, bool acceptsVideo
});




}
/// @nodoc
class _$FilePreviewRequestCopyWithImpl<$Res>
    implements $FilePreviewRequestCopyWith<$Res> {
  _$FilePreviewRequestCopyWithImpl(this._self, this._then);

  final FilePreviewRequest _self;
  final $Res Function(FilePreviewRequest) _then;

/// Create a copy of FilePreviewRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? path = null,Object? acceptsPdf = null,Object? acceptsVideo = null,}) {
  return _then(FilePreviewRequest(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,acceptsPdf: null == acceptsPdf ? _self.acceptsPdf : acceptsPdf // ignore: cast_nullable_to_non_nullable
as bool,acceptsVideo: null == acceptsVideo ? _self.acceptsVideo : acceptsVideo // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _FilePreviewRequest implements FilePreviewRequest {
  const _FilePreviewRequest({required this.path, this.acceptsPdf = false, this.acceptsVideo = false});
  factory _FilePreviewRequest.fromJson(Map<String, dynamic> json) => _$FilePreviewRequestFromJson(json);

@override final  String path;
@override@JsonKey() final  bool acceptsPdf;
@override@JsonKey() final  bool acceptsVideo;

/// Create a copy of FilePreviewRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FilePreviewRequestCopyWith<_FilePreviewRequest> get copyWith => __$FilePreviewRequestCopyWithImpl<_FilePreviewRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePreviewRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FilePreviewRequest&&(identical(other.path, path) || other.path == path)&&(identical(other.acceptsPdf, acceptsPdf) || other.acceptsPdf == acceptsPdf)&&(identical(other.acceptsVideo, acceptsVideo) || other.acceptsVideo == acceptsVideo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,path,acceptsPdf,acceptsVideo);
}

@override
String toString() {
    return 'FilePreviewRequest(path: $path, acceptsPdf: $acceptsPdf, acceptsVideo: $acceptsVideo)';
}


}

/// @nodoc
abstract mixin class _$FilePreviewRequestCopyWith<$Res> implements $FilePreviewRequestCopyWith<$Res> {
  factory _$FilePreviewRequestCopyWith(_FilePreviewRequest value, $Res Function(_FilePreviewRequest) _then) = __$FilePreviewRequestCopyWithImpl;
@override @useResult
$Res call({
 String path, bool acceptsPdf, bool acceptsVideo
});




}
/// @nodoc
class __$FilePreviewRequestCopyWithImpl<$Res>
    implements _$FilePreviewRequestCopyWith<$Res> {
  __$FilePreviewRequestCopyWithImpl(this._self, this._then);

  final _FilePreviewRequest _self;
  final $Res Function(_FilePreviewRequest) _then;

/// Create a copy of FilePreviewRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? path = null,Object? acceptsPdf = null,Object? acceptsVideo = null,}) {
  return _then(_FilePreviewRequest(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,acceptsPdf: null == acceptsPdf ? _self.acceptsPdf : acceptsPdf // ignore: cast_nullable_to_non_nullable
as bool,acceptsVideo: null == acceptsVideo ? _self.acceptsVideo : acceptsVideo // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

FilePreviewResponse _$FilePreviewResponseFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'text':
          return FilePreviewText.fromJson(
            json
          );
                case 'image':
          return FilePreviewImage.fromJson(
            json
          );
                case 'pdf':
          return FilePreviewPdf.fromJson(
            json
          );
                case 'video':
          return FilePreviewVideo.fromJson(
            json
          );
                case 'missing':
          return FilePreviewMissing.fromJson(
            json
          );
                case 'too_large':
          return FilePreviewTooLarge.fromJson(
            json
          );
                case 'unsupported':
          return FilePreviewUnsupported.fromJson(
            json
          );
                case 'denied':
          return FilePreviewDenied.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'FilePreviewResponse',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$FilePreviewResponse {



  /// Serializes this FilePreviewResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewResponse);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePreviewResponse()';
}


}

/// @nodoc
class $FilePreviewResponseCopyWith<$Res>  {
$FilePreviewResponseCopyWith(FilePreviewResponse _, $Res Function(FilePreviewResponse) __);
}



/// @nodoc
@JsonSerializable()

class FilePreviewText implements FilePreviewResponse {
  const FilePreviewText({required this.content,  String? $type}): $type = $type ?? 'text';
  factory FilePreviewText.fromJson(Map<String, dynamic> json) => _$FilePreviewTextFromJson(json);

 final  String content;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePreviewTextCopyWith<FilePreviewText> get copyWith => _$FilePreviewTextCopyWithImpl<FilePreviewText>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePreviewTextToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewText&&(identical(other.content, content) || other.content == content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,content);
}

@override
String toString() {
    return 'FilePreviewResponse.text(content: $content)';
}


}

/// @nodoc
abstract mixin class $FilePreviewTextCopyWith<$Res> implements $FilePreviewResponseCopyWith<$Res> {
  factory $FilePreviewTextCopyWith(FilePreviewText value, $Res Function(FilePreviewText) _then) = _$FilePreviewTextCopyWithImpl;
@useResult
$Res call({
 String content
});




}
/// @nodoc
class _$FilePreviewTextCopyWithImpl<$Res>
    implements $FilePreviewTextCopyWith<$Res> {
  _$FilePreviewTextCopyWithImpl(this._self, this._then);

  final FilePreviewText _self;
  final $Res Function(FilePreviewText) _then;

/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? content = null,}) {
  return _then(FilePreviewText(
content: null == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class FilePreviewImage implements FilePreviewResponse {
  const FilePreviewImage({required this.mime, required this.base64, required this.byteLength,  String? $type}): $type = $type ?? 'image';
  factory FilePreviewImage.fromJson(Map<String, dynamic> json) => _$FilePreviewImageFromJson(json);

 final  String mime;
 final  String base64;
 final  int byteLength;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePreviewImageCopyWith<FilePreviewImage> get copyWith => _$FilePreviewImageCopyWithImpl<FilePreviewImage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePreviewImageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewImage&&(identical(other.mime, mime) || other.mime == mime)&&(identical(other.base64, base64) || other.base64 == base64)&&(identical(other.byteLength, byteLength) || other.byteLength == byteLength));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mime,base64,byteLength);
}

@override
String toString() {
    return 'FilePreviewResponse.image(mime: $mime, base64: $base64, byteLength: $byteLength)';
}


}

/// @nodoc
abstract mixin class $FilePreviewImageCopyWith<$Res> implements $FilePreviewResponseCopyWith<$Res> {
  factory $FilePreviewImageCopyWith(FilePreviewImage value, $Res Function(FilePreviewImage) _then) = _$FilePreviewImageCopyWithImpl;
@useResult
$Res call({
 String mime, String base64, int byteLength
});




}
/// @nodoc
class _$FilePreviewImageCopyWithImpl<$Res>
    implements $FilePreviewImageCopyWith<$Res> {
  _$FilePreviewImageCopyWithImpl(this._self, this._then);

  final FilePreviewImage _self;
  final $Res Function(FilePreviewImage) _then;

/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? mime = null,Object? base64 = null,Object? byteLength = null,}) {
  return _then(FilePreviewImage(
mime: null == mime ? _self.mime : mime // ignore: cast_nullable_to_non_nullable
as String,base64: null == base64 ? _self.base64 : base64 // ignore: cast_nullable_to_non_nullable
as String,byteLength: null == byteLength ? _self.byteLength : byteLength // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class FilePreviewPdf implements FilePreviewResponse {
  const FilePreviewPdf({required this.base64,  String? $type}): $type = $type ?? 'pdf';
  factory FilePreviewPdf.fromJson(Map<String, dynamic> json) => _$FilePreviewPdfFromJson(json);

 final  String base64;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePreviewPdfCopyWith<FilePreviewPdf> get copyWith => _$FilePreviewPdfCopyWithImpl<FilePreviewPdf>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePreviewPdfToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewPdf&&(identical(other.base64, base64) || other.base64 == base64));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,base64);
}

@override
String toString() {
    return 'FilePreviewResponse.pdf(base64: $base64)';
}


}

/// @nodoc
abstract mixin class $FilePreviewPdfCopyWith<$Res> implements $FilePreviewResponseCopyWith<$Res> {
  factory $FilePreviewPdfCopyWith(FilePreviewPdf value, $Res Function(FilePreviewPdf) _then) = _$FilePreviewPdfCopyWithImpl;
@useResult
$Res call({
 String base64
});




}
/// @nodoc
class _$FilePreviewPdfCopyWithImpl<$Res>
    implements $FilePreviewPdfCopyWith<$Res> {
  _$FilePreviewPdfCopyWithImpl(this._self, this._then);

  final FilePreviewPdf _self;
  final $Res Function(FilePreviewPdf) _then;

/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? base64 = null,}) {
  return _then(FilePreviewPdf(
base64: null == base64 ? _self.base64 : base64 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class FilePreviewVideo implements FilePreviewResponse {
  const FilePreviewVideo({required this.base64,  String? $type}): $type = $type ?? 'video';
  factory FilePreviewVideo.fromJson(Map<String, dynamic> json) => _$FilePreviewVideoFromJson(json);

 final  String base64;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePreviewVideoCopyWith<FilePreviewVideo> get copyWith => _$FilePreviewVideoCopyWithImpl<FilePreviewVideo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePreviewVideoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewVideo&&(identical(other.base64, base64) || other.base64 == base64));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,base64);
}

@override
String toString() {
    return 'FilePreviewResponse.video(base64: $base64)';
}


}

/// @nodoc
abstract mixin class $FilePreviewVideoCopyWith<$Res> implements $FilePreviewResponseCopyWith<$Res> {
  factory $FilePreviewVideoCopyWith(FilePreviewVideo value, $Res Function(FilePreviewVideo) _then) = _$FilePreviewVideoCopyWithImpl;
@useResult
$Res call({
 String base64
});




}
/// @nodoc
class _$FilePreviewVideoCopyWithImpl<$Res>
    implements $FilePreviewVideoCopyWith<$Res> {
  _$FilePreviewVideoCopyWithImpl(this._self, this._then);

  final FilePreviewVideo _self;
  final $Res Function(FilePreviewVideo) _then;

/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? base64 = null,}) {
  return _then(FilePreviewVideo(
base64: null == base64 ? _self.base64 : base64 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class FilePreviewMissing implements FilePreviewResponse {
  const FilePreviewMissing({ String? $type}): $type = $type ?? 'missing';
  factory FilePreviewMissing.fromJson(Map<String, dynamic> json) => _$FilePreviewMissingFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FilePreviewMissingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewMissing);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePreviewResponse.missing()';
}


}




/// @nodoc
@JsonSerializable()

class FilePreviewTooLarge implements FilePreviewResponse {
  const FilePreviewTooLarge({required this.byteLength,  String? $type}): $type = $type ?? 'too_large';
  factory FilePreviewTooLarge.fromJson(Map<String, dynamic> json) => _$FilePreviewTooLargeFromJson(json);

 final  int? byteLength;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePreviewTooLargeCopyWith<FilePreviewTooLarge> get copyWith => _$FilePreviewTooLargeCopyWithImpl<FilePreviewTooLarge>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePreviewTooLargeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewTooLarge&&(identical(other.byteLength, byteLength) || other.byteLength == byteLength));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,byteLength);
}

@override
String toString() {
    return 'FilePreviewResponse.tooLarge(byteLength: $byteLength)';
}


}

/// @nodoc
abstract mixin class $FilePreviewTooLargeCopyWith<$Res> implements $FilePreviewResponseCopyWith<$Res> {
  factory $FilePreviewTooLargeCopyWith(FilePreviewTooLarge value, $Res Function(FilePreviewTooLarge) _then) = _$FilePreviewTooLargeCopyWithImpl;
@useResult
$Res call({
 int? byteLength
});




}
/// @nodoc
class _$FilePreviewTooLargeCopyWithImpl<$Res>
    implements $FilePreviewTooLargeCopyWith<$Res> {
  _$FilePreviewTooLargeCopyWithImpl(this._self, this._then);

  final FilePreviewTooLarge _self;
  final $Res Function(FilePreviewTooLarge) _then;

/// Create a copy of FilePreviewResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? byteLength = freezed,}) {
  return _then(FilePreviewTooLarge(
byteLength: freezed == byteLength ? _self.byteLength : byteLength // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class FilePreviewUnsupported implements FilePreviewResponse {
  const FilePreviewUnsupported({ String? $type}): $type = $type ?? 'unsupported';
  factory FilePreviewUnsupported.fromJson(Map<String, dynamic> json) => _$FilePreviewUnsupportedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FilePreviewUnsupportedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewUnsupported);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePreviewResponse.unsupported()';
}


}




/// @nodoc
@JsonSerializable()

class FilePreviewDenied implements FilePreviewResponse {
  const FilePreviewDenied({ String? $type}): $type = $type ?? 'denied';
  factory FilePreviewDenied.fromJson(Map<String, dynamic> json) => _$FilePreviewDeniedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FilePreviewDeniedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePreviewDenied);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePreviewResponse.denied()';
}


}





/// @nodoc
mixin _$FilePartRequest {

 String get path; int get part;
/// Create a copy of FilePartRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePartRequestCopyWith<FilePartRequest> get copyWith => _$FilePartRequestCopyWithImpl<FilePartRequest>(this as FilePartRequest, _$identity);

  /// Serializes this FilePartRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FilePartRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePartRequest&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.part, _this.part) || other.part == _this.part));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FilePartRequest;
  return Object.hash(runtimeType,_this.path,_this.part);
}

@override
String toString() {
  final _this = this as FilePartRequest;
  return 'FilePartRequest(path: ${_this.path}, part: ${_this.part})';
}


}

/// @nodoc
abstract mixin class $FilePartRequestCopyWith<$Res>  {
  factory $FilePartRequestCopyWith(FilePartRequest value, $Res Function(FilePartRequest) _then) = _$FilePartRequestCopyWithImpl;
@useResult
$Res call({
 String path, int part
});




}
/// @nodoc
class _$FilePartRequestCopyWithImpl<$Res>
    implements $FilePartRequestCopyWith<$Res> {
  _$FilePartRequestCopyWithImpl(this._self, this._then);

  final FilePartRequest _self;
  final $Res Function(FilePartRequest) _then;

/// Create a copy of FilePartRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? path = null,Object? part = null,}) {
  return _then(FilePartRequest(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,part: null == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _FilePartRequest implements FilePartRequest {
  const _FilePartRequest({required this.path, required this.part});
  factory _FilePartRequest.fromJson(Map<String, dynamic> json) => _$FilePartRequestFromJson(json);

@override final  String path;
@override final  int part;

/// Create a copy of FilePartRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FilePartRequestCopyWith<_FilePartRequest> get copyWith => __$FilePartRequestCopyWithImpl<_FilePartRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePartRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FilePartRequest&&(identical(other.path, path) || other.path == path)&&(identical(other.part, part) || other.part == part));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,path,part);
}

@override
String toString() {
    return 'FilePartRequest(path: $path, part: $part)';
}


}

/// @nodoc
abstract mixin class _$FilePartRequestCopyWith<$Res> implements $FilePartRequestCopyWith<$Res> {
  factory _$FilePartRequestCopyWith(_FilePartRequest value, $Res Function(_FilePartRequest) _then) = __$FilePartRequestCopyWithImpl;
@override @useResult
$Res call({
 String path, int part
});




}
/// @nodoc
class __$FilePartRequestCopyWithImpl<$Res>
    implements _$FilePartRequestCopyWith<$Res> {
  __$FilePartRequestCopyWithImpl(this._self, this._then);

  final _FilePartRequest _self;
  final $Res Function(_FilePartRequest) _then;

/// Create a copy of FilePartRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? path = null,Object? part = null,}) {
  return _then(_FilePartRequest(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,part: null == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

FilePartResponse _$FilePartResponseFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'part':
          return FilePartContent.fromJson(
            json
          );
                case 'within_limit':
          return FilePartWithinLimit.fromJson(
            json
          );
                case 'missing':
          return FilePartMissing.fromJson(
            json
          );
                case 'unsupported':
          return FilePartUnsupported.fromJson(
            json
          );
                case 'denied':
          return FilePartDenied.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'FilePartResponse',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$FilePartResponse {



  /// Serializes this FilePartResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePartResponse);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePartResponse()';
}


}

/// @nodoc
class $FilePartResponseCopyWith<$Res>  {
$FilePartResponseCopyWith(FilePartResponse _, $Res Function(FilePartResponse) __);
}



/// @nodoc
@JsonSerializable()

class FilePartContent implements FilePartResponse {
  const FilePartContent({required this.base64, required this.byteLength, required this.changeMark,  String? $type}): $type = $type ?? 'part';
  factory FilePartContent.fromJson(Map<String, dynamic> json) => _$FilePartContentFromJson(json);

 final  String base64;
/// The size of the whole file.
 final  int byteLength;
/// Differs once the file changed. Compare it only for equality.
 final  String changeMark;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of FilePartResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FilePartContentCopyWith<FilePartContent> get copyWith => _$FilePartContentCopyWithImpl<FilePartContent>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FilePartContentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePartContent&&(identical(other.base64, base64) || other.base64 == base64)&&(identical(other.byteLength, byteLength) || other.byteLength == byteLength)&&(identical(other.changeMark, changeMark) || other.changeMark == changeMark));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,base64,byteLength,changeMark);
}

@override
String toString() {
    return 'FilePartResponse.part(base64: $base64, byteLength: $byteLength, changeMark: $changeMark)';
}


}

/// @nodoc
abstract mixin class $FilePartContentCopyWith<$Res> implements $FilePartResponseCopyWith<$Res> {
  factory $FilePartContentCopyWith(FilePartContent value, $Res Function(FilePartContent) _then) = _$FilePartContentCopyWithImpl;
@useResult
$Res call({
 String base64, int byteLength, String changeMark
});




}
/// @nodoc
class _$FilePartContentCopyWithImpl<$Res>
    implements $FilePartContentCopyWith<$Res> {
  _$FilePartContentCopyWithImpl(this._self, this._then);

  final FilePartContent _self;
  final $Res Function(FilePartContent) _then;

/// Create a copy of FilePartResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? base64 = null,Object? byteLength = null,Object? changeMark = null,}) {
  return _then(FilePartContent(
base64: null == base64 ? _self.base64 : base64 // ignore: cast_nullable_to_non_nullable
as String,byteLength: null == byteLength ? _self.byteLength : byteLength // ignore: cast_nullable_to_non_nullable
as int,changeMark: null == changeMark ? _self.changeMark : changeMark // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class FilePartWithinLimit implements FilePartResponse {
  const FilePartWithinLimit({ String? $type}): $type = $type ?? 'within_limit';
  factory FilePartWithinLimit.fromJson(Map<String, dynamic> json) => _$FilePartWithinLimitFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FilePartWithinLimitToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePartWithinLimit);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePartResponse.withinLimit()';
}


}




/// @nodoc
@JsonSerializable()

class FilePartMissing implements FilePartResponse {
  const FilePartMissing({ String? $type}): $type = $type ?? 'missing';
  factory FilePartMissing.fromJson(Map<String, dynamic> json) => _$FilePartMissingFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FilePartMissingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePartMissing);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePartResponse.missing()';
}


}




/// @nodoc
@JsonSerializable()

class FilePartUnsupported implements FilePartResponse {
  const FilePartUnsupported({ String? $type}): $type = $type ?? 'unsupported';
  factory FilePartUnsupported.fromJson(Map<String, dynamic> json) => _$FilePartUnsupportedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FilePartUnsupportedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePartUnsupported);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePartResponse.unsupported()';
}


}




/// @nodoc
@JsonSerializable()

class FilePartDenied implements FilePartResponse {
  const FilePartDenied({ String? $type}): $type = $type ?? 'denied';
  factory FilePartDenied.fromJson(Map<String, dynamic> json) => _$FilePartDeniedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FilePartDeniedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FilePartDenied);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FilePartResponse.denied()';
}


}




// dart format on
