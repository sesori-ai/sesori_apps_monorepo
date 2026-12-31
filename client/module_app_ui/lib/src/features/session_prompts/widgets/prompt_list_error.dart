import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// Why a tap could not move to its message or the list could not go where it
/// was sent, announced as it shows. Taps and drags pass through it to the rows beneath.
class const PromptListError({super.key, required final String message}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    return IgnorePointer(
      child: Center(
        child: Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.bgSecondary,
              border: Border.all(color: colors.borderSecondary),
              borderRadius: BorderRadius.circular(PregoRadius.lg),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.md),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: prego.textTheme.textSm.regular.copyWith(color: colors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
