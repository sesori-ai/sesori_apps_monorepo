import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "sesori_ring_host.dart";

/// How "Other options" opens on Sesori's first run: a bottom sheet on the
/// phone, a menu hung off its trigger on desktop. The product shell picks it.
enum SesoriOtherToolsPresentation() {
  sheet,
  menu,
}

/// Sesori's first run on a computer: Sesori greets the user under its
/// presence ring and asks which AI tool it runs on, by what the computer has.
///
/// - Nothing ready: the best pick ("Claude Code or Codex") beside OpenCode and
///   "Other options". A tool that is installed but signed out takes the best
///   pick's place, with Sign in. One the bridge still checks says so, without
///   a button, until the check ends.
/// - One tool ready: that tool with "Use ‹tool›", the rest behind a quiet
///   "Other options" line.
/// - Several ready: a pick list with the best one selected, then "Use ‹tool›".
///
/// While a pick sets Sesori up, the ring waits and the choices give way to
/// "Getting ‹tool› ready". A tool's Install, Sign in or Set up opens that
/// tool's settings page ([onOpenHarness]); the best pick names two tools, so
/// its Set up opens the harness list ([onOpenHarnessSettings]).
/// [onOpenSettings] leads to Settings, to switch computers or sign out.
class const SesoriFirstRunView({
  super.key,
  required final List<SesoriEligibleHarness> harnesses,
  required final SesoriFirstRunSetup setup,

  /// The computer's name, or null while it has none to show.
  required final String? computerName,
  required final SesoriOtherToolsPresentation otherTools,
  required final void Function({required String pluginId}) onUse,

  /// Opens one tool's settings page, where it installs or signs in.
  required final void Function({required String pluginId}) onOpenHarness,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onOpenSettings,
}) extends StatelessWidget {
  /// The widest the first run grows, so a desktop window keeps it a column.
  static const maxWidth = 600.0;

  /// The ring's size, the same as in the opening the first run hands off to.
  static const _presenceDiameter = SesoriRingHost.centredDiameter;

  /// How far below the first run's top inset its presence ring's centre sits,
  /// so a field behind it can spill the ring's light there.
  static const presenceCentreTop = PregoSpacing.x5l + _presenceDiameter / 2;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final computer = computerName ?? loc.sesoriFirstRunYourComputer;
    final choice = SesoriFirstRunChoice.of(harnesses: harnesses, setup: setup);
    String nameOf({required String pluginId}) =>
        harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull?.name ??
        PregoBrandLogo.displayNameFor(pluginId);
    final settingUp = switch (setup) {
      SesoriFirstRunSettingUp(:final pluginId) => nameOf(pluginId: pluginId),
      SesoriFirstRunIdle() || SesoriFirstRunFailed() => null,
    };
    final failed = switch (setup) {
      SesoriFirstRunFailed(:final pluginId) => nameOf(pluginId: pluginId),
      SesoriFirstRunIdle() || SesoriFirstRunSettingUp() => null,
    };
    final (found, offer) = switch ((settingUp, choice)) {
      (final harness?, _) => (loc.sesoriFirstRunGettingReady(harness, computer), loc.sesoriFirstRunGettingReadyNote),
      (null, SesoriFirstRunNothingReady(signedOut: null, :final checking)) when checking.isNotEmpty => (
        loc.sesoriFirstRunCheckingTools(computer),
        loc.sesoriFirstRunCheckingToolsNote,
      ),
      (null, SesoriFirstRunNothingReady(signedOut: null)) => (
        switch (computerName) {
          final name? => loc.sesoriFirstRunNothingFound(name),
          null => loc.sesoriFirstRunNothingFoundUnnamed,
        },
        loc.sesoriFirstRunNothingOffer,
      ),
      (null, SesoriFirstRunNothingReady(signedOut: final harness?)) => (
        loc.sesoriFirstRunSignedOutFound(harness.name, computer),
        loc.sesoriFirstRunSignedOutOffer,
      ),
      (null, SesoriFirstRunOneReady(:final ready)) => (
        loc.sesoriFirstRunOneReadyFound(ready.name, computer),
        loc.sesoriFirstRunOneReadyOffer,
      ),
      (null, SesoriFirstRunSeveralReady(:final ready)) => (
        loc.sesoriFirstRunSeveralReadyFound(ready.length, computer),
        loc.sesoriFirstRunSeveralReadyOffer,
      ),
    };
    final others = _OtherTools(
      harnesses: choice.others,
      computer: computer,
      presentation: otherTools,
      onSetUp: onOpenHarness,
    );
    final Widget choices = switch ((settingUp, choice)) {
      (_?, _) => const SizedBox(key: ValueKey("gettingReady"), width: double.infinity),
      (null, SesoriFirstRunNothingReady(:final signedOut, :final checking)) => _NothingReadyChoices(
        key: ValueKey("nothing-${signedOut?.pluginId}"),
        signedOut: signedOut,
        checking: checking,
        computer: computer,
        others: others,
        onOpenHarness: onOpenHarness,
        onOpenHarnessSettings: onOpenHarnessSettings,
      ),
      (null, SesoriFirstRunOneReady(:final ready)) => _OneReadyChoice(
        key: const ValueKey("one"),
        ready: ready,
        others: others,
        onUse: onUse,
      ),
      (null, final SesoriFirstRunSeveralReady several) => _SeveralReadyChoice(
        key: const ValueKey("several"),
        choice: several,
        others: others,
        onUse: onUse,
      ),
    };
    final fade = context.isReducedMotion ? Duration.zero : PregoMotion.standard;
    return SafeArea(
      // Top-aligned, so the ring and greeting stay put as the cases change.
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.x5l, PregoSpacing.xl, PregoSpacing.x3l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              // It reads in order, as the opening does: the ring, the greeting,
              // what Sesori found, then the choices.
              children: [
                PregoStagger(
                  beat: PregoStaggerBeat.label,
                  child: Center(
                    child: PregoPresence(
                      phase: settingUp == null ? PregoPresencePhase.resting : PregoPresencePhase.waiting,
                      diameter: _presenceDiameter,
                      speaking: false,
                    ),
                  ),
                ),
                const SizedBox(height: PregoSpacing.x3l),
                PregoStagger(
                  beat: PregoStaggerBeat.headline,
                  child: Text(
                    loc.sesoriFirstRunGreeting,
                    textAlign: TextAlign.center,
                    style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary),
                  ),
                ),
                const SizedBox(height: PregoSpacing.md),
                PregoStagger(
                  beat: PregoStaggerBeat.body,
                  child: AnimatedSwitcher(
                    duration: fade,
                    child: Column(
                      key: ValueKey(found),
                      children: [
                        Text(
                          found,
                          textAlign: TextAlign.center,
                          style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textTertiary),
                        ),
                        const SizedBox(height: PregoSpacing.md),
                        Text(
                          offer,
                          textAlign: TextAlign.center,
                          style: prego.textTheme.textLg.medium.copyWith(color: prego.colors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: PregoSpacing.x3l),
                PregoStagger(
                  beat: PregoStaggerBeat.actions,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedSwitcher(
                        duration: fade,
                        layoutBuilder: (current, previous) =>
                            Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                        child: choices,
                      ),
                      // The failure grows in below the choices, so nothing above it moves.
                      PregoAnimatedSize(
                        duration: PregoMotion.quick,
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: failed == null
                            ? const SizedBox(width: double.infinity)
                            : Padding(
                                padding: const EdgeInsets.only(top: PregoSpacing.lg),
                                child: Text(
                                  loc.sesoriFirstRunFailed(failed),
                                  key: const Key("sesori-first-run-failed"),
                                  textAlign: TextAlign.center,
                                  style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                                ),
                              ),
                      ),
                      const SizedBox(height: PregoSpacing.x3l),
                      Text(
                        loc.sesoriFirstRunPrivacy,
                        textAlign: TextAlign.center,
                        style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textQuaternary),
                      ),
                      const SizedBox(height: PregoSpacing.sm),
                      Center(
                        child: _TapTarget(
                          onTap: onOpenSettings,
                          child: PregoButtonsSolid(
                            key: const Key("sesori-first-run-open-settings"),
                            label: loc.settingsTitle,
                            hierarchy: PregoButtonsSolidHierarchy.link,
                            size: PregoButtonsSolidSize.sm,
                            onPressed: onOpenSettings,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- nothing ready

class const _NothingReadyChoices({
  super.key,
  required final SesoriFirstRunTool? signedOut,

  /// The tiers with a tool the bridge still checks.
  required final Set<SesoriFirstRunTier> checking,
  required final String computer,
  required final _OtherTools others,
  required final void Function({required String pluginId}) onOpenHarness,
  required final VoidCallback onOpenHarnessSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: switch (signedOut) {
                  null => _BestCard(
                    onSetUp: checking.contains(SesoriFirstRunTier.best) ? null : onOpenHarnessSettings,
                  ),
                  final harness => _SignedOutCard(
                    harness: harness,
                    onSignIn: () => onOpenHarness(pluginId: harness.pluginId),
                  ),
                },
              ),
              const SizedBox(width: PregoSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _OpenCodeCard(
                        onSetUp: checking.contains(SesoriFirstRunTier.freeModels)
                            ? null
                            : () => onOpenHarness(pluginId: SesoriFirstRunChoice.freeModelsPluginId),
                      ),
                    ),
                    if (others.harnesses.isNotEmpty) ...[
                      const SizedBox(height: PregoSpacing.md),
                      Expanded(child: _OtherOptionsCard(others: others)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: PregoSpacing.lg),
        Text(
          loc.sesoriFirstRunInstallsHere(computer),
          textAlign: TextAlign.center,
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
        ),
      ],
    );
  }
}

/// A first-run card. A [lifted] card holds the pick Sesori suggests most.
class const _Card({required final Widget child, required final bool lifted}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: lifted ? colors.bgSurface2 : colors.bgSurface1,
        borderRadius: BorderRadius.circular(PregoRadius.x3l),
        border: Border.all(color: lifted ? colors.borderPrimary : colors.borderSecondary),
      ),
      child: Padding(padding: const EdgeInsets.all(PregoSpacing.lg + PregoSpacing.xxs), child: child),
    );
  }
}

/// A small caps label at the top of a card.
class const _CardLabel({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Text(
      text.toUpperCase(),
      style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary, letterSpacing: 1.3),
    );
  }
}

/// A coloured dot before a short status line.
class const _StatusLine({required final Color dot, required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // Centred on the first line.
          padding: EdgeInsets.only(top: ((style.fontSize ?? 14) * (style.height ?? 1.4) - 7) / 2),
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
            child: const SizedBox.square(dimension: 7),
          ),
        ),
        const SizedBox(width: PregoSpacing.md),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

/// [onSetUp] is null while Claude Code or Codex is still being checked.
class const _BestCard({required final VoidCallback? onSetUp}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return _Card(
      lifted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardLabel(text: loc.sesoriFirstRunBestLabel),
          const SizedBox(height: PregoSpacing.lg),
          Row(
            children: [
              for (final (index, pluginId) in SesoriFirstRunChoice.bestPluginIds.indexed) ...[
                if (index > 0) const SizedBox(width: PregoSpacing.md),
                PregoBrandLogo(pluginId: pluginId, size: 26, color: null),
              ],
            ],
          ),
          const SizedBox(height: PregoSpacing.lg),
          Text(
            loc.sesoriFirstRunBestTitle,
            style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary),
          ),
          const SizedBox(height: PregoSpacing.xs),
          Text(
            loc.sesoriFirstRunBestBody,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.x2l),
          const Spacer(),
          switch (onSetUp) {
            null => _StatusLine(dot: prego.colors.fgQuaternary, text: loc.sesoriFirstRunChecking),
            final onSetUp => _TapTarget(
              onTap: onSetUp,
              child: PregoButtonsSolid(
                key: const Key("sesori-first-run-set-up-best"),
                label: loc.sesoriFirstRunSetUp,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                labelWraps: true,
                onPressed: onSetUp,
              ),
            ),
          },
        ],
      ),
    );
  }
}

