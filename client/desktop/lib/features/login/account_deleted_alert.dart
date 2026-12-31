import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

/// Shows "Account deleted" over the sign-in screen as the app's usual alert.
class const AccountDeletedAlert({super.key, required final Widget child}) extends StatefulWidget {
  @override
  State<AccountDeletedAlert> createState() => _AccountDeletedAlertState();
}

class _AccountDeletedAlertState() extends State<AccountDeletedAlert> {
  @override
  void initState() {
    super.initState();
    // The overlay takes no new entry while this screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _show(appleAccess: context.read<AccountDeletedCubit>().state);
    });
  }

  /// Takes down the alert, which lies above this screen and would stay behind.
  VoidCallback? _dismiss;

  @override
  void dispose() {
    if (_dismiss case final dismiss?) WidgetsBinding.instance.addPostFrameCallback((_) => dismiss());
    super.dispose();
  }

  void _show({required AppleAccess? appleAccess}) {
    if (appleAccess == null) {
      _dismiss?.call();
      return;
    }
    final presenter = PregoPopupAlertPresenter.of(context);
    final note = accountDeletedNote(loc: context.loc, appleAccess: appleAccess);
    _dismiss = () => presenter.dismissTitled(title: note.title);
    presenter.show(
      title: note.title,
      variant: PregoPopupAlertsNotificationsVariant.success,
      content: PregoPopupAlertContent(message: note.message),
      // The cubit says when it goes.
      duration: null,
    );
  }

  @override
  Widget build(BuildContext context) => BlocListener<AccountDeletedCubit, AppleAccess?>(
    listener: (_, appleAccess) => _show(appleAccess: appleAccess),
    child: widget.child,
  );
}
