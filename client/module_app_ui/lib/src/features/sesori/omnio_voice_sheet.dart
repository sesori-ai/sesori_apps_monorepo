import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";

/// Opens the developer-only Omnio voice conversation about the Sesori chat.
/// The conversation starts as the sheet opens and ends as it closes.
Future<void> showOmnioVoiceSheet({
  required BuildContext context,
  required OmnioVoiceCubit Function() createCubit,
}) => showPregoModal<void>(
  context: context,
  title: context.loc.omnioVoiceTitle,
  bodySize: PregoBottomSheetBodySize.full,
  builder: (_) => BlocProvider(
    create: (_) {
      final cubit = createCubit();
      unawaited(cubit.start());
      return cubit;
    },
    child: const OmnioVoiceSheetBody(),
  ),
);

/// What Omnio says, with the stop button while it talks and the timings once
/// the conversation is over.
class const OmnioVoiceSheetBody({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final state = context.watch<OmnioVoiceCubit>().state;
    final captionStyle = prego.textTheme.textXl.medium.copyWith(color: prego.colors.textPrimary);
    final statusStyle = prego.textTheme.textMd.regular.copyWith(color: prego.colors.textTertiary);
    final Widget content = switch (state) {
      OmnioVoiceIdle() || OmnioVoiceConnecting() => Column(
        key: const ValueKey("connecting"),
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.lg,
        children: [
          const PregoActivityIndicator(color: null),
          Text(loc.omnioVoiceConnecting, style: statusStyle),
        ],
      ),
      OmnioVoiceLive(:final caption) => Text(
        caption ?? loc.omnioVoiceListening,
        key: const ValueKey("live"),
        textAlign: TextAlign.center,
        style: caption == null ? statusStyle : captionStyle,
      ),
      OmnioVoiceEnded(:final metrics, :final endReason) => _Ended(
        key: const ValueKey("ended"),
        metrics: metrics,
        endReason: endReason,
      ),
    };
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.xl),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: AnimatedSwitcher(
                    duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
                    child: content,
                  ),
                ),
              ),
            ),
            switch (state) {
              OmnioVoiceLive() => PregoButtonsSolid(
                key: const Key("omnio-voice-stop"),
                label: loc.omnioVoiceStop,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.xl,
                fullWidth: true,
                onPressed: context.read<OmnioVoiceCubit>().stop,
              ),
              OmnioVoiceEnded() => PregoButtonsSolid(
                key: const Key("omnio-voice-again"),
                label: loc.omnioVoiceTryAgain,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.xl,
                fullWidth: true,
                onPressed: () => unawaited(context.read<OmnioVoiceCubit>().retry()),
              ),
              OmnioVoiceIdle() || OmnioVoiceConnecting() => const SizedBox.shrink(),
            },
          ],
        ),
      ),
    );
  }
}