class const _SignedOutCard({required final SesoriFirstRunTool harness, required final VoidCallback onSignIn})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return _Card(
      lifted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardLabel(text: loc.sesoriFirstRunFoundLabel),
          const SizedBox(height: PregoSpacing.lg),
          PregoBrandLogo(pluginId: harness.pluginId, size: 26, color: prego.colors.fgPrimary),
          const SizedBox(height: PregoSpacing.lg),
          Text(harness.name, style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary)),
          const SizedBox(height: PregoSpacing.sm),
          _StatusLine(dot: prego.colors.fgWarningPrimary, text: loc.sesoriFirstRunSignedOutBody),
          const SizedBox(height: PregoSpacing.x2l),
          const Spacer(),
          _TapTarget(
            onTap: onSignIn,
            child: PregoButtonsSolid(
              key: Key("sesori-first-run-sign-in-${harness.pluginId}"),
              label: loc.sesoriFirstRunSignIn,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              labelWraps: true,
              onPressed: onSignIn,
            ),
          ),
        ],
      ),
    );
  }
}

/// [onSetUp] is null while OpenCode is still being checked.
class const _OpenCodeCard({required final VoidCallback? onSetUp}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    // A phone's card is too narrow for the Free tag; the line below says it.
    final roomForTag = MediaQuery.sizeOf(context).width > SesoriFirstRunView.maxWidth;
    return _Card(
      lifted: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PregoBrandLogo(pluginId: SesoriFirstRunChoice.freeModelsPluginId, size: 20, color: null),
              const SizedBox(width: PregoSpacing.md),
              Expanded(
                child: Text(
                  PregoBrandLogo.displayNameFor(SesoriFirstRunChoice.freeModelsPluginId),
                  style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary),
                ),
              ),
              if (roomForTag) _CardLabel(text: loc.sesoriFirstRunFreeLabel),
            ],
          ),
          const SizedBox(height: PregoSpacing.sm),
          Text(
            loc.sesoriFirstRunOpenCodeBody,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.md),
          const Spacer(),
          switch (onSetUp) {
            null => _StatusLine(dot: prego.colors.fgQuaternary, text: loc.sesoriFirstRunChecking),
            final onSetUp => _TapTarget(
              onTap: onSetUp,
              child: PregoButtonsSolid(
                key: const Key("sesori-first-run-set-up-opencode"),
                label: loc.sesoriFirstRunSetUp,
                hierarchy: PregoButtonsSolidHierarchy.link,
                size: PregoButtonsSolidSize.sm,
                trailingIcon: TablerRegular.chevron_right,
                labelWraps: true,
                onPressed: onSetUp,
              ),
            ),
          },
        ],
      ),
    );
  }
}

