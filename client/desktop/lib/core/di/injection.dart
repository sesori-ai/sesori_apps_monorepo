import "package:flutter/foundation.dart" show kReleaseMode;
import "package:get_it/get_it.dart";
import "package:go_router/go_router.dart";
import "package:injectable/injectable.dart";
import "package:sesori_app_ui/sesori_app_ui.dart" show GoRouterRouteDispatcher;
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";

import "injection.config.dart";
import "register_module.dart";

final GetIt getIt = GetIt.instance;

// Desktop 5-phase DI initialization order (see client/AGENTS.md):
//   1. getIt.init()                         — desktop platform capabilities
//   2. configurePersistenceDependencies(…)  — shared storage
//   3. configureAuthDependencies(…)         — auth module
//   4. configureCoreDependencies(…)         — core module
//   5. configureDesktopCoreDependencies(…)  — desktop core module
// Desktop never resolves the deprecated mobile importer.
//
// Module registrations are lazy: resolution happens on first getIt<T>() use.
// The only eager registration is the shell's own DesktopLifecycleObserver,
// which must attach its WidgetsBinding observer at startup.
@InjectableInit(ignoreUnregisteredTypes: [PersistenceScope, AnalyticsRuntimeCapability])
void configureDesktopDependencies({required GoRouter router, required Future<void> routerReady}) {
  getIt.registerSingleton<PersistenceScope>(clientPersistenceScope);
  getIt.registerLazySingleton<RouteDispatcher>(
    () => GoRouterRouteDispatcher(
      router: router,
      routerReady: routerReady,
      popupNavigatorKeys: [router.routerDelegate.navigatorKey],
      home: const AppRoute.sesori(),
      // The auth gate shows the sign-in screen in place of every page.
      signIn: const AppRoute.sesori(),
    ),
  );
  getIt.registerSingleton<AnalyticsRuntimeCapability>(
    !kReleaseMode
        ? const AnalyticsRuntimeCapability.disabled(reason: AnalyticsRuntimeDisabledReason.debugOrProfile)
        // Source builds have no bundle identity, so delivery would drop every event.
        : const bool.hasEnvironment(DesktopBundleIdentity.defineName)
        ? const AnalyticsRuntimeCapability.enabled()
        : const AnalyticsRuntimeCapability.disabled(reason: AnalyticsRuntimeDisabledReason.analyticsSinkUnavailable),
  );
  getIt.init();
  configurePersistenceDependencies(getIt: getIt);
  configureAuthDependencies(getIt);
  configureCoreDependencies(getIt);
  configureDesktopCoreDependencies(getIt);
}
