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

  /// The model on the current harness the computer runs on.
  late AgentModel? _confirmedModel;

  /// The account on the current harness the computer runs on.
  late String? _confirmedAccountId;

  /// The sheet's writes run one at a time, so the newest pick of each field
  /// is also the last the computer stores: a pick made while a write runs
  /// waits here, replacing an older one of its field.
  ({AgentModel model, Completer<bool> saved})? _queuedModel;
  ({String? accountId, Completer<SesoriAiAccountPick> answer})? _queuedAccount;

  /// A write is in flight.
  bool _writing = false;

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
    final saved = Completer<bool>();
    // A pick that waited and was replaced had nothing go wrong.
    _queuedModel?.saved.complete(true);
    _queuedModel = (model: picked, saved: saved);
    unawaited(_write());
    return SesoriAiModelPicked(model: picked, saved: saved.future);
  }

  /// Applies an account on the current harness, after any write in flight,
  /// or keeps it for the switch on another.
  Future<SesoriAiAccountPick> pickAccount({required String? accountId}) {
    if (state.switching) return Future.value(const SesoriAiAccountRefused(refusal: SesoriAiRefusal.switching));
    if (state.onOther) {
      emit(state.copyWith(targetAccountId: accountId));
      return Future.value(const SesoriAiAccountKept());
    }
    if (accountId == state.accountId) return Future.value(const SesoriAiAccountKept());
    emit(state.copyWith(accountId: accountId, accountPending: true));
    final answer = Completer<SesoriAiAccountPick>();
    _queuedAccount?.answer.complete(const SesoriAiAccountKept());
    _queuedAccount = (accountId: accountId, answer: answer);
    unawaited(_write());
    return answer.future;
  }

  /// Drains the waiting writes one at a time. It goes on after the sheet
  /// closes, since a level pick closes it; only the display then stops. A
  /// write answers only when no newer pick of its field waits, and once a
  /// field has none, the sheet shows what the computer took.
  Future<void> _write() async {
    if (_writing) return;
    _writing = true;
    while (true) {
      if (_queuedModel case final pick?) {
        _queuedModel = null;
        final saved = await _setModel(model: pick.model);
        if (saved) _confirmedModel = pick.model;
        final replaced = _queuedModel != null;
        pick.saved.complete(replaced || saved);
        if (!replaced && !isClosed) emit(state.copyWith(model: _confirmedModel));
      } else if (_queuedAccount case final pick?) {
        _queuedAccount = null;
        // Back to the account it runs on, after a failed write: nothing to do.
        if (pick.accountId == _confirmedAccountId) {
          pick.answer.complete(const SesoriAiAccountKept());
        } else {
          final outcome = await _setAccount(accountId: pick.accountId);
          if (outcome == AgentAccountSwitchOutcome.done) _confirmedAccountId = pick.accountId;
          pick.answer.complete(
            _queuedAccount != null
                ? const SesoriAiAccountKept()
                : SesoriAiAccountApplied(accountId: pick.accountId, outcome: outcome),
          );
        }
        if (_queuedAccount == null && !isClosed) {
          emit(state.copyWith(accountId: _confirmedAccountId, accountPending: false));
        }
      } else {
        break;
      }
    }
    _writing = false;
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
