import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/routing/app_router.dart";
import "startup_problem_panel.dart";

/// The product name is a brand, not copy, so it is not localized.
const String _productName = "Sesori";

class const SplashScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SplashCubit(authSession: getIt(), failureReporter: getIt()),
      child: const _SplashScreenBody(),
    );
  }
}

class const _SplashScreenBody() extends StatelessWidget {
  /// Completes once [animation] settles. Used to hold navigation until the
  /// splash entrance transition finishes (after logout, splash is pushed
  /// with the platform transition and the cubit resolves within a few
  /// frames), so the login cross-fade starts from a screen at rest instead
  /// of mid-slide.
  Future<void> _settled(Animation<double> animation) {
    final completer = Completer<void>();
    void onStatus(AnimationStatus status) {
      if (status == .completed || status == .dismissed) {
        animation.removeStatusListener(onStatus);
        completer.complete();
      }
    }

    animation.addStatusListener(onStatus);
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashCubit, SplashState>(
      listener: (context, state) async {
        if (state is! SplashReady) return;
        final animation = ModalRoute.of(context)?.animation;
        // Only wait when the entrance transition is actively running forward.
        // A static `dismissed` animation (disabled transitions, test fakes)
        // never fires a status change, so `_settled` would hang.
        if (animation != null && animation.status == AnimationStatus.forward) {
          await _settled(animation);
          if (!context.mounted) return;
        }
        context.goRoute(state.route);
      },
      child: const _SplashView(),
    );
  }
}

class const _SplashView() extends StatelessWidget {
  /// Where the ring's centre sits: two fifths of the way down.
  static const _presenceAt = Alignment(0, -0.2);
  static const _presenceDiameter = 124.0;

  @override
  Widget build(BuildContext context) {
    final timedOut = context.select((SplashCubit cubit) => cubit.state is SplashTimedOut);
    final prego = context.prego;

    // The splash sits outside any Scaffold; this gives its text the theme's
    // style instead of the debug fallback.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          const Positioned.fill(
            child: PregoHaloField(arrived: false, settled: false, presenceAt: _presenceAt),
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) => Padding(
                padding: EdgeInsets.only(
                  top: constraints.maxHeight * (1 + _presenceAt.y) / 2 - _presenceDiameter / 2,
                ),
                child: Column(
                  children: [
                    const PregoPresence(phase: .resting, diameter: _presenceDiameter),
                    const SizedBox(height: PregoSpacing.x3l),
                    PregoStagger(
                      beat: .headline,
                      child: Text(
                        _productName,
                        style: prego.textTheme.displayMd.medium.copyWith(
                          color: prego.colors.textPrimary,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: PregoSpacing.md),
                    PregoStagger(
                      beat: .body,
                      child: Text(
                        context.loc.sesoriTagline.toUpperCase(),
                        semanticsLabel: context.loc.sesoriTagline,
                        style: prego.textTheme.textXs.medium.copyWith(
                          color: prego.colors.textTertiary,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (timedOut)
            Align(
              alignment: .bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(PregoSpacing.x3l),
                  child: StartupProblemPanel(onRetry: () async => context.read<SplashCubit>().retry()),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
