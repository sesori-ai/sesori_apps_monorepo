import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/agent_account_switch.dart";
import "../../services/sesori_ai_write_service.dart";
import "../../services/session_selection_calculator.dart";
import "../../utils/model_filter/model_picker_section_builder.dart";
import "sesori_ai_answers.dart";
import "sesori_ai_state.dart";

/// The AI sheet's picks: the harness, model, effort and account an agent or
/// Sesori runs on. It lives as long as the sheet and holds only what the
/// sheet browses; [_writes], the agent's or Sesori's write queue, outlives it,
/// keeps the computer's writes in pick order across sheets, and says what the
/// current harness, its model and account, and a running switch show.
///
/// The caller hands in what to load and save, so the agent page and Settings
/// share the sheet without sharing state. On the current harness a model or
/// account pick saves at once, from the next turn; on another, picks wait for
/// [switchHarness]. [switchHarness] is null when the computer's Sesori cannot
/// switch harnesses.
class SesoriAiCubit({
  required SesoriAiCurrent current,
  required final List<SesoriEligibleHarness> _harnesses,
  required final Future<List<ProviderInfo>?> Function({required String pluginId}) _loadModels,
  required final Future<bool> Function({required AgentModel model}) _setModel,
  required final Future<AgentAccountSwitchOutcome> Function({required String? accountId}) _setAccount,
  required final SesoriHarnessSwitch? _switchHarness,
  required final SesoriAiWrites _writes,
}) extends Cubit<SesoriAiState> {
  static const SessionSelectionCalculator _selection = SessionSelectionCalculator();

  late final StreamSubscription<SesoriAiShown> _shownChanges;

  this : super(_stateOf(shown: _writes.open(current: current))) {
    _shownChanges = _writes.changes.listen(_show);
    unawaited(_load(pluginId: state.currentPluginId));
  }

  static SesoriAiState _stateOf({required SesoriAiShown shown}) => SesoriAiState(
    currentPluginId: shown.current.pluginId,
    pluginId: shown.current.pluginId,
    catalogs: const {},
    model: shown.current.model,
    accountId: shown.current.accountId,
    accountPending: shown.accountPending,
    targetModel: null,
    targetAccountId: null,
    switching: shown.moving,
  );

  /// Follows the queue. After a move, from this sheet or another, the sheet
  /// shows the harness the agent moved to.
  void _show(SesoriAiShown shown) {
    final moved = shown.current.pluginId != state.currentPluginId;
    emit(
      state.copyWith(
        currentPluginId: shown.current.pluginId,
        model: shown.current.model,
        accountId: shown.current.accountId,
        accountPending: shown.accountPending,
        switching: shown.moving,
        pluginId: moved ? shown.current.pluginId : state.pluginId,
        targetModel: moved ? null : state.targetModel,
        targetAccountId: moved ? null : state.targetAccountId,
      ),
    );
    if (moved) unawaited(_load(pluginId: shown.current.pluginId));
  }

  @override
  Future<void> close() async {
    await _shownChanges.cancel();
    await super.close();
  }

  Future<void> _load({required String pluginId}) async {
    if (state.catalogs[pluginId] case SesoriAiCatalogLoading() || SesoriAiCatalogLoaded()) return;
    _setCatalog(pluginId: pluginId, catalog: const SesoriAiCatalog.loading());
    final providers = await _loadModels(pluginId: pluginId);
    if (isClosed) return;
    if (providers == null) {
      _setCatalog(pluginId: pluginId, catalog: const SesoriAiCatalog.failed());
      return;
    }
    final initial = pluginId == state.currentPluginId
        ? state.model
        : _selection.catalogDefault(providers: providers, variantCandidates: [state.model?.variant]);
    _setCatalog(
      pluginId: pluginId,
      catalog: SesoriAiCatalog.loaded(
        providers: providers,
        sections: const ModelPickerSectionBuilder().build(
          providers: providers,
          selectedProviderID: initial?.providerID ?? "",
          selectedModelID: initial?.modelID ?? "",
        ),
      ),
    );
    if (state.pluginId == pluginId && state.onOther) emit(state.copyWith(targetModel: initial));
  }

  void _setCatalog({required String pluginId, required SesoriAiCatalog catalog}) =>
      emit(state.copyWith(catalogs: {...state.catalogs, pluginId: catalog}));

  /// Shows [pluginId]'s models and accounts. Another harness than the
  /// current one starts on its default model and the computer's login.
  SesoriAiRefusal? pickHarness({required String pluginId}) {
    if (pluginId == state.pluginId) return null;
    if (state.switching) return SesoriAiRefusal.switching;
    if (pluginId != state.currentPluginId) {
      final available = _harnesses.any((harness) => harness.pluginId == pluginId && harness.available);
      if (!available) return SesoriAiRefusal.harnessUnavailable;
      if (_switchHarness == null) return SesoriAiRefusal.olderBridge;
    }
    final catalog = state.catalogs[pluginId];
    emit(
      state.copyWith(
        pluginId: pluginId,
        targetModel: switch (catalog) {
          SesoriAiCatalogLoaded(:final providers) when pluginId != state.currentPluginId => _selection.catalogDefault(
            providers: providers,
            variantCandidates: [state.model?.variant],
          ),
          _ => null,
        },
        targetAccountId: null,
        catalogs: catalog is SesoriAiCatalogFailed ? ({...state.catalogs}..remove(pluginId)) : state.catalogs,
      ),
    );
    unawaited(_load(pluginId: pluginId));
    return null;
  }

  /// Picks a model at the effort picked with it, else the one the previous
  /// pick ran at, else its default, as the composer does.
  SesoriAiModelPick pickModel({required String providerID, required String modelID, required String? variant}) {
    if (state.switching) return const SesoriAiModelRefused(refusal: SesoriAiRefusal.switching);
    final providers = switch (state.catalogs[state.pluginId]) {
      SesoriAiCatalogLoaded(:final providers) => providers,
      _ => const <ProviderInfo>[],
    };
    final model = AgentModel(providerID: providerID, modelID: modelID, variant: null);
    final picked = model.copyWith(
      variant: _selection.switchedModelVariant(
        providers: providers,
        model: model,
        candidates: [variant, state.selectedModel?.variant],
      ),
    );
    if (state.onOther) {
      emit(state.copyWith(targetModel: picked));
      return SesoriAiModelPicked(model: picked, saved: null);
    }
    final saved = _writes.writeModel(pluginId: state.currentPluginId, model: picked, write: _setModel);
    // A pick dropped or replaced before it was written had nothing go wrong.
    return SesoriAiModelPicked(model: picked, saved: saved.then((saved) => saved ?? true));
  }

  /// Applies an account on the current harness, after any write in flight,
  /// or keeps it for the switch on another.
  Future<SesoriAiAccountPick> pickAccount({required String? accountId}) async {
    if (state.switching) return const SesoriAiAccountRefused(refusal: SesoriAiRefusal.switching);
    if (state.onOther) {
      emit(state.copyWith(targetAccountId: accountId));
      return const SesoriAiAccountKept();
    }
    // The shown account counts a pick still pending, perhaps from an earlier sheet.
    if (accountId == state.accountId) return const SesoriAiAccountKept();
    final outcome = await _writes.writeAccount(
      pluginId: state.currentPluginId,
      accountId: accountId,
      write: _setAccount,
    );
    return switch (outcome) {
      null => const SesoriAiAccountKept(),
      final outcome => SesoriAiAccountApplied(accountId: accountId, outcome: outcome),
    };
  }

  /// Moves to the picked harness with its model, effort and account. One
  /// switch at a time; it waits for the harness's models, whose default it
  /// takes.
  Future<SesoriAiSwitch> switchHarness() async {
    final switchHarness = _switchHarness;
    if (switchHarness == null) return const SesoriAiSwitchRefused(refusal: SesoriAiRefusal.olderBridge);
    if (state.switching) return const SesoriAiSwitchRefused(refusal: SesoriAiRefusal.switching);
    if (state.catalogs[state.pluginId] is SesoriAiCatalogLoading) {
      return const SesoriAiSwitchRefused(refusal: SesoriAiRefusal.loadingModels);
    }
    final outcome = await _writes.writeMove(
      pluginId: state.currentPluginId,
      to: (pluginId: state.pluginId, model: state.targetModel, accountId: state.targetAccountId),
      write: switchHarness,
    );
    return switch (outcome) {
      // The agent left this harness before the switch's turn came.
      null => const SesoriAiSwitchRefused(refusal: SesoriAiRefusal.switching),
      final outcome => SesoriAiSwitchEnded(outcome: outcome),
    };
  }
}
