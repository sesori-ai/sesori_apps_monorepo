import "dart:async";

import "package:flutter/services.dart" show HapticFeedback;
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart"
    show FastModeControl, FastModeToggleDecision, ModelOrbits, ModelPickerSection, ModelPickerSectionBuilder;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "composer_chip_presence.dart";
import "fast_mode_toggle.dart";
import "model_effort/model_effort_chip.dart";
import "model_effort/orbits_picker.dart";
import "model_picker.dart";

/// The composer's options strip: one small tune control that opens the
/// session's options, the fast-mode pill, and [trailing] status chips.
///
/// The options menu lists a Model row, reading `Opus 5.5 · High`, and a Mode
/// row only when [agents] offers more than one agent to choose from. The Model
/// row opens the orbits picker on a touch composer whose catalog fits it
/// ([modelOrbits]), else the searchable [ModelPicker]; the Mode row opens the
/// agent list. Both open from the tune control, where the menu was.
///
/// The widget owns the menu contents, so it receives the selectable data and
/// the selection callbacks directly rather than a "open picker" callback.
class const AgentModelButtons({
  super.key,
  required final PregoComposerSurfaceStyle surfaceStyle,

  /// The agents the Mode row offers. The session's cubit leaves this empty
  /// where it offers no choice, such as Sesori's own chat.
  required final List<AgentInfo> agents,
  required final String? selectedAgent,
  required final ValueChanged<String> onAgentSelected,
  required final List<ProviderInfo> providers,
  required final AgentModel? selectedAgentModel,
  required final ModelSelectionHandler onModelSelected,

  /// The orbits picker's content, or null when the catalog does not fit it.
  required final ModelOrbits? modelOrbits,

  /// How the fast-mode pill shows for the selected model.
  required final FastModeControl fastModeControl,

  /// Decides what a tap on the fast-mode pill does, read at tap time.
  required final FastModeToggleDecision? Function() decideFastModeToggle,
  required final ValueChanged<bool> onFastModeChanged,

  /// Whether the strip hugs its controls at the leading edge (pointer shells)
  /// instead of spanning the composer's width (touch shells).
  required final bool compact,

  /// Keeps the committed options as they are: the tune control says why
  /// instead of opening the menu, and the fast-mode pill does not toggle.
  required final bool readOnly,

  /// Status chips after the selectors, such as the session's YOLO chip.
  required final List<Widget> trailing,

  /// A status chip after [trailing] that comes and goes while the composer is
  /// up, such as the session's wake-ups, or null while there is none. It grows
  /// in and folds away with its gap, so the other controls ease rather than
  /// jump.
  required final Widget? transientTrailing,

  /// The orchestrator's account entry inside the model pickers, or null.
  required final ComposerAccountEntry? account,
}) extends StatefulWidget {
  /// The options menu's Model row.
  static const Key modelRowKey = ValueKey("composer-options-model");

  /// The options menu's Mode row.
  static const Key modeRowKey = ValueKey("composer-options-mode");

  @override
  State<AgentModelButtons> createState() => _AgentModelButtonsState();
}

class _AgentModelButtonsState() extends State<AgentModelButtons> {
  /// Pre-sorted, provider-grouped model sections for the model picker.
  /// Grouping/sorting a large catalog is non-trivial, so it is memoized here
  /// and only rebuilt when the provider catalog or selection changes — never
  /// on the frequent composer rebuilds that streaming triggers. The picker's
  /// search is a cheap `contains` pass over these precomputed sections.
  List<ModelPickerSection> _modelSections = const [];

  @override
  void initState() {
    super.initState();
    _rebuildModelSections();
  }

