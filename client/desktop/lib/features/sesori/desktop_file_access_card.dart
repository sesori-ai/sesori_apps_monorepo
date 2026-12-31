import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/desktop_file_access_steps_line.dart";
import "../../core/open_on_computer.dart";

/// Optional local-computer guidance; never blocks the home pane or remote work.
/// Docked under Sesori's page while a computer is connected, and at the top of
/// the lost-bridge pane otherwise. [shown] false keeps it away where the page
/// asks itself.
class const DesktopFileAccessCard({super.key, required final bool shown}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!shown || !context.select((FileAccessCubit cubit) => cubit.state.showPrompt)) return const SizedBox.shrink();
    final cubit = context.read<FileAccessCubit>();
    final loc = context.loc;
    return Padding(
      // Both places it shows already sit under Sesori's toolbar.
      padding: const EdgeInsets.all(PregoSpacing.xl),
      child: DecoratedBox(
        key: const Key("desktop-file-access-card"),
        decoration: BoxDecoration(
          color: context.prego.colors.bgSurface2,
          borderRadius: BorderRadius.circular(PregoRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(PregoSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(loc.desktopFileAccessTitle, style: context.prego.textTheme.textMd.bold),
              const SizedBox(height: PregoSpacing.md),
              Text(loc.desktopFileAccessDescription, style: context.prego.textTheme.textSm.regular),
              const SizedBox(height: PregoSpacing.xs),
              Text(
                loc.desktopFileAccessStepsLine(steps: cubit.steps),
                style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textTertiary),
              ),
              const SizedBox(height: PregoSpacing.md),
              Wrap(
                spacing: PregoSpacing.sm,
                children: [
                  TextButton(
                    onPressed: () =>
                        unawaited(openFileAccessSettings(context: context, open: cubit.openSystemSettings)),
                    child: Text(loc.desktopFileAccessOpenSettings),
                  ),
                  TextButton(
                    onPressed: cubit.dismiss,
                    style: TextButton.styleFrom(foregroundColor: context.prego.colors.textSecondary),
                    child: Text(loc.desktopFileAccessNotNow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