/// The marks of the first few tools behind "Other options", overlapping.
class const _LogoStack({required final List<SesoriFirstRunTool> harnesses, required final double size})
    extends StatelessWidget {
  static const _shown = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    final shown = harnesses.take(_shown).toList();
    final disc = size + 10;
    final step = size + 6;
    return SizedBox(
      width: step * (shown.length - 1) + disc,
      height: disc,
      child: Stack(
        children: [
          for (final (index, harness) in shown.indexed)
            PositionedDirectional(
              start: index * step,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.bgSurface3,
                  border: Border.all(color: colors.borderSecondary),
                ),
                child: SizedBox.square(
                  dimension: disc,
                  child: Center(
                    child: PregoBrandLogo(pluginId: harness.pluginId, size: size * 0.78, color: colors.fgPrimary),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class const _OtherOptionsCard({required final _OtherTools others}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return others.trigger(
      context: context,
      builder: ({required open}) => PregoTappable(
        key: const Key("sesori-first-run-other-options"),
        onTap: open,
        borderRadius: BorderRadius.circular(PregoRadius.x3l),
        containerBuilder: (child) => _Card(lifted: false, child: child),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LogoStack(harnesses: others.harnesses, size: 18),
            const SizedBox(height: PregoSpacing.md),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    loc.sesoriFirstRunOtherOptions,
                    style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary),
                  ),
                ),
                Icon(others.chevron, size: 16, color: prego.colors.fgQuaternary),
              ],
            ),
            const SizedBox(height: PregoSpacing.xxs),
            Text(
              loc.sesoriFirstRunMoreTools(others.harnesses.length),
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The quiet "Other options" line under a ready tool.
class const _OtherOptionsLine({required final _OtherTools others}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    if (others.harnesses.isEmpty) return const SizedBox.shrink();
    return Center(
      child: others.trigger(
        context: context,
        builder: ({required open}) => PregoTappable(
          key: const Key("sesori-first-run-other-options"),
          onTap: open,
          borderRadius: BorderRadius.circular(PregoRadius.full),
          // At least 44 pt tall, so taps and the click cursor reach its edges.
          containerBuilder: (child) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minTapTarget),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LogoStack(harnesses: others.harnesses, size: 14),
                const SizedBox(width: PregoSpacing.sm),
                // Large text wraps rather than running off the line.
                Flexible(
                  child: Text(
                    loc.sesoriFirstRunOtherOptions,
                    style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                  ),
                ),
                const SizedBox(width: PregoSpacing.xxs),
                Icon(others.chevron, size: 15, color: prego.colors.fgQuaternary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- ready

class const _OneReadyChoice({
  super.key,
  required final SesoriFirstRunTool ready,
  required final _OtherTools others,
  required final void Function({required String pluginId}) onUse,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          lifted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PregoBrandLogo(pluginId: ready.pluginId, size: 30, color: prego.colors.fgPrimary),
                  const SizedBox(width: PregoSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ready.name,
                          style: prego.textTheme.textLg.medium.copyWith(color: prego.colors.textPrimary),
                        ),
                        const SizedBox(height: PregoSpacing.xxs),
                        _StatusLine(
                          dot: prego.colors.fgSuccessPrimary,
                          text: loc.sesoriFirstRunReady,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: PregoSpacing.xl),
              _TapTarget(
                onTap: () => onUse(pluginId: ready.pluginId),
                child: PregoButtonsSolid(
                  key: Key("sesori-first-run-use-${ready.pluginId}"),
                  label: loc.sesoriFirstRunUseHarness(ready.name),
                  hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                  size: PregoButtonsSolidSize.xl,
                  fullWidth: true,
                  labelWraps: true,
                  onPressed: () => onUse(pluginId: ready.pluginId),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: PregoSpacing.md),
        _OtherOptionsLine(others: others),
      ],
    );
  }
}

/// Several tools are ready: one is always selected, so Use always works.
class const _SeveralReadyChoice({
  super.key,
  required final SesoriFirstRunSeveralReady choice,
  required final _OtherTools others,
  required final void Function({required String pluginId}) onUse,
}) extends StatefulWidget {
  @override
  State<_SeveralReadyChoice> createState() => _SeveralReadyChoiceState();
}

class _SeveralReadyChoiceState() extends State<_SeveralReadyChoice> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    // The choice's pick (the best ready tool, or the one that just failed)
    // until the user picks another, and again if that one is no longer ready.
    final ready = widget.choice.ready;
    final selected = ready.where((tool) => tool.pluginId == _picked).firstOrNull ?? widget.choice.selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          lifted: false,
          child: Column(
            children: [
              for (final (index, tool) in ready.indexed) ...[
                if (index > 0) Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
                _PickRow(
                  harness: tool,
                  selected: tool.pluginId == selected.pluginId,
                  best: tool.pluginId == widget.choice.recommended?.pluginId,
                  onTap: () => setState(() => _picked = tool.pluginId),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: PregoSpacing.lg),
        _TapTarget(
          onTap: () => widget.onUse(pluginId: selected.pluginId),
          child: PregoButtonsSolid(
            key: Key("sesori-first-run-use-${selected.pluginId}"),
            label: loc.sesoriFirstRunUseHarness(selected.name),
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.xl,
            fullWidth: true,
            labelWraps: true,
            onPressed: () => widget.onUse(pluginId: selected.pluginId),
          ),
        ),
        const SizedBox(height: PregoSpacing.sm),
        _OtherOptionsLine(others: widget.others),
      ],
    );
  }
}

class const _PickRow({
  required final SesoriFirstRunTool harness,
  required final bool selected,
  required final bool best,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: PregoTappable(
        key: Key("sesori-first-run-pick-${harness.pluginId}"),
        onTap: onTap,
        borderRadius: BorderRadius.circular(PregoRadius.md),
        containerBuilder: (child) => child,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: PregoSpacing.lg),
          child: Row(
            children: [
              _Radio(selected: selected),
              const SizedBox(width: PregoSpacing.lg),
              PregoBrandLogo(pluginId: harness.pluginId, size: 24, color: prego.colors.fgPrimary),
              const SizedBox(width: PregoSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(harness.name, style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary)),
                    Text(
                      loc.sesoriFirstRunReady,
                      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                    ),
                  ],
                ),
              ),
              if (best) _CardLabel(text: loc.sesoriFirstRunBestTag),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Radio({required final bool selected}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    return AnimatedContainer(
      duration: context.isReducedMotion ? Duration.zero : PregoMotion.quick,
      width: 20,
      height: 20,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? colors.fgPrimary : colors.borderPrimary, width: 1.5),
      ),
      child: AnimatedOpacity(
        opacity: selected ? 1 : 0,
        duration: context.isReducedMotion ? Duration.zero : PregoMotion.quick,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: colors.fgPrimary),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- other options

/// The tools behind "Other options", and how they open: a bottom sheet or a
/// menu under the trigger. Each one's action opens its own settings page,
/// where it installs or signs in.
class const _OtherTools({
  required final List<SesoriFirstRunTool> harnesses,
  required final String computer,
  required final SesoriOtherToolsPresentation presentation,
  required final void Function({required String pluginId}) onSetUp,
}) {
  /// The sheet rises from below; the menu drops down.
  IconData get chevron => switch (presentation) {
    SesoriOtherToolsPresentation.sheet => TablerRegular.chevron_up,
    SesoriOtherToolsPresentation.menu => TablerRegular.chevron_down,
  };

  /// The trigger [builder] builds, wired to open the list.
  Widget trigger({
    required BuildContext context,
    required Widget Function({required VoidCallback open}) builder,
  }) {
    final loc = context.loc;
    return switch (presentation) {
      SesoriOtherToolsPresentation.sheet => builder(
        open: () => unawaited(
          showPregoBottomSheet<void>(
            context: context,
            // The explanation sits in the body, which scrolls, so the header
            // keeps to one line at large text sizes.
            title: loc.sesoriFirstRunOtherTitle,
            alignment: PregoSheetTitleAlignment.start,
            builder: (sheetContext) => Padding(
              padding: const EdgeInsets.only(bottom: PregoSpacing.xl),
              child: _OtherToolsBody(
                harnesses: harnesses,
                computer: computer,
                onSetUp: ({required pluginId}) {
                  // ignore: no_slop_linter/avoid_navigator_of, pops the sheet this trigger pushed
                  Navigator.of(sheetContext).pop();
                  onSetUp(pluginId: pluginId);
                },
              ),
            ),
          ),
        ),
      ),
      SesoriOtherToolsPresentation.menu => PregoPopover(
        popoverWidth: 340,
        popoverMaxHeight: null,
        contentScrolls: false,
        onClosed: null,
        placement: AnchoredPanelPlacement.belowRightAligned,
        triggerBuilder: (_, open) => builder(open: open),
        contentBuilder: (menuContext, close) {
          final prego = menuContext.prego;
          return Padding(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.sesoriFirstRunOtherTitle,
                  style: prego.textTheme.textLg.medium.copyWith(color: prego.colors.textPrimary),
                ),
                const SizedBox(height: PregoSpacing.xxs),
                _OtherToolsBody(
                  harnesses: harnesses,
                  computer: computer,
                  onSetUp: ({required pluginId}) {
                    close();
                    onSetUp(pluginId: pluginId);
                  },
                ),
              ],
            ),
          );
        },
      ),
    };
  }
}

/// The explanation, then a row per tool behind "Other options".
class const _OtherToolsBody({
  required final List<SesoriFirstRunTool> harnesses,
  required final String computer,
  required final void Function({required String pluginId}) onSetUp,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          loc.sesoriFirstRunOtherSubtitle(computer),
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
        ),
        const SizedBox(height: PregoSpacing.sm),
        for (final tool in harnesses)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xs),
            child: Row(
              children: [
                PregoBrandLogo(pluginId: tool.pluginId, size: 24, color: prego.colors.fgPrimary),
                const SizedBox(width: PregoSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tool.name, style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary)),
                      Text(
                        switch (tool) {
                          SesoriFirstRunTool(action: SesoriFirstRunAction.signIn) =>
                            loc.sesoriFirstRunInstalledNeedsSignIn,
                          SesoriFirstRunTool(tier: SesoriFirstRunTier.freeModels, :final unavailableReason) =>
                            loc.sesoriFirstRunFreeModelsStatus(
                              sesoriHarnessUnavailableText(loc: loc, reason: unavailableReason),
                            ),
                          SesoriFirstRunTool(:final unavailableReason) => sesoriHarnessUnavailableText(
                            loc: loc,
                            reason: unavailableReason,
                          ),
                        },
                        style: prego.textTheme.textSm.regular.copyWith(
                          color: tool.action == SesoriFirstRunAction.signIn
                              ? prego.colors.textWarningPrimary
                              : prego.colors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (tool.action != SesoriFirstRunAction.wait) ...[
                  const SizedBox(width: PregoSpacing.md),
                  _TapTarget(
                    onTap: () => onSetUp(pluginId: tool.pluginId),
                    child: PregoButtonsSolid(
                      key: Key("sesori-first-run-other-${tool.pluginId}"),
                      label: switch (tool.action) {
                        SesoriFirstRunAction.signIn => loc.sesoriFirstRunSignIn,
                        SesoriFirstRunAction.install => loc.sesoriFirstRunInstall,
                        // Ready tools are never behind Other options, and one being checked has no button.
                        SesoriFirstRunAction.use ||
                        SesoriFirstRunAction.wait ||
                        SesoriFirstRunAction.setUp => loc.sesoriFirstRunSetUp,
                      },
                      hierarchy: tool.action == SesoriFirstRunAction.signIn
                          ? PregoButtonsSolidHierarchy.primaryAlt
                          : PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.sm,
                      onPressed: () => onSetUp(pluginId: tool.pluginId),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// The smallest hit area a first-run control gets, the 44 pt a finger needs.
const _minTapTarget = 44.0;

/// Gives a small control the 44 pt hit area a finger needs. Taps and the
/// click cursor reach the whole area, not only the control drawn in it.
class const _TapTarget({required final VoidCallback onTap, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // The control inside speaks for itself.
        excludeFromSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _minTapTarget, minHeight: _minTapTarget),
          child: Center(widthFactor: 1, heightFactor: 1, child: child),
        ),
      ),
    );
  }
}

/// The harnesses Sesori can run on, each with Use, or a link to its settings
/// while it is not set up, and below them why the last pick failed. With no
/// harness at all it offers to set one up.
class const SesoriHarnessPicker({
  super.key,
  required final List<SesoriEligibleHarness> harnesses,
  required final SesoriFirstRunSetup setup,
  required final void Function({required String pluginId}) onUse,
  required final VoidCallback onOpenHarnessSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final failedHarness = switch (setup) {
      SesoriFirstRunFailed(:final pluginId) => harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull,
      SesoriFirstRunIdle() || SesoriFirstRunSettingUp() => null,
    };
    if (harnesses.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.sesoriFirstRunNone,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("sesori-first-run-set-up-ai"),
            label: loc.sesoriFirstRunSetUpAi,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.md,
            onPressed: onOpenHarnessSettings,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: prego.colors.bgSurface1,
            border: Border.all(color: prego.colors.borderSecondary),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              for (final (index, harness) in harnesses.indexed) ...[
                if (index > 0) Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
                _HarnessRow(
                  harness: harness,
                  settingUp: switch (setup) {
                    SesoriFirstRunSettingUp(:final pluginId) =>
                      harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull,
                    SesoriFirstRunIdle() || SesoriFirstRunFailed() => null,
                  },
                  onUse: () => onUse(pluginId: harness.pluginId),
                  onOpenHarnessSettings: onOpenHarnessSettings,
                ),
              ],
            ],
          ),
        ),
        // The failure grows in below the list, so nothing above it moves.
        PregoAnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: failedHarness == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: PregoSpacing.md),
                  child: Text(
                    loc.sesoriFirstRunFailed(failedHarness.name),
                    style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                  ),
                ),
        ),
      ],
    );
  }
}

