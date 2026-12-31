import "package:sesori_shared/sesori_shared.dart";

import "../models/approval_answer.dart";

extension ApprovalAnswerMapper on AnswerApprovalRequest {
  /// What the user answered; null for a decision this bridge doesn't know, or
  /// a time that says none.
  ApprovalAnswer? toAnswer() => switch (decision) {
    SesoriApprovalDecision.approve => const ApprovalApproved(),
    SesoriApprovalDecision.deny => const ApprovalDenied(),
    SesoriApprovalDecision.alwaysAllow => const ApprovalAlwaysAllowed(),
    SesoriApprovalDecision.allowForTime => switch (allowForSeconds) {
      final seconds? => ApprovalAllowedForTime(duration: Duration(seconds: seconds)),
      null => null,
    },
    SesoriApprovalDecision.unknown => null,
  };
}
