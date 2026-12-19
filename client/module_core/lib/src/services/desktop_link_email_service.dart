import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart" show FailureReporter;

import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../logging/logging.dart";
import "../repositories/desktop_link_email_repository.dart";
import "../repositories/models/analytics_delivery_result.dart";
import "../repositories/models/desktop_link_email_result.dart";
import "product_analytics_service.dart";

/// Emails the Sesori Desktop link from the connect screen: reports
/// [ProductAnalyticsEvent.desktopLinkEmailed] once the server sent it, and an
/// answer the client does not know to failure reporting.
@lazySingleton
class DesktopLinkEmailService({
  required final DesktopLinkEmailRepository _repository,
  required final ProductAnalyticsService _productAnalyticsService,
  required final FailureReporter _failureReporter,
}) {
  Future<DesktopLinkEmailResult> send() async {
    final result = await _repository.send();
    switch (result) {
      case DesktopLinkEmailSent():
        _reportEmailed();
      case DesktopLinkEmailUnexpected(:final error, :final stackTrace):
        _reportUnexpected(error: error, stackTrace: stackTrace);
      case DesktopLinkEmailNotSent():
        break;
    }
    return result;
  }

  void _reportEmailed() {
    unawaited(
      _productAnalyticsService
          .logEvent(event: const ProductAnalyticsEvent.desktopLinkEmailed(), occurredAtUtc: DateTime.now().toUtc())
          .then<void>((result) {
            if (result == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver the desktop link emailed event");
            }
          }),
    );
  }

  void _reportUnexpected({required Object error, required StackTrace stackTrace}) {
    loge("Unexpected answer to emailing the desktop link", error, stackTrace);
    unawaited(
      _failureReporter
          .recordFailure(
            error: error,
            stackTrace: stackTrace,
            uniqueIdentifier: "desktop_link_email:unexpected",
            fatal: false,
            reason: "Unexpected answer to emailing the desktop link",
            information: const [],
          )
          .catchError((Object reportError, StackTrace reportStackTrace) {
            loge("Failed to report the desktop link email failure", reportError, reportStackTrace);
          }),
    );
  }
}
