import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;

extension DesktopFileAccessStepsLine on AppLocalizations {
  /// The steps in one line, for the docked card and Settings › Bridge.
  String desktopFileAccessStepsLine({required FullDiskAccessSteps steps}) => switch (steps) {
    FullDiskAccessSteps.turnOnInList => desktopFileAccessStepsTurnOnInList,
    FullDiskAccessSteps.addByHand => desktopFileAccessStepsAddByHand,
  };

  /// The same steps for the panel beside System Settings.
  FullDiskAccessGuide desktopFileAccessGuide({required FullDiskAccessSteps steps}) => (
    title: desktopFileAccessGuideTitle,
    steps: switch (steps) {
      FullDiskAccessSteps.turnOnInList => [
        desktopFileAccessGuideOpen,
        desktopFileAccessGuideDragToList,
        desktopFileAccessGuideTurnOn,
      ],
      FullDiskAccessSteps.addByHand => [
        desktopFileAccessGuideOpenAndAdd,
        desktopFileAccessGuideDragToWindow,
        desktopFileAccessGuideBypass,
        desktopFileAccessGuideTurnOnWithPassword,
      ],
    },
    dragAfter: 1,
  );
}
