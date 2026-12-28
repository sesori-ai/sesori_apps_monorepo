import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../features/sesori/sesori_home_chrome.dart";

/// Switches the app to another computer, reporting where the switch started.
typedef ComputerSwitchCallback = void Function({required String bridgeId, required ComputerSwitchSource source});

/// The account's computers, anchored to the trigger [triggerBuilder] builds.
///
/// Each row shows the computer's platform, name, and whether its bridge is
/// online, led by a green or red dot and kept current while the menu is open,
/// with a check on the one the app is pointed at. Another online computer with questions or To-dos waiting shows
/// how many, read from it when the menu opens. Picking another computer calls
/// [onSelect]; picking the current
/// one only closes the menu. Reads [ComputerSwitcherCubit], which the product
/// shell provides.
class const ComputerMenu({
  super.key,
  required final PregoMenuTriggerBuilder triggerBuilder,
  required final void Function({required String bridgeId}) onSelect,

  /// Opens the Computers page from a "Manage computers…" item below the
  /// computers, or null where the menu offers no way there.
  required final VoidCallback? onManageComputers,

  /// Lists the current computer first, for a trigger that does not name it;
  /// otherwise the computers keep the account's order.
  required final bool currentFirst,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<ComputerSwitcherCubit>().state;
    return PregoAnchorMenu(
      // Flat whatever the trigger, so the menu looks the same from a text row
      // and from the phone home's glass button.
      flat: true,
      menuWidth: 280,
      onOpenChanged: (open) => refreshWaitingCountsOnOpen(context: context, open: open),
      triggerBuilder: triggerBuilder,
      entriesBuilder: () => entries(
        context: context,
        state: state,
        onSelect: onSelect,
        onManageComputers: onManageComputers,
        currentFirst: currentFirst,
      ),
    );
  }

  /// The menu's rows, for a menu that shows them above rows of its own.
  static List<PregoMenuEntry> entries({
    required BuildContext context,
    required ComputerSwitcherState state,
    required void Function({required String bridgeId}) onSelect,
    required VoidCallback? onManageComputers,
    required bool currentFirst,
  }) {
    final currentId = state.currentId;
    // The menu opens on a route of its own, above where the cubit is provided.
    final cubit = context.read<ComputerSwitcherCubit>();
    return [
      for (final computer in [
        if (currentFirst) ...state.computers.where((computer) => computer.id == currentId),
        ...state.computers.where((computer) => !currentFirst || computer.id != currentId),
      ])
        PregoMenuStatusItem(
          key: ValueKey("computer-menu-${computer.id}"),
          title: state.isThisComputer(bridgeId: computer.id) ? context.loc.desktopSettingsThisComputer : computer.name,
          status: BlocProvider.value(
            value: cubit,
            child: _Presence(opened: computer),
          ),
          leadingIcon: platformIcon(platform: computer.platform),
          isSelected: computer.id == currentId,
          trailing: BlocProvider.value(
            value: cubit,
            child: _WaitingBadge(bridgeId: computer.id),
          ),
          onTap: () {
            if (computer.id != currentId) onSelect(bridgeId: computer.id);
          },
        ),
      if (onManageComputers != null) ...[
        const PregoMenuDivider(),
        PregoMenuItem(
          key: const ValueKey("computer-menu-manage"),
          title: context.loc.computerMenuManage,
          subtitle: null,
          leadingIcon: TablerRegular.settings,
          isSelected: false,
          shortcutLabel: null,
          onTap: onManageComputers,
        ),
      ],
    ];
  }

  /// Reads what waits on the other computers each time a menu showing
  /// [entries] opens, so their badges fill in while it is open.
  static void refreshWaitingCountsOnOpen({required BuildContext context, required bool open}) {
    if (open) unawaited(context.read<ComputerSwitcherCubit>().refreshWaitingCounts());
  }

  /// "Online", or "Offline" with the last-seen time when one is known.
  static String presenceLabel({required BuildContext context, required BridgeSummary computer}) {
    final loc = context.loc;
    if (computer.status == BridgeRegistrationStatus.active) return loc.computerMenuOnline;
    final lastSeenAt = computer.lastSeenAt;
    if (lastSeenAt == null) return loc.computerMenuOffline;
    return loc.computerMenuOfflineLastSeen(context.formatTimestamp(lastSeenAt.millisecondsSinceEpoch));
  }

  /// The dot before [presenceLabel]: green while the computer's bridge is
  /// registered as active, red otherwise. Like the words, it follows the
  /// registration, not the live connection the home's computer button shows.
  static PregoNavStatus presenceStatus({required BridgeSummary computer}) =>
      computer.status == BridgeRegistrationStatus.active ? PregoNavStatus.online : PregoNavStatus.error;

  /// The glyph every computer list shows for a computer's operating system.
  static IconData platformIcon({required BridgePlatform platform}) => switch (platform) {
    BridgePlatform.macos => TablerRegular.brand_apple,
    BridgePlatform.windows => TablerRegular.brand_windows,
    BridgePlatform.linux => TablerRegular.terminal_2,
    BridgePlatform.unknown => TablerRegular.device_desktop,
  };
}

/// Whether a computer is online, crossfading when that changes while the menu
/// is open. A computer that left the account meanwhile stays as it [opened].
class const _Presence({required final BridgeSummary opened}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final computer = context.select(
      (ComputerSwitcherCubit cubit) =>
          cubit.state.computers.firstWhere((computer) => computer.id == opened.id, orElse: () => opened),
    );
    final label = ComputerMenu.presenceLabel(context: context, computer: computer);
    return AnimatedSwitcher(
      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      child: PregoStatusLabel(
        key: ValueKey(label),
        status: ComputerMenu.presenceStatus(computer: computer),
        text: label,
        style: null,
        maxLines: 1,
      ),
    );
  }
}

/// How many questions and To-dos wait on another computer, scaling in as its
/// count arrives. Nothing for the current computer or one with none waiting.
class const _WaitingBadge({required final String bridgeId}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = context.select((ComputerSwitcherCubit cubit) => cubit.state.waitingCount(bridgeId: bridgeId));
    return AnimatedSwitcher(
      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: count > 0
          ? Semantics(
              key: ValueKey(count),
              label: context.loc.computerMenuWaiting(count),
              child: ExcludeSemantics(child: SesoriCountBadge(count: count)),
            )
          : const SizedBox.shrink(),
    );
  }
}
