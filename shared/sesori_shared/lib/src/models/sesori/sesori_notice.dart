import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_notice.freezed.dart";

part "sesori_notice.g.dart";

/// What a message Sesori sent into a session is about, so apps can show it as
/// more than its summary line. Each kind carries everything it needs to
/// display.
@Freezed(unionKey: "kind", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriNotice with _$SesoriNotice {
  /// Sesori now runs on the harness [harnessName], plugin [pluginId].
  const factory harnessSet({required String pluginId, required String harnessName}) = SesoriNoticeHarnessSet;

  /// A kind this build does not know, shown as its summary line only.
  const factory unknown() = SesoriNoticeUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriNoticeFromJson(json);
}
