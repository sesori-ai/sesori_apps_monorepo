import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

/// The composer's advanced-options drawer: a chevron opens a pill containing
/// the image-attach action, the slash-commands picker (where the composer
/// offers one) and the side-question action. Choosing an action or
/// starting to type collapses the pill; the open state has no manual collapse
/// control. With only one action there is no chevron: that action shows in
/// its place and stays.
///
/// Matches Figma `View options actions left` (4602:14568): a flat bordered
/// 44pt pill with 32pt icon buttons separated by 8pt.
class const ComposerOptionsAccordion({
  super.key,

  /// Disables the revealed actions (not the opener) while the composer is
  /// recording or transcribing, mirroring the old always-visible slash button.
  required final bool actionsEnabled,

  /// Whether the image-attach action is offered at all. Harnesses that drop
  /// image parts get no attach button rather than one that loses the image.
  required final bool showAttachImage,

  /// Names what the attach action picks on this shell.
  required final String attachTooltip,

  /// Keeps `+` and `/` visible instead of folding them behind the chevron,
  /// except while [isTyping].
  required final bool alwaysOpen,

  /// Whether the composer holds text. Typing folds the actions away so the
  /// field gets the room; the chevron still reopens them.
  required final bool isTyping,

  /// Opens the slash-commands picker; null where the composer offers none, as
  /// in Sesori's chat.
  required final VoidCallback? onSlashCommandsTap,

  /// Where the attach action picks from. None holds its place disabled while
  /// support is still unknown, one opens straight away, and several open a
  /// menu to choose from.
  required final List<ComposerPickSource> attachSources,
  required final ValueChanged<ComposerPickSource> onAttach,

  /// The side-question action, after `/`; null where the composer offers
  /// none, as on sub-agent sessions.
  required final ComposerSideQuestion? sideQuestion,

  /// Says whether the actions show, once it has built and whenever that changes,
  /// for what sits beside the pill to keep clear of them.
  required final ValueChanged<bool> onOpenChanged,
}) extends StatefulWidget {
  /// Finds the side-question action in widget and integration tests.
  static const sideQuestionButtonKey = ValueKey("composer.sideQuestion");

  static const double _iconButtonSize = 32;

  /// Figma's leading inset for the joined actions.
  static const double _joinedStartInset = 3;

  /// The pill's width with its actions open, for placing things beside it without
  /// following its size as it gives way to other controls.
  static double openWidth({
    required bool showAttachImage,
    required bool showCommands,
    required bool showSideQuestion,
    required bool pointer,
  }) {
    final count = _actionCount(
      showAttachImage: showAttachImage,
      showCommands: showCommands,
      showSideQuestion: showSideQuestion,
    );
    final start = _startInset(pointer: pointer, showAttachImage: showAttachImage, actionCount: count);
    return start + count * _iconButtonSize + (count - 1) * PregoSpacing.md + PregoSpacing.sm;
  }

  static int _actionCount({
    required bool showAttachImage,
    required bool showCommands,
    required bool showSideQuestion,
  }) => (showAttachImage ? 1 : 0) + (showCommands ? 1 : 0) + (showSideQuestion ? 1 : 0);

  /// Under a pointer the first action takes the composer's own corner inset. A
  /// lone action sits centred in a 44pt circle, as the chevron does.
  static double _startInset({required bool pointer, required bool showAttachImage, required int actionCount}) {
    if (pointer) return 0;
    return showAttachImage && actionCount > 1 ? _joinedStartInset : PregoSpacing.sm;
  }

  @override
  State<ComposerOptionsAccordion> createState() => _ComposerOptionsAccordionState();
}

class _ComposerOptionsAccordionState() extends State<ComposerOptionsAccordion> {
  bool _isOpen = false;
  bool? _reportedOpen;

