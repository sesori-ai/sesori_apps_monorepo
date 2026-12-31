import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";

/// Opens the choices that narrow the Inbox's lists: in a popover beside a
/// [compact] row of filters, else in a sheet. It says how many are on.
class const SesoriInboxFilterButton({
  super.key,
  required final InboxLoaded loaded,
  required final bool compact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inbox = context.read<InboxCubit>();
    if (compact) {
      return PregoPopover(
        popoverWidth: 336,
        popoverMaxHeight: null,
        contentScrolls: false,
        onClosed: null,
        popoverBorderRadius: PregoRadius.xl,
        triggerBuilder: (context, toggle) => _button(context: context, onPressed: toggle),
        contentBuilder: (_, close) => BlocProvider.value(
          value: inbox,
          child: Padding(
            padding: const EdgeInsets.all(PregoSpacing.xl),
            child: _FilterChoices(loaded: loaded, dense: true, onDone: close),
          ),
        ),
      );
    }
    return _button(
      context: context,
      onPressed: () => unawaited(
        showPregoModal<void>(
          context: context,
          title: context.loc.sesoriInboxItemFilter,
          builder: (sheetContext) => BlocProvider.value(
            value: inbox,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
                child: _FilterChoices(loaded: loaded, dense: false, onDone: () => sheetContext.pop()),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button({required BuildContext context, required VoidCallback onPressed}) {
    final prego = context.prego;
    final active = loaded.itemFilter.activeCount;
    // One button to a screen reader, its count included.
    return MergeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PregoButtonsSolid.iconOnly(
            key: const Key("sesori-inbox-item-filter"),
            leadingIcon: TablerRegular.filter,
            semanticLabel: context.loc.sesoriInboxItemFilter,
            showsTooltip: compact,
            hierarchy: active == 0 ? PregoButtonsSolidHierarchy.tertiary : PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.sm,
            onPressed: onPressed,
          ),
          PositionedDirectional(
            top: -2,
            end: -2,
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: _duration(context: context),
                child: active == 0
                    ? const SizedBox.shrink()
                    : Container(
                        width: 16,
                        height: 16,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: prego.colors.bgBrandSolid, shape: BoxShape.circle),
                        child: Text(
                          "$active",
                          textScaler: TextScaler.noScaling,
                          style: prego.textTheme.textXs.bold.copyWith(
                            color: prego.colors.textWhite,
                            fontSize: 10,
                            height: 1.2,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Duration _duration({required BuildContext context}) =>
    context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);

/// Whether text is large enough to fill the chips' tap targets.
bool _isLarge({required BuildContext context}) => MediaQuery.textScalerOf(context).scale(10) > 13;

String _typeLabel({required InboxItemType type, required AppLocalizations loc}) => switch (type) {
  InboxItemType.question => loc.sesoriInboxItemFilterQuestions,
  InboxItemType.todo => loc.sesoriInboxItemFilterTodos,
  InboxItemType.approval => loc.sesoriInboxItemFilterApprovals,
  InboxItemType.bugReport => loc.sesoriInboxItemFilterBugReports,
};

String _agentLabel({required InboxAgentFilter agent, required AppLocalizations loc}) => switch (agent) {
  InboxAgentFilterEveryone() => loc.sesoriInboxItemFilterEveryone,
  InboxAgentFilterSesori() => loc.settingsAppName,
  InboxAgentFilterAgent(:final agent) => agent.name,
};

/// [priority]'s name, or null for one this app doesn't know, which is no
/// choice.
String? _priorityLabel({required SesoriInboxPriority priority, required AppLocalizations loc}) => switch (priority) {
  SesoriInboxPriority.urgent => loc.sesoriPriorityUrgent,
  SesoriInboxPriority.high => loc.sesoriPriorityHigh,
  SesoriInboxPriority.normal => loc.sesoriPriorityNormal,
  SesoriInboxPriority.whenever => loc.sesoriPriorityWhenever,
  SesoriInboxPriority.unknown => null,
};

/// The kind, agent and priority to show, each one choice. The lists change
/// only with the button that says how many items the choices leave; closing
/// any other way keeps the filter as it was.
class const _FilterChoices({
  required final InboxLoaded loaded,
  required final bool dense,
  required final VoidCallback onDone,
}) extends StatefulWidget {
  @override
  State<_FilterChoices> createState() => _FilterChoicesState();
}

class _FilterChoicesState() extends State<_FilterChoices> {
  late InboxItemFilter _chosen = widget.loaded.itemFilter;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    // The lists may change while this is open; the count follows them.
    final loaded = switch (context.watch<InboxCubit>().state) {
      final InboxLoaded loaded => loaded,
      InboxLoading() || InboxLoadFailed() => widget.loaded,
    }.copyWith(itemFilter: _chosen);
    final large = _isLarge(context: context);
    final counted = loaded.filter != InboxFilter.done || loaded.olderDone == null;

    Widget group<T>({
      required String name,
      required List<(String, T)> choices,
      required T chosen,
      required InboxItemFilter Function(T choice) choose,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: widget.dense ? PregoSpacing.md : PregoSpacing.xs,
      children: [
        Text(name, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textTertiary)),
        Wrap(
          spacing: PregoSpacing.md,
          // On touch the chips' tap targets already stand apart, unless large
          // text fills them.
          runSpacing: widget.dense || large ? PregoSpacing.md : 0,
          children: [
            for (final (text, choice) in choices)
              PregoFilterChip(
                text: text,
                count: null,
                isSelected: choice == chosen,
                size: widget.dense ? PregoFilterChipSize.small : PregoFilterChipSize.regular,
                onTap: () => setState(() => _chosen = choose(choice)),
              ),
          ],
        ),
      ],
    );

    final size = widget.dense ? PregoButtonsSolidSize.sm : PregoButtonsSolidSize.lg;
    final clear = PregoButtonsSolid(
      key: const Key("sesori-inbox-item-filter-reset"),
      label: loc.sesoriInboxItemFilterClear,
      hierarchy: PregoButtonsSolidHierarchy.tertiary,
      size: size,
      fullWidth: true,
      onPressed: () => setState(() => _chosen = InboxItemFilter.none),
    );
    final show = PregoButtonsSolid(
      key: const Key("sesori-inbox-item-filter-show"),
      label: counted
          ? loc.sesoriInboxItemFilterShowCount(loaded.countOf(filter: loaded.filter))
          : loc.sesoriInboxItemFilterShow,
      hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
      size: size,
      fullWidth: true,
      onPressed: () {
        context.read<InboxCubit>().filterItems(itemFilter: _chosen);
        widget.onDone();
      },
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: widget.dense ? PregoSpacing.xl : PregoSpacing.lg,
      children: [
        group<InboxItemType?>(
          name: loc.sesoriInboxItemFilterKind,
          choices: [
            (loc.sesoriInboxItemFilterAll, null),
            for (final type in InboxItemType.values) (_typeLabel(type: type, loc: loc), type),
          ],
          chosen: _chosen.type,
          choose: (type) => _chosen.copyWith(type: type),
        ),
        group<InboxAgentFilter>(
          name: loc.sesoriInboxItemFilterAgent,
          choices: [
            for (final agent in [const InboxAgentFilter.everyone(), ...loaded.agentChoices])
              (_agentLabel(agent: agent, loc: loc), agent),
          ],
          chosen: _chosen.agent,
          choose: (agent) => _chosen.copyWith(agent: agent),
        ),
        group<SesoriInboxPriority?>(
          name: loc.sesoriInboxItemFilterPriority,
          choices: [
            (loc.sesoriInboxItemFilterAll, null),
            for (final priority in SesoriInboxPriority.values)
              if (_priorityLabel(priority: priority, loc: loc) case final label?) (label, priority),
          ],
          chosen: _chosen.priority,
          choose: (priority) => _chosen.copyWith(priority: priority),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            // Room for "Show 120 items" at each size, grown as the labels are.
            const labelSize = 16.0;
            final growth = MediaQuery.textScalerOf(context).scale(labelSize) / labelSize;
            if (constraints.maxWidth >= (widget.dense ? 254 : 313) * growth) {
              return PregoSheetActions(secondary: clear, primary: show);
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PregoSpacing.md,
              children: [show, clear],
            );
          },
        ),
      ],
    );
  }
}

/// The choices that narrow the lists, each to take back alone, and Clear for
/// all. Without any the row takes no room; it grows in and out.
class const SesoriInboxActiveFilters({
  super.key,
  required final InboxItemFilter itemFilter,
  required final bool compact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final duration = _duration(context: context);
    void show(InboxItemFilter itemFilter) => context.read<InboxCubit>().filterItems(itemFilter: itemFilter);
    final priority = itemFilter.priority;
    return PregoAnimatedSize(
      duration: duration,
      alignment: AlignmentDirectional.topStart,
      child: AnimatedSwitcher(
        duration: duration,
        // Only the row as it is now takes room; the one before fades over it.
        layoutBuilder: (current, previous) => Stack(
          children: [
            for (final row in previous) Positioned(top: 0, left: 0, right: 0, child: row),
            ?current,
          ],
        ),
        child: itemFilter.activeCount == 0
            ? const SizedBox(width: double.infinity)
            : SizedBox(
                key: ValueKey(itemFilter),
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: compact ? PregoSpacing.lg : PregoSpacing.xl,
                    top: compact || _isLarge(context: context) ? PregoSpacing.md : 0,
                    end: PregoSpacing.xl,
                  ),
                  child: Wrap(
                    spacing: PregoSpacing.sm,
                    runSpacing: compact || _isLarge(context: context) ? PregoSpacing.xs : 0,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (itemFilter.type case final type?)
                        _ActiveFilter(
                          label: _typeLabel(type: type, loc: loc),
                          compact: compact,
                          onRemove: () => show(itemFilter.copyWith(type: null)),
                        ),
                      if (itemFilter.agent is! InboxAgentFilterEveryone)
                        _ActiveFilter(
                          label: _agentLabel(agent: itemFilter.agent, loc: loc),
                          compact: compact,
                          onRemove: () => show(itemFilter.copyWith(agent: const InboxAgentFilter.everyone())),
                        ),
                      if (priority != null)
                        if (_priorityLabel(priority: priority, loc: loc) case final label?)
                          _ActiveFilter(
                            label: label,
                            compact: compact,
                            onRemove: () => show(itemFilter.copyWith(priority: null)),
                          ),
                      _Tappable(
                        key: const Key("sesori-inbox-item-filter-clear"),
                        compact: compact,
                        onTap: () => show(InboxItemFilter.none),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.sm, vertical: PregoSpacing.xs),
                          child: Text(
                            loc.sesoriInboxItemFilterClear,
                            style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textBrandSecondary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

/// One choice that is on, named [label]; a tap takes it back.
class const _ActiveFilter({
  required final String label,
  required final bool compact,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return _Tappable(
      compact: compact,
      onTap: onRemove,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: prego.colors.bgBrandPrimary,
          borderRadius: BorderRadius.circular(PregoRadius.full),
          border: Border.all(color: prego.colors.borderBrand),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.md,
            PregoSpacing.xs,
            PregoSpacing.sm,
            PregoSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: PregoSpacing.xs,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  semanticsLabel: context.loc.sesoriInboxItemFilterRemove(label),
                  style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textPrimary),
                ),
              ),
              Icon(TablerRegular.x, size: PregoIconSize.sm, color: prego.colors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// A button around [child], with the least height a finger needs unless
/// [compact].
class const _Tappable({
  super.key,
  required final bool compact,
  required final VoidCallback onTap,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(
    child: MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: onTap,
            borderRadius: BorderRadius.circular(PregoRadius.full),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 0 : PregoFilterChip.tapHeight),
              child: Align(widthFactor: 1, heightFactor: 1, child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Why the list is empty although [loaded]'s chosen filter has [hidden]
/// items: what the user looks for, and the way back to everything.
class const SesoriInboxNothingMatches({
  super.key,
  required final InboxLoaded loaded,
  required final int hidden,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final InboxItemFilter(:type, :agent, :priority) = loaded.itemFilter;
    // The message picks its words by these names, and "other" for no choice.
    final typeName = type?.name ?? "other";
    final priorityName = priority?.name ?? "other";
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.x3l),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: PregoSpacing.sm,
        children: [
          Text(
            switch (agent) {
              InboxAgentFilterEveryone() => loc.sesoriInboxItemFilterNone(priorityName, typeName),
              InboxAgentFilterSesori() || InboxAgentFilterAgent() => loc.sesoriInboxItemFilterNoneFrom(
                priorityName,
                typeName,
                _agentLabel(agent: agent, loc: loc),
              ),
            },
            textAlign: TextAlign.center,
            style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
          ),
          Text(
            switch (loaded.filter) {
              InboxFilter.open => loc.sesoriInboxItemFilterHidesOpen(hidden),
              InboxFilter.withSesori => loc.sesoriInboxItemFilterHidesWithSesori(hidden),
              InboxFilter.snoozed => loc.sesoriInboxItemFilterHidesSnoozed(hidden),
              InboxFilter.done => loc.sesoriInboxItemFilterHidesDone(hidden),
            },
            textAlign: TextAlign.center,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("sesori-inbox-item-filter-clear-empty"),
            label: loc.sesoriInboxItemFilterClearAll,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.md,
            onPressed: () => context.read<InboxCubit>().filterItems(itemFilter: InboxItemFilter.none),
          ),
        ],
      ),
    );
  }
}
