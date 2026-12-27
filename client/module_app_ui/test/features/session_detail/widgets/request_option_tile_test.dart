import "package:flutter_test/flutter_test.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/request_option_tile.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  for (final (mode, prego) in [("dark", PregoDesignSystem.dark), ("light", PregoDesignSystem.light)]) {
    test("a selected answer's description stands out from its blue card in $mode mode", () {
      final text = requestOptionDescriptionStyle(prego: prego, isSelected: true).color ?? prego.colors.bgBrandPrimary;
      final card = prego.colors.bgBrandPrimary.computeLuminance();
      final lighter = [text.computeLuminance(), card]..sort();
      expect((lighter.last + 0.05) / (lighter.first + 0.05), greaterThan(4));
    });
  }
}
