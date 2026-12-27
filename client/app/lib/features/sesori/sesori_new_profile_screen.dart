import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/routing/app_router.dart";

/// A new Sesori profile's own first run. It closes once the profile is added,
/// back onto Sesori's home, which then shows the new profile's chat.
class const SesoriNewProfileScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SesoriNewProfileCubit(profileService: getIt<SesoriProfileService>()),
      child: Builder(
        builder: (context) => PregoGlassScaffold(
          title: context.loc.sesoriNewProfile,
          titleLeading: null,
          titleKeptSuffix: null,
          titleMode: PregoTopNavigationTitleMode.inline,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: SesoriNewProfileView(
                onOpenHarnessSettings: () => unawaited(_openHarnessSettings(context: context)),
                onAdded: () => context.pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens harness settings, then loads Sesori again: a harness set up there
/// becomes one the new profile can use.
Future<void> _openHarnessSettings({required BuildContext context}) async {
  final cubit = context.read<SesoriNewProfileCubit>();
  await context.pushRoute(const AppRoute.settingsHarnesses(presentation: HarnessSettingsPresentation.modal));
  if (!cubit.isClosed) await cubit.refresh();
}
