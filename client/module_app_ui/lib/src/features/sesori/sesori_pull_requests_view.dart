import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/grouped_card_segment.dart";
import "../../widgets/pull_request_watch_look.dart";
import "../../widgets/regroup_hold.dart";
import "../session_list/session_list_headings.dart";
import "sesori_agent_parts.dart";
import "sesori_pull_request_detail.dart";
import "sesori_status_view.dart";

/// The Pull requests tab: what the open profile's orchestrator and agents
/// watch, under Needs you, In review, Ready and a folded Merged, each with who
/// watches it. A row opens its detail card, with Open on GitHub, the
/// auto-merge switch and Stop watching. It reads the [SesoriPullRequestsCubit]
/// above it.
class const SesoriPullRequestsView({super.key, required final ExternalLinkOpener openExternalLink})
    extends StatelessWidget {
  /// A pull to refresh that fails while the list shows says so, and why.
  Future<void> _refresh({required BuildContext context}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (await context.read<SesoriPullRequestsCubit>().refresh()) return;
    presenter.show(
      title: loc.sesoriPullRequestsRefreshFailed,
      content: PregoPopupAlertContent(message: loc.sesoriRefreshFailedReason),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final cubit = context.read<SesoriPullRequestsCubit>();
    final state = context.watch<SesoriPullRequestsCubit>().state;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, PregoSpacing.md),
          child: Text(
            loc.sesoriPullRequests,
            style: prego.textTheme.textXl.bold.copyWith(color: prego.colors.textPrimary),
          ),
        ),
        Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
        Expanded(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              PregoSliverRefreshControl(
                onRefresh: () => _refresh(context: context),
                decorate: null,
                onPulledExtentChanged: null,
              ),
              ...switch (state) {
                SesoriPullRequestsLoading() => const [
                  SliverFillRemaining(hasScrollBody: false, child: Center(child: PregoActivityIndicator(color: null))),
                ],
                SesoriPullRequestsLoadFailed() => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: SesoriStatusView(
                      leading: null,
                      title: loc.sesoriPullRequestsLoadFailed,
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
                SesoriPullRequestsLoaded(:final pullRequests) => [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      PregoSpacing.xl,
                      0,
                      PregoSpacing.xl,
                      PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        if (pullRequests.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: PregoSpacing.x3l),
                              child: Text(loc.sesoriPullRequestsEmpty, textAlign: TextAlign.center, style: secondary),
                            ),
                          ),
                        _PullRequestGroupsSliver(pullRequests: pullRequests, openExternalLink: openExternalLink),
                        // It speaks of rows to open, which an empty list has none of.
                        if (pullRequests.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: PregoSpacing.md,
                                vertical: PregoSpacing.lg,
                              ),
                              child: Text(loc.sesoriPullRequestsFooter, style: secondary),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              },
            ],
          ),
        ),
      ],
    );
  }
}

/// The pull requests under Needs you, In review, Ready and a folded Merged,
/// built lazily. While the tab stays open a pull request keeps its group and
/// place and only its content changes; once nothing has touched or scrolled
/// anything for a moment, those whose status changed slide to their new
/// groups, as the watched pull requests list does.
class const _PullRequestGroupsSliver({
  required final List<SesoriPullRequest> pullRequests,
  required final ExternalLinkOpener openExternalLink,
}) extends StatefulWidget {
  @override
  State<_PullRequestGroupsSliver> createState() => _PullRequestGroupsSliverState();
}

class _PullRequestGroupsSliverState()
    extends State<_PullRequestGroupsSliver>
    with RegroupHold<_PullRequestGroupsSliver> {
  /// The sections as this tab last showed them.
  List<SesoriPullRequestSection>? _shown;

  /// Whether the Merged group is unfolded.
  bool _showsMerged = false;

  @override
  void regroup() => _shown = null;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final sections = sesoriPullRequestSections(pullRequests: widget.pullRequests, shown: _shown);
    _shown = sections;
    noteMisgrouped(misgrouped: sesoriPullRequestsMisgrouped(sections: sections));
    final entries = [
      for (final (:group, :rows) in sections) ...[
        _HeadingEntry(group: group, count: rows.length),
        if (group != SesoriPullRequestGroup.merged || _showsMerged)
          for (final (index, pullRequest) in rows.indexed)
            _RowEntry(pullRequest: pullRequest, isFirst: index == 0, isLast: index == rows.length - 1),
      ],
    ];
    return PregoAnimatedSliverList<_Entry>(
      items: entries,
      // Rows move only when the tab regroups; they slide there, and the
      // headings they pass slide under them.
      slidesWhenMoved: (_) => true,
      slidesBehind: (entry) => switch (entry) {
        _HeadingEntry() => true,
        _RowEntry() => false,
      },
      itemKey: (entry) => switch (entry) {
        _HeadingEntry(:final group) => ValueKey(group),
        _RowEntry(:final pullRequest) => ValueKey(sesoriPullRequestKey(pullRequest: pullRequest)),
      },
      itemBuilder: (context, index, entry) => switch (entry) {
        _HeadingEntry(:final group, :final count) => SessionListHeading(
          heading: switch (group) {
            SesoriPullRequestGroup.needsYou => loc.sesoriPullRequestsNeedsYou,
            SesoriPullRequestGroup.inReview => loc.sesoriPullRequestsInReview,
            SesoriPullRequestGroup.ready => loc.sesoriPullRequestsReady,
            SesoriPullRequestGroup.merged => loc.sesoriPullRequestsMerged(count),
          },
          isFirst: index == 0,
          action: switch (group) {
            SesoriPullRequestGroup.merged => (
              label: _showsMerged ? loc.sesoriWorkHideDone : loc.sesoriWorkShowDone,
              onTap: () => setState(() => _showsMerged = !_showsMerged),
            ),
            SesoriPullRequestGroup.needsYou || SesoriPullRequestGroup.inReview || SesoriPullRequestGroup.ready => null,
          },
          accent: null,
        ),
        _RowEntry(:final pullRequest, :final isFirst, :final isLast) => GroupedCardSegment(
          isFirst: isFirst,
          isLast: isLast,
          child: _PullRequestRow(
            pullRequest: pullRequest,
            showsOwner: true,
            opensOnGitHub: false,
            onTap: () => unawaited(
              showSesoriPullRequestDetail(
                context: context,
                pullRequest: pullRequest,
                openExternalLink: widget.openExternalLink,
              ),
            ),
          ),
        ),
      },
    );
  }
}

