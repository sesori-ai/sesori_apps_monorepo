import "dart:async";

import "package:clock/clock.dart";
import "package:material_ui/material_ui.dart";

/// Builds with the time now, again at each full minute, for a text that counts
/// from now or a state that ends by the clock.
class const MinuteBuilder({
  super.key,
  required final Widget Function({required BuildContext context, required DateTime now}) builder,
}) extends StatefulWidget {
  @override
  State<MinuteBuilder> createState() => _MinuteBuilderState();
}

class _MinuteBuilderState() extends State<MinuteBuilder> {
  late Timer _minute;

  Timer _nextMinute() => Timer(
    Duration(seconds: 60 - clock.now().second),
    () => setState(() => _minute = _nextMinute()),
  );

  @override
  void initState() {
    super.initState();
    _minute = _nextMinute();
  }

  @override
  void dispose() {
    _minute.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context: context, now: clock.now());
}
