import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

/// The top of the sign-in: Sesori's presence, then what Sesori is and that the
/// user's computer comes next, entering in Halo's paced order.
class const LoginIntro({super.key}) extends StatelessWidget {
  static const sideInset = 28.0;
  static const topInset = 40.0;
  static const _presenceDiameter = 64.0;

  /// Where the ring's centre sits on the screen, for the field's light spill.
  static Alignment presenceAt({required BuildContext context}) {
    final height = MediaQuery.sizeOf(context).height;
    final centre = MediaQuery.paddingOf(context).top + topInset + _presenceDiameter / 2;
    return Alignment(0, centre / height * 2 - 1);
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final headline = prego.textTheme.displaySm.medium.copyWith(
      color: prego.colors.textPrimary,
      letterSpacing: -0.8,
      height: 1.18,
    );

    return Column(
      crossAxisAlignment: .start,
      children: [
        const Center(
          child: PregoPresence(phase: .resting, diameter: _presenceDiameter, speaking: false),
        ),
        const SizedBox(height: 48),
        PregoStagger(
          beat: .label,
          child: Text(
            loc.loginLabel.toUpperCase(),
            semanticsLabel: loc.loginLabel,
            style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary, letterSpacing: 1.8),
          ),
        ),
        const SizedBox(height: 14),
        PregoStagger(
          beat: .headline,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: "${loc.loginHeadlineLead}\n"),
                TextSpan(
                  text: loc.loginHeadlineTail,
                  style: TextStyle(color: prego.colors.textTertiary),
                ),
              ],
            ),
            style: headline,
          ),
        ),
        const SizedBox(height: 14),
        PregoStagger(
          beat: .body,
          child: Text(
            loc.loginBody,
            style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}
