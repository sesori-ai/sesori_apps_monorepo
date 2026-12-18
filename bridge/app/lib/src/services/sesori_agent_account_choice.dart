import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_agent_account_choice.freezed.dart";

/// The login `set_agent_model` puts an agent on.
@Freezed(fromJson: false, toJson: false, copyWith: false)
sealed class SesoriAgentAccountChoice with _$SesoriAgentAccountChoice {
  /// The agent keeps its account, or runs on the computer's own login after
  /// a harness move.
  const factory keep() = SesoriAgentKeepAccount;

  /// The added account [accountId] of the agent's harness, or of the harness
  /// it moves to.
  const factory named({required String accountId}) = SesoriAgentNamedAccount;

  /// The computer's own login of the harness.
  const factory computerLogin() = SesoriAgentComputerLogin;
}
