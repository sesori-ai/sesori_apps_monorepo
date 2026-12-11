import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../../widgets/centred_safe_area.dart";

/// A centred message on Sesori's home: what it waits for, and what the user
/// can do meanwhile.
class const SesoriStatusView({
  super.key,
  required final Widget? leading,
  required final String title,
  required final String? body,
  required final List<Widget> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final body = this.body;
    final leading = this.leading;
    return CentredSafeArea(
      child: Center(
        // Tabs keep several of these mounted at once; none may take the
        // route's primary scroll controller.
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(PregoSpacing.x2l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading, const SizedBox(height: PregoSpacing.lg)],
              Text(
                title,
                textAlign: TextAlign.center,
                style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary),
              ),
              if (body != null) ...[
                const SizedBox(height: PregoSpacing.sm),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
                ),
              ],
              for (final action in actions) ...[const SizedBox(height: PregoSpacing.md), action],
            ],
          ),
        ),
      ),
    );
  }
}
