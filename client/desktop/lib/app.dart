import "dart:async";

import "package:cupertino_ui/cupertino_ui.dart";
import "package:flutter/foundation.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:theme_prego/module_prego.dart";

import "core/di/injection.dart";
import "core/routing/desktop_router.dart";
import "core/widgets/desktop_escape_dismissal.dart";
import "core/widgets/desktop_restart_question_listener.dart";
import "core/widgets/desktop_text_size_scope.dart";
import "core/widgets/desktop_title_line.dart";
import "core/widgets/desktop_window_brightness.dart";
import "core/widgets/desktop_window_drag_area.dart";

/// Root widget of the Sesori desktop app.
///
/// Owns app-wide preferences above the router so settings changes immediately
/// recompose every desktop destination.
class const SesoriDesktopApp({
  required final bool hiddenLaunch,
  required final AppearanceMode initialAppearance,
  required final ChatInputMode initialChatInputMode,
  required final DesktopTextSize initialTextSize,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      adaptiveQuality: true,
      adaptiveConfig: GlassAdaptiveScopeConfig(
        minQuality: .minimal,
        initialQuality: .standard,
        maxQuality: .standard,
        allowStepUp: true,
        onQualityChanged: (oldQuality, newQuality) {
          logd("Quality changed for liquid glass: ${oldQuality.name} -> ${newQuality.name}");
        },
      ),
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AppearanceCubit>(
            create: (_) => AppearanceCubit(
              store: getIt<AppearanceStore>(),
              initialMode: initialAppearance,
            ),
          ),
          BlocProvider<ChatInputModeCubit>(
            create: (_) => ChatInputModeCubit(
              store: getIt<ChatInputModeStore>(),
              initialMode: initialChatInputMode,
            ),
          ),
          BlocProvider<DesktopTextSizeCubit>(
            create: (_) => DesktopTextSizeCubit(
              repository: getIt<DesktopInstanceRepository>(),
              appMenu: getIt<DesktopAppMenu>(),
              initialSize: initialTextSize,
            ),
          ),
        ],
        // A mouse drives this shell: shared widgets draw their pointer presentation.
        child: PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: _DesktopAppShell(hiddenLaunch: hiddenLaunch),
        ),
      ),
    );
  }
}

