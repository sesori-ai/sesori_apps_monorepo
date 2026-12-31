import "package:flutter/rendering.dart" show RenderBox;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  final chip = PregoComposerChip(
    icon: TablerRegular.cpu,
    label: "Label",
    showLabel: true,
    isWarning: false,
    surfaceStyle: PregoComposerSurfaceStyle.subtle,
    onPressed: () {},
  );
  final picker = PregoPickerButton(
    leadingIcon: TablerRegular.robot,
    label: "Label",
    surfaceStyle: PregoComposerSurfaceStyle.subtle,
    onPressed: () {},
    showLabel: true,
  );
  for (final (name, pill) in [("chip", chip), ("picker", picker)]) {
    testWidgets("a $name is as tall as ever at normal text and never cuts its label at large text", (tester) async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final scale in [1.0, 1.5, 2.0, 3.12]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: [PregoDesignSystem.light]),
            home: Scaffold(
              body: Center(
                child: SizedBox(width: 380, child: Center(child: pill)),
              ),
            ),
          ),
        );

        final label = tester.renderObject<RenderBox>(find.text("Label"));
        expect(
          label.getMaxIntrinsicHeight(double.infinity),
          lessThanOrEqualTo(label.size.height),
          reason: "$scale",
        );
        final height = tester.getSize(find.byWidget(pill)).height;
        expect(height, scale <= 1.5 ? 36 : greaterThan(36), reason: "$scale");
      }
    });
  }
}
