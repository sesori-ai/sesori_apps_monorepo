import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:rxdart/rxdart.dart" show ValueStream;
import "package:sesori_dart_core/sesori_dart_core.dart"
    show
        AgentHarnessSwitchOutcome,
        SesoriAiAccountApplied,
        SesoriAiAccountKept,
        SesoriAiAccountRefused,
        SesoriAiCatalogFailed,
        SesoriAiCatalogLoaded,
        SesoriAiCatalogLoading,
        SesoriAiCubit,
        SesoriAiModelPicked,
        SesoriAiModelRefused,
        SesoriAiRefusal,
        SesoriAiShown,
        SesoriAiSwitchEnded,
        SesoriAiSwitchRefused,
        SesoriAiWrites;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../session_detail/widgets/model_effort/model_effort_chip.dart";
import "../session_detail/widgets/model_picker.dart";
import "sesori_agent_account_sheet.dart";
import "sesori_first_run_view.dart";

/// What an agent or Sesori runs on, as the control opening its AI sheet reads
/// it: `Codex · GPT-6.3 Astra · High · Work`, its harness, model and effort
/// (the harness's default while its session has none stored), and its added
/// account when it runs on one. While [ai] or its model's name is still being
/// read, the model and effort are left out, so they show once, as they stay.
String sesoriAiText({
  required AppLocalizations loc,
  required String pluginId,
  required SesoriAiShown? ai,
  required HarnessAccountSummary? account,
}) {
  return [
    PregoBrandLogo.displayNameFor(ai?.current.pluginId ?? pluginId),
    if (ai != null)
      ...switch ((ai.current.model, ai.modelName)) {
        (null, _) => [loc.sesoriAgentModelDefault],
        (_?, null) => const <String>[],
        (AgentModel(:final variant), final name?) => [
          name,
          if (variant != null) effortLevelWord(level: variant),
        ],
      },
    if (account != null) account.label,
  ].join(" · ");
}

/// The AI sheet: the harness, model, effort and account the agent [name], or
/// Sesori, runs on, picked together.
///
/// It shows what [writes] holds the agent runs on, starting from [opened] and
/// following it as it changes. On that harness a model, effort or account pick applies at once,
/// from the next turn. Another harness from [harnesses] applies nothing on
/// tap: the sheet's footer says what a switch does, and its button moves to
/// the harness, model, effort and account in one go. [canSwitch] is false when
/// the computer's Sesori cannot switch it; a tap on another harness then says
/// so. [busy] says, as it changes while the sheet is open, whether a turn is
/// running, which a switch or an account pick stops. [writes] is the agent's queue from
/// [SesoriAiWriteService], which writes every pick and move in pick order
/// across sheets.
Future<void> showSesoriAiSheet({
  required BuildContext context,
  required String name,
  required List<SesoriEligibleHarness> harnesses,
  required SesoriAiShown opened,
  required ValueStream<bool> busy,
  required Future<List<ProviderInfo>?> Function({required String pluginId}) loadModels,
  required List<HarnessAccountSummary> Function({required String pluginId}) accountsOf,
  required bool canSwitch,
  required SesoriAiWrites writes,
}) => showPregoModal<void>(
  context: context,
  title: context.loc.sesoriAiTitle(name),
  // A sized body on touch, so the switch footer sits at the sheet's bottom
  // and never needs a scroll; the dialog keeps its natural height. Full
  // height, since the chips, list and footer fill most phones anyway and a
  // short screen at large text needs every point for the footer.
  bodySize: PregoBottomSheetBodySize.full,
  builder: (_) => BlocProvider(
    create: (_) => SesoriAiCubit(
      opened: opened,
      harnesses: harnesses,
      loadModels: loadModels,
      canSwitch: canSwitch,
      writes: writes,
    ),
    child: _SesoriAiSheet(name: name, harnesses: harnesses, busy: busy, accountsOf: accountsOf),
  ),
);

class const _SesoriAiSheet({
  required final String name,
  required final List<SesoriEligibleHarness> harnesses,
  required final ValueStream<bool> busy,
  required final List<HarnessAccountSummary> Function({required String pluginId}) accountsOf,
}) extends StatefulWidget {
  /// The model list's height where the screen has room, kept while models
  /// load or the harness changes, so nothing under the finger moves.
  static const double modelsHeight = 380;

  /// The least height the model list keeps at normal text, enough for its
  /// search field, a section and a model or two. It grows with the text.
  static const double minModelsHeight = 200;

  /// The least height for the list above a pinned footer at normal text. It
  /// grows with the text.
  static const double minPinnedHeight = 250;

  @override
  State<_SesoriAiSheet> createState() => _SesoriAiSheetState();
}

