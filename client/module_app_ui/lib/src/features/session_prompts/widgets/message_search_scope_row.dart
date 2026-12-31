import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

const _kFade = Duration(milliseconds: 200);

/// Whose messages the search looks through, under its field: a filter, or why
/// there is none. It unfolds as a search starts and folds away with it.
class const MessageSearchScopeRow({
  super.key,

  /// Null while nothing is searched.
  required final MessageSearchScope? scope,
  required final PregoFilterChipSize chipSize,
  required final void Function({required MessageSearchFilter filter}) onFilter,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoAnimatedSize(
    duration: context.isReducedMotion ? Duration.zero : _kFade,
    curve: Curves.easeOutCubic,
    alignment: AlignmentDirectional.topStart,
    child: AnimatedSwitcher(
      duration: _kFade,
      // Only what comes in has a size, so the row grows or folds to it at once.
      layoutBuilder: (current, previous) => Stack(
        children: [
          for (final child in previous)
            PositionedDirectional(
              key: child.key,
              top: 0,
              start: 0,
              end: 0,
              child: IgnorePointer(child: ExcludeSemantics(child: child)),
            ),
          ?current,
        ],
      ),
      child: _buildScope(context: context),
    ),
  );

  Widget _buildScope({required BuildContext context}) {
    final loc = context.loc;
    switch (scope) {
      case null:
        return const SizedBox(key: ValueKey("none"), width: double.infinity);
      case MessageSearchEveryone(filter: final selected):
        return SizedBox(
          key: const ValueKey("filter"),
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(
              PregoSpacing.xl,
              PregoSpacing.sm,
              PregoSpacing.xl,
              PregoSpacing.xs,
            ),
            child: Row(
              spacing: PregoSpacing.md,
              children: [
                for (final filter in MessageSearchFilter.values)
                  PregoFilterChip(
                    key: Key("message-search-${filter.name}"),
                    text: switch (filter) {
                      MessageSearchFilter.all => loc.transcriptSearchAll,
                      MessageSearchFilter.you => loc.transcriptSearchAuthorYou,
                      MessageSearchFilter.sesori => loc.settingsAppName,
                    },
                    count: null,
                    isSelected: filter == selected,
                    size: chipSize,
                    onTap: () => onFilter(filter: filter),
                  ),
              ],
            ),
          ),
        );
      case MessageSearchRepliesPending():
        return _Note(key: const ValueKey("pending"), text: loc.transcriptSearchRepliesPending);
      case MessageSearchRepliesLeftOut():
        return _Note(key: const ValueKey("leftOut"), text: loc.transcriptSearchRepliesLeftOut);
    }
  }
}

class const _Note({super.key, required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, PregoSpacing.md, PregoSpacing.xl, PregoSpacing.sm),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textTertiary),
      ),
    ),
  );
}
