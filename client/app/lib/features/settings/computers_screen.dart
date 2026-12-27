import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/di/injection.dart";
import "../../core/routing/app_router.dart";

/// Mobile-shell composition for the shared computers view.
class const ComputersScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ComputerListCubit(registeredBridgesService: getIt<RegisteredBridgesService>()),
        ),
        BlocProvider(
          create: (_) => ComputersCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            selectedComputerService: getIt<SelectedComputerService>(),
          ),
        ),
      ],
      child: Builder(
        builder: (context) => ComputersView(
          chrome: SettingsPageOwnBar(
            title: context.loc.computersTitle,
            connectionBanner: ConnectionBanner.maybeFor(context),
          ),
          // The dispatcher lands on the new computer's home, which
          // replaces this page.
          onSwitchComputer: ({required bridgeId, required source}) =>
              unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source)),
          // The phone runs no bridge of its own.
          localBridgeTurnOffActionBuilder: null,
          // Without a computer, Sesori's home is the setup page.
          onConnectComputer: () => context.goRoute(const AppRoute.sesori()),
        ),
      ),
    );
  }
}