  @override
  void didUpdateWidget(AgentModelButtons oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.providers, widget.providers) ||
        oldWidget.selectedAgentModel?.providerID != widget.selectedAgentModel?.providerID ||
        oldWidget.selectedAgentModel?.modelID != widget.selectedAgentModel?.modelID) {
      _rebuildModelSections();
    }
  }

  void _rebuildModelSections() {
    final selected = widget.selectedAgentModel;
    _modelSections = const ModelPickerSectionBuilder().build(
      providers: widget.providers,
      selectedProviderID: selected?.providerID ?? "",
      selectedModelID: selected?.modelID ?? "",
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    // One agent is no choice: the Mode row appears only when there is another.
    final selectedAgent = widget.agents.length > 1 ? widget.selectedAgent : null;
    // The square pills draw their own halos, around the visible pill only.
    final options = _OptionsMenu(
      surfaceStyle: widget.surfaceStyle,
      readOnly: widget.readOnly,
      agents: widget.agents,
      selectedAgent: selectedAgent,
      onAgentSelected: widget.onAgentSelected,
      providers: widget.providers,
      sections: _modelSections,
      selected: widget.selectedAgentModel,
      onModelSelected: widget.onModelSelected,
      // The pointer layout opens the model list.
      orbits: compact ? null : widget.modelOrbits,
      fastModeControl: widget.fastModeControl,
      decideFastModeToggle: widget.decideFastModeToggle,
      onFastModeChanged: widget.onFastModeChanged,
      account: widget.account,
    );
    final fastModeButton = widget.fastModeControl == FastModeControl.hidden
        ? null
        : _FastModeButton(
            surfaceStyle: widget.surfaceStyle,
            readOnly: widget.readOnly,
            control: widget.fastModeControl,
            decide: widget.decideFastModeToggle,
            onFastModeChanged: widget.onFastModeChanged,
          );
    final pills = [
      // On touch the square pills' 44 pt hit areas touch, which keeps their
      // visible gap.
      if (compact) ...[options, ?fastModeButton] else Row(children: [options, ?fastModeButton]),
      // On touch the status chips sit at the strip's end.
      if (!compact) const Spacer(),
      for (final chip in widget.trailing) _pillHalo(reachesLayerBottom: false, child: chip),
    ];
    final transientTrailing = widget.transientTrailing;
    final row = _pillRow(
      compact: compact,
      pills: pills,
      presence: ComposerChipPresence(
        gap: _pillGap,
        chip: transientTrailing == null ? null : _pillHalo(reachesLayerBottom: false, child: transientTrailing),
      ),
    );
    // Under a pointer they sit on the composer's action row, in its line.
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    if (PregoInteractionScope.of(context) == PregoInteractionMode.pointer) return row;
    // The 44 pt touch targets fill the strip's old 6 pt and 2 pt padding.
    return SizedBox(height: _touchTarget, child: row);
  }
}

/// What a session that cannot prompt ran with, where its composer would sit:
/// the agent and the model as pills, showing their values without opening any
/// picker. A value that is unknown leaves its pill out.
class const ReadOnlyAgentModelPills({
  super.key,
  required final List<AgentInfo> agents,
  required final String? agent,
  required final List<ProviderInfo> providers,
  required final AgentModel? model,

  /// Whether each pill hugs its label at the leading edge (pointer shells)
  /// instead of sharing the strip's width equally (touch shells).
  required final bool compact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final agent = this.agent;
    final model = this.model;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    // The bottom-most row: its halos run on to the bottom edge, so nothing
    // shows below the pills.
    Widget halo(Widget child) => _pillHalo(reachesLayerBottom: true, child: child);
    Widget pill({required IconData icon, required String label}) => _pickerButton(
      pointer: pointer,
      hugLabel: compact,
      leadingIcon: icon,
      label: label,
      surfaceStyle: PregoComposerSurfaceStyle.subtle,
      onPressed: null,
    );
    // As in the composer, a harness with a single agent has none to name.
    final agentPill = agents.length > 1 && agent != null ? pill(icon: TablerRegular.robot, label: agent) : null;
    final modelLabel = model == null
        ? null
        : (name: _resolveModelName(context, providers: providers, selected: model), level: model.variant);
    final pills = [
      if (compact) ...[
        if (agentPill != null) _pickerSlot(compact: true, child: halo(agentPill)),
        if (modelLabel != null)
          _pickerSlot(
            compact: true,
            child: halo(
              pill(
                icon: TablerRegular.cpu,
                label: _modelEffortText(name: modelLabel.name, level: modelLabel.level),
              ),
            ),
          ),
      ] else ...[
        // Laid out as the live touch composer: the chip leads, the agent ends.
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: modelLabel == null
                ? const SizedBox.shrink()
                : halo(
                    ModelEffortChip(
                      name: modelLabel.name,
                      level: modelLabel.level,
                      fast: false,
                      showsCaret: false,
                      surfaceStyle: PregoComposerSurfaceStyle.subtle,
                    ),
                  ),
          ),
        ),
        if (agentPill != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _endAlignedPickerMaxWidth),
            child: halo(agentPill),
          ),
      ],
    ];
    if (modelLabel == null && agentPill == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16, 6, 16, MediaQuery.paddingOf(context).bottom + 8),
      child: _pillRow(compact: compact, pills: pills, presence: null),
    );
  }
}

