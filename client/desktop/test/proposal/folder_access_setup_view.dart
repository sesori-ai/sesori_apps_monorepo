import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

/// What one folder's row shows on its right side.
enum FolderAccess() {
  notAsked,
  allowed,
  off,
}

/// Which step of the ask the screen is in.
enum FolderAccessStep() {
  ask,
  waiting,
  refused,
  allAllowed,
}

/// Proposal only, never merged: the first-setup screen when Sesori opens the
/// three folders itself. Laid out like `DesktopFileAccessSetupView`.
class const FolderAccessSetupView({
  super.key,
  required final FolderAccessStep step,
  required final FolderAccess desktop,
  required final FolderAccess documents,
  required final FolderAccess downloads,
}) extends StatelessWidget {
  static const double _badgeSize = 72;
  static const double _badgeIconSize = 36;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final allAllowed = step == FolderAccessStep.allAllowed;
    final cardDecoration = BoxDecoration(
      color: prego.colors.bgSurface2,
      border: Border.all(color: prego.colors.borderSecondary),
      borderRadius: BorderRadius.circular(PregoRadius.xl),
    );
    final note = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SesoriFirstRunView.maxWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.x5l, PregoSpacing.xl, PregoSpacing.x3l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: DecoratedBox(
                    decoration: allAllowed
                        ? cardDecoration.copyWith(color: prego.colors.bgSuccessPrimary)
                        : cardDecoration,
                    child: SizedBox.square(
                      dimension: _badgeSize,
                      child: Icon(
                        allAllowed ? TablerRegular.circle_check : TablerRegular.shield_lock,
                        size: _badgeIconSize,
                        color: allAllowed ? prego.colors.fgSuccessPrimary : prego.colors.fgBrandPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: PregoSpacing.x3l),
                Text(
                  allAllowed ? loc.desktopFileAccessSetupGrantedTitle : loc.desktopFileAccessSetupTitle,
                  textAlign: TextAlign.center,
                  style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary),
                ),
                const SizedBox(height: PregoSpacing.md),
                Text(
                  allAllowed
                      ? "Agents won't stop to ask for Desktop, Documents and Downloads."
                      : "When an agent opens one of these folders, macOS asks on this Mac. If you're on your phone, "
                            "nobody can answer, and the agent waits.\nAllow the folders now, so nobody has to answer later.",
                  textAlign: TextAlign.center,
                  style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textTertiary),
                ),
                if (!allAllowed) ...[
                  const SizedBox(height: PregoSpacing.x3l),
                  DecoratedBox(
                    decoration: cardDecoration,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl, vertical: PregoSpacing.lg),
                      child: Column(
                        children: [
                          _FolderRow(name: "Desktop", access: desktop),
                          _FolderRow(name: "Documents", access: documents),
                          _FolderRow(name: "Downloads", access: downloads),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: PregoSpacing.x3l),
                  Center(
                    child: PregoButtonsSolid(
                      label: switch (step) {
                        FolderAccessStep.ask || FolderAccessStep.waiting => "Allow folders",
                        FolderAccessStep.refused || FolderAccessStep.allAllowed => "Continue",
                      },
                      hierarchy: PregoButtonsSolidHierarchy.primary,
                      size: PregoButtonsSolidSize.lg,
                      onPressed: () {},
                    ),
                  ),
                  const SizedBox(height: PregoSpacing.md),
                  _WaitingLine(shown: step == FolderAccessStep.waiting),
                  const SizedBox(height: PregoSpacing.md),
                  Center(
                    // Continue does the same after a refusal; its room stays.
                    child: Visibility.maintain(
                      visible: step != FolderAccessStep.refused,
                      child: PregoButtonsSolid(
                        label: loc.desktopFileAccessNotNow,
                        hierarchy: PregoButtonsSolidHierarchy.link,
                        size: PregoButtonsSolidSize.sm,
                        onPressed: () {},
                      ),
                    ),
                  ),
                  const SizedBox(height: PregoSpacing.xs),
                  Text(
                    "You can allow them later in Settings › Bridge.",
                    textAlign: TextAlign.center,
                    style: note,
                  ),
                  const SizedBox(height: PregoSpacing.x5l),
                  Center(
                    child: PregoButtonsSolid(
                      label: "Give full access instead",
                      hierarchy: PregoButtonsSolidHierarchy.tertiary,
                      size: PregoButtonsSolidSize.xs,
                      onPressed: () {},
                    ),
                  ),
                  Text(
                    "Covers network and external drives too.\nTakes about ten steps and your password in System Settings.",
                    textAlign: TextAlign.center,
                    style: note,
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

/// One folder and its state, at one height in every state so the card never
/// grows when an answer comes in.
class const _FolderRow({required final String name, required final FolderAccess access}) extends StatelessWidget {
  static const double _height = 32;
  static const double _iconSize = 18;

  /// The link's own side padding, taken back so its text ends where "Allowed" does.
  static const double _linkInset = 12;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final status = prego.textTheme.textMd.regular;
    return SizedBox(
      height: _height,
      child: Row(
        children: [
          Icon(TablerRegular.folder, size: _iconSize, color: prego.colors.textTertiary),
          const SizedBox(width: PregoSpacing.md),
          Expanded(
            child: Text(name, style: status.copyWith(color: prego.colors.textPrimary)),
          ),
          ...switch (access) {
            FolderAccess.notAsked => const <Widget>[],
            FolderAccess.allowed => [
              Icon(TablerRegular.circle_check, size: _iconSize, color: prego.colors.fgSuccessPrimary),
              const SizedBox(width: PregoSpacing.sm),
              Text("Allowed", style: status.copyWith(color: prego.colors.textSecondary)),
            ],
            FolderAccess.off => [
              Icon(TablerRegular.circle_minus, size: _iconSize, color: prego.colors.textTertiary),
              const SizedBox(width: PregoSpacing.sm),
              Text("Off", style: status.copyWith(color: prego.colors.textTertiary)),
              Transform.translate(
                offset: const Offset(_linkInset, 0),
                child: PregoButtonsSolid(
                  label: context.loc.desktopFileAccessOpenSettings,
                  hierarchy: PregoButtonsSolidHierarchy.link,
                  size: PregoButtonsSolidSize.sm,
                  onPressed: () {},
                ),
              ),
            ],
          },
        ],
      ),
    );
  }
}

/// The shipped screen's waiting line with this screen's text. Its room is kept
/// while hidden, so nothing moves when it fades in.
class const _WaitingLine({required final bool shown}) extends StatelessWidget {
  static const double _spinnerSize = 16;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: PregoSpacing.md,
        children: [
          SizedBox.square(
            dimension: _spinnerSize,
            child: shown ? const PregoActivityIndicator(color: null) : null,
          ),
          Flexible(
            child: Text(
              "Answer macOS's questions. Sesori continues by itself.",
              textAlign: TextAlign.center,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
