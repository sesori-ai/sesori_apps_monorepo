import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart"
    show
        AgentAccountSwitchOutcome,
        AgentHarnessSwitchOutcome,
        DefaultModelSelector,
        ModelPickerSection,
        ModelPickerSectionBuilder,
        SessionSelectionCalculator;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../session_detail/widgets/model_picker.dart";
import "sesori_agent_account_sheet.dart";
import "sesori_first_run_view.dart";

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

/// The AI sheet: the harness, model, effort and account the agent [name], or
/// Sesori, runs on, picked together.
///
/// On its [current] harness a model, effort or account pick applies at once,
/// through [setModel] and [setAccount], from the next turn. Another harness
/// from [harnesses] applies nothing on tap: the sheet's footer says what a
/// switch does, and its button hands the harness, model, effort and account
/// to [switchHarness] in one go. [switchHarness] is null when the computer's
/// Sesori cannot switch it; a tap on another harness then says so. [busy] says
/// a turn is running, which a switch stops.
Future<void> showSesoriAiSheet({
  required BuildContext context,
  required String name,
  required List<SesoriEligibleHarness> harnesses,
  required SesoriAiCurrent current,
  required bool busy,
  required Future<List<ProviderInfo>?> Function({required String pluginId}) loadModels,
  required List<HarnessAccountSummary> Function({required String pluginId}) accountsOf,
  required Future<bool> Function({required AgentModel model}) setModel,
  required Future<AgentAccountSwitchOutcome> Function({required String? accountId}) setAccount,
  required SesoriHarnessSwitch? switchHarness,
}) => showPregoModal<void>(
  context: context,
  title: context.loc.sesoriAiTitle(name),
  builder: (_) => _SesoriAiSheet(
    name: name,
    harnesses: harnesses,
    current: current,
    busy: busy,
    loadModels: loadModels,
    accountsOf: accountsOf,
    setModel: setModel,
    setAccount: setAccount,
    switchHarness: switchHarness,
  ),
);

/// A harness's models as the sheet holds them.
sealed class const _Models();

final class const _ModelsLoading() extends _Models;

final class const _ModelsFailed() extends _Models;

/// [initial] is the model the sheet started this harness on: the one it runs
/// on for the current harness, the harness's default for another.
final class const _ModelsLoaded({
  required final List<ProviderInfo> providers,
  required final List<ModelPickerSection> sections,
  required final AgentModel? initial,
}) extends _Models;

class const _SesoriAiSheet({
  required final String name,
  required final List<SesoriEligibleHarness> harnesses,
  required final SesoriAiCurrent current,
  required final bool busy,
  required final Future<List<ProviderInfo>?> Function({required String pluginId}) loadModels,
  required final List<HarnessAccountSummary> Function({required String pluginId}) accountsOf,
  required final Future<bool> Function({required AgentModel model}) setModel,
  required final Future<AgentAccountSwitchOutcome> Function({required String? accountId}) setAccount,
  required final SesoriHarnessSwitch? switchHarness,
}) extends StatefulWidget {
  /// Keeps the sheet's height while models load or the harness changes, so
  /// nothing under the finger moves.
  static const double modelsHeight = 380;

  @override
  State<_SesoriAiSheet> createState() => _SesoriAiSheetState();
}

class _SesoriAiSheetState() extends State<_SesoriAiSheet> {
  static const SessionSelectionCalculator _selection = SessionSelectionCalculator();
  static const DefaultModelSelector _defaults = DefaultModelSelector();

  /// The harness picked in the sheet.
  late String _pluginId = widget.current.pluginId;

  /// The model and account on the current harness, as the last pick applied.
  late AgentModel? _model = widget.current.model;
  late String? _accountId = widget.current.accountId;

  /// The picks on another harness, applied only by a switch.
  AgentModel? _targetModel;
  String? _targetAccountId;

  final Map<String, _Models> _models = {};
  bool _switching = false;

  bool get _onOther => _pluginId != widget.current.pluginId;

