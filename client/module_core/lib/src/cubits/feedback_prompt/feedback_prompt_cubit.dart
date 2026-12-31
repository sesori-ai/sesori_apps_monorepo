import "dart:async";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";

import "../../foundation/models/product_analytics/product_analytics_event.dart";
import "../../logging/logging.dart";
import "../../platform/app_review_client.dart";
import "../../platform/route_source.dart";
import "../../repositories/models/analytics_delivery_result.dart";
import "../../routing/app_routes.dart";
import "../../services/feedback_prompt_service.dart";
import "../../services/product_analytics_service.dart";
import "../../services/sesori_chat_service.dart";
import "feedback_prompt_presentation.dart";

/// Tells [FeedbackPromptService] when the user is on Sesori's Inbox, and acts on
/// each automatic showing it claims there.
///
/// Where Sesori may ask first, it asks the app-root presenter to open the
/// rating sheet. Where it may not (Android, under Google Play's In-App Review
/// policy), it requests the store's in-app review directly, with no sheet.
class FeedbackPromptCubit({
  required final FeedbackPromptService _feedbackPromptService,
  required final AppReviewClient _appReviewClient,
  required final ProductAnalyticsService _productAnalyticsService,
  required final RouteSource _routeSource,

  /// How long the Inbox stays in front first, as the user may only pass by.
  @visibleForTesting final Duration inboxGrace = const Duration(seconds: 1),
}) extends Cubit<FeedbackPromptPresentation> {
  late final StreamSubscription<void> _subscription;
  late final StreamSubscription<AppRouteDef?> _routeSubscription;
  int _sequence = 0;
  final Set<SesoriChatHome> _homesOnInbox = {};
  Timer? _inboxTimer;

  this : super(const FeedbackPromptPresentation.idle()) {
    _subscription = _feedbackPromptService.prompts.listen((_) => _onPrompt());
    _routeSubscription = _routeSource.currentRouteStream.distinct().listen((_) => _onInboxChanged());
  }

  /// Whether home shows its Inbox tab with no sheet over it. A page outside
  /// home's navigator may still cover it, which the route tells. Each home
  /// speaks for itself: one on its way out leaves what a newer one said.
  void setInboxInFront({required SesoriChatHome home, required bool isInFront}) {
    final wasInFront = _homesOnInbox.isNotEmpty;
    isInFront ? _homesOnInbox.add(home) : _homesOnInbox.remove(home);
    if (_homesOnInbox.isNotEmpty != wasInFront) _onInboxChanged();
  }

  void _onInboxChanged() {
    _inboxTimer?.cancel();
    if (_homesOnInbox.isEmpty || _routeSource.currentRoute != AppRouteDef.sesori) return;
    _inboxTimer = Timer(inboxGrace, () => unawaited(_feedbackPromptService.showIfDue()));
  }

  void _onPrompt() {
    if (_appReviewClient.allowsQuestionBeforeReview) {
      emit(FeedbackPromptPresentation.show(sequence: ++_sequence));
      return;
    }
    _reportReviewRequested();
    unawaited(_appReviewClient.requestReview());
  }

  /// Reported as the sheet's love-and-review answer so it lands in the same
  /// rating funnel; the event's platform tells the direct requests apart.
  void _reportReviewRequested() {
    unawaited(
      _productAnalyticsService
          .logEvent(
            event: const ProductAnalyticsEvent.feedbackPromptAnswered(
              answer: AnalyticsFeedbackAnswer.loveReviewRequested,
              source: AnalyticsFeedbackSource.automatic,
            ),
            occurredAtUtc: DateTime.now().toUtc(),
          )
          .then<void>((result) {
            if (result == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver the review request analytics event");
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to report the review request analytics event", error, stackTrace);
          }),
    );
  }

  @override
  Future<void> close() async {
    _inboxTimer?.cancel();
    await _routeSubscription.cancel();
    await _subscription.cancel();
    await super.close();
  }
}
