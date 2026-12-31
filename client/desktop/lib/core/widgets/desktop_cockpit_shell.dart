import "dart:async";

import "package:flutter/foundation.dart";
import "package:flutter/services.dart" show LogicalKeyboardKey;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:theme_prego/module_prego.dart";

import "../di/injection.dart";
import "desktop_bridge_recovery_card.dart";
import "desktop_command_palette.dart";
import "desktop_connection_pill_slot.dart";
import "desktop_title_line.dart";
import "desktop_window_drag_area.dart";

/// The signed-in [SessionScope] plus the cockpit's own layout owners.
class const DesktopCockpitCubitProvider({super.key, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SessionScope(
    createProjectInventory: getIt.call<ProjectInventoryService>,
    sessionLaunchService: getIt<SessionLaunchService>(),
    alertNavigatorKey: null,
    child: MultiBlocProvider(
      providers: [
        RepositoryProvider(create: (_) => DesktopPageCommands()),
        // Not lazy: Sesori's home is the first page, and its panel should not
        // move once the saved layout has been read.
        BlocProvider(lazy: false, create: (_) => DesktopSidePanelCubit(repository: getIt())),
        // Not lazy: besides naming the computer, it fetches the account's
        // computers whenever the relay is reachable, which the title line's
        // computer button relies on, as nothing else there loads the list.
        BlocProvider(
          lazy: false,
          create: (_) => BridgeIdentityCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            connectionService: getIt<ConnectionService>(),
            selectedComputerService: getIt<SelectedComputerService>(),
          ),
        ),
        BlocProvider(
          create: (_) => ComputerSwitcherCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            connectionService: getIt<ConnectionService>(),
            selectedComputerService: getIt<SelectedComputerService>(),
            activeBridgeLocality: getIt<ActiveBridgeLocality>(),
            sesoriRepository: getIt<SesoriRepository>(),
          ),
        ),
        BlocProvider(
          create: (_) => ComputerAlertCubit(
            registeredBridgesService: getIt<RegisteredBridgesService>(),
            activeBridgeLocality: getIt<ActiveBridgeLocality>(),
            selectedComputerService: getIt<SelectedComputerService>(),
            bridgeSettingsService: getIt<BridgeSettingsService>(),
          ),
        ),
      ],
      child: ComputerAlerts(
        navigatorKey: null,
        onSwitchComputer: ({required bridgeId, required source}) =>
            unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source)),
        child: child,
      ),
    ),
  );
}