  String _nameOf({required String pluginId}) =>
      widget.harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull?.name ??
      PregoBrandLogo.displayNameFor(pluginId);

  @override
  void initState() {
    super.initState();
    unawaited(_load(pluginId: _pluginId));
  }

  Future<void> _load({required String pluginId}) async {
    if (_models.containsKey(pluginId)) return;
    _models[pluginId] = const _ModelsLoading();
    final providers = await widget.loadModels(pluginId: pluginId);
    if (!mounted) return;
    setState(() {
      if (providers == null) {
        // Tried again when the harness is picked again.
        _models[pluginId] = const _ModelsFailed();
        return;
      }
      final initial = pluginId == widget.current.pluginId ? _model : _defaultModel(providers: providers);
      _models[pluginId] = _ModelsLoaded(
        providers: providers,
        sections: const ModelPickerSectionBuilder().build(
          providers: providers,
          selectedProviderID: initial?.providerID ?? "",
          selectedModelID: initial?.modelID ?? "",
        ),
        initial: initial,
      );
      if (_pluginId == pluginId && _onOther) _targetModel = initial;
    });
  }

  /// The harness's default model, at the effort the current one runs at when
  /// it offers it, else at its own default.
  AgentModel? _defaultModel({required List<ProviderInfo> providers}) {
    for (final provider in providers) {
      final picked = _defaults.pickFromProvider(models: provider.models, defaultModelID: provider.defaultModelID);
      if (picked == null) continue;
      final model = AgentModel(providerID: provider.id, modelID: picked.id, variant: null);
      return model.copyWith(
        variant: _selection.switchedModelVariant(providers: providers, model: model, candidates: [_model?.variant]),
      );
    }
    return null;
  }

  void _say({required String title, required String? message}) => PregoPopupAlertPresenter.of(context).show(
    title: title,
    content: PregoPopupAlertContent(message: message),
    variant: PregoPopupAlertsNotificationsVariant.error,
  );

  void _sayBusy() => _say(title: context.loc.sesoriAiSwitchBusy, message: null);

  void _pickHarness({required SesoriEligibleHarness harness}) {
    final loc = context.loc;
    final pluginId = harness.pluginId;
    if (pluginId == _pluginId) return;
    if (_switching) return _sayBusy();
    if (pluginId != widget.current.pluginId) {
      if (!harness.available) {
        return _say(
          title: loc.sesoriAgentHarnessUnavailable(harness.name),
          message: sesoriHarnessUnavailableText(loc: loc, harness: harness),
        );
      }
      if (widget.switchHarness == null) return _say(title: loc.sesoriAiSwitchOlderBridge, message: null);
    }
    setState(() {
      _pluginId = pluginId;
      _targetModel = switch (_models[pluginId]) {
        _ModelsLoaded(:final initial) => initial,
        _ => null,
      };
      _targetAccountId = null;
      if (_models[pluginId] is _ModelsFailed) _models.remove(pluginId);
    });
    unawaited(_load(pluginId: pluginId));
  }

  /// Applies a model pick on the current harness at once, or keeps it for
  /// the switch on another. Picks the effort as the composer does: the one
  /// picked with it, else the one the previous pick ran at, else its default.
  AgentModel? _pickModel({
    required List<ProviderInfo> providers,
    required String providerID,
    required String modelID,
    required SessionVariant? variant,
  }) {
    if (_switching) {
      _sayBusy();
      return null;
    }
    final previous = _onOther ? _targetModel : _model;
    final model = AgentModel(providerID: providerID, modelID: modelID, variant: null);
    final picked = model.copyWith(
      variant: _selection.switchedModelVariant(
        providers: providers,
        model: model,
        candidates: [variant?.id, previous?.variant],
      ),
    );
    if (_onOther) {
      setState(() => _targetModel = picked);
      return picked;
    }
    setState(() => _model = picked);
    unawaited(_applyModel(picked: picked, previous: previous));
    return picked;
  }