/// Owns eager desktop supervision and relay-client effects beneath the
/// preference providers and above all routed destinations.
class const _DesktopAppShell({required final bool hiddenLaunch}) extends StatelessWidget {
  static const String _appTitle = "Sesori";

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<AppearanceCubit>().state.themeMode;

    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<FileAccessCubit>(
          lazy: false,
          create: (_) => FileAccessCubit(permission: getIt<FileAccessPermission>(), windowHost: getIt<WindowHost>()),
        ),
        BlocProvider<ConnectionOverlayCubit>(
          lazy: false,
          create: (_) => ConnectionOverlayCubit(
            getIt<ConnectionService>(),
            getIt<RegisteredBridgesService>(),
            bridgeRestartTracker: getIt<BridgeRestartTracker>(),
          ),
        ),
        // App-wide so every "how to update" action opens the steps for the
        // kind of bridge that is connected.
        BlocProvider<BridgeKindCubit>(
          create: (_) => BridgeKindCubit(connectionService: getIt<ConnectionService>()),
        ),
        // App-wide, so the Bridge settings row keeps its offer between opens.
        BlocProvider<DesktopRestartOfferCubit>(
          create: (_) => DesktopRestartOfferCubit(
            connectionService: getIt<ConnectionService>(),
            repository: getIt<DesktopUpdateOfferRepository>(),
            restartImpactRepository: getIt<RestartImpactRepository>(),
            sseEventTracker: getIt<SseEventTracker>(),
            activeBridgeLocality: getIt<ActiveBridgeLocality>(),
            productAnalyticsService: getIt<ProductAnalyticsService>(),
            bridgeRestartTracker: getIt<BridgeRestartTracker>(),
          ),
        ),
        BlocProvider<HostUpdateCubit>(
          create: (_) => HostUpdateCubit(
            connectionService: getIt<ConnectionService>(),
            repository: getIt<HostUpdateRepository>(),
            restartImpactRepository: getIt<RestartImpactRepository>(),
            activeBridgeLocality: getIt<ActiveBridgeLocality>(),
            bridgeRestartTracker: getIt<BridgeRestartTracker>(),
            hostRestartService: getIt<HostRestartService>(),
          ),
        ),
        BlocProvider<SseToastCubit>(
          lazy: false,
          create: (_) => SseToastCubit(
            connectionService: getIt<ConnectionService>(),
            routeSource: getIt<RouteSource>(),
            chatService: getIt<SesoriChatService>(),
          ),
        ),
        BlocProvider<BridgeControlCubit>(
          lazy: false,
          create: (_) {
            final BridgeControlCubit cubit = BridgeControlCubit(
              processService: getIt(),
              statusTracker: getIt(),
              systemTray: getIt(),
              windowHost: getIt(),
              windowBoundsService: getIt(),
              applicationTerminator: getIt(),
              logRepository: getIt(),
              instanceService: getIt(),
              relayConnectionService: getIt(),
              takeoverOrchestrator: getIt(),
              logoutTracker: getIt(),
              urlLauncher: getIt(),
              launchAtLogin: getIt(),
              updateService: getIt(),
              exitOrchestrator: getIt(),
              restartImpactService: getIt(),
              hiddenLaunch: hiddenLaunch,
            );
            final initialized = cubit.initialize();
            unawaited(initialized);
            unawaited(
              getIt<DesktopStartupOrchestrator>().applyFirstRunBridgeDefaults(
                onLaunchAtLoginChanged: () async {
                  await initialized;
                  await cubit.refreshLaunchAtLogin();
                },
              ),
            );
            return cubit;
          },
        ),
        // Created with the app, so it sees the bridge's first start.
        BlocProvider<DesktopUpdatedNoticeCubit>(
          lazy: false,
          create: (_) => DesktopUpdatedNoticeCubit(
            updateService: getIt(),
            processService: getIt(),
            connectionService: getIt(),
          ),
        ),
        // Created with the app, so the launch it opens with counts as loading.
        BlocProvider<LocalBridgeStartupCubit>(
          lazy: false,
          create: (_) => LocalBridgeStartupCubit(
            processService: getIt(),
            statusTracker: getIt(),
            connectionService: getIt(),
          ),
        ),
      ],
      child: MaterialApp.router(
        scrollBehavior: const PregoDesktopScrollBehavior(),
        title: _appTitle,
        debugShowCheckedModeBanner: false,
        theme: buildPregoDesktopThemeData(brightness: Brightness.light),
        darkTheme: buildPregoDesktopThemeData(brightness: Brightness.dark),
        themeMode: themeMode,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: desktopRouter,
        builder: (context, child) {
          scheduleDesktopRouterReady();
          final windowHost = getIt<WindowHost>();
          final effects = _DesktopRootEffects(
            navigatorKey: desktopRootNavigatorKey,
            // Dependencies still on the SDK's Material and Cupertino libraries
            // (such as the markdown renderer) read those themes, so they see
            // Prego rather than the SDK defaults, as on the phone.
            // ignore: deprecated_member_use
            child: MaterialUiCompatibilityBridge(
              // ignore: deprecated_member_use
              child: CupertinoUiCompatibilityBridge(
                child: FileRevealScope(
                  canReveal: () => getIt<FileReferenceOpenService>().hasLocalFiles,
                  reveal: ({required path}) => getIt<FileRevealer>().reveal(path: path),
                  child: ImageActionsScope(
                    imageSaver: getIt.get<ImageSaver>,
                    imageClipboard: getIt.get<ImageClipboard>,
                    imageSharer: getIt.get<ImageSharer>,
                    // Linux has no share sheet.
                    canShareImages: defaultTargetPlatform != TargetPlatform.linux,
                    child: VoiceFieldsScope(
                      createCubit: () => VoiceFieldsCubit(
                        service: getIt<VoiceTranscriptionService>(),
                        connectionService: getIt<ConnectionService>(),
                        authSession: getIt<AuthSession>(),
                      ),
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          );
          // macOS only: a route over the whole window, such as the image viewer,
          // runs under the traffic lights, which no safe area reports.
          final app = defaultTargetPlatform == TargetPlatform.macOS
              ? TopBarLeadingClearance(wrap: DesktopTitleLineInset.clearTrafficLights, child: effects)
              : effects;
          return DesktopTextSizeScope(
            child: DesktopWindowBrightness(
              windowHost: windowHost,
              // macOS only: the window has no title bar of its own (see `FlutterWindowHost`),
              // so the band a page toolbar fills moves it, on every screen.
              child: defaultTargetPlatform == TargetPlatform.macOS
                  ? DesktopWindowDragArea(
                      windowHost: windowHost,
                      height: PregoTopNavigation.barHeight,
                      zoomOnDoubleClick: false,
                      child: app,
                    )
                  : app,
            ),
          );
        },
      ),
    );
  }
}

class const _DesktopRootEffects({required final Widget child, required final GlobalKey<NavigatorState> navigatorKey})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DesktopEscapeDismissal(
      child: SseToastListener(
        navigatorKey: navigatorKey,
        child: DesktopRestartQuestionListener(navigatorKey: navigatorKey, child: child),
      ),
    );
  }
}
