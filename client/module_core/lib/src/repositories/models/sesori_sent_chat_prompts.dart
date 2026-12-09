import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_sent_chat_prompts.freezed.dart";
part "sesori_sent_chat_prompts.g.dart";

/// The prompt ids of the latest messages this installation sent in Sesori's
/// chat, oldest first, per profile (keyed by computer and profile).
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSentChatPrompts with _$SesoriSentChatPrompts {
  const factory({required Map<String, List<String>> promptIdsByProfile}) = _SesoriSentChatPrompts;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSentChatPromptsFromJson(json);
}