  @override
  void didUpdateWidget(ComposerOptionsAccordion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isTyping && !oldWidget.isTyping) _isOpen = false;
  }

  /// After an action the pill folds again, unless it is open by default.
  void _collapse() {
    if (_isOpenByDefault) return;
    setState(() => _isOpen = false);
  }

  bool get _isOpenByDefault => widget.alwaysOpen && !widget.isTyping;

  /// After the frame: typing folds the pill while the composer above it builds.
  void _reportOpen({required bool isOpen}) {
    if (isOpen == _reportedOpen) return;
    _reportedOpen = isOpen;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onOpenChanged(isOpen);
    });
  }

  /// Eases the pill as it opens and folds. Reduced motion resizes at once: a
  /// zero-duration [AnimatedSize] would re-dirty itself mid-layout.
  Widget _easeWidth({required Widget child}) => context.isReducedMotion
      ? child
      : AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.centerEnd,
          child: child,
        );

  /// The plus. With several sources it opens a menu hung off itself, and the
  /// pill folds only once a source is chosen, so the menu keeps its anchor.
  /// The menu is a route of its own and can outlive the pill, as when the
  /// composer swaps it out, so a choice made then still reaches the composer.
  Widget _buildAttachAction() {
    final onAttach = widget.onAttach;
    final actionsEnabled = widget.actionsEnabled;
    void attach(ComposerPickSource source) {
      if (mounted) _collapse();
      onAttach(source);
    }

    switch (widget.attachSources) {
      case []:
        return _AccordionIconButton(icon: TablerRegular.plus, tooltip: widget.attachTooltip, onTap: null);
      case [final source]:
        return _AccordionIconButton(
          icon: TablerRegular.plus,
          tooltip: widget.attachTooltip,
          onTap: widget.actionsEnabled ? () => attach(source) : null,
        );
      case final sources:
        final loc = context.loc;
        return PregoAnchorMenu(
          flat: true,
          menuMaxHeight: null,
          menuWidth: 200,
          triggerBuilder: (context, toggle) => _AccordionIconButton(
            icon: TablerRegular.plus,
            tooltip: widget.attachTooltip,
            onTap: widget.actionsEnabled ? toggle : null,
          ),
          entriesBuilder: () => [
            for (final source in sources)
              PregoMenuItem(
                key: Key("composer-attach-${source.name}"),
                leadingIcon: switch (source) {
                  ComposerPickSource.photos => TablerRegular.photo,
                  ComposerPickSource.files => TablerRegular.file,
                },
                title: switch (source) {
                  ComposerPickSource.photos => loc.sessionDetailAttachFromPhotos,
                  ComposerPickSource.files => loc.sessionDetailAttachFromFiles,
                },
                subtitle: null,
                isSelected: false,
                shortcutLabel: null,
                // A menu left open when recording starts stops picking; one
                // that outlived the pill keeps what it last knew.
                isEnabled: mounted ? widget.actionsEnabled : actionsEnabled,
                onTap: () => attach(source),
              ),
          ],
        );
    }
  }

  /// Opens the side chat, or says why it can't. While it waits to learn
  /// which, it holds its place disabled, so the pill keeps its width.
  Widget _buildSideQuestionAction({required ComposerSideQuestion sideQuestion}) {
    return _AccordionIconButton(
      key: ComposerOptionsAccordion.sideQuestionButtonKey,
      icon: TablerRegular.message_dots,
      tooltip: context.loc.sideQuestionAsk,
      onTap: !widget.actionsEnabled
          ? null
          : switch (sideQuestion) {
              ComposerSideQuestionOpen(:final onOpen) || ComposerSideQuestionAsking(:final onOpen) => () {
                _collapse();
                onOpen();
              },
              ComposerSideQuestionBlocked(:final reason) => () => PregoPopupAlertPresenter.of(context).show(
                title: reason,
                variant: PregoPopupAlertsNotificationsVariant.warning,
                duration: PregoPopupAlertPresenter.defaultDuration,
              ),
              ComposerSideQuestionPending() => null,
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final sideQuestion = widget.sideQuestion;
    final onSlashCommandsTap = widget.onSlashCommandsTap;
    final actionCount = ComposerOptionsAccordion._actionCount(
      showAttachImage: widget.showAttachImage,
      showCommands: onSlashCommandsTap != null,
      showSideQuestion: sideQuestion != null,
    );
    // A lone action shows in the chevron's place: a chevron that only reveals
    // one button is a wasted tap.
    final isOpen = _isOpen || _isOpenByDefault || actionCount == 1;
    _reportOpen(isOpen: isOpen);

    final actions = [
      if (isOpen) ...[
        if (widget.showAttachImage) _buildAttachAction(),
        if (onSlashCommandsTap != null)
          _AccordionIconButton(
            icon: TablerRegular.slash,
            tooltip: loc.sessionDetailCommandPickerTitle,
            onTap: widget.actionsEnabled
                ? () {
                    _collapse();
                    onSlashCommandsTap();
                  }
                : null,
          ),
        if (sideQuestion != null) _buildSideQuestionAction(sideQuestion: sideQuestion),
      ] else
        _AccordionIconButton(
          icon: TablerRegular.chevron_right,
          tooltip: loc.sessionDetailMoreActions,
          onTap: () => setState(() => _isOpen = true),
        ),
    ];

    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    final startInset = ComposerOptionsAccordion._startInset(
      pointer: pointer,
      showAttachImage: widget.showAttachImage,
      actionCount: isOpen ? actionCount : 1,
    );
    return DecoratedBox(
      // Under a pointer the actions are plain glyphs on the composer itself.
      decoration: pointer
          ? const BoxDecoration()
          : BoxDecoration(
              color: prego.colors.bgSurface4,
              borderRadius: BorderRadius.circular(PregoRadius.full),
              border: Border.all(color: prego.colors.borderPrimary),
            ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(pointer ? composerActionRadius : PregoRadius.full),
        child: SizedBox(
          height: pointer ? 32 : 44,
          child: _easeWidth(
            // Each 32pt button keeps its 44pt hit area, reaching into the gaps
            // and insets around it, so the row holds Figma's spacing and
            // gives the gaps to the buttons beside them.
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Keep a single button centred in a 44pt circle, including
                // command-only harnesses. Expansion remains anchored to the
                // trailing edge.
                SizedBox(width: startInset),
                for (final (index, action) in actions.indexed) ...[
                  if (index > 0) const SizedBox(width: PregoSpacing.md),
                  // Each area takes half the gap to a neighbour, so the nearer
                  // button wins, and all of the pill's inset at either end.
                  PregoHitAreaOverhang(
                    width: ComposerOptionsAccordion._iconButtonSize,
                    reachStart: index == 0 ? startInset : PregoSpacing.md / 2,
                    reachEnd: index == actions.length - 1 ? PregoSpacing.sm : PregoSpacing.md / 2,
                    child: action,
                  ),
                ],
                const SizedBox(width: PregoSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A 32pt transparent circular icon button used inside the accordion pill.
class const _AccordionIconButton({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return PregoButtonSemantics(
      label: tooltip,
      enabled: onTap != null,
      showsTooltip: true,
      child: PregoTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(composerActionRadius),
        containerBuilder: (Widget child) =>
            SizedBox.square(dimension: ComposerOptionsAccordion._iconButtonSize, child: child),
        child: Icon(icon, size: 16, color: prego.colors.textSecondary),
      ),
    );
  }
}

/// The composer's way into a session's side chats.
sealed class const ComposerSideQuestion();

/// Opens the session's side chats.
final class const ComposerSideQuestionOpen({
  required final VoidCallback onOpen,

  /// Switches the composer to a side question, as the command picker's /btw
  /// row does; null while the composer edits a message.
  required final VoidCallback? onAskInComposer,
}) extends ComposerSideQuestion;

/// The composer holds a side question: Send asks it in a new side chat.
final class const ComposerSideQuestionAsking({
  required final VoidCallback onOpen,

  /// Returns the composer to sending prompts, keeping its text.
  required final VoidCallback onLeave,
}) extends ComposerSideQuestion;

/// The session can't take side questions; a tap says [reason].
final class const ComposerSideQuestionBlocked({required final String reason}) extends ComposerSideQuestion;

/// Not known yet whether the session takes side questions.
final class const ComposerSideQuestionPending() extends ComposerSideQuestion;
