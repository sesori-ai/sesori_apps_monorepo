import "dart:math" as math;

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

import "../../icons/tabler_icons.g.dart";
import "../../interactions/prego_interaction_scope.dart";
import "../../theme/prego_theme.dart";
import "../loaders/prego_activity_indicator.dart";
import "more_below_fade.dart";
import "prego_anchor_menu.dart";
import "prego_popover.dart";

/// A row of a [PregoPickerSearchList].
sealed class const PregoPickerSearchRow();

/// A heading over the options that follow it. The highlight passes over it.
class const PregoPickerSearchHeading({required final String text}) extends PregoPickerSearchRow;

/// An option, picked by a tap or, under a pointer, by Enter while highlighted.
class const PregoPickerSearchOption({
  required final bool isSelected,
  required final VoidCallback onPick,
  required final Widget child,
}) extends PregoPickerSearchRow {
  /// A touch row's minimum height, its [touchPadding] included. A [child]
  /// that grows from below the minimum is held at it until it outgrows it.
  static const double touchMinHeight = 54;

  /// The padding around a touch row's [child].
  static const EdgeInsets touchPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 8);
}

/// Opens a composer picker in a popover beside its trigger: [pointerWidth]
/// wide under a pointer, and as wide as the screen allows under touch.
class const PregoPickerPopover({
  super.key,
  required final double pointerWidth,
  required final PregoPopoverTriggerBuilder triggerBuilder,
  required final PregoPopoverContentBuilder contentBuilder,
  required final VoidCallback? onClosed,
}) extends StatelessWidget {
  /// How tall a composer picker or menu may grow before its rows scroll. It
  /// sizes itself to its rows below this; the cap only stops a long catalog
  /// (or a project with many agents) from swallowing the conversation behind
  /// it.
  static const double maxHeight = 380;

  @override
  Widget build(BuildContext context) {
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    return PregoPopover(
      popoverWidth: pointer ? pointerWidth : double.infinity,
      popoverMaxHeight: maxHeight,
      contentScrolls: true,
      // The composer's menus are tight under a pointer and roomy under touch.
      popoverBorderRadius: pointer ? PregoRadius.lg : PregoRadius.x4l,
      triggerBuilder: triggerBuilder,
      contentBuilder: contentBuilder,
      onClosed: onClosed,
    );
  }
}

/// The body of a composer picker: a search field pinned above a list that
/// scrolls itself.
///
/// Under a pointer the field takes focus, so typing filters at once. Up and
/// Down move a highlight through the options, and the mouse moves it across
/// them; Enter picks the highlighted option, and Esc closes the picker. The
/// highlight starts on the first matching option, so Enter after typing picks
/// a match, and with nothing matching Enter picks nothing. Under touch the field waits for
/// a tap, so opening a picker never raises the keyboard over the options.
class const PregoPickerSearchList({
  super.key,
  required final String searchHint,

  /// Receives the trimmed, lowercased query.
  required final ValueChanged<String> onQueryChanged,

  /// The rows that match the query, or null while they load.
  required final List<PregoPickerSearchRow>? rows,

  /// Shown instead of an empty list; null shows nothing.
  required final String? emptyText,
  required final VoidCallback onClose,
}) extends StatefulWidget {
  @override
  State<PregoPickerSearchList> createState() => _PickerSearchListState();
}

class _PickerSearchListState() extends State<PregoPickerSearchList> {
  final _scrollController = ScrollController();
  final _highlightedKey = GlobalKey();

  /// The highlighted option's index in [_rows]; null when there is none.
  late int? _highlighted = _firstHighlight();

  List<PregoPickerSearchRow> get _rows => widget.rows ?? const [];

  /// The first matching option.
  int? _firstHighlight() => _nextOption(after: -1, step: 1);

  /// Whether the user moved the highlight since the query last changed.
  bool _moved = false;

