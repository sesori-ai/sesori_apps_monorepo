import "package:freezed_annotation/freezed_annotation.dart";

part "plugin_setup_metadata.freezed.dart";
part "plugin_setup_metadata.g.dart";

enum PluginSetupState() {
  notInspected,
  ready,
  runtimeMissing,
  runtimeOutdated,
  authenticationRequired,
  unavailable,
  unknown,
}

@Freezed(fromJson: true, toJson: true)
sealed class PluginSetupMetadata with _$PluginSetupMetadata {
  const factory({
    required String id,
    required String displayName,
    @JsonKey(unknownEnumValue: PluginSetupState.unknown) required PluginSetupState state,
    // COMPATIBILITY 2026-08-17 (v1.8.0): Older bridge payloads omit
    // runtimeVersion; null means that peer did not report the selected harness
    // runtime. Remove the nullable fallback when those bridges are unsupported.
    required String? runtimeVersion,
    // COMPATIBILITY 2027-01-02 (v2.0.4): Older bridge payloads omit
    // newerRuntimeVersion, so no update line shows. Null also means there is
    // nothing newer to tell, so it stays nullable; remove only this note when
    // those bridges are unsupported.
    required String? newerRuntimeVersion,
    required String? actionHint,
  }) = _PluginSetupMetadata;

  factory fromJson(Map<String, dynamic> json) => _$PluginSetupMetadataFromJson(json);
}
