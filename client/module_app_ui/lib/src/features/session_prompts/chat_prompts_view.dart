import "dart:async";

import "package:flutter/services.dart" show LogicalKeyboardKey;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../widgets/list_search_field.dart";
import "../session_detail/session_detail_presentation_scope.dart";
import "widgets/message_search_results.dart";
import "widgets/message_search_scope_row.dart";
import "widgets/prompt_date_sheet.dart";
import "widgets/prompt_list_error.dart";
import "widgets/prompt_pages_list.dart";

const double _kHeaderHeight = 52;
const _kFade = Duration(milliseconds: 200);

/// How long something loads before a spinner shows, so a quick load shows none.
const _kSpinnerDelay = Duration(milliseconds: 150);

/// The Prompts screen of Sesori's own chat, which only grows: it reads its
/// prompts from the bridge a page at a time, goes to a date, and searches
/// everything the user and Sesori wrote on the bridge. The matches lie over the prompts, which stay as
/// they were for when the search is cleared.
///
/// A bridge without pages shows [fullListBuilder]'s screen in its place.
class const ChatPromptsView({
  super.key,
  required final String sessionId,

  /// The prompt the reader was on when the screen opened, or null.
  required final String? anchorMessageId,

  /// Caps the lists' width, centred; null spans the pane.
  required final double? maxWidth,

  /// The size of the chips that narrow a search to one side.
  required final PregoFilterChipSize filterChipSize,

  /// Whether the search field takes the keyboard as the screen opens.
  required final bool autofocusSearch,

  /// Brings the message [messageId] at [seq] into reach of [onMessageTap].
  required final Future<LoadThroughOutcome> Function({required String messageId, required int seq}) onLoadThrough,

  /// Moves the transcript to a message in reach and closes the screen.
  required final void Function({required String messageId}) onMessageTap,
  required final VoidCallback onClose,

  /// Told once when the bridge turns out to have no pages.
  required final VoidCallback onUnsupported,
  required final WidgetBuilder fullListBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final repository = SessionDetailPresentationScope.read(context).sessionRepository();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => PromptPagesCubit(sessionRepository: repository, sessionId: sessionId),
        ),
        BlocProvider(
          create: (_) => MessageSearchCubit(
            sessionRepository: repository,
            sessionId: sessionId,
          ),
        ),
      ],
      child: BlocListener<PromptPagesCubit, PromptPagesState>(
        listenWhen: (_, current) => current is PromptPagesUnsupported,
        listener: (_, _) => onUnsupported(),
        child: _Screen(view: this),
      ),
    );
  }
}