class const _HarnessRow({
  required final SesoriEligibleHarness harness,

  /// The harness Sesori is starting on, if a pick is under way.
  required final SesoriEligibleHarness? settingUp,
  required final VoidCallback onUse,
  required final VoidCallback onOpenHarnessSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    // One pick at a time: while a setup runs, the other buttons say so, and
    // harness settings wait so the finished setup closes the right screen.
    final explainBusy = switch (settingUp) {
      null => null,
      final busy => () => PregoPopupAlertPresenter.of(context).show(title: loc.sesoriHarnessBusy(busy.name)),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  harness.name,
                  style: prego.textTheme.textMd.medium.copyWith(
                    color: harness.available ? prego.colors.textPrimary : prego.colors.textTertiary,
                  ),
                ),
                Text(
                  harness.available
                      ? loc.sesoriFirstRunReady
                      : sesoriHarnessUnavailableText(loc: loc, reason: harness.unavailableReason),
                  style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(width: PregoSpacing.md),
          if (harness.available)
            PregoButtonsSolid(
              key: Key("sesori-first-run-use-${harness.pluginId}"),
              label: loc.sesoriFirstRunUse,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.sm,
              isLoading: settingUp?.pluginId == harness.pluginId,
              // The loading button takes no taps.
              onPressed: explainBusy ?? onUse,
            )
          else if (harness.unavailableReason != SesoriHarnessUnavailableReason.checking)
            PregoButtonsSolid(
              key: Key("sesori-first-run-how-${harness.pluginId}"),
              label: harness.unavailableReason == SesoriHarnessUnavailableReason.signInRequired
                  ? loc.sesoriFirstRunSignIn
                  : loc.sesoriFirstRunHow,
              hierarchy: PregoButtonsSolidHierarchy.link,
              size: PregoButtonsSolidSize.sm,
              trailingIcon: TablerRegular.chevron_right,
              onPressed: explainBusy ?? onOpenHarnessSettings,
            ),
        ],
      ),
    );
  }
}

