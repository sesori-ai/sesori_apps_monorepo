import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

/// What removing means, then Cancel and a destructive Remove that answers
/// `true`.
class const SettingsRemoveConfirmation({super.key, required final String message}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
          const SizedBox(height: PregoSpacing.x2l),
          PregoSheetActions(
            secondary: PregoButtonsSolid(
              key: const Key("settings-remove-cancel"),
              label: loc.computersRemoveCancel,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => context.pop(false),
            ),
            primary: PregoButtonsSolid(
              key: const Key("settings-remove-confirm"),
              label: loc.settingsSecretsRemove,
              hierarchy: PregoButtonsSolidHierarchy.primary,
              type: PregoButtonsSolidType.destructive,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => context.pop(true),
            ),
          ),
        ],
      ),
    );
  }
}
