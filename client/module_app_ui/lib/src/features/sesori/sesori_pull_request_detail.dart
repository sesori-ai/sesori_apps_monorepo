import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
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
/// open, so a status or auto-merge change shows in place.
Future<void> showSesoriPullRequestDetail({
  required BuildContext context,
  required SesoriPullRequest pullRequest,
  required ExternalLinkOpener openExternalLink,
}) {
  final cubit = context.read<SesoriPullRequestsCubit>();
  // Alerts outlive the card, so they show on the page that opened it.
  final presenter = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final watch = pullRequest.watch;
  return showPregoModal<void>(
    context: context,
    title: watch.title,
    builder: (cardContext) => BlocProvider.value(
      value: cubit,
      child: _SesoriPullRequestDetail(
        initial: pullRequest,
        onOpenOnGitHub: () => unawaited(
          openExternalLink(url: Uri.parse(watch.url), mode: UrlLaunchMode.externalApp).then<void>((_) {}),
        ),
        onSetAutoMerge: ({required shown, required enabled}) => unawaited(
          _setAutoMerge(cubit: cubit, presenter: presenter, loc: loc, pullRequest: shown, enabled: enabled),
        ),
        onStop: () {
          // ignore: no_slop_linter/avoid_navigator_of, pops the pageless card route this function pushed
          Navigator.of(cardContext).pop();
          unawaited(_stop(cubit: cubit, presenter: presenter, loc: loc, pullRequest: pullRequest));
        },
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
    case PullRequestWatchAutoMergeUpdated():
      return;
    case PullRequestWatchAutoMergeFailure():
      presenter.show(title: loc.pullRequestWatchAutoMergeFailed, variant: PregoPopupAlertsNotificationsVariant.error);
    case PullRequestWatchAutoMergeNotMerged(:final reason, :final detail):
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
  required final VoidCallback onStop,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final text = prego.textTheme;
    final loc = context.loc;
    final key = sesoriPullRequestKey(pullRequest: initial);
    final pullRequest =
        switch (context.watch<SesoriPullRequestsCubit>().state) {
          SesoriPullRequestsLoaded(:final pullRequests) =>
            pullRequests.where((listed) => sesoriPullRequestKey(pullRequest: listed) == key).firstOrNull,
          SesoriPullRequestsLoading() || SesoriPullRequestsLoadFailed() => null,
        } ??
        initial;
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
      _ => look.words,
    };
    final duration = context.isReducedMotion ? Duration.zero : pregoAnimatedListItemDuration;
    final tertiary = colors.textTertiary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.lg),
          // A status change grows or folds the reasons rather than snapping.
          // Its words can be selected and copied.
          child: PregoReadableSelectionArea(
            child: AnimatedSize(
              duration: duration,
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
                        padding: const EdgeInsets.only(top: 2),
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
                          padding: const EdgeInsets.only(top: 1),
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
              key: const Key("sesori-pull-request-open-on-github"),
              icon: TablerRegular.brand_github,
              title: Text(loc.pullRequestWatchOpenOnGitHub),
              trailing: Icon(TablerRegular.external_link, size: 18, color: tertiary),
              onTap: onOpenOnGitHub,
            ),
            // A merged pull request has nothing left to merge.
            if (stage != PullRequestWatchStage.merged)
              PregoGroupedRow(
                key: const Key("sesori-pull-request-auto-merge"),
                icon: TablerRegular.arrows_join,
                title: Text(loc.pullRequestWatchAutoMergeSwitch),
                subtitle: Text(loc.pullRequestWatchAutoMergeDescription),
                trailing: PregoSwitch(
                  value: watch.autoMerge,
                  onChanged: (enabled) => onSetAutoMerge(shown: pullRequest, enabled: enabled),
                ),
                onTap: () => onSetAutoMerge(shown: pullRequest, enabled: !watch.autoMerge),
              ),
          ],
        ),
        const SizedBox(height: PregoSpacing.lg),
        PregoGroupedRows(
          children: [
            PregoGroupedRow(
              key: const Key("sesori-pull-request-stop"),
              leading: Icon(TablerRegular.eye_off, size: 20, color: colors.textErrorPrimary),
              title: Text(loc.pullRequestWatchStop, style: TextStyle(color: colors.textErrorPrimary)),
              onTap: onStop,
            ),
          ],
        ),
        const SizedBox(height: PregoSpacing.md),
      ],
    );
  }
}
