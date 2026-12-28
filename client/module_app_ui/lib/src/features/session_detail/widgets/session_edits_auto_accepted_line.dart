import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

/// The quiet line above the composer while the session's file edits run
/// without asking, with the way to make the next edit ask again.
class const SessionEditsAutoAcceptedLine({
  super.key,
  required final VoidCallback? onTurnOff,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xs),
        // A card hugging the line, so the transcript passing under it never
        // meets its text and shows on either side.
        child: Center(
          heightFactor: 1,
          child: PregoPageHalo(
            radius: PregoRadius.full,
            child: DecoratedBox(
              decoration: pregoComposerSurfaceDecoration(
                prego: prego,
                style: PregoComposerSurfaceStyle.subtle,
                borderRadius: BorderRadius.circular(PregoRadius.full),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: PregoSpacing.lg, end: PregoSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        "${loc.sessionEditsAutoAccepted} ·",
                        style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // The link's own padding already separates it from the text.
                    PregoButtonsSolid(
                      key: const Key("session-edits-auto-accepted-turn-off"),
                      label: loc.sessionEditsAutoAcceptedTurnOff,
                      hierarchy: PregoButtonsSolidHierarchy.link,
                      size: PregoButtonsSolidSize.xs,
                      onPressed: onTurnOff,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