  Future<void> _applyModel({required AgentModel picked, required AgentModel? previous}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (await widget.setModel(model: picked)) return;
    presenter.show(title: loc.sesoriAgentModelSetFailed, variant: PregoPopupAlertsNotificationsVariant.error);
    if (mounted && _model == picked) setState(() => _model = previous);
  }

  /// The model list's close: a level or the selected model picked on the
  /// current harness closes the sheet, as in the composer. On another
  /// harness the switch button commits, so the sheet stays.
  void _closeFromModels() {
    if (_onOther) return;
    // ignore: no_slop_linter/avoid_navigator_of, pops the sheet showSesoriAiSheet pushed
    Navigator.of(context).pop();
  }

  Future<void> _pickAccount({required HarnessAccountSummary? account}) async {
    if (_switching) return _sayBusy();
    final accountId = account?.id;
    if (_onOther) {
      setState(() => _targetAccountId = accountId);
      return;
    }
    if (accountId == _accountId) return;
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final pluginId = _pluginId;
    final outcome = await widget.setAccount(accountId: accountId);
    if (outcome == AgentAccountSwitchOutcome.done && mounted) setState(() => _accountId = accountId);
    showSesoriAccountSwitchOutcome(
      presenter: presenter,
      loc: loc,
      outcome: outcome,
      accountText: sesoriAccountText(loc: loc, pluginId: pluginId, account: account),
    );
  }

  Future<void> _switch({required SesoriHarnessSwitch switchHarness}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    // ignore: no_slop_linter/avoid_navigator_of, pops the sheet showSesoriAiSheet pushed
    final navigator = Navigator.of(context);
    final loc = context.loc;
    final harness = _nameOf(pluginId: _pluginId);
    setState(() => _switching = true);
    final outcome = await switchHarness(pluginId: _pluginId, model: _targetModel, accountId: _targetAccountId);
    if (mounted) setState(() => _switching = false);
    final reason = switch (outcome) {
      AgentHarnessSwitchOutcome.done => null,
      AgentHarnessSwitchOutcome.notFound => loc.sesoriAgentAccountNotFound,
      AgentHarnessSwitchOutcome.refused => loc.sesoriAiSwitchRefused,
      AgentHarnessSwitchOutcome.unavailable => loc.sesoriAiSwitchUnavailable(harness),
      AgentHarnessSwitchOutcome.failed => loc.sesoriAgentAccountFailed,
    };
    if (reason == null) {
      // The sheet may have been dismissed while the switch ran.
      if (mounted) navigator.pop();
      presenter.show(
        title: loc.sesoriAgentMoved(widget.name, harness),
        variant: PregoPopupAlertsNotificationsVariant.success,
      );
      return;
    }
    presenter.show(
      title: loc.sesoriAiSwitchFailed(harness),
      content: PregoPopupAlertContent(message: reason),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final pluginId = _pluginId;
    final accounts = widget.accountsOf(pluginId: pluginId);
    final accountId = _onOther ? _targetAccountId : _accountId;
    final switchHarness = widget.switchHarness;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.harnesses.isNotEmpty)
          _ChipRow(
            children: [
              for (final harness in widget.harnesses)
                _Chip(
                  key: Key("sesori-ai-harness-${harness.pluginId}"),
                  leading: PregoBrandLogo(pluginId: harness.pluginId, size: 18, color: null),
                  label: harness.name,
                  selected: harness.pluginId == pluginId,
                  current: harness.pluginId == widget.current.pluginId,
                  dimmed: !harness.available && harness.pluginId != widget.current.pluginId,
                  onTap: () => _pickHarness(harness: harness),
                ),
            ],
          ),
        if (accounts.isNotEmpty) ...[
          const SizedBox(height: PregoSpacing.md),
          _ChipRow(
            children: [
              for (final account in <HarnessAccountSummary?>[null, ...accounts])
                _Chip(
                  key: Key("sesori-ai-account-${account?.id ?? "computer"}"),
                  leading: Icon(TablerRegular.user, size: PregoIconSize.sm, color: context.prego.colors.textTertiary),
                  label: account?.label ?? loc.harnessAccountsComputerLogin,
                  selected: account?.id == accountId,
                  current: false,
                  dimmed: false,
                  onTap: () => unawaited(_pickAccount(account: account)),
                ),
            ],
          ),
        ],
        const SizedBox(height: PregoSpacing.md),
        SizedBox(
          height: _SesoriAiSheet.modelsHeight,
          child: switch (_models[pluginId]) {
            _ModelsFailed() => Center(
              child: Text(
                loc.sesoriAgentModelLoadFailed,
                textAlign: TextAlign.center,
                style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
              ),
            ),
            null || _ModelsLoading() => const Center(child: PregoActivityIndicator(color: null)),
            _ModelsLoaded(:final providers, :final sections) => ModelPicker(
              key: ValueKey(pluginId),
              sections: sections,
              showsEveryModel: false,
              selected: _onOther ? _targetModel : _model,
              onModelSelected: ({required providerID, required modelID, required variant}) =>
                  _pickModel(providers: providers, providerID: providerID, modelID: modelID, variant: variant),
              onClose: _closeFromModels,
              account: null,
            ),
          },
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: AlignmentDirectional.topCenter,
          child: switch ((_onOther, switchHarness)) {
            (true, final switchHarness?) => _SwitchFooter(
              note: [
                loc.sesoriAiSwitchNote(widget.name, _nameOf(pluginId: pluginId)),
                if (widget.busy) loc.sesoriAiSwitchTurnStops,
              ].join(" "),
              label: loc.sesoriAiSwitch(_nameOf(pluginId: pluginId)),
              switching: _switching,
              onSwitch: () => unawaited(_switch(switchHarness: switchHarness)),
            ),
            _ => const SizedBox(width: double.infinity, height: PregoSpacing.md),
          },
        ),
      ],
    );
  }
}

