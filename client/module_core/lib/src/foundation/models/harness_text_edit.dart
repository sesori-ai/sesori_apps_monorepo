import "package:freezed_annotation/freezed_annotation.dart";

part "harness_text_edit.freezed.dart";

/// A text the user can type in a computer's harness settings.
@freezed
sealed class HarnessTextEdit with _$HarnessTextEdit {
  const factory defaultIdleTimeout() = HarnessTextEditDefaultIdleTimeout;

  const factory idleTimeout({required String pluginId}) = HarnessTextEditIdleTimeout;

  const factory newAccountName({required String pluginId}) = HarnessTextEditNewAccountName;

  const factory accountName({required String pluginId, required String accountId}) = HarnessTextEditAccountName;
}
