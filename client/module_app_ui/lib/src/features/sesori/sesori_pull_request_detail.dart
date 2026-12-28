import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/pull_request_watch_look.dart";

/// Shows [pullRequest]'s detail card over the Pull requests tab: its stage
/// and every reason in full, Open on GitHub, the auto-merge switch and Stop
/// watching. It follows the [SesoriPullRequestsCubit] above [context] while
/// open, so a status or auto-merge change shows in place, and closes when
/// another profile opens.
Future<void> showSesoriPullRequestDetail({
  required BuildContext context,
  required SesoriPullRequest pullRequest,
  required ExternalLinkOpener openExternalLink,
}) {
  final cubit = context.read<SesoriPullRequestsCubit>();
  // An agent's Work tab opens cards whatever this list shows; one that failed
  // to load loads again, so the card can follow it. Its loading state lands
  // before the card listens, so it does not close the card.
  if (cubit.state is SesoriPullRequestsLoadFailed) unawaited(cubit.refresh());
  // Alerts outlive the card, so they show on the page that opened it.
  final presenter = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final watch = pullRequest.watch;
  return showPregoModal<void>(
    context: context,
    title: watch.title,
    builder: (cardContext) => BlocProvider.value(
      value: cubit,
      child: BlocListener<SesoriPullRequestsCubit, SesoriPullRequestsState>(
        // Only a profile switch loads the list from scratch while it shows.
        listenWhen: (_, current) => current is SesoriPullRequestsLoading,
        listener: (_, _) => cardContext.pop(),
        child: _SesoriPullRequestDetail(
          initial: pullRequest,
          onOpenOnGitHub: () => unawaited(
            openExternalLink(url: Uri.parse(watch.url), mode: UrlLaunchMode.externalApp).then<void>((_) {}),
          ),
          onSetAutoMerge: ({required shown, required enabled}) => unawaited(
            _setAutoMerge(cubit: cubit, presenter: presenter, loc: loc, pullRequest: shown, enabled: enabled),
          ),
          onStop: ({required shown}) {
            cardContext.pop();
            unawaited(_stop(cubit: cubit, presenter: presenter, loc: loc, pullRequest: shown));
          },
          onUnavailable: ({required reason}) =>
              presenter.show(title: reason, variant: PregoPopupAlertsNotificationsVariant.info),
        ),
      ),
    ),
  );
}

Future<void> _setAutoMerge({
  required SesoriPullRequestsCubit cubit,
  required PregoPopupAlertPresenter presenter,
  required AppLocalizations loc,
  required SesoriPullRequest pullRequest,
  required bool enabled,
}) async {
  switch (await cubit.setAutoMerge(pullRequest: pullRequest, enabled: enabled)) {
    // A newer change of the switch answers for this one.
    case SesoriAutoMergeChanged() || SesoriAutoMergeReplaced():
      return;
    case SesoriAutoMergeNotWatched():
      presenter.show(title: loc.sesoriPullRequestNoLongerWatched, variant: PregoPopupAlertsNotificationsVariant.info);
    case SesoriAutoMergeFailed():
      presenter.show(title: loc.pullRequestWatchAutoMergeFailed, variant: PregoPopupAlertsNotificationsVariant.error);
    case SesoriAutoMergeNotMerged(:final reason, :final detail):
      presenter.show(
        title: loc.pullRequestWatchMergeFailed,
        content: PregoPopupAlertContent(
          message: switch (reason) {
            PullRequestMergeFailureReason.refused => detail ?? loc.pullRequestWatchMergeRefused,
            PullRequestMergeFailureReason.headMoved => loc.pullRequestWatchMergeHeadMoved,
            PullRequestMergeFailureReason.unconfirmed => loc.pullRequestWatchMergeUnconfirmed,
            PullRequestMergeFailureReason.unknown => detail ?? loc.pullRequestWatchMergeOtherReason,
          },
        ),
        variant: PregoPopupAlertsNotificationsVariant.error,
      );
  }
}

