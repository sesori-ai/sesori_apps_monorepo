import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../features/sesori/sesori_chat_search.dart";

/// Whether the connected computer's Sesori Desktop has an update ready to
/// restart into.
bool _watchUpdateReady({required BuildContext context}) => switch (context.watch<DesktopRestartOfferCubit>().state) {
  DesktopRestartOfferReady() || DesktopRestartOfferScheduled() => true,
  DesktopRestartOfferRestarting() || DesktopRestartOfferUpdated() || DesktopRestartOfferHidden() => false,
};

/// The Settings gear. A small muted dot on it says the connected computer's
/// Sesori Desktop has an update ready to restart into.
class const SettingsGearButton({
  super.key,
  required final PregoButtonsIconGlassSize size,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _UpdateDotButton(
    icon: VESPRSolid.gear,
    size: size,
    label: context.loc.settingsTitle,
    updateReadyLabel: context.loc.settingsUpdateReadySemantics,
    onPressed: onPressed,
  );
}

/// The phone home header's three-dot button: a menu of the chat's search, the
/// pages beside the chat, then Settings. The Settings gear's dot shows on the button and on the
/// menu's Settings row.
class const HomeMoreButton({
  super.key,
  required final VoidCallback onAgents,
  required final VoidCallback onCalendar,
  required final VoidCallback onSettings,

  /// Opens a voice conversation about the chat; null hides its row.
  required final VoidCallback? onVoice,

  /// Shows the chat, which its search then opens over.
  required final VoidCallback onShowChat,
}) extends StatelessWidget {
  static const double _menuWidth = 220;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    PregoMenuItem row({
      required String name,
      required IconData icon,
      required String title,
      required VoidCallback onTap,
      required Widget? trailing,
    }) => PregoMenuItem(
      key: Key("sesori-header-$name"),
      leadingIcon: icon,
      title: title,
      subtitle: null,
      isSelected: false,
      shortcutLabel: null,
      trailing: trailing,
      onTap: onTap,
    );
    return PregoAnchorMenu(
      // Flat as the computer menu beside it.
      flat: true,
      placement: PregoMenuPlacement.belowRightAligned,
      // Widens with the text, so large text cuts no name.
      menuWidth: _menuWidth * MediaQuery.textScalerOf(context).growthOf(style: context.prego.textTheme.textSm.medium),
      triggerBuilder: (context, toggle) => _UpdateDotButton(
        icon: TablerRegular.dots,
        size: PregoButtonsIconGlassSize.lg,
        label: loc.sesoriHomeMore,
        updateReadyLabel: loc.sesoriHomeMoreUpdateReady,
        onPressed: toggle,
      ),
      entriesBuilder: () => [
        if (SesoriChatSearchHost.maybeOf(context)?.value case final openSearch?)
          row(
            name: "search",
            icon: TablerRegular.search,
            title: loc.sesoriHomeSearch,
            onTap: () {
              onShowChat();
              openSearch(origin: sesoriChatSearchOriginOf(context: context));
            },
            trailing: null,
          ),
        if (onVoice case final onVoice?)
          row(name: "voice", icon: TablerRegular.microphone, title: loc.sesoriVoice, onTap: onVoice, trailing: null),
        row(name: "agents", icon: TablerRegular.users, title: loc.sesoriAgents, onTap: onAgents, trailing: null),
        row(
          name: "calendar",
          icon: TablerRegular.calendar,
          title: loc.sesoriCalendar,
          onTap: onCalendar,
          trailing: null,
        ),
        row(
          name: "settings",
          icon: VESPRSolid.gear,
          title: loc.settingsTitle,
          onTap: onSettings,
          // The menu is a route of its own, outside the header's providers.
          trailing: BlocProvider.value(
            value: context.read<DesktopRestartOfferCubit>(),
            child: const _UpdateDot(key: Key("sesori-header-settings-dot"), spoken: true),
          ),
        ),
      ],
    );
  }
}

/// A glass button with the update dot.
class const _UpdateDotButton({
  required final IconData icon,
  required final PregoButtonsIconGlassSize size,
  required final String label,
  required final String updateReadyLabel,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      PregoButtonsIconGlass(
        icon: icon,
        size: size,
        semanticLabel: _watchUpdateReady(context: context) ? updateReadyLabel : label,
        onPressed: onPressed,
      ),
      // Centred on the circle's top-end diagonal, just inside its edge.
      PositionedDirectional(
        top: _dotInset(size: size),
        end: _dotInset(size: size),
        child: const IgnorePointer(child: _UpdateDot(spoken: false)),
      ),
    ],
  );

  /// How far the dot's box sits from the button's top and end edges, so its
  /// centre lands on the 45° diagonal a dot's width inside the circle.
  static double _dotInset({required PregoButtonsIconGlassSize size}) {
    final radius = size.diameter / 2;
    final centreFromEdge = radius - (radius - _UpdateDot.size) * math.sqrt1_2;
    return centreFromEdge - _UpdateDot.size / 2;
  }
}

/// The small muted dot itself, growing in and out as an update becomes ready
/// or goes. Where it is [spoken], screen readers hear what it means.
class const _UpdateDot({super.key, required final bool spoken}) extends StatelessWidget {
  static const double size = 7;

  @override
  Widget build(BuildContext context) {
    final updateReady = _watchUpdateReady(context: context);
    return Semantics(
      label: spoken && updateReady ? context.loc.settingsDesktopRestartTitle : null,
      child: AnimatedScale(
        key: const Key("settings-update-dot"),
        scale: updateReady ? 1 : 0,
        duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: DecoratedBox(
          decoration: BoxDecoration(color: context.prego.colors.fgQuaternary, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: size),
        ),
      ),
    );
  }
}
