import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// How far an installation or an update has downloaded: a ring filling over a
/// pale circle, or the activity spinner while no [fraction] is known.
///
/// The ring's stroke reaches 5 pt outside its 20 pt box.
class const InstallProgressRing({
  super.key,
  required final double? fraction,
  required final String semanticsLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: fraction == null
        ? PregoActivityIndicator(color: context.prego.colors.fgBrandPrimary)
        :
          // ignore: no_slop_linter/avoid_flutter_spinners, determinate download progress is not a busy spinner
          CircularProgressIndicator(
            value: fraction,
            color: context.prego.colors.fgBrandPrimary,
            backgroundColor: context.prego.colors.bgQuaternary,
            strokeWidth: 10,
            semanticsLabel: semanticsLabel,
          ),
  );
}