  @override
  void didUpdateWidget(PregoPickerSearchList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.rows, widget.rows)) return;
    // Rows that change for the same query, such as late matches added below,
    // keep an option the user moved to, so Enter still picks what they chose.
    final highlighted = _highlighted;
    if (_moved && highlighted != null && _rows.elementAtOrNull(highlighted) is PregoPickerSearchOption) return;
    // New matches start from the top.
    _highlighted = _firstHighlight();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  int? _nextOption({required int after, required int step}) {
    final rows = _rows;
    for (var index = after + step; index >= 0 && index < rows.length; index += step) {
      if (rows[index] is PregoPickerSearchOption) return index;
    }
    return null;
  }

  void _move({required int step}) {
    final next = _nextOption(after: _highlighted ?? -1, step: step);
    if (next == null) return;
    _moved = true;
    setState(() => _highlighted = next);
    // The next option neighbours the last one, so the list has built it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _highlightedKey.currentContext;
      if (row == null) return;
      final box = row.findRenderObject();
      if (box is! RenderBox) return;
      // With the fade's height below it, so the highlighted option never sits under the fade.
      // A list too short for both shows the option from its top.
      final height = math.min(box.size.height + MoreBelowFade.height, _scrollController.position.viewportDimension);
      box.showOnScreen(rect: Rect.fromLTWH(0, 0, box.size.width, height));
    });
  }

  void _pickHighlighted() {
    final highlighted = _highlighted;
    if (highlighted == null) return;
    if (_rows.elementAtOrNull(highlighted) case final PregoPickerSearchOption option) {
      option.onPick();
    }
  }

  void _setQuery(String value) {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _moved = false;
    widget.onQueryChanged(value.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: wrapper
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final highlighted = _highlighted;
    Widget optionRow({required PregoPickerSearchOption option, required int entry}) => _OptionRow(
      key: entry == highlighted ? _highlightedKey : null,
      option: option,
      pointer: pointer,
      isHighlighted: pointer && entry == highlighted,
      onHover: () {
        if (_highlighted == entry) return;
        _moved = true;
        setState(() => _highlighted = entry);
      },
    );
    final list = switch ((widget.rows, widget.emptyText)) {
      (null, _) => const Padding(
        padding: EdgeInsets.all(PregoSpacing.x3l),
        child: Center(child: PregoActivityIndicator(color: null)),
      ),
      ([], null) => const SizedBox.shrink(),
      ([], final String text) => _Note(text: text),
      (final List<PregoPickerSearchRow> rows, _) => MoreBelowFade(
        child: ListView.builder(
          controller: _scrollController,
          // Still lazy: the popover's height cap bounds the list.
          shrinkWrap: true,
          padding: pointer ? const EdgeInsets.all(4) : const EdgeInsets.symmetric(vertical: 6),
          itemCount: rows.length,
          itemBuilder: (context, index) => switch (rows[index]) {
            PregoPickerSearchHeading(:final text) => _Heading(text: text, pointer: pointer),
            final PregoPickerSearchOption option => optionRow(option: option, entry: index),
          },
        ),
      ),
    };

    return CallbackShortcuts(
      bindings: pointer
          ? {
              // Wins over the desktop's own Esc, which would only leave the field.
              const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
            }
          : const {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: pointer
                ? const EdgeInsetsDirectional.fromSTEB(4, 4, 4, 0)
                : const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 0),
            // Only around the field: a button Tab focuses takes its own
            // Enter rather than picking the highlight.
            child: CallbackShortcuts(
              bindings: pointer
                  ? {
                      const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(step: 1),
                      const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(step: -1),
                      const SingleActivator(LogicalKeyboardKey.enter): _pickHighlighted,
                      const SingleActivator(LogicalKeyboardKey.numpadEnter): _pickHighlighted,
                    }
                  : const {},
              child: TextField(
                autofocus: pointer,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: Icon(
                    TablerRegular.search,
                    size: pointer ? PregoIconSize.sm : PregoIconSize.md,
                    color: pointer ? prego.colors.textSecondary : null,
                  ),
                  prefixIconConstraints: pointer ? const BoxConstraints(minWidth: 34, minHeight: 30) : null,
                  isDense: true,
                  contentPadding: pointer
                      ? const EdgeInsetsDirectional.fromSTEB(0, 8, 12, 8)
                      : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(pointer ? PregoRadius.sm : PregoRadius.x4l),
                    borderSide: BorderSide.none,
                  ),
                  filled: !pointer,
                  fillColor: prego.colors.bgSurface1,
                ),
                onChanged: _setQuery,
              ),
            ),
          ),
          Flexible(child: list),
        ],
      ),
    );
  }
}

/// Quiet centred text in the list's place or among its rows.
class const _Note({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsets.all(PregoSpacing.x3l),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
      ),
    );
  }
}

/// A provider or group heading, styled as the composer menus' labels.
class const _Heading({required final String text, required final bool pointer}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: pointer
          ? const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 2)
          : const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
      child: Semantics(
        header: true,
        child: Text(text.toUpperCase(), style: PregoMenuLabel.textStyle(context.prego)),
      ),
    );
  }
}

/// An option row, sized as the composer menus' rows: a 30 px row under a
/// pointer, which rounds its own highlight, and a 54 px touch target.
class const _OptionRow({
  super.key,
  required final PregoPickerSearchOption option,
  required final bool pointer,
  required final bool isHighlighted,
  required final VoidCallback onHover,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final radius = BorderRadius.circular(pointer ? PregoRadius.sm : 0);
    return Semantics(
      selected: option.isSelected,
      // Only a moving mouse takes the highlight, so rows that scroll under a
      // resting one leave the keyboard's highlight alone.
      child: SelectionContainer.disabled(
        child: MouseRegion(
          onHover: pointer ? (_) => onHover() : null,
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: option.onPick,
            hoverColor: pointer ? Colors.transparent : null,
            borderRadius: radius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                // The secondary hover grey is lost on the popover surface. Light
                // takes the stronger gray hover; dark, the sidebar's selected tint.
                // A hovering pointer moves this highlight; the ink hover stays clear.
                color: !isHighlighted
                    ? null
                    : Theme.of(context).brightness == Brightness.dark
                    ? (pointer
                          ? prego.colors.pointerSelectionFill
                          : prego.colors.textBrandPrimary.withValues(alpha: 0.14))
                    : prego.colors.bgGrayHover,
                borderRadius: radius,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: pointer ? 30 : PregoPickerSearchOption.touchMinHeight),
                child: Padding(
                  padding: pointer
                      ? const EdgeInsets.symmetric(horizontal: 10, vertical: 5)
                      : PregoPickerSearchOption.touchPadding,
                  child: Row(
                    children: [
                      Expanded(child: option.child),
                      if (option.isSelected) ...[
                        const SizedBox(width: 8),
                        Icon(TablerRegular.check, size: PregoIconSize.sm, color: prego.colors.bgBrandSolid),
                      ],
                    ],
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
