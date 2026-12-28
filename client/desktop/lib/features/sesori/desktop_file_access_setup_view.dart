import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

/// The macOS first run's Full Disk Access screen, before the AI picker.
///
/// It asks while access is denied: why agents need it, the [steps], Open
/// System Settings, and Not now. While [waiting], a line under the button says
/// Sesori moves on by itself once access is on. [granted] then says it is, for
/// the moment before the setup moves on. Laid out like the picker it stands in
/// front of.
class const DesktopFileAccessSetupView({
  super.key,
  required final bool granted,
  required final bool waiting,
  required final FullDiskAccessSteps steps,
  required final VoidCallback onOpenSettings,
  required final VoidCallback onNotNow,

  /// Called once the screen is gone, so nothing keeps waiting for it.
  required final VoidCallback onGone,
}) extends StatefulWidget {
  @override
  State<DesktopFileAccessSetupView> createState() => _DesktopFileAccessSetupViewState();
}

class _DesktopFileAccessSetupViewState() extends State<DesktopFileAccessSetupView> {
  static const double _badgeSize = 72;
  static const double _badgeIconSize = 36;
  static const double _stepNumberWidth = 28;

  @override
  void dispose() {
    widget.onGone();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final granted = widget.granted;
    final steps = [
      loc.desktopFileAccessSetupStepOpen,
      ...switch (widget.steps) {
        FullDiskAccessSteps.turnOnInList => [
          loc.desktopFileAccessSetupStepTurnOn,
          loc.desktopFileAccessSetupStepReturn,
        ],
        FullDiskAccessSteps.addByHand => [
          loc.desktopFileAccessSetupStepAdd,
          loc.desktopFileAccessSetupStepBypass,
          loc.desktopFileAccessSetupStepPasswordReturn,
        ],
      },
    ];
    final cardDecoration = BoxDecoration(
      color: prego.colors.bgSurface2,
      border: Border.all(color: prego.colors.borderSecondary),
      borderRadius: BorderRadius.circular(PregoRadius.xl),
    );
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SesoriFirstRunView.maxWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              PregoSpacing.xl,
              PregoSpacing.x5l,
              PregoSpacing.xl,
              PregoSpacing.x3l,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PregoStagger(
                  beat: PregoStaggerBeat.label,
                  child: Center(
                    child: DecoratedBox(
                      decoration: granted
                          // The success pair whose tick reads in both themes.
                          ? cardDecoration.copyWith(color: prego.colors.bgSuccessPrimary)
                          : cardDecoration,
                      child: SizedBox.square(
                        dimension: _badgeSize,
                        child: Icon(
                          granted ? TablerRegular.circle_check : TablerRegular.shield_lock,
                          size: _badgeIconSize,
                          color: granted ? prego.colors.fgSuccessPrimary : prego.colors.fgBrandPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: PregoSpacing.x3l),
                PregoStagger(
                  beat: PregoStaggerBeat.headline,
                  child: Text(
                    granted ? loc.desktopFileAccessSetupGrantedTitle : loc.desktopFileAccessSetupTitle,
                    textAlign: TextAlign.center,
                    style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary),
                  ),
                ),
                const SizedBox(height: PregoSpacing.md),
                PregoStagger(
                  beat: PregoStaggerBeat.body,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        granted ? loc.desktopFileAccessSetupGrantedBody : loc.desktopFileAccessSetupBody,
                        textAlign: TextAlign.center,
                        style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textTertiary),
                      ),
                      if (!granted) ...[
                        const SizedBox(height: PregoSpacing.x3l),
                        DecoratedBox(
                          decoration: cardDecoration,
                          child: Padding(
                            padding: const EdgeInsets.all(PregoSpacing.xl),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: PregoSpacing.md,
                              children: [
                                for (final (index, step) in steps.indexed)
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: _stepNumberWidth,
                                        child: Text(
                                          "${index + 1}.",
                                          style: prego.textTheme.textMd.medium.copyWith(
                                            color: prego.colors.textTertiary,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          step,
                                          style: prego.textTheme.textMd.regular.copyWith(
                                            color: prego.colors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!granted) ...[
                  const SizedBox(height: PregoSpacing.x3l),
                  PregoStagger(
                    beat: PregoStaggerBeat.actions,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: PregoButtonsSolid(
                            key: const Key("desktop-file-access-setup-open"),
                            label: loc.desktopFileAccessOpenSettings,
                            hierarchy: PregoButtonsSolidHierarchy.primary,
                            size: PregoButtonsSolidSize.lg,
                            onPressed: widget.onOpenSettings,
                          ),
                        ),
                        const SizedBox(height: PregoSpacing.md),
                        _WaitingLine(shown: widget.waiting),
                        const SizedBox(height: PregoSpacing.md),
                        Center(
                          child: PregoButtonsSolid(
                            key: const Key("desktop-file-access-setup-not-now"),
                            label: loc.desktopFileAccessNotNow,
                            hierarchy: PregoButtonsSolidHierarchy.link,
                            size: PregoButtonsSolidSize.sm,
                            onPressed: widget.onNotNow,
                          ),
                        ),
                        const SizedBox(height: PregoSpacing.xs),
                        Text(
                          loc.desktopFileAccessSetupLater,
                          textAlign: TextAlign.center,
                          // The colour of Settings' own notes, readable in both themes.
                          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Says that the setup moves on by itself, under Open System Settings. Its
/// room is kept while hidden, so nothing moves when it fades in.
class const _WaitingLine({required final bool shown}) extends StatelessWidget {
  static const double _spinnerSize = 16;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final text = Text(
      context.loc.desktopFileAccessSetupWaiting,
      textAlign: TextAlign.center,
      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
    );
    // Hidden, it is left out of semantics by its opacity; shown, a live region.
    return AnimatedOpacity(
      key: const Key("desktop-file-access-setup-waiting"),
      opacity: shown ? 1 : 0,
      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: PregoSpacing.md,
          children: [
            SizedBox.square(
              dimension: _spinnerSize,
              child: shown ? const PregoActivityIndicator(color: null) : null,
            ),
            Flexible(child: shown ? text : SelectionContainer.disabled(child: text)),
          ],
        ),
      ),
    );
  }
}