/// Why a harness cannot start now, as the bridge reported it ([reason]).
String sesoriHarnessUnavailableText({required AppLocalizations loc, required SesoriHarnessUnavailableReason? reason}) =>
    switch (reason) {
      SesoriHarnessUnavailableReason.installing => loc.sesoriFirstRunInstalling,
      SesoriHarnessUnavailableReason.notInstalled => loc.sesoriFirstRunNotInstalled,
      SesoriHarnessUnavailableReason.outdated => loc.sesoriFirstRunOutdated,
      SesoriHarnessUnavailableReason.signInRequired => loc.sesoriFirstRunNeedsSignIn,
      SesoriHarnessUnavailableReason.unusable => loc.sesoriFirstRunUnusable,
      SesoriHarnessUnavailableReason.failed => loc.sesoriFirstRunStartFailed,
      SesoriHarnessUnavailableReason.stopping => loc.sesoriFirstRunRestarting,
      SesoriHarnessUnavailableReason.turnedOff => loc.sesoriFirstRunTurnedOff,
      SesoriHarnessUnavailableReason.checking => loc.sesoriFirstRunChecking,
      // An older bridge says no reason.
      SesoriHarnessUnavailableReason.setupUnknown ||
      SesoriHarnessUnavailableReason.unknown ||
      null => loc.sesoriFirstRunNotSetUp,
    };

