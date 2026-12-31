import "package:flutter/services.dart";
import "package:theme_prego/module_prego.dart";

/// Loads the app's font for a test about what fits: the test font's letters
/// are far wider. Call it from `setUpAll`.
Future<void> loadAppFont() async {
  final font = FontLoader(PregoTextTheme.fontFamily);
  for (final weight in ["Regular", "Medium", "Bold"]) {
    font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
  }
  await font.load();
}
