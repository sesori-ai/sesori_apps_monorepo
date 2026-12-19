import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

/// How long the brand panel takes to fold away or come back.
const Duration _foldDuration = Duration(milliseconds: 200);

/// The product name is a brand, not copy, so it is not localized.
const String _productName = "Sesori";

/// The sign-in window's brand side: the Halo field, Sesori's presence, the
/// name and its one-line pitch.
///
/// When [isVisible] turns false the panel fades while its width eases to
/// nothing, anchored at its trailing edge so the artwork slides out towards
/// the window's edge and the sign-in column beside it keeps its widgets.
class const LoginBrandPanel({
  super.key,
  required final bool isVisible,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isVisible ? 1 : 0),
      duration: prefersReducedMotion(context) ? Duration.zero : _foldDuration,
      curve: Curves.easeOut,
      child: const _BrandArtwork(),
      builder: (context, shown, artwork) {
        if (shown == 0) return const SizedBox.shrink();
        return ClipRect(
          child: SizedBox(
            width: width * shown,
            child: OverflowBox(
              alignment: AlignmentDirectional.centerEnd,
              minWidth: width,
              maxWidth: width,
              child: Opacity(opacity: shown, child: artwork),
            ),
          ),
        );
      },
    );
  }
}

class const _BrandArtwork() extends StatelessWidget {
  /// Where the ring's centre sits in the panel.
  static const _presenceAt = Alignment(0, -0.3);

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;

    return Stack(
      fit: StackFit.expand,
      children: [
        const PregoHaloField(arrived: false, settled: false, presenceAt: _presenceAt),
        const Align(
          alignment: _presenceAt,
          child: PregoPresence(phase: .resting, diameter: 112, speaking: false),
        ),
        PositionedDirectional(
          start: 64,
          end: 64,
          bottom: 72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PregoStagger(
                beat: .headline,
                child: Text(
                  _productName,
                  style: prego.textTheme.displayMd.medium.copyWith(
                    color: prego.colors.textPrimary,
                    letterSpacing: -1.2,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              PregoStagger(
                beat: .body,
                child: Text(
                  context.loc.sesoriTagline,
                  style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