/// A pill's own halo. The row has none, so transcript words between the pills
/// stay readable; the halos still merge across the narrow gaps.
Widget _pillHalo({required bool reachesLayerBottom, required Widget child}) =>
    PregoPageHalo(radius: PregoRadius.full, reachesLayerBottom: reachesLayerBottom, child: child);

const double _pillGap = 8;

/// Hugging pointer pills sit leading-aligned; touch pills fill the strip. A
/// [presence] ends the row with its own gap, so a chip coming or going there
/// moves the pills smoothly.
Widget _pillRow({required bool compact, required List<Widget> pills, required Widget? presence}) {
  final size = compact ? MainAxisSize.min : MainAxisSize.max;
  final pillsRow = Row(mainAxisSize: size, spacing: _pillGap, children: pills);
  final row = presence == null
      ? pillsRow
      : Row(
          mainAxisSize: size,
          children: [
            if (compact) Flexible(child: pillsRow) else Expanded(child: pillsRow),
            presence,
          ],
        );
  return compact ? Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: row) : row;
}

/// A pill's share of the strip: a pointer (compact) pill hugs its label up to a
/// cap, while touch pills split the width equally.
Widget _pickerSlot({required bool compact, required Widget child}) {
  if (!compact) return Expanded(child: child);
  return Flexible(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: child,
    ),
  );
}

/// A picker's glyphs, caret and padding take about 68 points; below this width
/// its label would show only a few characters.
const double _minLabelledPickerWidth = 96;

/// How wide a picker at the end of the model and effort chip's row may hug its
/// label, so the chip keeps room for its model name.
const double _endAlignedPickerMaxWidth = 140;

/// The pill for one picker. Any pill drops to its glyph when its share of the
/// row is too narrow for a readable label. A labelled pointer pill hugs its
/// label, while a touch pill fills its share. Without [onPressed] the pill
/// only shows its value.
Widget _pickerButton({
  required bool hugLabel,
  required IconData leadingIcon,
  required String label,
  required PregoComposerSurfaceStyle surfaceStyle,
  required VoidCallback? onPressed,
  required bool pointer,
}) {
  Widget pill({required bool showLabel}) => PregoPickerButton(
    leadingIcon: leadingIcon,
    label: label,
    showLabel: showLabel,
    surfaceStyle: surfaceStyle,
    onPressed: onPressed,
    plain: pointer,
  );
  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < _minLabelledPickerWidth) return pill(showLabel: false);
      final labelled = pill(showLabel: true);
      return hugLabel ? IntrinsicWidth(child: labelled) : labelled;
    },
  );
}

// ── Options menu ─────────────────────────────────────────────────────────────

/// The tune control and the options menu it opens. The menu's Model row opens
/// the orbits picker or the model list, and its Mode row the agent list; each
/// opens from the tune control as the menu closes.
class const _OptionsMenu({
  required final PregoComposerSurfaceStyle surfaceStyle,
  required final bool readOnly,
  required final List<AgentInfo> agents,

  /// The agent the Mode row shows, or null when there is no Mode row.
  required final String? selectedAgent,
  required final ValueChanged<String> onAgentSelected,
  required final List<ProviderInfo> providers,
  required final List<ModelPickerSection> sections,
  required final AgentModel? selected,
  required final ModelSelectionHandler onModelSelected,

  /// The orbits picker's content, or null when the Model row opens the list.
  required final ModelOrbits? orbits,
  required final FastModeControl fastModeControl,
  required final FastModeToggleDecision? Function() decideFastModeToggle,
  required final ValueChanged<bool> onFastModeChanged,
  required final ComposerAccountEntry? account,
}) extends StatefulWidget {
  @override
  State<_OptionsMenu> createState() => _OptionsMenuState();
}

