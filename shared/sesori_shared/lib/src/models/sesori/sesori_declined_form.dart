import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_declined_form.freezed.dart";

part "sesori_declined_form.g.dart";

/// A form Sesori declined without showing it. It never carries the form's
/// texts, fields or values.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriDeclinedForm with _$SesoriDeclinedForm {
  const factory({
    /// The MCP server that asked, or null when the harness doesn't name it.
    required String? serverName,
    @JsonKey(unknownEnumValue: SesoriFormDeclineReason.unknown) required SesoriFormDeclineReason reason,
  }) = _SesoriDeclinedForm;

  factory fromJson(Map<String, dynamic> json) => _$SesoriDeclinedFormFromJson(json);
}

/// Why Sesori declined a form.
enum SesoriFormDeclineReason() {
  /// It asked for something secret, which would show and be kept in the chat.
  @JsonValue("secret")
  secret,

  /// It has something Sesori can't show.
  @JsonValue("unsupported")
  unsupported,

  /// A reason this build does not know.
  @JsonValue("unknown")
  unknown,
}
