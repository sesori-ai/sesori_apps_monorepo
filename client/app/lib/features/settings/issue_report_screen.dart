import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/di/injection.dart";

/// Mobile-shell composition for the shared issue report editor.
class const IssueReportScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => IssueReportCubit(service: getIt<IssueReportService>(), origin: const IssueReportFromSettings()),
    child: Builder(
      builder: (context) => IssueReportEditorView(
        chrome: SettingsPageOwnBar(
          title: context.loc.issueReportPageTitle,
          connectionBanner: ConnectionBanner.maybeFor(context),
        ),
        onDone: context.pop,
      ),
    ),
  );
}