Future<void> _stop({
  required SesoriPullRequestsCubit cubit,
  required PregoPopupAlertPresenter presenter,
  required AppLocalizations loc,
  required SesoriPullRequest pullRequest,
}) async {
  if (await cubit.stop(pullRequest: pullRequest)) return;
  presenter.show(title: loc.sessionPullRequestWatchStopFailed, variant: PregoPopupAlertsNotificationsVariant.error);
}

class const _SesoriPullRequestDetail({
  /// The pull request as the row showed it, kept once it leaves the list.
  required final SesoriPullRequest initial,
  required final VoidCallback onOpenOnGitHub,

  /// Changes auto-merge of the pull request as the card [shown] it.
  required final void Function({required SesoriPullRequest shown, required bool enabled}) onSetAutoMerge,

  /// Stops watching the pull request as the card [shown] it, with every
  /// session that watches it by now.
  required final void Function({required SesoriPullRequest shown}) onStop,

  /// Answers a tap on auto-merge that cannot change it, with the [reason]
  /// its row shows.
  required final void Function({required String reason}) onUnavailable,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final text = prego.textTheme;
    final loc = context.loc;
    final key = sesoriPullRequestKey(pullRequest: initial);
    // A loaded list without it means its watch ended meanwhile. Without a
    // loaded list, as an agent's Work tab can open the card, a change of
    // auto-merge would not show, so it waits for one.
    final (pullRequest, listing) = switch (context.watch<SesoriPullRequestsCubit>().state) {
      SesoriPullRequestsLoaded(:final pullRequests) => switch (pullRequests
          .where((listed) => sesoriPullRequestKey(pullRequest: listed) == key)
          .firstOrNull) {
        final listed? => (listed, _Listing.listed),
        null => (initial, _Listing.ended),
      },
      SesoriPullRequestsLoading() => (initial, _Listing.loading),
      SesoriPullRequestsLoadFailed() => (initial, _Listing.loadFailed),
    };
    final unavailable = switch (listing) {
      _Listing.listed => null,
      _Listing.ended => loc.sesoriPullRequestNoLongerWatched,
      _Listing.loading => loc.sesoriPullRequestListLoading,
      _Listing.loadFailed => loc.sesoriPullRequestListLoadFailed,
    };
    final watch = pullRequest.watch;
    final stage = PullRequestWatchStage.of(status: watch.status);
    final look = pullRequestWatchLook(context: context, stage: stage);
    final reasons = switch (watch.status) {
      PullRequestWatchStatusNeedsYou(:final reasons) => [
        for (final reason in reasons)
          ?switch (reason) {
            PullRequestWatchNeed.ciFailing => (
              icon: TablerRegular.circle_x,
              words: loc.pullRequestWatchNeedCiFailing,
              detail: loc.pullRequestWatchNeedCiFailingDetail,
            ),
            PullRequestWatchNeed.conflict => (
              icon: TablerRegular.git_merge,
              words: loc.pullRequestWatchNeedConflict,
              detail: loc.pullRequestWatchNeedConflictDetail,
            ),
            PullRequestWatchNeed.newReviewComments => (
              icon: TablerRegular.message_circle,
              words: loc.pullRequestWatchNeedNewReviewComments,
              detail: loc.pullRequestWatchNeedNewReviewCommentsDetail,
            ),
            PullRequestWatchNeed.readyWithoutAutoMerge || PullRequestWatchNeed.unknown => null,
          },
      ],
      PullRequestWatchStatusWaiting() ||
      PullRequestWatchStatusReady() ||
      PullRequestWatchStatusMerged() ||
      PullRequestWatchStatusUnknown() => const <({IconData icon, String words, String detail})>[],
    };
    final words = switch (stage) {
      PullRequestWatchStage.waiting when watch.autoMerge => loc.pullRequestWatchStageWaitingThenMerges,
      PullRequestWatchStage.toMerge ||
      PullRequestWatchStage.agentOnIt ||
      PullRequestWatchStage.waiting ||
      PullRequestWatchStage.mergesAutomatically ||
      PullRequestWatchStage.merged => look.words,
    };
    final tertiary = colors.textTertiary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.lg),
          // A status change grows or folds the reasons rather than snapping.
          // Its words can be selected and copied.
          child: PregoReadableSelectionArea(
            child: PregoAnimatedSize(
              duration: pregoAnimatedListItemDuration,
              curve: Curves.easeOut,
              alignment: AlignmentDirectional.topStart,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: PregoSpacing.md,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: PregoSpacing.sm,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 2),
                        child: Icon(look.glyph, size: 20, color: look.color),
                      ),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: words,
                                style: text.textMd.medium.copyWith(color: look.color),
                              ),
                              TextSpan(text: " · ${watch.repository}#${watch.number}"),
                            ],
                          ),
                          style: text.textMd.regular.copyWith(color: colors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  for (final reason in reasons)
                    Row(
                      key: ValueKey(reason.words),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: PregoSpacing.md,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: 1),
                          child: Icon(reason.icon, size: 18, color: colors.textSecondary),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(reason.words, style: text.textSm.medium.copyWith(color: colors.textPrimary)),
                              Text(reason.detail, style: text.textSm.regular.copyWith(color: colors.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        PregoGroupedRows(
          children: [
            PregoGroupedRow(
              iconDot: null,
              key: const Key("sesori-pull-request-open-on-github"),
              icon: TablerRegular.brand_github,
              title: Text(loc.pullRequestWatchOpenOnGitHub),
              trailing: Icon(TablerRegular.external_link, size: 18, color: tertiary),
              onTap: onOpenOnGitHub,
            ),
            // A merged pull request has nothing left to merge.
            if (stage != PullRequestWatchStage.merged)
              PregoGroupedRow(
                iconDot: null,
                key: const Key("sesori-pull-request-auto-merge"),
                icon: TablerRegular.arrows_join,
                title: Text(loc.pullRequestWatchAutoMergeSwitch),
                subtitle: Text(unavailable ?? loc.pullRequestWatchAutoMergeDescription),
                trailing: PregoSwitch(
                  value: watch.autoMerge,
                  onChanged: unavailable == null
                      ? (enabled) => onSetAutoMerge(shown: pullRequest, enabled: enabled)
                      : null,
                ),
                onTap: switch (unavailable) {
                  null => () => onSetAutoMerge(shown: pullRequest, enabled: !watch.autoMerge),
                  final reason => () => onUnavailable(reason: reason),
                },
              ),
          ],
        ),
        // An ended watch has nothing left to stop. Without a loaded list the
        // card may not know every session that watches it by now, so Stop
        // waits for one, as auto-merge does.
        if (listing != _Listing.ended) ...[
          const SizedBox(height: PregoSpacing.lg),
          PregoGroupedRows(
            children: [
              PregoGroupedRow(
                iconDot: null,
                key: const Key("sesori-pull-request-stop"),
                leading: Icon(
                  TablerRegular.eye_off,
                  size: 20,
                  color: unavailable == null ? colors.textErrorPrimary : tertiary,
                ),
                title: Text(
                  loc.pullRequestWatchStop,
                  style: TextStyle(color: unavailable == null ? colors.textErrorPrimary : tertiary),
                ),
                subtitle: switch (unavailable) {
                  null => null,
                  final reason => Text(reason),
                },
                onTap: switch (unavailable) {
                  null => () => onStop(shown: pullRequest),
                  final reason => () => onUnavailable(reason: reason),
                },
              ),
            ],
          ),
        ],
        const SizedBox(height: PregoSpacing.md),
      ],
    );
  }
}

/// Where the card's pull request stands in the list it follows.
enum _Listing() {
  listed,
  ended,
  loading,
  loadFailed,
}