/// Product-shell navigation and supervision chrome around the desktop cockpit:
/// the computer and Settings on the title line, the command palette, and the
/// bridge's recovery card under the page.
class const DesktopCockpitShell({
  super.key,

  /// Whether Sesori's home is the page.
  required final bool onSesoriHome,

  /// Opens the Computers page from the computer menu.
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
  required final VoidCallback onOpenSettings,

  /// Closes what the page has open, such as its Prompts screen, else leaves a
  /// pushed page; Sesori's home has nowhere to go.
  required final VoidCallback onGoBack,

  /// Goes to Sesori's home, under whose page the palette's page commands act.
  required final VoidCallback onOpenSesori,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    void switchComputer({required String bridgeId, required ComputerSwitchSource source}) =>
        unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source));
    final computers = context.watch<ComputerSwitcherCubit>().state;
    // Sesori's home explains a lost bridge itself, in the centre; every other
    // page leaves it to the recovery card.
    final showsRecovery = context.select(
      (ProjectListCubit cubit) => cubit.state is! ProjectListBridgeDisconnected || !onSesoriHome,
    );
    // Page-only commands stay with their page.
    final commands = [
      DesktopCommand(
        section: DesktopCommandSection.commands,
        label: loc.settingsTitle,
        icon: TablerRegular.settings,
        shortcut: desktopShortcut(key: LogicalKeyboardKey.comma),
        run: onOpenSettings,
      ),
      DesktopCommand(
        section: DesktopCommandSection.commands,
        label: loc.desktopGoBack,
        icon: TablerRegular.arrow_left,
        shortcut: desktopShortcut(key: LogicalKeyboardKey.bracketLeft),
        run: onGoBack,
      ),
      // The keyboard's way to switch, besides the computer menu.
      for (final computer in computers.computers)
        if (computer.id != computers.currentId)
          DesktopCommand(
            section: DesktopCommandSection.commands,
            label: computers.isThisComputer(bridgeId: computer.id)
                ? loc.desktopSwitchToThisComputer
                : loc.desktopSwitchToComputer(computer.name),
            detail: ComputerMenu.presenceLabel(context: context, computer: computer),
            icon: ComputerMenu.platformIcon(platform: computer.platform),
            shortcut: null,
            run: () => switchComputer(bridgeId: computer.id, source: ComputerSwitchSource.commandPalette),
          ),
    ];
    void openPalette() {
      final pageCommandSource = context.read<DesktopPageCommands>();
      final provider = pageCommandSource.providedBy;
      // A page that left while the palette was open (a bridge disconnect
      // swaps the chat out) must not run its commands on a disposed view.
      bool isCurrent() => identical(pageCommandSource.providedBy, provider);
      void runIfCurrent(VoidCallback run) {
        if (isCurrent()) run();
      }

      final pageCommands = [
        for (final command in pageCommandSource.current)
          // Sesori's home provides them, and acts on them in view.
          DesktopCommand(
            section: command.section,
            label: command.label,
            detail: command.detail,
            icon: command.icon,
            shortcut: command.shortcut,
            run: () {
              if (!isCurrent()) return;
              if (onSesoriHome) return command.run();
              onOpenSesori();
              // Once the pages over the home have left, so what it opens over
              // the chat does not leave with them.
              WidgetsBinding.instance.addPostFrameCallback((_) => runIfCurrent(command.run));
            },
          ),
      ];
      unawaited(showDesktopCommandPalette(context: context, commands: [...commands, ...pageCommands]));
    }

    // macOS only: the window has no title bar of its own (see `FlutterWindowHost`).
    final windowHost = defaultTargetPlatform == TargetPlatform.macOS ? getIt<WindowHost>() : null;
    final scaffold = Scaffold(
      body: Column(
        children: [
          Expanded(
            child: RepositoryProvider(
              create: (_) => DesktopTrailingPanelCover(),
              dispose: (cover) => cover.dispose(),
              // Measures the title line's controls for the pages that keep clear of them.
              child: DesktopTitleLineScope(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child,
                    const Positioned.fill(child: DesktopConnectionPillSlot()),
                    // The title line's corner, which pages keep clear, zooms the window on a
                    // double-click as a title bar does. Below the controls, so it only gets
                    // the presses that miss them and never delays a button's tap.
                    if (windowHost != null)
                      Builder(
                        builder: (context) => PositionedDirectional(
                          top: 0,
                          start: 0,
                          width: DesktopTitleLineInset.clearanceOf(context),
                          height: PregoTopNavigation.barHeight,
                          child: DesktopWindowDragArea(
                            key: const Key("desktop-title-zoom-strip"),
                            windowHost: windowHost,
                            height: PregoTopNavigation.barHeight,
                            zoomOnDoubleClick: true,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    DesktopTitleLineControls(
                      onSwitchComputer: switchComputer,
                      onManageComputers: onManageComputers,
                      onOpenBridgeSettings: onOpenBridgeSettings,
                      onOpenSettings: onOpenSettings,
                    ),
                  ],
                ),
              ),
            ),
          ),
          DesktopBridgeRecoveryCard(shown: showsRecovery),
        ],
      ),
    );
    return CallbackShortcuts(
      bindings: {
        for (final command in commands) ?command.shortcut: command.run,
        desktopShortcut(key: LogicalKeyboardKey.keyK): openPalette,
      },
      child: Focus(autofocus: true, child: scaffold),
    );
  }
}
