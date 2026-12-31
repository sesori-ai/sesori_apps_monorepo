import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "voice_round.freezed.dart";

/// What the user sees while they speak. Words said about one belong in another
/// opening only where it shows an equal one.
@Freezed()
sealed class VoiceRound with _$VoiceRound {
  /// A question page as it read, with what came back with it.
  const factory page({
    required PendingPage page,
    required String? whatChanged,
    required int partsSent,
  }) = VoicePageRound;

  /// A To-do as Sesori last changed it.
  const factory todo({required int? updatedAt}) = VoiceTodoRound;
}