class _SesoriAiSheetState() extends State<_SesoriAiSheet> {
  /// Lists every model of the shown harness, not one per family.
  bool _everyModel = false;

  /// Whether a turn runs now. Followed for the sheet's whole life, whichever
  /// harness it shows, so the switch footer is right whenever it appears.
  late bool _busy = widget.busy.value;
  late final StreamSubscription<bool> _busyChanges;

  @override
  void initState() {
    super.initState();
    _busyChanges = widget.busy.listen((busy) => setState(() => _busy = busy));
  }

  @override
  void dispose() {
    unawaited(_busyChanges.cancel());
    super.dispose();
  }

  String _nameOf({required String pluginId}) =>
      widget.harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull?.name ??
      PregoBrandLogo.displayNameFor(pluginId);

  void _say({required String title, required String? message}) => PregoPopupAlertPresenter.of(context).show(
    title: title,
    content: PregoPopupAlertContent(message: message),
    variant: PregoPopupAlertsNotificationsVariant.error,
  );

  void _refused({required SesoriAiRefusal refusal, required String pluginId}) {
    final loc = context.loc;
    switch (refusal) {
      case SesoriAiRefusal.switching:
        _say(title: loc.sesoriAiSwitchBusy, message: null);
      case SesoriAiRefusal.loadingModels:
        _say(title: loc.sesoriAiSwitchLoading(_nameOf(pluginId: pluginId)), message: null);
      case SesoriAiRefusal.olderBridge:
        _say(title: loc.sesoriAiSwitchOlderBridge, message: null);
      case SesoriAiRefusal.harnessUnavailable:
        final harness = widget.harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull;
        _say(
          title: loc.sesoriAgentHarnessUnavailable(_nameOf(pluginId: pluginId)),
          message: harness == null ? null : sesoriHarnessUnavailableText(loc: loc, reason: harness.unavailableReason),
        );
    }
  }

  void _pickHarness({required String pluginId}) {
    final refusal = context.read<SesoriAiCubit>().pickHarness(pluginId: pluginId);
    if (refusal != null) return _refused(refusal: refusal, pluginId: pluginId);
    setState(() => _everyModel = false);
  }

  AgentModel? _pickModel({required String providerID, required String modelID, required SessionVariant? variant}) {
    final cubit = context.read<SesoriAiCubit>();
    switch (cubit.pickModel(providerID: providerID, modelID: modelID, variant: variant?.id)) {
      case SesoriAiModelRefused(:final refusal):
        _refused(refusal: refusal, pluginId: cubit.state.pluginId);
        return null;
      case SesoriAiModelPicked(:final model, :final saved):
        if (saved != null) unawaited(_sayIfUnsaved(saved: saved));
        return model;
    }
  }

