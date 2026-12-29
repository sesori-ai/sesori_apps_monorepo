import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../widgets/regroup_hold.dart";
import "sesori_agent_parts.dart";
import "sesori_status_view.dart";
import "sesori_work_sections.dart";

/// Sesori's own work list, read-only: what it is doing and what is next, as
/// an agent's Work tab shows an agent's. Only Sesori changes it; the user's
/// own To-dos are elsewhere.
class const SesoriWorkView({super.key, required final SesoriWorkCubit Function() createCubit}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => createCubit(), child: const _SesoriWorkPage());
}

class const _SesoriWorkPage() extends StatelessWidget {
  /// A pull to refresh that fails while the list shows says so, and why.
  Future<void> _refresh({required BuildContext context}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (await context.read<SesoriWorkCubit>().refresh()) return;
    presenter.show(
      title: loc.sesoriWorkListRefreshFailed,
      content: PregoPopupAlertContent(message: loc.sesoriRefreshFailedReason),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.read<SesoriWorkCubit>();
    final state = context.watch<SesoriWorkCubit>().state;
    return PregoGlassScaffold(
      title: loc.sesoriWorkListTitle,
      titleLeading: null,
      titleKeptSuffix: null,
      onRefresh: () => _refresh(context: context),
      slivers: switch (state) {
        SesoriWorkLoading() => const [
          SliverFillRemaining(hasScrollBody: false, child: Center(child: PregoActivityIndicator(color: null))),
        ],
        SesoriWorkLoadFailed() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: SesoriStatusView(
              leading: null,
              title: loc.sesoriWorkListLoadFailed,
              body: null,
              actions: [
                PregoButtonsSolid(
                  label: loc.sesoriRetry,
                  hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                  size: PregoButtonsSolidSize.md,
                  onPressed: () => unawaited(cubit.refresh()),
                ),
              ],
            ),
          ),
        ],
        SesoriWorkRestarting() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: SesoriStatusView(
              leading: null,
              title: loc.sesoriWorkListRestarting,
              body: loc.sesoriWorkListRestartingBody,
              actions: const [],
            ),
          ),
        ],
        final SesoriWorkLoaded loaded => [
          SesoriSliverFadeIn(
            sliver: SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                PregoSpacing.xl,
                PregoSpacing.lg,
                PregoSpacing.xl,
                PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(child: _WorkList(loaded: loaded)),
            ),
          ),
        ],
      },
    );
  }
}

class const _WorkList({required final SesoriWorkLoaded loaded}) extends StatefulWidget {
  @override
  State<_WorkList> createState() => _WorkListState();
}

class _WorkListState() extends State<_WorkList> with RegroupHold<_WorkList> {
  /// The open and blocked cards as the list last showed them.
  SesoriShownWork? _shownWork;

  @override
  void regroup() => _shownWork = null;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final SesoriWorkLoaded(:openItems, :blockedItems, :doneItems) = widget.loaded;
    final (:open, :blocked, :shown) = sesoriArrangeWork(
      openItems: openItems,
      blockedItems: blockedItems,
      shown: _shownWork,
    );
    _shownWork = shown;
    noteMisgrouped(
      misgrouped: sesoriWorkMisgrouped(open: open, blocked: blocked),
    );
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (open.isEmpty && blocked.isEmpty && doneItems.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: PregoSpacing.x3l),
            child: Text(loc.sesoriWorkListEmpty, textAlign: TextAlign.center, style: secondary),
          ),
        SesoriActiveWorkSections(open: open, blocked: blocked),
        if (doneItems.isNotEmpty)
          SesoriDoneWorkSection(doneItems: doneItems, isFirst: open.isEmpty && blocked.isEmpty, startsUnfolded: false),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.lg),
          child: Text(loc.sesoriWorkListFooter, style: secondary),
        ),
      ],
    );
  }
}
