import "package:flutter/painting.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/request_option_tile.dart";
import "package:theme_prego/module_prego.dart";

double _contrast({required Color? on, required Color background}) {
  final luminances = [(on ?? background).computeLuminance(), background.computeLuminance()]..sort();
  return (luminances.last + 0.05) / (luminances.first + 0.05);
}

void main() {
  for (final (mode, prego) in [("dark", PregoDesignSystem.dark), ("light", PregoDesignSystem.light)]) {
    test("a selected answer's description, link and mark stand out from its blue card in $mode mode", () {
      final card = prego.colors.bgBrandPrimary;
      // No style of its own: the page's link colour.
      final link = requestOptionLinkStyle(prego: prego, isSelected: true)?.color ?? prego.colors.textBrandSecondary;
      expect(
        _contrast(
          on: requestOptionDescriptionStyle(prego: prego, isSelected: true).color,
          background: card,
        ),
        greaterThan(4),
      );
      expect(_contrast(on: link, background: card), greaterThan(4));
      expect(
        _contrast(
          on: requestOptionMarkColor(prego: prego, isSelected: true),
          background: card,
        ),
        greaterThan(4),
      );
    });
  }
}