// ---------------------------------------------------------------- MOCK, not for merge

enum FirstSetupStep() { nothing, choose, installing, signInNeeded, signingInClaude, signingInCodex, cancelled, ready, failed }

class const FirstSetupMock({super.key, required final FirstSetupStep step, required final List<SesoriEligibleHarness> harnesses})
    extends StatelessWidget {

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    const mac = "Studio Mac";
    final (found, offer) = switch (step) {
      FirstSetupStep.nothing => ("$mac is connected. To work there, I need an AI tool on it.", "Pick one to set up. You can add others later."),
      FirstSetupStep.choose => ("Claude Code or Codex?", "Pick the one you already have a plan for."),
      FirstSetupStep.installing => ("I'm installing Claude Code on $mac.", "You'll sign in next."),
      FirstSetupStep.signInNeeded || FirstSetupStep.cancelled => ("Claude Code is installed on $mac.", "One step left: sign in."),
      FirstSetupStep.signingInClaude => ("Sign in on Anthropic's page.", "I'll carry on by myself once you're done."),
      FirstSetupStep.signingInCodex => ("Enter this code on OpenAI's page.", "I'll carry on by myself once you're done."),
      FirstSetupStep.ready => ("Claude Code is ready on $mac.", "Getting started…"),
      FirstSetupStep.failed => ("Claude Code didn't install on $mac.", "Try again, or install it yourself."),
    };
    Widget note(String text) => Text(
      text,
      textAlign: TextAlign.center,
      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
    );
    Widget main(String label) => PregoButtonsSolid(
      label: label,
      hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
      size: PregoButtonsSolidSize.xl,
      fullWidth: true,
      onPressed: () {},
    );
    Widget quiet(String label, {IconData? icon}) => Center(
      child: PregoButtonsSolid(
        label: label,
        hierarchy: PregoButtonsSolidHierarchy.link,
        size: PregoButtonsSolidSize.sm,
        leadingIcon: icon,
        onPressed: () {},
      ),
    );
    Widget toolRow({required String id, required String name, required Widget status}) => Row(
      children: [
        PregoBrandLogo(pluginId: id, size: 30, color: prego.colors.fgPrimary),
        const SizedBox(width: PregoSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: prego.textTheme.textLg.medium.copyWith(color: prego.colors.textPrimary)),
              const SizedBox(height: PregoSpacing.xxs),
              status,
            ],
          ),
        ),
      ],
    );
    Widget busy(String text) => Row(
      children: [
        SizedBox.square(
          dimension: 14,
          child: CircularProgressIndicator(value: 0.7, strokeWidth: 2, color: prego.colors.fgPrimary, backgroundColor: prego.colors.borderSecondary),
        ),
        const SizedBox(width: PregoSpacing.md),
        Expanded(child: Text(text, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary))),
      ],
    );
    Widget pick({required String id, required String name, required String body, required bool selected}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: PregoSpacing.lg),
      child: Row(
        children: [
          _Radio(selected: selected),
          const SizedBox(width: PregoSpacing.lg),
          PregoBrandLogo(pluginId: id, size: 24, color: prego.colors.fgPrimary),
          const SizedBox(width: PregoSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary)),
                Text(body, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary)),
              ],
            ),
          ),
        ],
      ),
    );
    Widget box(String text, {required TextStyle style}) => DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSecondary,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: prego.colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.lg),
        child: Row(
          children: [
            Expanded(child: Text(text, style: style)),
            const SizedBox(width: PregoSpacing.md),
            Icon(TablerRegular.copy, size: 20, color: prego.colors.fgPrimary),
          ],
        ),
      ),
    );
    Widget card(List<Widget> children) =>
        _Card(lifted: true, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children));
    const gap = SizedBox(height: PregoSpacing.xl);
    const small = SizedBox(height: PregoSpacing.lg);
    const claude = "claude";
    final signInCard = card([
      toolRow(
        id: claude,
        name: "Claude Code",
        status: _StatusLine(dot: prego.colors.fgWarningPrimary, text: "Installed · needs sign-in"),
      ),
      gap,
      main("Sign in"),
    ]);
    const signInNote = "Opens Anthropic's own sign-in page. Sesori never sees your password.";
    final List<Widget> body = switch (step) {
      FirstSetupStep.nothing => [
        _NothingReadyChoices(
          signedOut: null,
          checking: const {},
          computer: mac,
          others: _OtherTools(
            harnesses: SesoriFirstRunChoice.of(harnesses: harnesses, setup: const SesoriFirstRunSetup.idle()).others,
            computer: mac,
            presentation: SesoriOtherToolsPresentation.sheet,
            onSetUp: ({required pluginId}) {},
          ),
          onOpenHarness: ({required pluginId}) {},
          onOpenHarnessSettings: () {},
        ),
      ],
      FirstSetupStep.choose => [
        _Card(
          lifted: false,
          child: Column(
            children: [
              pick(id: claude, name: "Claude Code", body: "From Anthropic. Uses your Claude plan.", selected: true),
              Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
              pick(id: "codex", name: "Codex", body: "From OpenAI. Uses your ChatGPT plan.", selected: false),
            ],
          ),
        ),
        small,
        main("Install Claude Code"),
        small,
        note("Runs Anthropic's official installer on $mac. Anthropic's terms apply."),
        small,
        quiet("Back"),
      ],
      FirstSetupStep.installing => [
        card([toolRow(id: claude, name: "Claude Code", status: busy("Installing… usually a minute or two"))]),
        small,
        note("With Anthropic's official installer. You can leave this page, it keeps going."),
      ],
      FirstSetupStep.signInNeeded => [signInCard, small, note(signInNote)],
      FirstSetupStep.cancelled => [
        signInCard,
        small,
        note("The sign-in was cancelled, so nothing changed. Sign in whenever you're ready."),
      ],
      FirstSetupStep.signingInClaude => [
        card([
          toolRow(id: claude, name: "Claude Code", status: busy("Waiting for your sign-in…")),
          gap,
          main("Open the page again"),
        ]),
        small,
        quiet("Cancel sign-in"),
      ],
      FirstSetupStep.signingInCodex => [
        card([
          toolRow(id: "codex", name: "Codex", status: busy("Waiting for your sign-in…")),
          gap,
          box("K7QF-29XM", style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary, letterSpacing: 2)),
          small,
          main("Copy code and open the page"),
        ]),
        small,
        quiet("Cancel sign-in"),
      ],
      FirstSetupStep.ready => [
        card([
          toolRow(
            id: claude,
            name: "Claude Code",
            status: _StatusLine(dot: prego.colors.fgSuccessPrimary, text: "Ready"),
          ),
        ]),
      ],
      FirstSetupStep.failed => [
        card([
          toolRow(
            id: claude,
            name: "Claude Code",
            status: _StatusLine(dot: prego.colors.fgErrorPrimary, text: "The download stopped. Is $mac online?"),
          ),
          gap,
          main("Try again"),
        ]),
        const SizedBox(height: PregoSpacing.x2l),
        note("Or run this in a terminal on $mac:"),
        const SizedBox(height: PregoSpacing.md),
        box("curl -fsSL https://claude.ai/install.sh | bash", style: prego.textTheme.code.copyWith(color: prego.colors.textPrimary)),
        const SizedBox(height: PregoSpacing.md),
        note("I'll notice when it's there and go on to the sign-in."),
        small,
        quiet("Pick another tool"),
      ],
    };
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SesoriFirstRunView.maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.x5l, PregoSpacing.xl, PregoSpacing.x3l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: PregoPresence(
                    phase: step == FirstSetupStep.installing || step == FirstSetupStep.ready
                        ? PregoPresencePhase.waiting
                        : PregoPresencePhase.resting,
                    diameter: SesoriFirstRunView._presenceDiameter,
                    speaking: false,
                  ),
                ),
                const SizedBox(height: PregoSpacing.x3l),
                if (step == FirstSetupStep.nothing) ...[
                  Text(
                    "Hi, I'm Sesori.",
                    textAlign: TextAlign.center,
                    style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary),
                  ),
                  const SizedBox(height: PregoSpacing.md),
                  Text(found, textAlign: TextAlign.center, style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textTertiary)),
                  const SizedBox(height: PregoSpacing.md),
                  Text(offer, textAlign: TextAlign.center, style: prego.textTheme.textLg.medium.copyWith(color: prego.colors.textPrimary)),
                ] else ...[
                  Text(
                    found,
                    textAlign: TextAlign.center,
                    style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary),
                  ),
                  const SizedBox(height: PregoSpacing.md),
                  Text(offer, textAlign: TextAlign.center, style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textTertiary)),
                ],
                const SizedBox(height: PregoSpacing.x3l),
                ...body,
                const Spacer(),
                Text(
                  context.loc.sesoriFirstRunPrivacy,
                  textAlign: TextAlign.center,
                  style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textQuaternary),
                ),
                const SizedBox(height: PregoSpacing.sm),
                quiet(context.loc.settingsTitle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
