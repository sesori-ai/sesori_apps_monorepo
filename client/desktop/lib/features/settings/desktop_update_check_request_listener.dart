import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";

import "../../core/di/injection.dart";

/// Runs [onRequested] for each "Check for Updates…" chosen in the macOS app menu.
class const DesktopUpdateCheckRequestListener({
  super.key,
  required final void Function({required BuildContext context}) onRequested,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => DesktopUpdateCheckRequestCubit(service: getIt<DesktopUpdateService>()),
    child: BlocListener<DesktopUpdateCheckRequestCubit, int>(
      listener: (context, _) => onRequested(context: context),
      child: child,
    ),
  );
}