class const _Screen({required final ChatPromptsView view}) extends StatefulWidget {
  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState() extends State<_Screen> {
  /// The jump that loaded the first prompts, which alone open on the anchor.
  int? _openingJump;

  /// The day of the topmost prompt, where the date sheet starts.
  DateTime? _shownDay;

  /// Counts taps on rows; a tapped message opens only while its tap is still
  /// the latest, and closing the screen drops it with the screen.
  int _taps = 0;

  /// The message the latest tap is opening, once that has taken a while.
  String? _opening;
  Timer? _openingSpinner;

  /// Why the latest tap opened nothing, until the next one.
  String? _openError;

  ChatPromptsView get _view => widget.view;

  @override
  void dispose() {
    _openingSpinner?.cancel();
    super.dispose();
  }

  Future<void> _open({required String messageId, required int seq}) async {
    final tap = ++_taps;
    _openingSpinner?.cancel();
    setState(() {
      _opening = null;
      _openError = null;
    });
    _openingSpinner = Timer(_kSpinnerDelay, () => setState(() => _opening = messageId));
    final outcome = await _view.onLoadThrough(messageId: messageId, seq: seq);
    if (!mounted || tap != _taps) return;
    _openingSpinner?.cancel();
    final loc = context.loc;
    setState(() {
      _opening = null;
      _openError = switch (outcome) {
        LoadThroughLoaded() => null,
        LoadThroughTargetMissing() => loc.transcriptPromptsGone,
        LoadThroughFailed() => loc.transcriptPromptsOpenFailed,
        // A refresh replaced the transcript meanwhile; a second tap reads the new one.
        LoadThroughSuperseded() => loc.transcriptPromptsRefreshed,
      };
    });
    if (outcome is LoadThroughLoaded) _view.onMessageTap(messageId: messageId);
  }

  Future<void> _pickDate() async {
    final day = await showPromptDateSheet(context: context, initial: _shownDay ?? DateTime.now());
    if (mounted && day != null) unawaited(context.read<PromptPagesCubit>().jumpToDay(day: day));
  }

  @override
  Widget build(BuildContext context) {
    final pages = context.watch<PromptPagesCubit>().state;
    return AnimatedSwitcher(
      duration: _kFade,
      child: pages is PromptPagesUnsupported
          ? KeyedSubtree(key: const ValueKey("full"), child: _view.fullListBuilder(context))
          : CallbackShortcuts(
              key: const ValueKey("pages"),
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.escape): _view.onClose,
              },
              // Holds the keyboard when the field does not, so Escape lands here.
              child: FocusScope(
                autofocus: !_view.autofocusSearch,
                child: Material(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: Column(
                    children: [
                      _buildHeader(context: context, canPickDate: pages is PromptPagesLoaded),
                      _buildScopeRow(context: context),
                      Expanded(
                        // The page beneath leaves the keyboard to its composer.
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
                          child: _buildBody(context: context, pages: pages),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildHeader({required BuildContext context, required bool canPickDate}) {
    final prego = context.prego;
    final loc = context.loc;
    final search = context.watch<MessageSearchCubit>().state;
    final padding = MediaQuery.paddingOf(context);
    final iconStyle = ButtonStyle(foregroundColor: WidgetStatePropertyAll(prego.colors.textPrimary));
    return Container(
      // The field's own height, centred, unless larger text needs more.
      constraints: BoxConstraints(minHeight: padding.top + _kHeaderHeight),
      alignment: Alignment.center,
      padding: EdgeInsetsDirectional.only(top: padding.top, start: PregoSpacing.lg, end: PregoSpacing.sm),
      // As wide as the lists' column, so the field sits over the rows.
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _view.maxWidth ?? double.infinity),
        child: Row(
          children: [
            Expanded(
              child: ListSearchField(
                query: search.query,
                hintText: loc.transcriptSearchHint,
                autofocus: _view.autofocusSearch,
                padding: EdgeInsets.zero,
                onChanged: (query) => context.read<MessageSearchCubit>().search(query: query),
              ),
            ),
            // The matches have no dates to go to, so the field takes its place.
            AnimatedSwitcher(
              duration: context.isReducedMotion ? Duration.zero : _kFade,
              transitionBuilder: (child, animation) => SizeTransition(
                sizeFactor: animation,
                axis: Axis.horizontal,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: search is MessageSearchIdle && canPickDate
                  ? IconButton(
                      key: const Key("session-prompts-date"),
                      tooltip: loc.transcriptPromptsGoToDate,
                      icon: const Icon(TablerRegular.calendar, size: PregoIconSize.md),
                      style: iconStyle,
                      onPressed: _pickDate,
                    )
                  : const SizedBox.shrink(),
            ),
            IconButton(
              key: const Key("session-prompts-close"),
              tooltip: loc.transcriptPromptsClose,
              icon: const Icon(TablerRegular.x, size: PregoIconSize.md),
              style: iconStyle,
              onPressed: _view.onClose,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScopeRow({required BuildContext context}) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: _view.maxWidth ?? double.infinity),
    // Part of the field on the computer, so choosing a filter leaves it the keyboard.
    child: TextFieldTapRegion(
      enabled: _view.autofocusSearch,
      child: MessageSearchScopeRow(
        scope: switch (context.watch<MessageSearchCubit>().state) {
          MessageSearchIdle() => null,
          MessageSearchActive(:final scope) => scope,
        },
        chipSize: _view.filterChipSize,
        onFilter: context.read<MessageSearchCubit>().selectFilter,
      ),
    ),
  );

  Widget _buildBody({required BuildContext context, required PromptPagesState pages}) {
    final loc = context.loc;
    final search = context.watch<MessageSearchCubit>().state;
    final found = switch (search) {
      MessageSearchIdle() => null,
      MessageSearchActive(:final found) => found,
    };
    final searchFailed = search is MessageSearchActive && search.progress == MessageSearchProgress.failed;
    final showsSearch = found != null || searchFailed;
    final error = _openError ?? (_jumpFailed(pages: pages) ? loc.transcriptPromptsLoadFailed : null);
    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            excluding: showsSearch,
            child: AnimatedSwitcher(
              duration: _kFade,
              child: _buildPages(context: context, pages: pages),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !showsSearch,
            child: AnimatedSwitcher(
              duration: _kFade,
              child: showsSearch
                  ? ColoredBox(
                      key: ValueKey(searchFailed ? "failed" : found?.search),
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: SizedBox.expand(
                        child: found == null || searchFailed
                            ? _LoadFailed(
                                message: loc.transcriptPromptsSearchEarlierFailed,
                                onRetry: context.read<MessageSearchCubit>().retry,
                              )
                            : MessageSearchReader(
                                onBusy: (isBusy) => context.read<MessageSearchCubit>().setReaderBusy(isBusy: isBusy),
                                child: MessageSearchResults(
                                  found: found,
                                  loadingMessageId: _opening,
                                  maxWidth: _view.maxWidth,
                                  onTap: ({required match}) =>
                                      unawaited(_open(messageId: match.messageId, seq: match.seq)),
                                  onLoadOlder: () => unawaited(context.read<MessageSearchCubit>().loadOlder()),
                                ),
                              ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        // Over the lists rather than in them, so nothing the reader is on moves.
        PositionedDirectional(
          top: PregoSpacing.md,
          start: 0,
          end: 0,
          child: IgnorePointer(
            child: _BusySpinner(
              isBusy:
                  (search is MessageSearchActive && search.progress == MessageSearchProgress.slow) ||
                  (pages is PromptPagesLoaded && pages.pendingJump == PromptJump.loading),
            ),
          ),
        ),
        PositionedDirectional(
          start: PregoSpacing.lg,
          end: PregoSpacing.lg,
          bottom: MediaQuery.paddingOf(context).bottom + PregoSpacing.lg,
          child: AnimatedSwitcher(
            duration: _kFade,
            child: error == null ? const SizedBox.shrink() : PromptListError(key: ValueKey(error), message: error),
          ),
        ),
      ],
    );
  }

  static bool _jumpFailed({required PromptPagesState pages}) =>
      pages is PromptPagesLoaded && pages.pendingJump == PromptJump.failed;

  Widget _buildPages({required BuildContext context, required PromptPagesState pages}) {
    final loc = context.loc;
    switch (pages) {
      case PromptPagesUnsupported():
        return const SizedBox.shrink();
      case PromptPagesLoading():
        return const Center(key: ValueKey("loading"), child: _BusySpinner(isBusy: true));
      case PromptPagesFailed():
        return _LoadFailed(
          key: const ValueKey("failed"),
          message: loc.transcriptPromptsLoadFailed,
          onRetry: () => unawaited(context.read<PromptPagesCubit>().retry()),
        );
      case PromptPagesLoaded(:final list, :final jump) when list.entries.isEmpty:
        return Center(
          key: ValueKey(jump),
          child: Text(
            loc.transcriptPromptsEmpty,
            style: context.prego.textTheme.textXs.regular.copyWith(color: context.prego.colors.textTertiary),
          ),
        );
      case PromptPagesLoaded(:final jump):
        final cubit = context.read<PromptPagesCubit>();
        return PromptPagesList(
          key: ValueKey(jump),
          pages: pages,
          anchorMessageId: _view.anchorMessageId,
          opensOnAnchor: jump == (_openingJump ??= jump),
          loadingMessageId: _opening,
          maxWidth: _view.maxWidth,
          onTap: ({required entry}) => switch (entry.source) {
            TranscriptPromptUnloaded(:final seq) => unawaited(_open(messageId: entry.messageId, seq: seq)),
            TranscriptPromptLoaded() => _view.onMessageTap(messageId: entry.messageId),
          },
          onLoadOlder: () => unawaited(cubit.loadOlder()),
          onLoadNewer: () => unawaited(cubit.loadNewer()),
          onJumpToLatest: () => unawaited(cubit.jumpToLatest()),
          onDayShown: (day) => _shownDay = day,
        );
    }
  }
}

/// A spinner that shows once something has been busy for a while.
class const _BusySpinner({required final bool isBusy}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: isBusy ? 1 : 0,
    duration: _kFade,
    // Late to come, at once to go.
    curve: isBusy ? const Interval(0.5, 1) : Curves.linear,
    child: Center(
      child: isBusy
          ? const SizedBox.square(dimension: PregoIconSize.md, child: PregoActivityIndicator(color: null))
          : const SizedBox.square(dimension: PregoIconSize.md),
    ),
  );
}

class const _LoadFailed({super.key, required final String message, required final VoidCallback onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    // The keyboard may leave less room than this needs.
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.lg,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
          ),
          PregoButtonsSolid(
            key: const Key("session-prompts-retry"),
            label: context.loc.transcriptPromptsSearchRetry,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.sm,
            onPressed: onRetry,
          ),
        ],
      ),
    ),
  );
}
