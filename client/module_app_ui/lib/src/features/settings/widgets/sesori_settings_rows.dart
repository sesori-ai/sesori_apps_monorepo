import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

/// A Sesori settings group still loading.
class const SesoriSettingsLoadingRow({super.key, required final String title}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoGroupedRow(
    iconDot: null,
    icon: TablerRegular.loader_2,
    title: Text(title),
    trailing: const PregoActivityIndicator(color: null),
  );
}

/// A Sesori settings group that failed to load, with a Retry button.
class const SesoriSettingsFailedRow({super.key, required final String title}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoGroupedRow(
    iconDot: null,
    icon: TablerRegular.alert_circle,
    title: Text(title),
    trailing: PregoButtonsSolid(
      label: context.loc.settingsSesoriRetry,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      size: PregoButtonsSolidSize.sm,
      onPressed: () => unawaited(context.read<SesoriSettingsCubit>().refresh()),
    ),
  );
}

/// The one line a Sesori settings page shows while no profile is open.
class const SesoriSettingsNoProfile({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Text(
      context.loc.settingsSesoriNoProfile,
      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
    );
  }
}
