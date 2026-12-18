import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/agent_account_switch.dart";
import "../../repositories/models/agent_harness_switch.dart";
import "../../services/sesori_ai_write_service.dart";
import "../../services/session_selection_calculator.dart";
import "../../utils/model_filter/model_picker_section_builder.dart";
import "sesori_ai_answers.dart";
import "sesori_ai_state.dart";

/// What an agent or Sesori runs on now: its harness, its model and effort
/// (null while its session has none stored), and its added account (null on
/// the computer's own login).
typedef SesoriAiCurrent = ({String pluginId, AgentModel? model, String? accountId});

/// Moves an agent or Sesori to a new conversation on the harness [pluginId],
/// on [model] (null for the harness's default) and the added account
/// [accountId] (null for the computer's own login).
typedef SesoriHarnessSwitch = Future<AgentHarnessSwitchOutcome> Function({
  required String pluginId,
  required AgentModel? model,
  required String? accountId,
});

/// The AI sheet's picks: the harness, model, effort and account an agent or
/// Sesori runs on. It lives as long as the sheet and holds only what the
/// sheet shows; [_writes], the agent's or Sesori's write queue, outlives it
/// and keeps the computer's writes in pick order across sheets.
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

  /// The model on the current harness the computer runs on.
  late AgentModel? _confirmedModel;

  /// The account on the current harness the computer runs on.
  late String? _confirmedAccountId;

  this
    : super(
        SesoriAiState(
          currentPluginId: current.pluginId,
          pluginId: current.pluginId,
          catalogs: const {},
          model: current.model,
          accountId: current.accountId,
          accountPending: false,
          targetModel: null,
          targetAccountId: null,
          switching: false,
        ),
      ) {
    _confirmedModel = current.model;
    _confirmedAccountId = current.accountId;
    // Opened while an earlier sheet's writes are still under way: show their
    // picks until they land, then what the computer took.
    if (_writes.pendingModel case (:final model)) {
      emit(state.copyWith(model: model));
      unawaited(_followModel());
    }
    if (_writes.pendingAccount case (:final accountId)) {
      emit(state.copyWith(accountId: accountId, accountPending: true));
      unawaited(_followAccount());
    }
    unawaited(_load(pluginId: current.pluginId));
  }

  Future<void> _followModel() async {
    final stored = await _writes.settledModel(current: _confirmedModel);
    _confirmedModel = stored;
    if (!isClosed) emit(state.copyWith(model: stored));
  }

  Future<void> _followAccount() async {
    final stored = await _writes.settledAccount(current: _confirmedAccountId);
    _confirmedAccountId = stored;
    if (!isClosed) emit(state.copyWith(accountId: stored, accountPending: false));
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
    emit(state.copyWith(model: picked));
    return SesoriAiModelPicked(
      model: picked,
      saved: _saveModel(model: picked),
    );
  }

  Future<bool> _saveModel({required AgentModel model}) async {
    final written = await _writes.writeModel(model: model, current: _confirmedModel, write: _setModel);
    // A pick replaced before it was written had nothing go wrong, and a
    // newer pick shows until its own write ends.
    if (written == null) return true;
    _confirmedModel = written.stored;
    if (!isClosed) emit(state.copyWith(model: written.stored));
    return written.saved;
  }

  /// Applies an account on the current harness, after any write in flight,
  /// or keeps it for the switch on another.
  Future<SesoriAiAccountPick> pickAccount({required String? accountId}) async {
    if (state.switching) return const SesoriAiAccountRefused(refusal: SesoriAiRefusal.switching);
    if (state.onOther) {
      emit(state.copyWith(targetAccountId: accountId));
      return const SesoriAiAccountKept();
    }
    // The queue knows whether this changes anything: a pick still pending,
    // perhaps from an earlier sheet, counts, not only what this sheet saw.
    if (!_writes.changesAccount(accountId: accountId, current: _confirmedAccountId)) {
      return const SesoriAiAccountKept();
    }
    emit(state.copyWith(accountId: accountId, accountPending: true));
    final written = await _writes.writeAccount(accountId: accountId, current: _confirmedAccountId, write: _setAccount);
    if (written == null) return const SesoriAiAccountKept();
    _confirmedAccountId = written.stored;
    if (!isClosed) emit(state.copyWith(accountId: written.stored, accountPending: false));
    return switch (written.outcome) {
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
    emit(state.copyWith(switching: true));
    final (pluginId, model, accountId) = (state.pluginId, state.targetModel, state.targetAccountId);
    final outcome = await _writes.writeMove(
      move: () => switchHarness(pluginId: pluginId, model: model, accountId: accountId),
    );
    if (!isClosed) emit(state.copyWith(switching: false));
    return SesoriAiSwitchEnded(outcome: outcome);
  }
}
