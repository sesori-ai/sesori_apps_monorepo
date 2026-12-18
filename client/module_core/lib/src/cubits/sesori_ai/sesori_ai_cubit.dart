import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/agent_account_switch.dart";
import "../../repositories/models/agent_harness_switch_outcome.dart";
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
/// Sesori runs on. It lives as long as the sheet.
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
}) extends Cubit<SesoriAiState> {
  static const SessionSelectionCalculator _selection = SessionSelectionCalculator();

  /// The newest pick the computer took, by pick order: the model it runs on.
  /// Starts as the model it ran on when the sheet opened, numbered 0.
  late ({int save, AgentModel? model}) _confirmed;

  /// Counts model saves; picks are numbered in the order they were made.
  int _modelSaves = 0;

  /// The account on the current harness the computer runs on.
  late String? _confirmedAccountId;

  /// An account save is in flight; picks meanwhile queue behind it.
  bool _savingAccount = false;

  /// The newest account picked while a save ran, saved when it ends.
  ({String? accountId})? _queuedAccount;

  /// Whether the newest pick has had its answer. Until then the selection
  /// shows that pick; afterwards, what the computer took.
  bool _newestAnswered = true;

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
    _confirmed = (save: 0, model: current.model);
    _confirmedAccountId = current.accountId;
    unawaited(_load(pluginId: current.pluginId));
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
    final save = ++_modelSaves;
    _newestAnswered = false;
    final saved = await _setModel(model: model);
    if (saved && save > _confirmed.save) _confirmed = (save: save, model: model);
    if (save == _modelSaves) _newestAnswered = true;
    // Answers can arrive in any order. While a newer pick waits, it stays
    // shown; once the newest has its answer, the sheet shows the newest pick
    // the computer took, even when an older one is confirmed after a newer
    // one failed.
    if (!isClosed && _newestAnswered) emit(state.copyWith(model: _confirmed.model));
    return saved;
  }

  /// Applies an account on the current harness at once, or keeps it for the
  /// switch on another.
  Future<SesoriAiAccountPick> pickAccount({required String? accountId}) async {
    if (state.switching) return const SesoriAiAccountRefused(refusal: SesoriAiRefusal.switching);
    if (state.onOther) {
      emit(state.copyWith(targetAccountId: accountId));
      return const SesoriAiAccountKept();
    }
    if (accountId == state.accountId) return const SesoriAiAccountKept();
    emit(state.copyWith(accountId: accountId, accountPending: true));
    if (_savingAccount) {
      // One save at a time: the newest pick waits, replacing an older one.
      _queuedAccount = (accountId: accountId);
      return const SesoriAiAccountKept();
    }
    _savingAccount = true;
    var saving = accountId;
    AgentAccountSwitchOutcome outcome;
    while (true) {
      outcome = await _setAccount(accountId: saving);
      if (outcome == AgentAccountSwitchOutcome.done) _confirmedAccountId = saving;
      final queued = _queuedAccount;
      _queuedAccount = null;
      if (queued == null || queued.accountId == _confirmedAccountId) break;
      saving = queued.accountId;
    }
    _savingAccount = false;
    if (!isClosed) emit(state.copyWith(accountId: _confirmedAccountId, accountPending: false));
    return SesoriAiAccountApplied(accountId: saving, outcome: outcome);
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
    final outcome = await switchHarness(
      pluginId: state.pluginId,
      model: state.targetModel,
      accountId: state.targetAccountId,
    );
    if (!isClosed) emit(state.copyWith(switching: false));
    return SesoriAiSwitchEnded(outcome: outcome);
  }
}
