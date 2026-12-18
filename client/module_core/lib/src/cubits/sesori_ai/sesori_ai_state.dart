import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../utils/model_filter/model_picker_section_builder.dart";

part "sesori_ai_state.freezed.dart";

/// A harness's models as the AI sheet holds them.
@Freezed()
sealed class SesoriAiCatalog with _$SesoriAiCatalog {
  const factory loading() = SesoriAiCatalogLoading;

  /// Loaded again when the harness is picked again.
  const factory failed() = SesoriAiCatalogFailed;

  const factory loaded({
    required List<ProviderInfo> providers,

    /// Built once per harness, so the list keeps its rows across rebuilds.
    required List<ModelPickerSection> sections,
  }) = SesoriAiCatalogLoaded;
}

/// The AI sheet: the harness picked in it, and the model, effort and account
/// on the harness the agent or Sesori runs on now ([currentPluginId]) or on
/// another, which only a switch applies.
@Freezed()
sealed class const SesoriAiState._() with _$SesoriAiState {
  const factory({
    required String currentPluginId,

    /// The harness the sheet shows.
    required String pluginId,
    required Map<String, SesoriAiCatalog> catalogs,

    /// The model on the current harness as last picked; a failed save puts
    /// back the last saved one.
    required AgentModel? model,

    /// The account on the current harness as last picked; null for the
    /// computer's login. A failed save puts back the account it runs on.
    required String? accountId,

    /// [accountId] is picked but not yet saved.
    required bool accountPending,

    /// The picks on another harness, applied only by a switch.
    required AgentModel? targetModel,
    required String? targetAccountId,

    /// A switch to another harness awaits the computer.
    required bool switching,
  }) = _SesoriAiState;

  bool get onOther => pluginId != currentPluginId;

  AgentModel? get selectedModel => onOther ? targetModel : model;

  String? get selectedAccountId => onOther ? targetAccountId : accountId;
}
