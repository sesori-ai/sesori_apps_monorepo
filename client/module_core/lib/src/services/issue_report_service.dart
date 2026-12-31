import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/issue_report/issue_report_submit_request.dart";
import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/issue_report/issue_report_origin.dart";
import "../foundation/models/issue_report/issue_report_source.dart";
import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../logging/logging.dart";
import "../repositories/inbox_repository.dart";
import "../repositories/issue_report_repository.dart";
import "../repositories/models/analytics_delivery_result.dart";
import "../repositories/project_repository.dart";
import "models/issue_report_send_result.dart";
import "product_analytics_service.dart";

/// Turns an edited issue report into the payload the user approves, and sends
/// it. Only the app sends reports, and only from that approval.
@lazySingleton
class IssueReportService({
  required final IssueReportRepository _repository,
  required final ProjectRepository _projectRepository,
  required final ConnectionService _connectionService,
  required final AuthSession _authSession,
  required final InboxRepository _inboxRepository,
  required final ProductAnalyticsService _productAnalyticsService,
}) {
  /// The note an agent's report To-do settles with once its report was sent.
  static const sentTodoNote = "Sent to the Sesori team";

  /// The versions a report from [origin] attaches when the user ticks them.
  Future<IssueReportVersionsAttachment> readVersions({required IssueReportOrigin origin}) async {
    final app = await _repository.readAppVersions();
    return switch (origin) {
      IssueReportFromSettings() => app,
      IssueReportFromAgent(report: SesoriInboxIssueReport(:final versions)) => app.copyWith(
        // One OS field on the server: the phone's and the agent's computer's.
        os: _clamp(text: "${app.os}; computer: ${versions.os}", maxLength: issueReportVersionMaxLength),
        bridgeVersion: versions.bridgeVersion,
        harness: versions.harness,
        harnessVersion: versions.harnessVersion,
      ),
    };
  }

  /// Whether the auth server says the account has no email address. False when
  /// it can't be asked, as the report can still be sent without one.
  Future<bool> accountHasNoEmail() async {
    try {
      return switch (await _authSession.getCurrentUser()) {
        AuthUser(:final email) => email == null,
        null => false,
      };
    } on Object catch (error, stackTrace) {
      // Only the error's type: a parse error can quote the account's details.
      logw("Could not check whether the account has an email address", error.runtimeType, stackTrace);
      return false;
    }
  }

  /// The exact payload [send] would post: the text redacted once more (the
  /// user may have pasted something since the bridge redacted the draft), an
  /// attachment present only when ticked. The contact address is the one thing
  /// left as typed: it is there to be read.
  Future<IssueReportSubmitRequest> prepare({
    required IssueReportOrigin origin,
    required String submissionId,
    required String title,
    required String description,
    required String? excerpt,
    required bool includeVersions,
    required bool contactAllowed,
    required String? contactEmail,
  }) async {
    final redactor = IssueReportRedactor(context: await _redactionContext());
    // Placeholders can be longer than what they replace, so clamp to the
    // server's limits again after redacting.
    final redactedExcerpt = excerpt == null
        ? null
        : _clamp(
            text: redactor.redact(text: excerpt),
            maxLength: issueReportExcerptMaxLength,
          );
    final email = contactEmail?.trim() ?? "";
    return IssueReportSubmitRequest(
      submissionId: submissionId,
      title: _clamp(
        text: redactor.redact(text: title).trim(),
        maxLength: issueReportTitleMaxLength,
      ),
      description: _clamp(
        text: redactor.redact(text: description).trim(),
        maxLength: issueReportDescriptionMaxLength,
      ),
      source: switch (origin) {
        IssueReportFromSettings() => IssueReportSource.settings,
        IssueReportFromAgent() => IssueReportSource.agent,
      },
      platform: _repository.devicePlatform,
      contactAllowed: contactAllowed,
      contactEmail: contactAllowed && email.isNotEmpty ? email : null,
      versions: includeVersions ? await readVersions(origin: origin) : null,
      // The server refuses a blank excerpt; an empty one is no attachment.
      excerpt: redactedExcerpt == null || redactedExcerpt.trim().isEmpty ? null : redactedExcerpt,
    );
  }

  /// Sends [request]; a report from an agent's To-do then settles that To-do.
  Future<IssueReportSendResult> send({
    required IssueReportOrigin origin,
    required IssueReportSubmitRequest request,
  }) async {
    try {
      await _repository.submit(request: request);
    } on Object catch (error, stackTrace) {
      // The report's text is never logged.
      logw("Failed to send an issue report", error, stackTrace);
      return IssueReportSendFailed(
        failure: switch (error) {
          NonSuccessCodeError(errorCode: 429) => IssueReportSendFailure.rateLimited,
          NonSuccessCodeError(errorCode: 400) => IssueReportSendFailure.rejected,
          NonSuccessCodeError() => IssueReportSendFailure.serverError,
          _ => IssueReportSendFailure.unavailable,
        },
      );
    }
    if (origin case IssueReportFromAgent(:final bridgeId, :final todoId)) {
      await _settleTodo(
        computer: OnlyComputer(bridgeId: bridgeId),
        todoId: todoId,
      );
    }
    return const IssueReportSent();
  }

  /// A To-do that fails to settle (the computer is offline) stays open; its
  /// report sends again under the To-do's id, which the server answers as a
  /// duplicate.
  Future<void> _settleTodo({required OnlyComputer computer, required String todoId}) async {
    final response = await _inboxRepository.settleTodo(
      computer: computer,
      todoId: todoId,
      outcome: const SesoriTodoOutcome.done(note: sentTodoNote),
    );
    switch (response) {
      case SuccessResponse(data: TodoSettleAccepted()):
        // Counted as the To-dos Done closes are.
        _reportTodoFinished();
      case SuccessResponse(data: TodoSettleAlreadySettled() || TodoSettleUnknown() || TodoSettleTryFailed()):
        break;
      case ErrorResponse(:final error):
        logw("Could not settle a sent issue report's To-do", error);
    }
  }

  /// Best effort: a failed report never changes what the user sent.
  void _reportTodoFinished() {
    const event = ProductAnalyticsEvent.inboxTodoFinished(outcome: AnalyticsInboxTodoOutcome.done);
    unawaited(
      _productAnalyticsService
          .logEvent(event: event, occurredAtUtc: DateTime.now().toUtc())
          .then<void>((delivery) {
            if (delivery == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver ${event.wireName} analytics event");
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to report ${event.wireName} analytics event", error, stackTrace);
          }),
    );
  }

  /// What the app knows that the patterns cannot: the connected computer's
  /// projects and the sign-in user name. With no computer connected only the
  /// sign-in name and the patterns apply.
  Future<IssueReportRedactionContext> _redactionContext() async {
    final userName = switch (_authSession.currentState) {
      AuthAuthenticated(:final user) => user.providerUsername,
      AuthInitial() || AuthUnauthenticated() || AuthAuthenticating() || AuthFailed() => null,
    };
    final projects = await _connectedProjects();
    return IssueReportRedactionContext(
      homeDirectory: null,
      userNames: [?userName],
      hostName: null,
      projects: [
        for (final project in projects) IssueReportRedactionProject(root: project.path, name: project.name),
      ],
      repositorySlugs: const [],
    );
  }

  Future<List<ProjectSummary>> _connectedProjects() async {
    if (_connectionService.currentStatus is! ConnectionConnected) return const [];
    final response = await _projectRepository.listProjects();
    switch (response) {
      case SuccessResponse(:final data):
        return data.data;
      case ErrorResponse(:final error):
        // The patterns still apply, and the user sees the result before sending.
        logw("Could not list projects to redact an issue report", error);
        return const [];
    }
  }
}

String _clamp({required String text, required int maxLength}) =>
    text.length <= maxLength ? text : text.substring(0, maxLength);
