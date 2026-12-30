import "dart:async";

import "package:bloc/bloc.dart";

import "../../foundation/identity/issue_report_submission_id.dart";
import "../../foundation/models/issue_report/issue_report_origin.dart";
import "../../logging/logging.dart";
import "../../services/issue_report_service.dart";
import "../../services/models/issue_report_send_result.dart";
import "issue_report_state.dart";

/// Drives one issue report editor, from its first edit to the send the user
/// approved on the confirmation.
class IssueReportCubit({
  required final IssueReportService _service,
  required final IssueReportOrigin _origin,
}) extends Cubit<IssueReportState> {
  this : super(_initialState(origin: _origin)) {
    unawaited(_loadVersions());
    unawaited(_checkAccountEmail());
  }

  void updateTitle({required String title}) => _edit(state.copyWith(title: title));

  void updateDescription({required String description}) => _edit(state.copyWith(description: description));

  /// Only a draft that came with an excerpt has one to edit.
  void updateExcerpt({required String excerpt}) {
    if (state.excerpt == null) return;
    _edit(state.copyWith(excerpt: excerpt));
  }

  void setIncludeVersions({required bool include}) => _edit(state.copyWith(includeVersions: include));

  void setIncludeExcerpt({required bool include}) {
    if (state.excerpt == null) return;
    _edit(state.copyWith(includeExcerpt: include));
  }

  void setContactAllowed({required bool allowed}) => _edit(state.copyWith(contactAllowed: allowed));

  void updateContactEmail({required String email}) => _edit(state.copyWith(contactEmail: email));

  /// Redacts the report into the payload the confirmation shows.
  Future<void> review() async {
    final current = state;
    if (!current.send.canEdit) return;
    emit(current.copyWith(send: const IssueReportPreparing()));
    try {
      final request = await _service.prepare(
        origin: _origin,
        submissionId: current.submissionId,
        title: current.title,
        description: current.description,
        excerpt: current.includeExcerpt ? current.excerpt : null,
        includeVersions: current.includeVersions,
        contactAllowed: current.contactAllowed,
        contactEmail: current.asksForContactEmail ? current.contactEmail : null,
      );
      if (isClosed) return;
      emit(state.copyWith(send: IssueReportConfirming(request: request)));
    } on Object catch (error, stackTrace) {
      logw("Failed to prepare an issue report", error, stackTrace);
      if (isClosed) return;
      emit(state.copyWith(send: const IssueReportFailed(failure: IssueReportSendFailure.unavailable)));
    }
  }

  /// The user closed the confirmation without sending.
  void cancelReview() {
    if (state.send is! IssueReportConfirming) return;
    emit(state.copyWith(send: const IssueReportEditing()));
  }

  /// Sends the payload the user just approved.
  Future<void> send() async {
    final current = state.send;
    if (current is! IssueReportConfirming) return;
    emit(state.copyWith(send: IssueReportSending(request: current.request)));
    final result = await _service.send(origin: _origin, request: current.request);
    if (isClosed) return;
    emit(
      state.copyWith(
        send: switch (result) {
          IssueReportSent() => const IssueReportSentStatus(),
          IssueReportSendFailed(:final failure) => IssueReportFailed(failure: failure),
        },
      ),
    );
  }

  void _edit(IssueReportState next) {
    if (!state.send.canEdit) return;
    emit(next);
  }

  Future<void> _checkAccountEmail() async {
    final hasNoEmail = await _service.accountHasNoEmail();
    if (isClosed) return;
    emit(state.copyWith(accountHasNoEmail: hasNoEmail));
  }

  Future<void> _loadVersions() async {
    try {
      final versions = await _service.readVersions(origin: _origin);
      if (isClosed) return;
      emit(state.copyWith(versions: versions));
    } on Object catch (error, stackTrace) {
      // Sending reads them again and reports a failure the user sees.
      logw("Failed to read the versions for an issue report", error, stackTrace);
    }
  }
}

IssueReportState _initialState({required IssueReportOrigin origin}) => switch (origin) {
  IssueReportFromSettings() => IssueReportState(
    submissionId: generateIssueReportSubmissionId(),
    title: "",
    description: "",
    excerpt: null,
    includeVersions: true,
    includeExcerpt: false,
    contactAllowed: false,
    accountHasNoEmail: false,
    contactEmail: "",
    versions: null,
    send: const IssueReportEditing(),
  ),
  IssueReportFromAgent(:final todoId, :final title, :final description, :final report) => IssueReportState(
    submissionId: todoId,
    title: title,
    description: description,
    excerpt: report.excerpt,
    includeVersions: true,
    includeExcerpt: false,
    contactAllowed: false,
    accountHasNoEmail: false,
    contactEmail: "",
    versions: null,
    send: const IssueReportEditing(),
  ),
};