  Future<void> _sayIfUnsaved({required Future<bool> saved}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (await saved) return;
    presenter.show(title: loc.sesoriAgentModelSetFailed, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  /// The model list's close: a level or the selected model picked on the
  /// current harness closes the sheet, as in the composer. On another
  /// harness the switch button commits, so the sheet stays.
  void _closeFromModels() {
    if (context.read<SesoriAiCubit>().state.onOther) return;
    context.popModal();
  }

  Future<void> _pickAccount({required HarnessAccountSummary? account}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final cubit = context.read<SesoriAiCubit>();
    final pluginId = cubit.state.pluginId;
    switch (await cubit.pickAccount(accountId: account?.id)) {
      case SesoriAiAccountRefused(:final refusal):
        if (mounted) _refused(refusal: refusal, pluginId: pluginId);
      case SesoriAiAccountKept():
        return;
      case SesoriAiAccountApplied(:final accountId, :final outcome):
        // Picks made meanwhile queue behind this one; the answer is the newest's.
        final saved = widget.accountsOf(pluginId: pluginId).where((summary) => summary.id == accountId).firstOrNull;
        showSesoriAccountSwitchOutcome(
          presenter: presenter,
          loc: loc,
          outcome: outcome,
          accountText: sesoriAccountText(loc: loc, pluginId: pluginId, account: saved),
        );
    }
  }

  Future<void> _switch() async {
    final presenter = PregoPopupAlertPresenter.of(context);
    // ignore: no_slop_linter/avoid_navigator_of, pops the sheet showSesoriAiSheet pushed
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final loc = context.loc;
    final cubit = context.read<SesoriAiCubit>();
    final pluginId = cubit.state.pluginId;
    final harness = _nameOf(pluginId: pluginId);
    final outcome = switch (await cubit.switchHarness()) {
      SesoriAiSwitchRefused(:final refusal) => () {
        if (mounted) _refused(refusal: refusal, pluginId: pluginId);
        return null;
      }(),
      SesoriAiSwitchEnded(:final outcome) => outcome,
    };
    if (outcome == null) return;
    final reason = switch (outcome) {
      AgentHarnessSwitchOutcome.done => null,
      AgentHarnessSwitchOutcome.notFound => loc.sesoriAgentAccountNotFound,
      AgentHarnessSwitchOutcome.refused => loc.sesoriAiSwitchRefused,
      AgentHarnessSwitchOutcome.unavailable => loc.sesoriAiSwitchUnavailable(harness),
      AgentHarnessSwitchOutcome.failed => loc.sesoriAgentAccountFailed,
    };
    if (reason == null) {
      // The sheet may have been dismissed while the switch ran: pop only
      // while it is still the top route, never the page under it.
      if (route != null && route.isCurrent) navigator.pop();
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
    final state = context.watch<SesoriAiCubit>().state;
    final pluginId = state.pluginId;
    final accounts = widget.accountsOf(pluginId: pluginId);
    final accountId = state.selectedAccountId;
    final catalog = state.catalogs[pluginId];
    final models = switch (catalog) {
      SesoriAiCatalogLoaded(:final sections) => [for (final section in sections) ...section.models],
      null || SesoriAiCatalogLoading() || SesoriAiCatalogFailed() => const <Never>[],
    };
    final growth = MediaQuery.textScalerOf(context).growthOf(style: context.prego.textTheme.textSm.regular);
    final least = _SesoriAiSheet.minModelsHeight * growth;
    return LayoutBuilder(
      builder: (context, sheet) {
        // Large text on a short screen leaves too little above a pinned footer,
        // so there the footer scrolls with the rest. The same widgets either
        // way, so a keyboard opening keeps the search field's focus.
        final cramped = context.hasLargeText && sheet.maxHeight < _SesoriAiSheet.minPinnedHeight * growth;
        return SingleChildScrollView(
          primary: false,
          physics: cramped ? null : const NeverScrollableScrollPhysics(),
          clipBehavior: cramped ? Clip.hardEdge : Clip.none,
          child: ConstrainedBox(
            constraints: sheet.copyWith(maxHeight: cramped ? double.infinity : null),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The chips and the model list scroll together above the pinned
                // footer, so a short or landscape screen still leaves the list room.
                Flexible(
                  child: CustomScrollView(
                    shrinkWrap: true,
                    physics: cramped ? const NeverScrollableScrollPhysics() : null,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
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
                                      detail: null,
                                      selected: harness.pluginId == pluginId,
                                      current: harness.pluginId == state.currentPluginId,
                                      pending: false,
                                      dimmed: !harness.available && harness.pluginId != state.currentPluginId,
                                      onTap: () => _pickHarness(pluginId: harness.pluginId),
                                    ),
                                ],
                              ),
                            const SizedBox(height: PregoSpacing.md),
                            // Every harness keeps the account row, so the chips above never jump
                            // when the picked harness has no added accounts; the row eases to
                            // its new height when two-line chips grow with the text size.
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeInOut,
                              alignment: AlignmentDirectional.topCenter,
                              child: _ChipRow(
                                children: [
                                  for (final account in <HarnessAccountSummary?>[null, ...accounts])
                                    _Chip(
                                      key: Key("sesori-ai-account-${account?.id ?? "computer"}"),
                                      leading: Icon(
                                        TablerRegular.user,
                                        size: PregoIconSize.sm,
                                        color: context.prego.colors.textTertiary,
                                      ),
                                      label: account?.label ?? loc.harnessAccountsComputerLogin,
                                      // Two added accounts may share a label; the email tells them apart.
                                      detail: account?.email,
                                      selected: account?.id == accountId,
                                      current: false,
                                      // A pick queued behind a save in flight shows until it lands.
                                      pending: !state.onOther && state.accountPending && account?.id == accountId,
                                      dimmed: false,
                                      onTap: () => unawaited(_pickAccount(account: account)),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: PregoSpacing.md),
                          ],
                        ),
                      ),
                      // The list takes the room the chips leave, between a usable
                      // least height and its usual one; when even the least does not
                      // fit, the chips scroll away above it. The chip under the list
                      // shares its height, so nothing moves whether it shows or not.
                      SliverLayoutBuilder(
                        builder: (context, constraints) {
                          final most = math.max(least, _SesoriAiSheet.modelsHeight);
                          final room = constraints.viewportMainAxisExtent - constraints.precedingScrollExtent;
                          return SliverToBoxAdapter(
                            child: SizedBox(
                              // Half the least leaves room beside the list to drag the sheet to its button.
                              height: switch (cramped) {
                                true => state.onOther ? least / 2 : least,
                                false => room.isFinite ? room.clamp(least, most) : most,
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: switch (catalog) {
                                      SesoriAiCatalogFailed() => Center(
                                        child: Text(
                                          loc.sesoriAgentModelLoadFailed,
                                          textAlign: TextAlign.center,
                                          style: context.prego.textTheme.textSm.regular.copyWith(
                                            color: context.prego.colors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      null || SesoriAiCatalogLoading() => const Center(
                                        child: PregoActivityIndicator(color: null),
                                      ),
                                      // The phone's sheet paints its colour under a see-through Material;
                                      // the list's fade takes its colour from the nearest one.
                                      SesoriAiCatalogLoaded(:final sections) => Material(
                                        color: context.prego.colors.bgSecondary,
                                        child: ModelPicker(
                                          key: ValueKey(pluginId),
                                          sections: sections,
                                          showsEveryModel: _everyModel,
                                          selected: state.selectedModel,
                                          onModelSelected: _pickModel,
                                          onClose: _closeFromModels,
                                          account: null,
                                        ),
                                      ),
                                    },
                                  ),
                                  // The full list is one tap away when the list shows one model per family.
                                  if (!_everyModel && models.any((model) => !model.visibleByDefault)) ...[
                                    const SizedBox(height: PregoSpacing.sm),
                                    Align(
                                      alignment: AlignmentDirectional.centerStart,
                                      child: _Chip(
                                        key: const Key("sesori-ai-every-model"),
                                        leading: Icon(
                                          TablerRegular.list,
                                          size: PregoIconSize.sm,
                                          color: context.prego.colors.textTertiary,
                                        ),
                                        label: loc.orbitsPickerAllModels(models.length),
                                        detail: null,
                                        selected: false,
                                        current: false,
                                        pending: false,
                                        dimmed: false,
                                        onTap: () => setState(() => _everyModel = true),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  alignment: AlignmentDirectional.topCenter,
                  child: state.onOther
                      ? _SwitchFooter(
                          note: [
                            loc.sesoriAiSwitchNote(widget.name, _nameOf(pluginId: pluginId)),
                            if (_busy) loc.sesoriAiSwitchTurnStops,
                          ].join(" "),
                          label: loc.sesoriAiSwitch(_nameOf(pluginId: pluginId)),
                          switching: state.switching,
                          onSwitch: () => unawaited(_switch()),
                        )
                      // An account pick on the current harness stops a running turn too.
                      : _busy && accounts.isNotEmpty
                      ? Padding(
                          padding: const EdgeInsetsDirectional.only(top: PregoSpacing.sm, bottom: PregoSpacing.xl),
                          child: SizedBox(
                            width: double.infinity,
                            child: Text(
                              loc.sesoriAiAccountTurnStops,
                              style: context.prego.textTheme.textSm.regular.copyWith(
                                color: context.prego.colors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity, height: PregoSpacing.md),
                ),
              ],
            ),
          ),
        );
      },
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
          // The spinning button takes no taps, so a tap on it reaches
          // [onSwitch] here and is answered.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: switching ? onSwitch : null,
            child: PregoButtonsSolid(
              key: const Key("sesori-ai-switch"),
              label: label,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.xl,
              fullWidth: true,
              isLoading: switching,
              onPressed: onSwitch,
            ),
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

/// A pill to pick, at least 44 pt high so a tap near its edge still lands,
/// growing with the text size: [detail]
/// is a second line under [label], [selected] outlines it, [current] marks
/// what runs now with a check, and [dimmed] greys a choice that cannot be
/// picked now, whose tap says why.
class const _Chip({
  super.key,
  required final Widget leading,
  required final String label,
  required final String? detail,
  required final bool selected,
  required final bool current,
  required final bool pending,
  required final bool dimmed,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const double _minHeight = 44;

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
        // The padding sits inside the tappable child and the border paints
        // over it without taking room, so the whole pill takes taps on every
        // platform (Android's ripple covers only the child).
        containerBuilder: (child) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: _minHeight),
          decoration: BoxDecoration(color: selected ? prego.colors.bgSecondary : null, borderRadius: borderRadius),
          foregroundDecoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: selected ? prego.colors.borderSelected : prego.colors.borderSecondary),
          ),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: PregoSpacing.sm,
            children: [
              Opacity(opacity: dimmed ? 0.5 : 1, child: leading),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: prego.textTheme.textSm.medium.copyWith(color: foreground)),
                  if (detail case final detail?)
                    Text(detail, style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary)),
                ],
              ),
              if (current) Icon(TablerRegular.check, size: PregoIconSize.sm, color: prego.colors.textTertiary),
              if (pending)
                const SizedBox.square(dimension: PregoIconSize.sm, child: PregoActivityIndicator(color: null)),
            ],
          ),
        ),
      ),
    );
  }
}