/// What a switch does, and the button that makes it.
class const _SwitchFooter({
  required final String note,
  required final String label,
  required final bool switching,
  required final VoidCallback onSwitch,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg, bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.lg,
        children: [
          Text(note, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
          PregoButtonsSolid(
            key: const Key("sesori-ai-switch"),
            label: label,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.xl,
            fullWidth: true,
            isLoading: switching,
            onPressed: onSwitch,
          ),
        ],
      ),
    );
  }
}

/// A row of chips that scrolls sideways when it overflows.
class const _ChipRow({required final List<Widget> children}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(spacing: PregoSpacing.md, children: children),
  );
}

/// A pill to pick: [selected] outlines it, [current] marks what runs now
/// with a check, and [dimmed] greys a choice that cannot be picked now,
/// whose tap says why.
class const _Chip({
  super.key,
  required final Widget leading,
  required final String label,
  required final bool selected,
  required final bool current,
  required final bool dimmed,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const double _height = 40;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final borderRadius = BorderRadius.circular(PregoRadius.full);
    final foreground = switch ((selected, dimmed)) {
      (true, _) => prego.colors.textPrimary,
      (false, true) => prego.colors.textTertiary,
      (false, false) => prego.colors.textSecondary,
    };
    return Semantics(
      selected: selected,
      button: true,
      child: PregoTappable(
        onTap: onTap,
        borderRadius: borderRadius,
        containerBuilder: (child) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: _height,
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg),
          decoration: BoxDecoration(
            color: selected ? prego.colors.bgSecondary : null,
            borderRadius: borderRadius,
            border: Border.all(color: selected ? prego.colors.borderSelected : prego.colors.borderSecondary),
          ),
          child: child,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: PregoSpacing.sm,
          children: [
            Opacity(opacity: dimmed ? 0.5 : 1, child: leading),
            Text(label, style: prego.textTheme.textSm.medium.copyWith(color: foreground)),
            if (current) Icon(TablerRegular.check, size: PregoIconSize.sm, color: prego.colors.textTertiary),
          ],
        ),
      ),
    );
  }
}
