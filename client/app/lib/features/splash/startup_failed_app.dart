import "package:cupertino_ui/cupertino_ui.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

import "startup_problem_panel.dart";

/// Replaces the launch screen when the work before the first frame failed or
/// stalled. Android keeps its native splash until Flutter draws a frame, so
/// without this screen a stuck startup shows the logo until the app is killed.
///
/// Dependency setup may not have finished, so this uses no injected services:
/// only the theme, the strings and [onRetry]. It matches the black native splash.
class const StartupFailedApp({required final Future<void> Function() onRetry, super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: Brightness.dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Legacy UI dependencies still need the SDK theme/localization types.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(
        // ignore: deprecated_member_use
        child: CupertinoUiCompatibilityBridge(child: child ?? const SizedBox.shrink()),
      ),
      home: ColoredBox(
        color: const Color(0xFF000000),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(PregoSpacing.x3l),
            child: Column(
              children: [
                const Expanded(child: Center(child: SesoriLogo())),
                StartupProblemPanel(onRetry: onRetry),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
