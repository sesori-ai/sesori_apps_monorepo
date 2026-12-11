import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "sesori_work_state.freezed.dart";

/// The open profile's Sesori's own work list, which only Sesori changes.
@Freezed()
sealed class SesoriWorkState with _$SesoriWorkState {
  const factory loading() = SesoriWorkLoading;

  /// The first load failed; a list already shown stays through later
  /// failures.
  const factory loadFailed() = SesoriWorkLoadFailed;

  /// The open profile has no Sesori while its chat restarts, so there is no
  /// list to load until it is back.
  const factory restarting() = SesoriWorkRestarting;

  const factory loaded({
    /// Its open items, oldest first.
    required List<SesoriWorkItem> openItems,

    /// Its items that wait on something, oldest first.
    required List<SesoriWorkItem> blockedItems,

    /// Its recently completed items, newest first.
    required List<SesoriWorkItem> doneItems,
  }) = SesoriWorkLoaded;
}
