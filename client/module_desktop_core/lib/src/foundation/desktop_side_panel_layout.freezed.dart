// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'desktop_side_panel_layout.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DesktopSidePanelLayout {

 double get width; bool get hidden;@JsonKey(unknownEnumValue: DesktopSidePanelTab.questions) DesktopSidePanelTab get tab;
/// Create a copy of DesktopSidePanelLayout
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopSidePanelLayoutCopyWith<DesktopSidePanelLayout> get copyWith => _$DesktopSidePanelLayoutCopyWithImpl<DesktopSidePanelLayout>(this as DesktopSidePanelLayout, _$identity);

  /// Serializes this DesktopSidePanelLayout to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DesktopSidePanelLayout;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopSidePanelLayout&&(identical(other.width, _this.width) || other.width == _this.width)&&(identical(other.hidden, _this.hidden) || other.hidden == _this.hidden)&&(identical(other.tab, _this.tab) || other.tab == _this.tab));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DesktopSidePanelLayout;
  return Object.hash(runtimeType,_this.width,_this.hidden,_this.tab);
}

@override
String toString() {
  final _this = this as DesktopSidePanelLayout;
  return 'DesktopSidePanelLayout(width: ${_this.width}, hidden: ${_this.hidden}, tab: ${_this.tab})';
}


}

/// @nodoc
abstract mixin class $DesktopSidePanelLayoutCopyWith<$Res>  {
  factory $DesktopSidePanelLayoutCopyWith(DesktopSidePanelLayout value, $Res Function(DesktopSidePanelLayout) _then) = _$DesktopSidePanelLayoutCopyWithImpl;
@useResult
$Res call({
 double width, bool hidden,@JsonKey(unknownEnumValue: DesktopSidePanelTab.questions) DesktopSidePanelTab tab
});




}
/// @nodoc
class _$DesktopSidePanelLayoutCopyWithImpl<$Res>
    implements $DesktopSidePanelLayoutCopyWith<$Res> {
  _$DesktopSidePanelLayoutCopyWithImpl(this._self, this._then);

  final DesktopSidePanelLayout _self;
  final $Res Function(DesktopSidePanelLayout) _then;

/// Create a copy of DesktopSidePanelLayout
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? width = null,Object? hidden = null,Object? tab = null,}) {
  return _then(DesktopSidePanelLayout(
width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as double,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,tab: null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as DesktopSidePanelTab,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _DesktopSidePanelLayout implements DesktopSidePanelLayout {
  const _DesktopSidePanelLayout({this.width = 360, this.hidden = false, @JsonKey(unknownEnumValue: DesktopSidePanelTab.questions) this.tab = DesktopSidePanelTab.questions});
  factory _DesktopSidePanelLayout.fromJson(Map<String, dynamic> json) => _$DesktopSidePanelLayoutFromJson(json);

@override@JsonKey() final  double width;
@override@JsonKey() final  bool hidden;
@override@JsonKey(unknownEnumValue: DesktopSidePanelTab.questions) final  DesktopSidePanelTab tab;

/// Create a copy of DesktopSidePanelLayout
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DesktopSidePanelLayoutCopyWith<_DesktopSidePanelLayout> get copyWith => __$DesktopSidePanelLayoutCopyWithImpl<_DesktopSidePanelLayout>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DesktopSidePanelLayoutToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DesktopSidePanelLayout&&(identical(other.width, width) || other.width == width)&&(identical(other.hidden, hidden) || other.hidden == hidden)&&(identical(other.tab, tab) || other.tab == tab));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,width,hidden,tab);
}

@override
String toString() {
    return 'DesktopSidePanelLayout(width: $width, hidden: $hidden, tab: $tab)';
}


}

/// @nodoc
abstract mixin class _$DesktopSidePanelLayoutCopyWith<$Res> implements $DesktopSidePanelLayoutCopyWith<$Res> {
  factory _$DesktopSidePanelLayoutCopyWith(_DesktopSidePanelLayout value, $Res Function(_DesktopSidePanelLayout) _then) = __$DesktopSidePanelLayoutCopyWithImpl;
@override @useResult
$Res call({
 double width, bool hidden,@JsonKey(unknownEnumValue: DesktopSidePanelTab.questions) DesktopSidePanelTab tab
});




}
/// @nodoc
class __$DesktopSidePanelLayoutCopyWithImpl<$Res>
    implements _$DesktopSidePanelLayoutCopyWith<$Res> {
  __$DesktopSidePanelLayoutCopyWithImpl(this._self, this._then);

  final _DesktopSidePanelLayout _self;
  final $Res Function(_DesktopSidePanelLayout) _then;

/// Create a copy of DesktopSidePanelLayout
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? width = null,Object? hidden = null,Object? tab = null,}) {
  return _then(_DesktopSidePanelLayout(
width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as double,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,tab: null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as DesktopSidePanelTab,
  ));
}


}

// dart format on
