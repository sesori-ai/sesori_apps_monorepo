import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart"
    show ModelPickerSection, ModelPickerSectionBuilder, SessionSelectionCalculator;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../session_detail/widgets/model_effort/model_effort_chip.dart";
import "../session_detail/widgets/model_picker.dart";

/// An agent's model as its page reads it, `gpt-6.3-astra · High`.
String sesoriAgentModelText({required AgentModel model}) {
  final variant = model.variant;
  return variant == null ? model.modelID : "${model.modelID} · ${effortLevelWord(level: variant)}";
}

/// Lets the user pick the model and effort an agent runs on, from the models
/// [loadModels] lists, with the composer's [ModelPicker]. Returns the last
/// pick, also when the sheet is dismissed after it, or null when nothing was
/// picked.
Future<AgentModel?> showSesoriAgentModelSheet({
  required BuildContext context,
  required Future<List<ProviderInfo>?> Function() loadModels,
  required AgentModel? selected,
}) async {
  final choice = _ModelChoice();
  await showPregoModal<void>(
    context: context,
    title: context.loc.sesoriAgentModel,
    builder: (_) => _AgentModelPicker(loadModels: loadModels, selected: selected, choice: choice),
  );
  return choice.model;
}

/// The pick the open sheet holds, read once it closes however it closed.
final class _ModelChoice() {
  AgentModel? model;
}

class const _AgentModelPicker({
  required final Future<List<ProviderInfo>?> Function() loadModels,
  required final AgentModel? selected,
  required final _ModelChoice choice,
}) extends StatefulWidget {
  @override
  State<_AgentModelPicker> createState() => _AgentModelPickerState();
}

class _AgentModelPickerState() extends State<_AgentModelPicker> {
  static const SessionSelectionCalculator _selection = SessionSelectionCalculator();

  /// Null while the models load.
  ({List<ProviderInfo> providers, List<ModelPickerSection> sections})? _models;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final providers = await widget.loadModels();
    if (!mounted) return;
    final selected = widget.selected;
    setState(() {
      if (providers == null) {
        _failed = true;
        return;
      }
      _models = (
        providers: providers,
        sections: const ModelPickerSectionBuilder().build(
          providers: providers,
          selectedProviderID: selected?.providerID ?? "",
          selectedModelID: selected?.modelID ?? "",
        ),
      );
    });
  }

  /// Switches to the model at the effort picked with it, else the one the
  /// previous pick ran at when the model offers it, else its default, as the
  /// composer does.
  AgentModel _pick({
    required List<ProviderInfo> providers,
    required String providerID,
    required String modelID,
    required SessionVariant? variant,
  }) {
    final model = AgentModel(providerID: providerID, modelID: modelID, variant: null);
    final picked = model.copyWith(
      variant: _selection.switchedModelVariant(
        providers: providers,
        model: model,
        candidates: [variant?.id, (widget.choice.model ?? widget.selected)?.variant],
      ),
    );
    widget.choice.model = picked;
    return picked;
  }

  @override
  Widget build(BuildContext context) {
    final models = _models;
    return SizedBox(
      height: 440,
      child: switch ((models, _failed)) {
        (_, true) => Center(
          child: Text(
            context.loc.sesoriAgentModelLoadFailed,
            textAlign: TextAlign.center,
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
        ),
        (null, _) => const Center(child: PregoActivityIndicator(color: null)),
        (final models?, _) => ModelPicker(
          sections: models.sections,
          showsEveryModel: false,
          selected: widget.selected,
          onModelSelected: ({required providerID, required modelID, required variant}) =>
              _pick(providers: models.providers, providerID: providerID, modelID: modelID, variant: variant),
          // ignore: no_slop_linter/avoid_navigator_of, pops the sheet showSesoriAgentModelSheet pushed
          onClose: () => Navigator.of(context).pop(),
          account: null,
        ),
      },
    );
  }
}
