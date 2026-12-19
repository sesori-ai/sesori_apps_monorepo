import "package:flutter/widgets.dart";
import "package:theme_prego/module_prego.dart";
import "package:widgetbook/widgetbook.dart";

import "motion_tokens_scenario.dart";

WidgetbookComponent buildPregoMotionComponent() => WidgetbookComponent(
  name: "Motion",
  useCases: [WidgetbookUseCase(name: motionTokensUseCaseName, builder: (context) => const MotionTokensPreview())],
);

/// Every [PregoMotion] token: its durations by length, and its curves drawn as
/// their easing over time.
class const MotionTokensPreview({super.key}) extends StatelessWidget {
  static const durations = [
    ("quick", PregoMotion.quick),
    ("standard", PregoMotion.standard),
    ("gentle", PregoMotion.gentle),
    ("slow", PregoMotion.slow),
  ];

  static const curves = [
    ("emphasizedCurve", PregoMotion.emphasizedCurve),
    ("standardCurve", PregoMotion.standardCurve),
    ("exitCurve", PregoMotion.exitCurve),
  ];

  static const _barHeight = 8.0;
  static const _curveSize = 96.0;

  /// The label's share of a duration's row; the bar takes the rest.
  static const _labelFlex = 2;
  static const _barFlex = 5;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final label = prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary);
    final detail = prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary);
    final longest = durations.last.$2.inMilliseconds;
    return ColoredBox(
      color: prego.colors.bgSurface1,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(PregoSpacing.x3l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: PregoSpacing.lg,
          children: [
            for (final (name, duration) in durations)
              Row(
                spacing: PregoSpacing.lg,
                children: [
                  Expanded(
                    flex: _labelFlex,
                    child: Text(name, style: label, overflow: TextOverflow.ellipsis),
                  ),
                  // The longest duration fills the bar's room; the others take their share.
                  Expanded(
                    flex: _barFlex,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: duration.inMilliseconds / longest,
                        child: Container(
                          height: _barHeight,
                          decoration: BoxDecoration(
                            color: prego.colors.fgBrandPrimary,
                            borderRadius: BorderRadius.circular(_barHeight / 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text("${duration.inMilliseconds} ms", style: detail),
                ],
              ),
            const SizedBox(height: PregoSpacing.lg),
            Wrap(
              spacing: PregoSpacing.x3l,
              runSpacing: PregoSpacing.x3l,
              children: [
                for (final (name, curve) in curves)
                  Column(
                    spacing: PregoSpacing.sm,
                    children: [
                      CustomPaint(
                        size: const Size.square(_curveSize),
                        painter: _CurvePainter(
                          curve: curve,
                          line: prego.colors.fgBrandPrimary,
                          axis: prego.colors.borderSecondary,
                        ),
                      ),
                      Text(name, style: label),
                      Text(curve.toString(), style: detail),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws [curve]'s value over time, time across and value up.
class _CurvePainter({required final Curve curve, required final Color line, required final Color axis})
    extends CustomPainter {
  static const _steps = 48;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = axis
        ..style = PaintingStyle.stroke,
    );
    final path = Path()..moveTo(0, size.height);
    for (var step = 1; step <= _steps; step++) {
      final t = step / _steps;
      path.lineTo(t * size.width, size.height * (1 - curve.transform(t)));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_CurvePainter oldDelegate) =>
      oldDelegate.curve != curve || oldDelegate.line != line || oldDelegate.axis != axis;
}