sealed class const _Entry();

final class const _HeadingEntry({required final SesoriPullRequestGroup group, required final int count}) extends _Entry;

final class const _RowEntry({
  required final SesoriPullRequest pullRequest,
  required final bool isFirst,
  required final bool isLast,
}) extends _Entry;

/// Pull requests as one card of rows, for an agent's Work tab. A row says
/// where its pull request stands and, when [showsOwner], who watches it; a
/// tap opens it on GitHub.
class const SesoriPullRequestRows({
  super.key,
  required final List<SesoriPullRequest> pullRequests,
  required final bool showsOwner,
  required final ExternalLinkOpener openExternalLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoGroupedRows(
    children: [
      for (final pullRequest in pullRequests)
        _PullRequestRow(
          pullRequest: pullRequest,
          showsOwner: showsOwner,
          opensOnGitHub: true,
          onTap: () => unawaited(
            openExternalLink(url: Uri.parse(pullRequest.watch.url), mode: UrlLaunchMode.externalApp),
          ),
        ),
    ],
  );
}

/// The merged pull requests under a "Merged" heading that folds them, folded
/// at first, since they only pile up.
class const SesoriMergedPullRequests({
  super.key,
  required final List<SesoriPullRequest> merged,
  required final bool isFirst,
  required final bool showsOwner,
  required final ExternalLinkOpener openExternalLink,
}) extends StatefulWidget {
  @override
  State<SesoriMergedPullRequests> createState() => _SesoriMergedPullRequestsState();
}

class _SesoriMergedPullRequestsState() extends State<SesoriMergedPullRequests> {
  bool _shows = false;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SessionListHeading(
          heading: loc.sesoriPullRequestsMerged(widget.merged.length),
          isFirst: widget.isFirst,
          action: (
            label: _shows ? loc.sesoriWorkHideDone : loc.sesoriWorkShowDone,
            onTap: () => setState(() => _shows = !_shows),
          ),
          accent: null,
        ),
        AnimatedSize(
          duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _shows
              ? SesoriPullRequestRows(
                  pullRequests: widget.merged,
                  showsOwner: widget.showsOwner,
                  openExternalLink: widget.openExternalLink,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// One pull request: its stage glyph, its title, its repository, number and
/// stage with the agent's reasons, and who watches it. A tap runs [onTap],
/// which opens it on GitHub when [opensOnGitHub] and its detail card
/// otherwise.
class const _PullRequestRow({
  required final SesoriPullRequest pullRequest,
  required final bool showsOwner,
  required final bool opensOnGitHub,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final SesoriPullRequest(:watch, :owner) = pullRequest;
    final stage = PullRequestWatchStage.of(status: watch.status);
    final look = pullRequestWatchLook(context: context, stage: stage);
    final reasons = pullRequestWatchAgentReasons(context: context, status: watch.status);
    final secondary = prego.colors.textSecondary;
    return Semantics(
      hint: opensOnGitHub ? loc.sesoriPullRequestOpenHint : loc.sesoriPullRequestDetailsHint,
      child: PregoGroupedRow(
        key: Key("sesori-pull-request-${sesoriPullRequestKey(pullRequest: pullRequest)}"),
        leading: Icon(look.glyph, size: 20, color: look.color),
        leadingWidth: 20,
        title: Text(watch.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: "${watch.repository}#${watch.number} · "),
                  TextSpan(
                    text: look.words,
                    style: TextStyle(color: look.color),
                  ),
                  if (reasons != null) TextSpan(text: " · $reasons"),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (showsOwner)
              Row(
                spacing: PregoSpacing.xs,
                children: [
                  Icon(
                    switch (owner) {
                      SesoriPullRequestOwnerSesori() => TablerRegular.sparkles,
                      SesoriPullRequestOwnerAgent() => TablerRegular.user,
                    },
                    size: PregoIconSize.sm,
                    color: secondary,
                  ),
                  Flexible(
                    child: Text(
                      switch (owner) {
                        SesoriPullRequestOwnerSesori() => sesoriName,
                        SesoriPullRequestOwnerAgent(:final name) => name,
                      },
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
          ],
        ),
        trailing: Icon(opensOnGitHub ? TablerRegular.external_link : TablerRegular.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
