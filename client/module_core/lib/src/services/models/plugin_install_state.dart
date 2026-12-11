import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Connection-scoped managed installation. Absence means no retained operation.
@immutable
sealed class const PluginInstallState() {
  const factory inProgress({required PluginInstallProgress progress}) = PluginInstallInProgress;
  const factory failed() = PluginInstallFailed;
}

final class const PluginInstallInProgress({required final PluginInstallProgress progress}) extends PluginInstallState {
  @override
  bool operator ==(Object other) => other is PluginInstallInProgress && other.progress == progress;

  @override
  int get hashCode => progress.hashCode;
}

final class const PluginInstallFailed() extends PluginInstallState {
  @override
  bool operator ==(Object other) => other is PluginInstallFailed;

  @override
  int get hashCode => runtimeType.hashCode;
}
