import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;

extension DesktopFileAccessStepsLine on AppLocalizations {
  /// The steps in one line, for the docked card and Settings › Bridge.
  String desktopFileAccessStepsLine({required FullDiskAccessSteps steps}) => switch (steps) {
    FullDiskAccessSteps.turnOnInList => desktopFileAccessStepsTurnOnInList,
    FullDiskAccessSteps.addByHand => desktopFileAccessStepsAddByHand,
  };
}
