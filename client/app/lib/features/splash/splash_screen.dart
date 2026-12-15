import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/routing/app_router.dart";
import "startup_problem_panel.dart";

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
  /// frames), so the login cross-fade and logo hero flight start from a
  /// screen at rest instead of mid-slide.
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
  @override
  Widget build(BuildContext context) {
    final timedOut = context.select((SplashCubit cubit) => cubit.state is SplashTimedOut);

    return Stack(
      children: [
        const Positioned.fill(child: SesoriBackgroundWidget()),
        const Align(
          alignment: .center,
          child: Hero(tag: SesoriLogo.heroTag, child: SesoriLogo()),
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
    );
  }
}