class _OptionsMenuState() extends State<_OptionsMenu> {
  /// The tune control, which the orbits picker centres its rings on.
  final _tuneKey = GlobalKey();

  void _openOrbits({required ModelOrbits orbits, required VoidCallback openModelList}) {
    final box = _tuneKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    unawaited(playOrbitsHaptic(play: HapticFeedback.lightImpact));
    unawaited(
      showOrbitsPicker(
        context: context,
        anchorRect: box.localToGlobal(Offset.zero) & box.size,
        orbits: orbits,
        onModelSelected: widget.onModelSelected,
        onShowAllModels: openModelList,
        fastModeControl: widget.fastModeControl,
        decideFastModeToggle: widget.decideFastModeToggle,
        onFastModeChanged: widget.onFastModeChanged,
        account: widget.account,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final selectedAgent = widget.selectedAgent;
    final selected = widget.selected;
    final modelText = _modelEffortText(
      name: _resolveModelName(context, providers: widget.providers, selected: selected),
      level: selected?.variant,
    );
    const chevron = Icon(TablerRegular.chevron_right, size: PregoIconSize.sm);
    return PregoPickerPopover(
      pointerWidth: 300,
      onClosed: null,
      // Opened by the Model row, or by the orbits' "All N models", which lists
      // every model, not one per family.
      contentBuilder: (context, close) => ModelPicker(
        sections: widget.sections,
        showsEveryModel: widget.orbits != null,
        selected: selected,
        onModelSelected: widget.onModelSelected,
        onClose: close,
        account: widget.account,
      ),
      triggerBuilder: (context, toggleModelList) {
        // The list wants the keyboard's space.
        void openModelList() {
          FocusManager.instance.primaryFocus?.unfocus();
          toggleModelList();
        }

        return PregoAnchorMenu(
          flat: true,
          menuWidth: 240,
          menuMaxHeight: PregoPickerPopover.maxHeight,
          entriesBuilder: () => [
            PregoMenuLabel(text: loc.sessionDetailOptionsMode),
            for (final agent in widget.agents)
              PregoMenuItem(
                title: agent.name,
                subtitle: agent.description,
                isSelected: agent.name == selectedAgent,
                shortcutLabel: null,
                onTap: () => widget.onAgentSelected(agent.name),
              ),
          ],
          triggerBuilder: (context, openModes) => PregoAnchorMenu(
            flat: true,
            menuWidth: 260,
            entriesBuilder: () => [
              PregoMenuItem(
                key: AgentModelButtons.modelRowKey,
                title: loc.sessionDetailOptionsModel,
                subtitle: modelText,
                leadingIcon: TablerRegular.cpu,
                trailing: chevron,
                isSelected: false,
                shortcutLabel: null,
                onTap: () => switch (widget.orbits) {
                  final orbits? => _openOrbits(orbits: orbits, openModelList: openModelList),
                  null => openModelList(),
                },
              ),
              if (selectedAgent != null)
                PregoMenuItem(
                  key: AgentModelButtons.modeRowKey,
                  title: loc.sessionDetailOptionsMode,
                  subtitle: selectedAgent,
                  leadingIcon: TablerRegular.robot,
                  trailing: chevron,
                  isSelected: false,
                  shortcutLabel: null,
                  onTap: openModes,
                ),
            ],
            triggerBuilder: (context, openOptions) => _SquarePill(
              key: _tuneKey,
              surfaceStyle: widget.surfaceStyle,
              label: selectedAgent == null ? loc.sessionDetailOptionsModel : loc.sessionDetailOptionsModelAndMode,
              icon: TablerRegular.adjustments_horizontal,
              color: context.prego.colors.textSecondary,
              toggled: null,
              onTap: widget.readOnly ? () => _explainLocked(context) : openOptions,
            ),
          ),
        );
      },
    );
  }
}

/// A launch's options are committed until its session loads: a tap says so
/// rather than doing nothing.
void _explainLocked(BuildContext context) {
  PregoPopupAlertPresenter.of(context).show(title: context.loc.sessionDetailOptionsLocked);
}

/// Square ⚡ pill that toggles fast mode. It is highlighted while on and dimmed
/// while the account cannot use fast mode; a tap then explains why.
class const _FastModeButton({
  required final PregoComposerSurfaceStyle surfaceStyle,
  required final bool readOnly,
  required final FastModeControl control,
  required final FastModeToggleDecision? Function() decide,
  required final ValueChanged<bool> onFastModeChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final (icon, color) = switch (control) {
      // The yellowest warning step per theme; dark utility scales run in reverse.
      FastModeControl.on => (
        TablerRegular.bolt,
        switch (prego.colors.brightness) {
          Brightness.dark => prego.colors.utilityWarning700,
          Brightness.light => prego.colors.utilityWarning500,
        },
      ),
      FastModeControl.off => (TablerRegular.bolt, prego.colors.textSecondary),
      FastModeControl.unavailable || FastModeControl.hidden => (TablerRegular.bolt_off, prego.colors.fgDisabled),
    };
    return _SquarePill(
      surfaceStyle: surfaceStyle,
      label: context.loc.sessionDetailFastMode,
      icon: icon,
      color: color,
      toggled: control == FastModeControl.on,
      onTap: readOnly
          ? () => _explainLocked(context)
          : () => unawaited(toggleFastMode(context: context, decide: decide, onFastModeChanged: onFastModeChanged)),
    );
  }
}

/// A square glyph pill on the composer surface, the size and corners of the
/// row's status chips (`PregoComposerChip`), with its [label] as tooltip and
/// for screen readers. On touch it takes a 44 pt hit area around its 36 pt
/// visual.
class const _SquarePill({
  super.key,
  required final PregoComposerSurfaceStyle surfaceStyle,
  required final String label,
  required final IconData icon,
  required final Color color,

  /// Whether the pill is a switch that is on, or null when it is a button.
  required final bool? toggled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final borderRadius = BorderRadius.circular(pointer ? PregoRadius.md : PregoRadius.full);
    return _touchHitArea(
      pointer: pointer,
      onTap: onTap,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          toggled: toggled,
          label: label,
          onTap: onTap,
          excludeSemantics: true,
          child: _pillHalo(
            reachesLayerBottom: false,
            child: SizedBox.square(
              dimension: pointer ? 28 : 36,
              child: DecoratedBox(
                decoration: pregoComposerSurfaceDecoration(
                  prego: prego,
                  style: surfaceStyle,
                  borderRadius: borderRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(1),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: borderRadius,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      mouseCursor: WidgetStateMouseCursor.clickable,
                      onTap: onTap,
                      borderRadius: borderRadius,
                      child: Center(
                        child: Icon(icon, size: PregoIconSize.sm, color: color),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Touch targets are at least 44 pt; taps around the visible pill land here.
Widget _touchHitArea({required bool pointer, required VoidCallback onTap, required Widget child}) => pointer
    ? child
    : GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: _touchTarget,
          child: Center(child: child),
        ),
      );

const double _touchTarget = 44;

// ── Shared menu pieces ─────────────────────────────────────────────────────

String _resolveModelName(
  BuildContext context, {
  required List<ProviderInfo> providers,
  required AgentModel? selected,
}) {
  final providerID = selected?.providerID;
  final modelID = selected?.modelID;
  final fallback = context.loc.sessionDetailModelFallback;
  if (providerID == null || modelID == null) return fallback;
  for (final provider in providers) {
    if (provider.id == providerID) {
      final model = provider.models[modelID];
      if (model != null) return model.name;
    }
  }
  return modelID.isNotEmpty ? modelID : fallback;
}

/// The model and its effort as the pointer pill reads them, `Opus 5.5 · High`,
/// or only the model when it has no effort.
String _modelEffortText({required String name, required String? level}) =>
    level == null ? name : "$name · ${effortLevelWord(level: level)}";
