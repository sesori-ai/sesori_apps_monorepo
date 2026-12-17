import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "sesori_home_chrome.dart";

/// Opens the profile sheet: every profile on the computer with a badge of
/// what waits in it, and "New profile", which calls [onNewProfile] once the
/// sheet has finished sliding away, so the two transitions never overlap.
/// Picking another profile opens it as the sheet slides away.
Future<void> showSesoriProfileSheet({
  required BuildContext context,
  required ProfileSwitcherCubit cubit,
  required VoidCallback onNewProfile,

  /// Why a new profile cannot be made right now, such as the computer being
  /// offline, read on each New profile tap so it follows the computer while
  /// the sheet is open. A tap says it and keeps the sheet; null lets it
  /// through.
  required String? Function() newProfileBlockedNote,
}) => showPregoModal<void>(
  context: context,
  title: context.loc.sesoriProfilesTitle,
  builder: (_) => BlocProvider.value(
    value: cubit,
    child: _ProfileSheet(onNewProfile: onNewProfile, newProfileBlockedNote: newProfileBlockedNote),
  ),
);

class const _ProfileSheet({
  required final VoidCallback onNewProfile,
  required final String? Function() newProfileBlockedNote,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final state = context.watch<ProfileSwitcherCubit>().state;
    final (profiles, openProfileId) = switch (state) {
      ProfileSwitcherReady(:final profiles, :final openProfileId) => (profiles, openProfileId),
      ProfileSwitcherUnavailable() => (const <SesoriProfileSummary>[], null),
    };
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PregoGroupedRows(
            children: [
              for (final profile in profiles)
                PregoGroupedRow(
                  iconDot: null,
                  key: ValueKey("sesori-profile-${profile.id}"),
                  title: Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    semanticsLabel: profile.openCount > 0 && profile.id != openProfileId
                        ? loc.sesoriProfileWaiting(profile.name, profile.openCount)
                        : null,
                  ),
                  subtitle: Text(loc.sesoriProfileMembers(profile.agentCount, profile.skillCount)),
                  trailing: profile.id == openProfileId
                      ? Text(
                          loc.sesoriProfileOpen,
                          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                        )
                      // The title's label already says the count.
                      : ExcludeSemantics(child: _WaitingBadge(count: profile.openCount)),
                  onTap: () {
                    final cubit = context.read<ProfileSwitcherCubit>();
                    Navigator.of(context).pop();
                    if (profile.id != openProfileId) unawaited(cubit.select(profileId: profile.id));
                  },
                ),
              PregoGroupedRow(
                iconDot: null,
                key: const ValueKey("sesori-profile-new"),
                icon: TablerRegular.plus,
                title: Text(loc.sesoriNewProfile),
                subtitle: Text(loc.sesoriNewProfileRowSubtitle),
                onTap: () {
                  if (newProfileBlockedNote() case final note?) {
                    PregoPopupAlertPresenter.of(context).show(title: note);
                    return;
                  }
                  final closed = ModalRoute.of(context)?.completed ?? Future<void>.value();
                  Navigator.of(context).pop();
                  unawaited(closed.then((_) => onNewProfile()));
                },
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              PregoSpacing.lg,
              PregoSpacing.md,
              PregoSpacing.lg,
              0,
            ),
            child: Text(
              loc.sesoriProfilesFooter,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The badge of a profile that is not open, scaling in and out as its count
/// comes and goes.
class const _WaitingBadge({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: count > 0 ? SesoriCountBadge(key: ValueKey(count), count: count) : const SizedBox.shrink(),
    );
  }
}