class const _Ended({
  super.key,
  required final OmnioVoiceMetrics metrics,
  required final OmnioVoiceEndReason endReason,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final message = switch (endReason) {
      OmnioVoiceInteractionEnded(reason: OmnioEndReason.clientStop) => loc.omnioVoiceEndedStopped,
      OmnioVoiceInteractionEnded(:final reason) => loc.omnioVoiceEndedByOmnio(reason.name),
      OmnioVoiceServerError(:final errorType) => loc.omnioVoiceEndedError(errorType),
      OmnioVoiceCreateFailed() => loc.omnioVoiceCreateFailed,
      OmnioVoiceConnectFailed() => loc.omnioVoiceConnectFailed,
      OmnioVoiceStopUnconfirmed() => loc.omnioVoiceStopUnconfirmed,
      OmnioVoiceConnectionLost() => loc.omnioVoiceConnectionLost,
      OmnioVoiceBackgrounded() => loc.omnioVoiceEndedBackgrounded,
      OmnioVoiceReadyTimeout() => loc.omnioVoiceReadyTimeout,
    };
    String timing(Duration? duration) =>
        duration == null ? loc.omnioVoiceMetricNotReached : loc.omnioVoiceMetricMs(duration.inMilliseconds);
    String yesNo(bool? value) => switch (value) {
      null => loc.omnioVoiceMetricNotReached,
      true => loc.omnioVoiceMetricYes,
      false => loc.omnioVoiceMetricNo,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PregoSpacing.xl,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: prego.textTheme.textLg.medium.copyWith(color: prego.colors.textPrimary),
        ),
        PregoGroupedRows(
          children: [
            for (final (label, value) in [
              ...switch (endReason) {
                OmnioVoiceConnectFailed(:final failure) => _connectRows(loc: loc, failure: failure),
                OmnioVoiceInteractionEnded() ||
                OmnioVoiceServerError() ||
                OmnioVoiceCreateFailed() ||
                OmnioVoiceStopUnconfirmed() ||
                OmnioVoiceConnectionLost() ||
                OmnioVoiceBackgrounded() ||
                OmnioVoiceReadyTimeout() => const <(String, String)>[],
              },
              (loc.omnioVoiceMetricPrimer, timing(metrics.primerFetch)),
              (loc.omnioVoiceMetricCreated, timing(metrics.interactionCreated)),
              (loc.omnioVoiceMetricReady, timing(metrics.ready)),
              (loc.omnioVoiceMetricFirstOutput, timing(metrics.firstAgentOutput)),
              (loc.omnioVoiceMetricFirstAudio, timing(metrics.firstAudio)),
              (loc.omnioVoiceMetricSummaryWritten, timing(metrics.summaryGeneration)),
              (loc.omnioVoiceMetricSummaryInContext, timing(metrics.summaryInContext)),
              (loc.omnioVoiceMetricSummaryRejected, yesNo(metrics.summaryRejected)),
              (loc.omnioVoiceMetricSpokeBeforeSummary, yesNo(metrics.firstSentenceBeforeSummary)),
              (
                loc.omnioVoiceMetricSummaryToolCalls,
                metrics.summaryToolTimeouts == 0
                    ? "${metrics.summaryToolCalls}"
                    : loc.omnioVoiceMetricSummaryToolCount(metrics.summaryToolCalls, metrics.summaryToolTimeouts),
              ),
              (loc.omnioVoiceMetricAskCalls, "${metrics.askOrchestratorCalls}"),
              (loc.omnioVoiceMetricInterruptions, "${metrics.interruptions}"),
            ])
              PregoGroupedRow(
                iconDot: null,
                title: Text(label),
                trailing: Text(
                  value,
                  style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textTertiary),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// The failed step and the ICE diagnostics, which tell a gathering problem
  /// from a refused offer.
  static List<(String, String)> _connectRows({required AppLocalizations loc, required OmnioConnectFailure failure}) {
    final step = switch (failure.fault) {
      OmnioConnectStepFault(step: OmnioConnectStep.audioSession) => loc.omnioVoiceFailedStepAudioSession,
      OmnioConnectStepFault(step: OmnioConnectStep.peerConnection) => loc.omnioVoiceFailedStepPeerConnection,
      OmnioConnectStepFault(step: OmnioConnectStep.microphone) => loc.omnioVoiceFailedStepMicrophone,
      OmnioConnectStepFault(step: OmnioConnectStep.offer) => loc.omnioVoiceFailedStepOffer,
      OmnioConnectStepFault(step: OmnioConnectStep.iceGathering) => loc.omnioVoiceFailedStepIceGathering,
      OmnioConnectStepFault(step: OmnioConnectStep.offerSend) => loc.omnioVoiceFailedStepOfferSend,
      OmnioConnectStepFault(step: OmnioConnectStep.answer) => loc.omnioVoiceFailedStepAnswer,
      OmnioOfferRefused(:final statusCode) => loc.omnioVoiceFailedStepOfferRefused(statusCode),
    };
    final iceGathering = switch (failure.iceGathering) {
      OmnioIceGathering.notStarted => loc.omnioVoiceIceGatheringNotStarted,
      OmnioIceGathering.complete => loc.omnioVoiceIceGatheringComplete,
      OmnioIceGathering.relayReady => loc.omnioVoiceIceGatheringRelayReady,
      OmnioIceGathering.timedOut => loc.omnioVoiceIceGatheringTimedOut,
    };
    return [
      (loc.omnioVoiceMetricFailedStep, step),
      (loc.omnioVoiceMetricIceGathering, iceGathering),
      (loc.omnioVoiceMetricRelayCandidates, "${failure.relayCandidates}"),
    ];
  }
}
