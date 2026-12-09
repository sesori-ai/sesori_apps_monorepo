// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get sessionDetailHarnessLegacyWarning => 'Update your bridge to check harness availability.';

  @override
  String get appTitle => 'Sesori Mobile';

  @override
  String get connectErrorUnexpectedFormat => 'Unexpected response format';

  @override
  String get connectErrorUnknown => 'An unknown error occurred';

  @override
  String get apiErrorNotAuthenticated => 'Not authenticated — check your connection';

  @override
  String get apiErrorServerRejected => 'The server returned an error. Please try again.';

  @override
  String get apiErrorNetworkDown => 'Connection failed — check your network and try again.';

  @override
  String get desktopFileAccessTitle => 'Full Disk Access';

  @override
  String get desktopFileAccessDescription =>
      'Sesori runs coding agents on your behalf. macOS folder prompts can pause them while you\'re away. Full Disk Access lets Sesori and its agents access protected files without those prompts. This is optional; restart the local bridge after granting access.';

  @override
  String get desktopFileAccessOpenSettings => 'Open System Settings';

  @override
  String get desktopFileAccessNotNow => 'Not now';

  @override
  String get desktopFileAccessGranted => 'Protected files are accessible';

  @override
  String get desktopFileAccessDenied => 'Not granted — folder prompts may pause agents';

  @override
  String get desktopFileAccessUnknown => 'Access could not be confirmed';

  @override
  String desktopShortcutHint(String label, String shortcut) {
    return '$label ($shortcut)';
  }

  @override
  String get desktopSidebarCollapse => 'Collapse sidebar';

  @override
  String get desktopSidebarExpand => 'Expand sidebar';

  @override
  String get desktopSidebarResize => 'Drag to resize, click to collapse';

  @override
  String get desktopSearch => 'Search';

  @override
  String get desktopCommandPaletteHint => 'Search sessions, projects and commands';

  @override
  String get desktopCommandPaletteCommands => 'Commands';

  @override
  String get desktopToggleSidebar => 'Toggle sidebar';

  @override
  String get desktopSesoriPanelHide => 'Hide side panel';

  @override
  String get desktopSesoriPanelShow => 'Show side panel';

  @override
  String get desktopSesoriPanelResize => 'Drag to resize, click to hide';

  @override
  String get desktopGoBack => 'Go back';

  @override
  String sessionListFilterAll(int count) {
    return 'All · $count';
  }

  @override
  String get newSessionHeading => 'What should we work on?';

  @override
  String get newSessionNoProjectsHeading => 'Add your first project';

  @override
  String get newSessionNoProjectsHint => 'Pick a folder on this computer. Your sessions will start there.';

  @override
  String get projectPickerTitle => 'Projects';

  @override
  String get projectPickerSearchHint => 'Search projects';

  @override
  String get projectPickerOpenFolder => 'Open folder…';

  @override
  String get projectPickerNoMatches => 'No projects match';

  @override
  String projectPickerSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String get projectPickerRecent => 'Recent';

  @override
  String get projectPickerMostSessions => 'Most sessions';

  @override
  String get desktopSessionParentBreadcrumb => 'Main session';

  @override
  String get listSearchNoMatches => 'No matches';

  @override
  String get listSearchClear => 'Clear search';

  @override
  String get sessionListSearchHint => 'Search sessions';

  @override
  String get sessionListFilterEmpty => 'No sessions match this filter';

  @override
  String sessionListFilterRunning(int count) {
    return 'Running · $count';
  }

  @override
  String sessionListFilterUnread(int count) {
    return 'Unread · $count';
  }

  @override
  String get desktopSidebarRefresh => 'Refresh projects and sessions';

  @override
  String get desktopSidebarRefreshing => 'Refreshing projects and sessions';

  @override
  String get desktopSidebarRefreshSuccess => 'Projects and sessions updated';

  @override
  String get desktopSidebarRefreshFailed => 'Could not refresh projects and sessions';

  @override
  String get desktopBridgeTakenOver =>
      'Another copy of this computer\'s bridge is running, here or on a cloned machine.';

  @override
  String get desktopBridgeTakeOver => 'Take over';

  @override
  String get desktopBridgeLoginRequired => 'Your Sesori account is required before the local bridge can start.';

  @override
  String get desktopBridgeStart => 'Start bridge';

  @override
  String get desktopBridgeCrashGiveUp => 'The local bridge stopped after repeated crashes.';

  @override
  String get desktopBridgeOpenLogs => 'Open logs';

  @override
  String get desktopLocalBridgeTitle => 'Local bridge';

  @override
  String get desktopBridgeStop => 'Stop bridge';

  @override
  String get desktopBridgeSettings => 'Bridge settings…';

  @override
  String get desktopSettingsGeneral => 'General';

  @override
  String get desktopSettingsStartup => 'Startup';

  @override
  String get desktopSettingsLaunchAtLogin => 'Launch Sesori at login';

  @override
  String get desktopSettingsLaunchAtLoginDescription =>
      'Start Sesori in the background when you sign in to this computer.';

  @override
  String get desktopUpdatesTitle => 'Desktop updates';

  @override
  String get desktopUpdatesDevelopmentBuild => 'Development build';

  @override
  String get desktopUpdatesDevelopmentBuildDescription =>
      'Update from your source checkout. Automatic updates are unavailable for this build.';

  @override
  String get desktopUpdatesAutomatic => 'Automatic updates';

  @override
  String get desktopUpdatesAutomaticDescription => 'Look for new versions in the background.';

  @override
  String get desktopUpdatesCheck => 'Check for updates';

  @override
  String get desktopUpdatesCheckDescription =>
      'Downloads verified updates in the background. Installs when you quit or restart.';

  @override
  String get desktopUpdatesChecking => 'Checking for updates…';

  @override
  String get desktopUpdatesUpToDate => 'You\'re up to date';

  @override
  String get desktopUpdatesCheckFailed => 'Couldn\'t check for updates. Try again later.';

  @override
  String desktopUpdatesInternalBuildVersion(String version, int build) {
    return '$version (build $build)';
  }

  @override
  String get desktopUpdatesCheckPackageDescription =>
      'Your system\'s software updater installs new versions from Sesori\'s signed repository.';

  @override
  String get desktopUpdatesRestart => 'Restart to update';

  @override
  String desktopUpdatesRestartDescription(String version) {
    return 'Version $version is ready. Restart Sesori to start using it.';
  }

  @override
  String get desktopSettingsConnectedBridge => 'Connected bridge';

  @override
  String get desktopSettingsConnectedBridgeDescription =>
      'These settings apply to the bridge you\'re connected to, including one on another computer.';

  @override
  String get desktopSettingsThisComputer => 'This computer';

  @override
  String get projectListTitle => 'Projects';

  @override
  String get projectListLoadingSemantics => 'Loading projects';

  @override
  String get projectListDefaultName => 'Default project';

  @override
  String get projectListErrorTitle => 'Failed to load projects';

  @override
  String get projectListRetry => 'Retry';

  @override
  String projectListRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count running',
      one: 'Running',
    );
    return '$_temp0';
  }

  @override
  String get projectListNewActivity => 'New activity';

  @override
  String get projectListFolderNotFound => 'Folder not found';

  @override
  String get projectListRemove => 'Remove';

  @override
  String get projectsEmptyMessage => 'You don\'t have any projects created or opened yet.';

  @override
  String get projectsEmptyAddProject => 'Open new project';

  @override
  String get projectsOnboardingPcStatusWhy => 'Why is this needed?';

  @override
  String get projectsOnboardingNeedHelp => 'Need help?';

  @override
  String get projectsOnboardingNeedHelpEmail => 'Email';

  @override
  String get projectsOnboardingNeedHelpDiscord => 'Discord';

  @override
  String get projectsOnboardingNeedHelpX => 'DM on X';

  @override
  String get projectsOnboardingInstallUnixLabel => 'macOS, Linux, WSL';

  @override
  String get projectsOnboardingInstallUnixMethod => 'curl';

  @override
  String get projectsOnboardingInstallWindowsLabel => 'Windows PowerShell';

  @override
  String get projectsOnboardingInstallWindowsMethod => 'native';

  @override
  String get projectsOnboardingInstallMethodNpm => 'npm';

  @override
  String get projectsOnboardingInstallMethodBun => 'bun';

  @override
  String get projectsOnboardingCommandCopied => 'Command copied to clipboard';

  @override
  String get projectsOnboardingCopyCommand => 'Copy command';

  @override
  String get projectsOnboardingShareCommand => 'Share command';

  @override
  String get projectsOnboardingWaitingForComputer => 'Waiting for your computer...';

  @override
  String get projectsOnboardingDesktopTitle => 'Get Sesori Desktop';

  @override
  String get projectsOnboardingDesktopBody =>
      'It runs on macOS, Windows and Linux. Sign in there and this phone connects.';

  @override
  String get projectsOnboardingDesktopSendLink => 'Send link to my computer';

  @override
  String get projectsOnboardingDesktopCopyLink => 'Copy link';

  @override
  String get projectsOnboardingDesktopLinkCopied => 'Link copied to clipboard';

  @override
  String get projectsOnboardingPreferTerminal => 'Prefer the terminal?';

  @override
  String get projectsOnboardingRunOnComputer => 'Run these in a terminal on your computer:';

  @override
  String get projectsOnboardingInstallStepTitle => 'Install the bridge';

  @override
  String get projectsOnboardingInstallStepInfo => 'This adds the Sesori bridge command to your machine.';

  @override
  String get projectsOnboardingStartStepTitle => 'Start the bridge';

  @override
  String get projectsOnboardingStartStepInfo => 'Leave it running while you use Sesori from your phone.';

  @override
  String get projectsOnboardingStepInfoSemantics => 'More information';

  @override
  String get projectsBridgeOfflineDisconnected => 'Disconnected';

  @override
  String get projectsBridgeOfflineTitle => 'Bridge offline';

  @override
  String projectsBridgeOfflineComputerTitle(String name) {
    return '$name is offline';
  }

  @override
  String projectsBridgeOfflineLastSeen(String lastSeen) {
    return 'Last seen $lastSeen';
  }

  @override
  String get projectsBridgeOfflineOtherComputers => 'Other computers';

  @override
  String get projectsBridgeOfflineNoOtherComputersOnline => 'No other computers online';

  @override
  String projectsBridgeOfflineMoreComputers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count others',
      one: '+ 1 other',
    );
    return '$_temp0';
  }

  @override
  String get computerMenuOnline => 'Online';

  @override
  String get computerMenuOffline => 'Offline';

  @override
  String computerMenuOfflineLastSeen(String lastSeen) {
    return 'Offline · last seen $lastSeen';
  }

  @override
  String linkedComputerAlertTitle(String name) {
    return '$name is now linked';
  }

  @override
  String get linkedComputerAlertSwitch => 'Switch';

  @override
  String get computerMenuSwitchHint => 'Switch computer';

  @override
  String get computerMenuManage => 'Manage computers…';

  @override
  String homeComputerButtonOnline(String name) {
    return 'Computer: $name, online';
  }

  @override
  String homeComputerButtonConnecting(String name) {
    return 'Computer: $name, connecting';
  }

  @override
  String homeComputerButtonOffline(String name) {
    return 'Computer: $name, offline';
  }

  @override
  String get homeComputerButtonUnnamed => 'Computer';

  @override
  String get computersTitle => 'Computers';

  @override
  String computersActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get computersSwitch => 'Switch';

  @override
  String get computersRename => 'Rename…';

  @override
  String get computersRenameTitle => 'Rename computer';

  @override
  String get computersRenameLabel => 'Computer name';

  @override
  String get computersRenameUseHostname => 'Use hostname';

  @override
  String get computersRenameFailed => 'Failed to rename computer';

  @override
  String get computersRemove => 'Remove…';

  @override
  String computersRemoveOnlineHint(String name) {
    return 'Quit Sesori on $name to remove it';
  }

  @override
  String computersRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get computersRemoveMessage =>
      'It disappears from every device. Starting Sesori on it signs it back in as a new computer.';

  @override
  String get computersRemoveCancel => 'Cancel';

  @override
  String get computersRemoveConfirm => 'Remove';

  @override
  String get computersRemoveFailed => 'Failed to remove computer';

  @override
  String get computersThisComputerTitle => 'This computer can\'t be removed';

  @override
  String get computersThisComputerMessage =>
      'You\'re using this computer, so it can\'t be removed. Turning off its bridge makes it unreachable from every device, this one included.';

  @override
  String get computersThisComputerClose => 'Close';

  @override
  String get computersTurnOffBridge => 'Turn off bridge';

  @override
  String get projectsBridgeOfflineInstallCommands => 'Install commands';

  @override
  String get projectsBridgeOfflineInstallOptions => 'Install options';

  @override
  String get projectsBridgeOfflineReinstallDesktop => 'Reinstall Sesori Desktop';

  @override
  String get projectsBridgeOfflineStartBridge => 'Make sure the Bridge is running';

  @override
  String projectsBridgeOfflineOpenDesktop(String name) {
    return 'Open Sesori Desktop on $name.';
  }

  @override
  String get projectsBridgeOfflineDesktopOption => 'Sesori Desktop: open the app.';

  @override
  String get projectsBridgeOfflineTerminalOption => 'Terminal:';

  @override
  String get projectsDesktopStartBridge => 'Start the bridge';

  @override
  String get projectsDesktopStartBridgeInfo => 'Start the local bridge to load your projects and sessions in Sesori.';

  @override
  String get projectsDesktopRemoteOfflineInfo =>
      'Start the bridge on that computer to load its projects and sessions here.';

  @override
  String get projectsDesktopRemoteOfflineOpenDesktop =>
      'Open Sesori Desktop on that computer to load its projects and sessions here.';

  @override
  String get projectsDesktopRemoteOfflineUnknownKind =>
      'Open Sesori Desktop or start the bridge on that computer to load its projects and sessions here.';

  @override
  String get projectsDesktopBridgeStillStarting => 'Still starting this computer\'s bridge…';

  @override
  String desktopSwitchToComputer(String name) {
    return 'Switch to $name';
  }

  @override
  String get desktopSwitchToThisComputer => 'Switch to this computer';

  @override
  String get connectionLostTitle => 'Connection lost';

  @override
  String get connectionLostReconnect => 'Reconnect';

  @override
  String get connectionReconnectingTitle => 'Reconnecting…';

  @override
  String get bridgeDisconnectedTitle => 'Bridge disconnected';

  @override
  String get settingsTitle => 'Settings';

  @override
  String settingsAccountSignedInWith(String provider) {
    return 'Signed in with $provider';
  }

  @override
  String get settingsLogout => 'Log out';

  @override
  String get settingsLogoutConfirmTitle => 'Log out?';

  @override
  String get settingsLogoutConfirmMessage => 'You\'ll need to sign in again to reach your bridges from this device.';

  @override
  String get settingsLogoutConfirmCancel => 'Cancel';

  @override
  String get settingsBridgeOffline => 'Connect to a bridge to change these settings.';

  @override
  String get settingsDesktopRestartTitle => 'Restart to update';

  @override
  String settingsDesktopRestartReady(String version) {
    return 'Sesori Desktop $version is ready';
  }

  @override
  String get settingsDesktopRestartScheduled => 'Restarts after 15 quiet minutes';

  @override
  String get settingsDesktopRestartRestarting => 'Restarting Sesori Desktop…';

  @override
  String get settingsDesktopRestartCancel => 'Cancel';

  @override
  String get settingsDesktopRestartSheetTitle => 'Restart Sesori Desktop?';

  @override
  String settingsDesktopRestartSheetReady(String version) {
    return 'Sesori Desktop $version is downloaded and ready to install.';
  }

  @override
  String settingsDesktopRestartSheetScheduled(String version) {
    return 'Sesori Desktop restarts into $version once no session has run for 15 minutes.';
  }

  @override
  String settingsDesktopRestartSheetRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restarting now interrupts $count running sessions.',
      one: 'Restarting now interrupts 1 running session.',
      zero: 'No sessions are running.',
    );
    return '$_temp0';
  }

  @override
  String get settingsDesktopRestartSheetIdleRule => 'Restart when idle waits until no session has run for 15 minutes.';

  @override
  String get settingsDesktopRestartNow => 'Restart now';

  @override
  String get settingsDesktopRestartWhenIdle => 'Restart when idle';

  @override
  String get settingsDesktopRestartCancelScheduled => 'Cancel scheduled restart';

  @override
  String get settingsDesktopRestartSheetCancel => 'Cancel';

  @override
  String get settingsDesktopRestartSheetClose => 'Close';

  @override
  String get settingsDesktopRestartFailed => 'Couldn\'t reach Sesori Desktop. Try again.';

  @override
  String get settingsDesktopRestartCancelFailed => 'Couldn\'t cancel the scheduled restart. Try again.';

  @override
  String get settingsDesktopRestartUpdateGone => 'This update is no longer ready to install.';

  @override
  String get settingsUpdateReadySemantics => 'Settings, a Sesori Desktop update is ready';

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsNotificationsTitle => 'Notifications';

  @override
  String get settingsHarnessesTitle => 'Harnesses';

  @override
  String get settingsProjectsTitle => 'Projects';

  @override
  String get settingsProjectsOffline => 'Connect to a bridge to manage projects.';

  @override
  String get settingsProjectsOpenFolder => 'Open another folder…';

  @override
  String settingsProjectActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get settingsSectionBridge => 'Bridge';

  @override
  String get settingsYoloTitle => 'YOLO mode';

  @override
  String get settingsYoloDescription =>
      'Sesori approves every permission request for you, so the agent never stops to ask.';

  @override
  String get settingsYoloUnsupported => 'Update the connected bridge to configure this setting.';

  @override
  String get settingsYoloLoadFailed => 'Couldn\'t load the bridge setting. Check your connection and try again.';

  @override
  String get settingsYoloUncertain => 'The update status is unknown. Refresh before trying again.';

  @override
  String get settingsYoloUpdateFailed => 'Couldn\'t update the bridge setting. Check your connection and try again.';

  @override
  String get settingsYoloRetry => 'Retry YOLO setting';

  @override
  String get settingsPluginWarmupTitle => 'Warm harness on session open';

  @override
  String get settingsPluginWarmupDescription =>
      'Starts the session\'s harness when you open it to reduce delays on your first action.';

  @override
  String get settingsPluginWarmupUnsupported => 'Update the connected bridge to configure this setting.';

  @override
  String get settingsPluginWarmupLoadFailed =>
      'Couldn\'t load the bridge setting. Check your connection and try again.';

  @override
  String get settingsPluginWarmupUncertain => 'The update status is unknown. Refresh before trying again.';

  @override
  String get settingsPluginWarmupUpdateFailed =>
      'Couldn\'t update the bridge setting. Check your connection and try again.';

  @override
  String get settingsPluginWarmupRetry => 'Retry harness warm-up setting';

  @override
  String get settingsPreventSleepTitle => 'Keep computer awake';

  @override
  String get settingsPreventSleepDescription =>
      'Stops the computer from sleeping while the bridge runs. Some laptops still sleep when the lid closes.';

  @override
  String get settingsPreventSleepNotHeld => 'The computer couldn\'t be kept awake, so it can still sleep.';

  @override
  String get settingsPreventSleepUncertain => 'The update status is unknown. Refresh before trying again.';

  @override
  String get settingsPreventSleepUpdateFailed =>
      'Couldn\'t update the bridge setting. Check your connection and try again.';

  @override
  String get settingsPreventSleepRetry => 'Retry keep computer awake setting';

  @override
  String get settingsReleaseTrackTitle => 'Internal builds';

  @override
  String get settingsReleaseTrackDescription =>
      'Updates the bridge to pre-release builds too, which may be unstable. Applies the next time the bridge starts.';

  @override
  String get settingsReleaseTrackUncertain => 'The update status is unknown. Refresh before trying again.';

  @override
  String get settingsReleaseTrackUpdateFailed =>
      'Couldn\'t update the bridge setting. Check your connection and try again.';

  @override
  String get settingsReleaseTrackRetry => 'Retry internal builds setting';

  @override
  String get settingsAgentToolsSection => 'Agent tools';

  @override
  String get settingsAgentToolsTitle => 'Sesori tools';

  @override
  String get settingsAgentToolsDescription => 'Lets agents on this computer use the tools below.';

  @override
  String get settingsAgentToolsFootnote => 'Changes apply to sessions started or resumed afterwards.';

  @override
  String settingsAgentToolsOff(String group) {
    return 'Turn on Sesori tools to use $group.';
  }

  @override
  String get settingsAgentToolsUpdateFailed => 'Couldn\'t save the change. Check your connection and try again.';

  @override
  String get settingsAgentToolsUncertain => 'The update status is unknown. Refresh before trying again.';

  @override
  String get settingsAgentToolsRetry => 'Refresh agent tool settings';

  @override
  String get harnessManagementDefaultsSection => 'Global harness settings';

  @override
  String get harnessManagementDefaultTimeout => 'Default idle timeout';

  @override
  String get harnessManagementDefaultTimeoutDescription => 'Apply to all harnesses and replace individual overrides.';

  @override
  String get harnessManagementEnabled => 'Enabled';

  @override
  String get harnessManagementRefreshSetup => 'Check setup';

  @override
  String get harnessManagementInstallDownloading => 'Downloading…';

  @override
  String harnessManagementInstallDownloadingPercent(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get harnessManagementInstallVerifying => 'Verifying download…';

  @override
  String get harnessManagementInstallExtracting => 'Extracting…';

  @override
  String get harnessManagementInstallFinishing => 'Finishing up…';

  @override
  String get harnessManagementInstallInProgress => 'Installing…';

  @override
  String get harnessManagementRestart => 'Restart harness';

  @override
  String get harnessManagementIdleTimeout => 'Idle timeout';

  @override
  String get harnessManagementExternalTitle => 'Managed outside Sesori';

  @override
  String get harnessManagementExternalDescription =>
      'This harness process is controlled externally. Sesori will not start, stop, restart, or suspend it.';

  @override
  String get harnessManagementDefaultTimeoutDialogTitle => 'Set default idle timeout';

  @override
  String harnessManagementTimeoutDialogTitle(String harnessName) {
    return 'Set $harnessName idle timeout';
  }

  @override
  String get harnessManagementTimeoutMinutesLabel => 'Minutes';

  @override
  String get harnessManagementTimeoutUseDefault => 'Use bridge default';

  @override
  String get harnessManagementTimeoutNoTimeout => 'No timeout';

  @override
  String get harnessManagementTimeoutCustom => 'Custom';

  @override
  String get harnessManagementTimeoutHelp => 'Custom timeouts must be a whole number greater than zero.';

  @override
  String get harnessManagementReview => 'Review';

  @override
  String get harnessManagementCancel => 'Cancel';

  @override
  String get harnessManagementSave => 'Save';

  @override
  String harnessManagementForceDisableTitle(String harnessName) {
    return 'Force disable $harnessName?';
  }

  @override
  String get harnessManagementForceDescription =>
      'Active work may be interrupted. This action is sent once and cannot be undone.';

  @override
  String get harnessManagementForceAction => 'Force action';

  @override
  String get harnessManagementActionFailedTitle => 'Harness action failed';

  @override
  String get harnessManagementDismissActionError => 'Dismiss action error';

  @override
  String get harnessManagementInvalidTimeout => 'Enter a whole number greater than zero.';

  @override
  String get harnessManagementNotFound => 'The harness is no longer registered on this bridge.';

  @override
  String get harnessManagementConflict => 'The bridge rejected the action because the harness state changed.';

  @override
  String get harnessManagementUncertain =>
      'The connection changed before the result could be confirmed. Refresh before trying again.';

  @override
  String get harnessManagementRequestFailed => 'Check your connection and try again.';

  @override
  String get harnessAuthenticationLogIn => 'Log in';

  @override
  String get harnessAuthenticationViewProgress => 'View sign-in';

  @override
  String get harnessAuthenticationDescription => 'Authorize this harness from your phone.';

  @override
  String get harnessAuthenticationSheetTitle => 'Log in to harness';

  @override
  String get harnessAuthenticationSecurityDescription =>
      'Only continue if you started this login. Sesori will open the harness provider\'s secure website; verify the address before entering the code.';

  @override
  String get harnessAuthenticationSecuritySemantics =>
      'Security notice. Only continue if you started this login. Verify the website address before entering the code.';

  @override
  String get harnessAuthenticationBrowserInstructions =>
      'Only continue if you started this login. Verify the provider\'s website address before signing in. Sesori will return automatically when authorization finishes.';

  @override
  String get harnessAuthenticationPreparing => 'Preparing sign-in…';

  @override
  String get harnessAuthenticationPreparingDescription =>
      'The provider page will open after the bridge prepares this sign-in.';

  @override
  String get harnessAuthenticationOpening => 'Opening the secure provider page…';

  @override
  String get harnessAuthenticationWaitingForBrowser =>
      'Complete sign-in in the provider page. Sesori will return automatically.';

  @override
  String get harnessAuthenticationFinalizing => 'Finishing sign-in with the bridge…';

  @override
  String get harnessAuthenticationSucceeded => 'Sign-in completed successfully.';

  @override
  String get harnessAuthenticationCancelled => 'Sign-in was cancelled. No account was connected.';

  @override
  String get harnessAuthenticationRetry => 'Try again';

  @override
  String get harnessAuthenticationDone => 'Done';

  @override
  String get harnessAuthenticationClose => 'Close';

  @override
  String get harnessAuthenticationCodeLabel => 'One-time code';

  @override
  String get harnessAuthenticationCopyCode => 'Copy one-time code';

  @override
  String get harnessAuthenticationCodeCopied => 'Code copied';

  @override
  String get harnessAuthenticationWaiting => 'Waiting for authorization on the bridge…';

  @override
  String get harnessAuthenticationOpenBrowser => 'Open secure website';

  @override
  String get harnessAuthenticationCancel => 'Cancel login';

  @override
  String get harnessAuthenticationCancelling => 'Cancelling…';

  @override
  String get harnessAuthenticationCancellingUncertain =>
      'Cancellation was sent, but the response was lost. Waiting for the bridge to confirm…';

  @override
  String get harnessAuthenticationFailedTitle => 'Harness login failed';

  @override
  String get harnessAuthenticationDismissError => 'Dismiss login error';

  @override
  String get harnessAuthenticationNotFound => 'The harness is no longer registered on this bridge.';

  @override
  String get harnessAuthenticationUnsupported => 'Update the connected bridge to log in from this device.';

  @override
  String get harnessAuthenticationUpdateRequired => 'Update Sesori to continue this harness login.';

  @override
  String get harnessAuthenticationConflict =>
      'The harness is busy with another management action. Refresh before trying again.';

  @override
  String get harnessAuthenticationUncertain =>
      'The connection changed before the result could be confirmed. Refresh before trying again.';

  @override
  String get harnessAuthenticationInvalidChallenge =>
      'The bridge returned an invalid login website. Check the bridge logs for details.';

  @override
  String get harnessAuthenticationBrowserBusy => 'Finish the current sign-in first, then try again.';

  @override
  String get harnessAuthenticationBrowserFailed => 'The secure website could not be opened. Try again.';

  @override
  String get harnessAuthenticationRequestFailed => 'Check your connection and try again.';

  @override
  String harnessAuthenticationPastedCodeInstructions(String harnessName) {
    return 'Only continue if you started this login. Sesori will sign $harnessName on the connected computer into your account. Open the sign-in page, verify its address, approve access, then paste the code shown after approval.';
  }

  @override
  String get harnessAuthenticationOpenSignInPage => 'Open sign-in page';

  @override
  String get harnessAuthenticationPastedCodeLabel => 'Code from the sign-in page';

  @override
  String get harnessAuthenticationSubmitCode => 'Submit code';

  @override
  String get harnessAuthenticationPastedCodeInvalid => 'Paste the complete code shown after approval, without spaces.';

  @override
  String get harnessAuthenticationPastedCodeNotConfirmed => 'The code could not be confirmed. Submit it again.';

  @override
  String get harnessesEmptyTitle => 'No harnesses registered';

  @override
  String get harnessesEmptyDescription => 'The connected bridge hasn\'t registered any coding harnesses.';

  @override
  String get harnessesLoading => 'Loading harnesses';

  @override
  String get harnessesUnsupportedTitle => 'Your bridge needs an update';

  @override
  String get harnessesUnsupportedDescription => 'Update the connected bridge to view and manage its harnesses.';

  @override
  String get harnessesLoadFailedTitle => 'Failed to load harnesses';

  @override
  String get harnessesLoadFailedDescription => 'Check your connection and try again.';

  @override
  String get harnessesRetry => 'Retry';

  @override
  String get harnessesRefreshFailedTitle => 'Could not refresh harnesses';

  @override
  String get harnessesRefreshFailedDescription => 'Showing the last information received from the bridge.';

  @override
  String get harnessesDismissRefreshError => 'Dismiss refresh error';

  @override
  String get harnessesNoIdleTimeout => 'No timeout';

  @override
  String harnessesIdleTimeoutMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get harnessesSetupNotInspected => 'Not inspected';

  @override
  String get harnessesSetupReady => 'Ready';

  @override
  String get harnessesSetupRuntimeMissing => 'Runtime missing';

  @override
  String get harnessesSetupAuthenticationRequired => 'Authentication required';

  @override
  String get harnessesSetupUnavailable => 'Unavailable';

  @override
  String get harnessesStatusDisabled => 'Disabled';

  @override
  String get harnessesStatusBlocked => 'Blocked';

  @override
  String get harnessesStatusDormant => 'Not running';

  @override
  String get harnessesStatusStarting => 'Starting';

  @override
  String get harnessesStatusActive => 'Active';

  @override
  String get harnessesStatusDegraded => 'Needs attention';

  @override
  String get harnessesStatusStopping => 'Stopping';

  @override
  String get harnessesStatusFailed => 'Failed';

  @override
  String get harnessesStatusUnknown => 'Unknown';

  @override
  String get harnessesWorkIdle => 'Idle';

  @override
  String get harnessesWorkBusy => 'Busy';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get desktopSettingsTheme => 'Theme';

  @override
  String get desktopSettingsTextSize => 'Text size';

  @override
  String get desktopSettingsTextSizeSmall => 'Small';

  @override
  String get desktopSettingsTextSizeDefault => 'Default';

  @override
  String get desktopSettingsTextSizeLarge => 'Large';

  @override
  String get desktopSettingsTextSizeLarger => 'Larger';

  @override
  String get settingsSectionAnalytics => 'Analytics';

  @override
  String get settingsBasicUsageAnalyticsTitle => 'Basic usage analytics';

  @override
  String get settingsBasicUsageAnalyticsDescription => 'Share basic feature usage, never your code or messages.';

  @override
  String get settingsBasicUsageAnalyticsLoading => 'Loading preference…';

  @override
  String get settingsBasicUsageAnalyticsSaving => 'Saving preference…';

  @override
  String get settingsBasicUsageAnalyticsLoadFailed => 'Analytics preference failed to load.';

  @override
  String get settingsBasicUsageAnalyticsSyncFailed => 'Couldn\'t sync preference.';

  @override
  String get settingsBasicUsageAnalyticsRetry => 'Retry preference sync';

  @override
  String get settingsBasicUsageAnalyticsSigningOut => 'Can\'t change this while signing out.';

  @override
  String get settingsBasicUsageAnalyticsLoadingNotice => 'Still loading this setting.';

  @override
  String get settingsBasicUsageAnalyticsSavingNotice => 'Saving your choice…';

  @override
  String get settingsBasicUsageAnalyticsLoadFailedNotice => 'This setting didn\'t load. Tap Retry.';

  @override
  String get settingsLogoutInProgress => 'Already signing out…';

  @override
  String get settingsAppearanceLight => 'Light';

  @override
  String get settingsAppearanceDark => 'Dark';

  @override
  String get settingsAppearanceSystem => 'System';

  @override
  String get settingsSectionPreferences => 'Preferences';

  @override
  String get settingsDefaultInputDescription => 'Choose how you default talk to Sesori.';

  @override
  String get settingsDefaultInputTitle => 'Default input';

  @override
  String get settingsDefaultInputVoice => 'Voice';

  @override
  String get settingsDefaultInputText => 'Text';

  @override
  String get settingsDefaultInputTextPreview => 'Ask Sesori';

  @override
  String get settingsSectionSupport => 'Support';

  @override
  String get settingsSupportEmail => 'Email';

  @override
  String get settingsSupportDiscord => 'Discord';

  @override
  String get settingsSupportX => 'DM on X';

  @override
  String get settingsSupportBookCall => 'Book a call with the CEO';

  @override
  String get founderCallTitle => 'Talk to the CEO';

  @override
  String get founderCallMessage => 'Got 15 minutes? Tell me what you need from Sesori.';

  @override
  String get founderCallBook => 'Book a call';

  @override
  String get founderCallNotNow => 'Not now';

  @override
  String get founderCallName => 'Alex';

  @override
  String get founderCallClose => 'Close invitation';

  @override
  String get settingsRateSesori => 'Rate Sesori';

  @override
  String get settingsRateSesoriSubtitle => 'Tell us how Sesori feels';

  @override
  String get feedbackRatingTitle => 'Are you enjoying Sesori?';

  @override
  String get feedbackLove => 'Yes, love it!';

  @override
  String get feedbackCouldBeBetter => 'Could be better';

  @override
  String get feedbackClose => 'Close feedback';

  @override
  String get feedbackReviewTitle => 'Thanks! Leave a review?';

  @override
  String get feedbackReviewBody => 'It takes a minute and helps other developers find Sesori.';

  @override
  String get feedbackLeaveReview => 'Leave a review';

  @override
  String get feedbackNotNow => 'Not now';

  @override
  String get feedbackPrivateTitle => 'What should we improve?';

  @override
  String get feedbackIssueHardToNavigate => 'Hard to navigate';

  @override
  String get feedbackIssueConnectionDrops => 'Connection drops';

  @override
  String get feedbackIssueNotificationsMissing => 'Notifications don’t arrive';

  @override
  String get feedbackIssueAppSlow => 'App feels slow';

  @override
  String get feedbackMessageHint => 'Example: Hard to navigate';

  @override
  String get feedbackRecipient => 'Sent privately to the Sesori team.';

  @override
  String get feedbackSend => 'Send feedback';

  @override
  String get feedbackSendFailed => 'Couldn’t send feedback. Your draft is still here.';

  @override
  String get feedbackRetry => 'Retry';

  @override
  String get feedbackCancel => 'Cancel';

  @override
  String get feedbackSent => 'Feedback sent. Thank you!';

  @override
  String feedbackCharactersLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count characters left',
      one: '1 character left',
    );
    return '$_temp0';
  }

  @override
  String get settingsSectionLegal => 'Legal';

  @override
  String get settingsLegalTerms => 'Terms of service';

  @override
  String get settingsLegalPrivacy => 'Privacy policy';

  @override
  String get legalDocumentRetry => 'Retry';

  @override
  String get settingsClose => 'Close settings';

  @override
  String get settingsAppName => 'Sesori';

  @override
  String settingsVersion(String version, String buildNumber) {
    return 'v$version ($buildNumber)';
  }

  @override
  String get notificationSectionAi => 'AI notifications';

  @override
  String get notificationSectionSystem => 'System';

  @override
  String get notificationPreferencesUnavailableTitle => 'Notification preferences unavailable';

  @override
  String get notificationPreferencesUnavailableDescription => 'Sign in to manage notification preferences.';

  @override
  String get notificationPreferencesLoadFailedTitle => 'Couldn\'t load notification preferences';

  @override
  String get notificationPreferencesLoadFailedDescription => 'Check your connection and try again.';

  @override
  String get notificationPreferencesRetry => 'Retry';

  @override
  String get notificationPreferenceUpdating => 'Updating notification preference';

  @override
  String get notificationCategoryAiInteraction => 'AI interactions';

  @override
  String get notificationCategoryAiInteractionDescription =>
      'Questions and permission requests from active AI sessions';

  @override
  String get notificationCategorySessionMessage => 'Session messages';

  @override
  String get notificationCategorySessionMessageDescription => 'New assistant messages from running sessions';

  @override
  String get notificationCategoryConnectionStatus => 'Connection status';

  @override
  String get notificationCategoryConnectionStatusDescription => 'Bridge online and offline status changes';

  @override
  String get notificationCategorySystemUpdate => 'System updates';

  @override
  String get sessionListTitle => 'Sessions';

  @override
  String get sessionListLoadingSemantics => 'Loading sessions';

  @override
  String get sessionListLoadingMoreSemantics => 'Loading more sessions';

  @override
  String get sessionListEmptyTitle => 'Start your first session';

  @override
  String get sessionListUntitled => 'Untitled session';

  @override
  String get sessionListUnknownDate => 'Unknown date';

  @override
  String get sessionListRefreshSuccess => 'Sessions updated';

  @override
  String get sessionListRefreshFailed => 'Could not refresh sessions';

  @override
  String get sessionListRetry => 'Retry';

  @override
  String get sessionListNewSession => 'New session';

  @override
  String get sessionDetailTitle => 'Session';

  @override
  String get sessionDetailLoadingSemantics => 'Loading session';

  @override
  String get sessionDetailEmpty => 'No messages yet';

  @override
  String get sessionDetailErrorTitle => 'Failed to load messages';

  @override
  String get sessionDetailAutomation => 'Automation';

  @override
  String get sessionDetailSesoriAutomation => 'Sesori Automation';

  @override
  String sesoriTalkWith(String names) {
    return 'Sesori talked with $names';
  }

  @override
  String get sesoriTalkWithAgent => 'Sesori talked with an agent';

  @override
  String sesoriTalkNamesPair(String first, String second) {
    return '$first and $second';
  }

  @override
  String sesoriTalkNamesList(String first, String rest) {
    return '$first, $rest';
  }

  @override
  String sesoriTalkMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String sesoriTalkOpenAgent(String name) {
    return '$name\'s messages';
  }

  @override
  String get sesoriTalkSesori => 'Sesori';

  @override
  String get sesoriTalkSending => 'Sending a message…';

  @override
  String get sesoriTalkSent => 'Sent a message';

  @override
  String get sesoriTalkNotSent => 'Couldn\'t send a message';

  @override
  String get sesoriNoticeCheckIn => 'Sesori checked in on its own';

  @override
  String sesoriNoticeDutyFired(String dutyName) {
    return 'Duty “$dutyName” ran';
  }

  @override
  String sesoriNoticeDutyFiredBody(String itemName, int subtaskCount) {
    String _temp0 = intl.Intl.pluralLogic(
      subtaskCount,
      locale: localeName,
      other: 'Added “$itemName” with $subtaskCount subtasks to the work list.',
      one: 'Added “$itemName” with 1 subtask to the work list.',
      zero: 'Added “$itemName” to the work list.',
    );
    return '$_temp0';
  }

  @override
  String sesoriNoticeReassignDuties(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sesori took over $count duties from before it was set up',
      one: 'Sesori took over 1 duty from before it was set up',
    );
    return '$_temp0';
  }

  @override
  String sesoriNoticeSkillLearned(String agentName) {
    return '$agentName learned a skill';
  }

  @override
  String sesoriNoticeSkillLearnedBody(String skillName, String agentName) {
    return '“$skillName”. $agentName only.';
  }

  @override
  String get sesoriNoticePagesAnswered => 'Your answers went to Sesori';

  @override
  String sesoriNoticeTodoQuestion(String title) {
    return 'You asked about “$title”';
  }

  @override
  String get sesoriNoticeDutyScriptFailing => 'A duty\'s script keeps failing';

  @override
  String get sesoriSkillShared => 'Sesori shared a skill with everyone';

  @override
  String sesoriSkillSharedBody(String skillName) {
    return '“$skillName”. It now applies to every agent.';
  }

  @override
  String get sesoriSkillShareUndo => 'Undo';

  @override
  String get sesoriSkillShareUndone => 'Undone: it no longer applies to every agent.';

  @override
  String get sesoriSkillShareUndoFailed => 'Couldn\'t undo. Try again.';

  @override
  String get sesoriSkillShareAlreadyUndone => 'Already undone: it no longer applies to every agent.';

  @override
  String get sesoriSkillShareGone => 'This skill no longer exists, so there is nothing to undo.';

  @override
  String sesoriHarnessSet(String harnessName) {
    return 'Sesori now runs on $harnessName';
  }

  @override
  String sesoriRestarted(String harnessName) {
    return 'Sesori restarted on $harnessName';
  }

  @override
  String get sessionDetailRetry => 'Retry';

  @override
  String get sessionDetailRecheck => 'Recheck';

  @override
  String get sessionDetailPromptHint => 'Ask anything...';

  @override
  String get sessionDetailHoldToTalk => 'Hold to talk';

  @override
  String get sessionDetailFollowUpHint => 'Follow up...';

  @override
  String get sessionDetailHoldToTalkMore => 'Hold to talk more';

  @override
  String get sessionDetailTypeMessage => 'Type a message';

  @override
  String get sessionDetailMoreActions => 'More actions';

  @override
  String get sessionDetailAttachImage => 'Attach image';

  @override
  String get sessionDetailAttachPhotosOrFiles => 'Attach photos or files';

  @override
  String get sessionDetailAttachFromPhotos => 'Photos';

  @override
  String get sessionDetailAttachFromFiles => 'Files';

  @override
  String get sessionDetailAttachFiles => 'Attach files';

  @override
  String get sessionDetailRemoveAttachment => 'Remove attachment';

  @override
  String get sessionDetailAttachedImage => 'Attached image';

  @override
  String sessionDetailAttachmentSizeBytes(int count) {
    return '$count bytes';
  }

  @override
  String get sessionDetailAttachmentPickFailed => 'Couldn\'t add the attachment.';

  @override
  String get sessionDetailAttachmentUnsupported => 'That image format isn\'t supported.';

  @override
  String get sessionDetailAttachmentBudgetExceeded => 'Attachments are limited to 50 MB per message.';

  @override
  String get sessionDetailAttachmentsNotWithCommands => 'Attachments can\'t be sent with slash commands.';

  @override
  String sessionDetailFilesNotTransferable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files weren\'t added. Only images can be sent to another computer for now.',
      one: 'A file wasn\'t added. Only images can be sent to another computer for now.',
    );
    return '$_temp0';
  }

  @override
  String sessionDetailFoldersNotTransferable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders weren\'t added. Folders can\'t be sent to another computer.',
      one: 'A folder wasn\'t added. Folders can\'t be sent to another computer.',
    );
    return '$_temp0';
  }

  @override
  String sessionDetailFilesUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files weren\'t added. They couldn\'t be read.',
      one: 'A file wasn\'t added. It couldn\'t be read.',
    );
    return '$_temp0';
  }

  @override
  String sessionDetailImagesNotAccepted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images weren\'t added. This agent doesn\'t accept images.',
      one: 'An image wasn\'t added. This agent doesn\'t accept images.',
    );
    return '$_temp0';
  }

  @override
  String sessionDetailAttachmentsOverBudget(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attachments weren\'t added. Attachments are limited to 50 MB per message.',
      one: 'An attachment wasn\'t added. Attachments are limited to 50 MB per message.',
    );
    return '$_temp0';
  }

  @override
  String get sessionDetailFinishRecordingBeforeAddingFiles => 'Finish recording before adding files';

  @override
  String get desktopDropNoComposer => 'Files can\'t be added here';

  @override
  String get desktopDropFilesHint => 'Drop files to add them to your prompt';

  @override
  String codeBlockOpenAll(int count) {
    return 'Open all $count lines';
  }

  @override
  String sessionDetailQueuedAttachmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attachments',
      one: '1 attachment',
    );
    return '$_temp0';
  }

  @override
  String get sessionDetailExpandEditor => 'Expand editor';

  @override
  String get sessionDetailEditorTitle => 'Message';

  @override
  String get sessionDetailCommandArgumentsHint => 'Optional arguments';

  @override
  String get sessionDetailCommandPickerTitle => 'Slash commands';

  @override
  String get sessionDetailCommandSearch => 'Search commands';

  @override
  String get sessionDetailNoCommands => 'No slash commands are available for this project.';

  @override
  String get sessionDetailSend => 'Send';

  @override
  String get sessionDetailAbort => 'Stop';

  @override
  String get sessionDetailStopNotAcceptedTitle => 'Session not stopped';

  @override
  String get sessionDetailStopNotAcceptedBackgroundMessage =>
      'Sesori couldn’t verify whether background work finished, so it didn’t stop this session. Restart the harness, then try again.';

  @override
  String get sessionDetailStopNotAcceptedGenericMessage =>
      'Sesori couldn’t safely stop this session. Restart the harness, then try again.';

  @override
  String get sessionDetailStopNotAcceptedSubAgentMessage =>
      'Stop the parent session; this harness cannot stop sub-agents individually.';

  @override
  String get sessionDetailStopScopeTitle => 'Sub-agents are running';

  @override
  String sessionDetailStopScopeMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The main agent and $count sub-agents are still working.',
      one: 'The main agent and 1 sub-agent are still working.',
    );
    return '$_temp0';
  }

  @override
  String sessionDetailStopScopeMessageMainIdle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The main agent is done, but $count sub-agents are still working. Stop them?',
      one: 'The main agent is done, but 1 sub-agent is still working. Stop it?',
    );
    return '$_temp0';
  }

  @override
  String sessionDetailStopSubAgentsOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stop $count sub-agents',
      one: 'Stop 1 sub-agent',
    );
    return '$_temp0';
  }

  @override
  String get sessionDetailStopMainAgentOnly => 'Stop main agent only';

  @override
  String sessionDetailStopAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stop main agent and $count sub-agents',
      one: 'Stop main agent and 1 sub-agent',
    );
    return '$_temp0';
  }

  @override
  String get sessionDetailThinking => 'Thinking...';

  @override
  String get sessionDetailWorking => 'Working…';

  @override
  String get sessionDetailThought => 'Thought';

  @override
  String get sessionDetailToolUnknown => 'Tool';

  @override
  String get filePreviewClose => 'Close preview';

  @override
  String get filePreviewShowSource => 'Show source';

  @override
  String get filePreviewShowFormatted => 'Show formatted';

  @override
  String get filePreviewMissing => 'File not found';

  @override
  String get filePreviewTooLarge => 'File too large to preview';

  @override
  String get filePreviewUnsupported => 'This file can’t be previewed';

  @override
  String get filePreviewDenied => 'The bridge isn’t allowed to read this file';

  @override
  String get filePreviewBridgeTooOld => 'Update the bridge to preview files';

  @override
  String get filePreviewFailed => 'Couldn’t load this file';

  @override
  String get sessionDetailImageOpen => 'Open image';

  @override
  String get sessionDetailImageClose => 'Close image';

  @override
  String get sessionDetailImageShare => 'Share image';

  @override
  String get sessionDetailImageCopy => 'Copy image';

  @override
  String get sessionDetailImageSave => 'Save image';

  @override
  String get sessionDetailImageOpenOriginal => 'Open original';

  @override
  String get sessionDetailImageOriginalLoadFailed => 'Couldn’t load the original image.';

  @override
  String get sessionDetailRetryOriginal => 'Retry original';

  @override
  String get sessionDetailImageSaved => 'Image saved';

  @override
  String get sessionDetailImageSaveFailed => 'Couldn’t save image';

  @override
  String get sessionDetailImageShareFailed => 'Couldn’t share image';

  @override
  String get sessionDetailImageCopied => 'Image copied to clipboard';

  @override
  String get sessionDetailImageCopyFailed => 'Couldn’t copy image';

  @override
  String get sessionDetailImageSaveAccessDenied => 'Permission denied while saving this image';

  @override
  String get sessionDetailToolPending => 'Pending';

  @override
  String get sessionDetailToolRunning => 'Running';

  @override
  String get sessionDetailToolError => 'Failed';

  @override
  String get sessionDetailToolCancelled => 'Cancelled';

  @override
  String get sessionDetailShell => 'Shell';

  @override
  String get sessionDetailCommandRan => 'Ran';

  @override
  String get sessionDetailToolOutputLoading => 'Loading output';

  @override
  String get sessionDetailToolOutputFailed => 'Could not load the output.';

  @override
  String get sessionDetailToolOutputRetry => 'Retry';

  @override
  String get sessionDetailFollowOutput => 'Follow';

  @override
  String transcriptSummarySteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String transcriptTurnSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String transcriptTurnMinutes(int minutes, String seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String transcriptTurnHours(int hours, String minutes, String seconds) {
    return '${hours}h ${minutes}m ${seconds}s';
  }

  @override
  String transcriptBackgroundCommandsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commands running in the background',
      one: '1 command running in the background',
    );
    return '$_temp0';
  }

  @override
  String get transcriptBackgroundCommandsStop => 'Stop';

  @override
  String sessionBackgroundCommandStopFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Could not stop $count commands',
      one: 'Could not stop the command',
    );
    return '$_temp0';
  }

  @override
  String sessionBackgroundCommandStopFailedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They may still be running. Reconnect and try again.',
      one: 'It may still be running. Reconnect and try again.',
    );
    return '$_temp0';
  }

  @override
  String transcriptSubAgentsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-agents running in the background',
      one: '1 sub-agent running in the background',
    );
    return '$_temp0';
  }

  @override
  String get transcriptSubAgentsKeepChatting => 'You can keep chatting meanwhile.';

  @override
  String get transcriptStickyPromptJumpHint => 'Jump to this prompt';

  @override
  String get transcriptStickyPromptAttachment => 'Attachment';

  @override
  String get transcriptPrompts => 'Prompts';

  @override
  String get transcriptPromptsSearchHint => 'Search prompts';

  @override
  String transcriptPromptsMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches in the prompts loaded so far',
      one: '1 match in the prompts loaded so far',
      zero: 'No matches in the prompts loaded so far',
    );
    return '$_temp0';
  }

  @override
  String get transcriptPromptsLoadEarlier => 'Load earlier prompts';

  @override
  String get transcriptPromptsClose => 'Close prompts';

  @override
  String transcriptPromptsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prompts loaded',
      one: '1 prompt loaded',
    );
    return '$_temp0';
  }

  @override
  String transcriptPromptsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prompts',
      one: '1 prompt',
    );
    return '$_temp0';
  }

  @override
  String get transcriptPromptsOpenFailed => 'Couldn\'t open this prompt. Check your connection and try again.';

  @override
  String get transcriptPromptsGone => 'This prompt is no longer in the session';

  @override
  String transcriptHandoffWriting(String target) {
    return 'Writing a summary for $target…';
  }

  @override
  String transcriptHandoffSent(String target) {
    return 'Merged into $target';
  }

  @override
  String transcriptHandoffNotSent(String target) {
    return 'Couldn\'t merge into $target';
  }

  @override
  String get transcriptHandoffOpen => 'Open';

  @override
  String get transcriptHandoffAnotherSession => 'another session';

  @override
  String get transcriptHandoffSummaryTitle => 'Handoff summary';

  @override
  String transcriptHandoffFrom(String source) {
    return 'From $source';
  }

  @override
  String get transcriptHandoffShowAll => 'Show all';

  @override
  String get transcriptHandoffSessionUnavailable => 'Couldn\'t open that session';

  @override
  String get transcriptPromptsRefreshed => 'The session just refreshed. Tap the prompt again.';

  @override
  String get transcriptPromptsLoading => 'Loading';

  @override
  String transcriptPromptsAllMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
      zero: 'No matches',
    );
    return '$_temp0';
  }

  @override
  String get transcriptPromptsSearchingEarlier => 'Searching earlier prompts…';

  @override
  String get transcriptPromptsSearchEarlierFailed => 'Couldn\'t search earlier prompts';

  @override
  String get transcriptPromptsSearchRetry => 'Retry';

  @override
  String get transcriptPromptsNoDate => 'No date';

  @override
  String transcriptPromptsFollowUp(String prompt) {
    return 'Follow-up: $prompt';
  }

  @override
  String get transcriptPromptsEmpty => 'No prompts in this session yet';

  @override
  String get sessionDetailJumpToLatest => 'Jump to latest';

  @override
  String get questionModalTitle => 'Question';

  @override
  String get questionModalDecline => 'Decline';

  @override
  String get questionModalDeclineAll => 'Decline all';

  @override
  String get questionModalDeclineQuestion => 'Decline this question';

  @override
  String get questionModalDeclineQuestionHint => 'The assistant will see it as unanswered.';

  @override
  String get questionModalQuestionDeclined => 'Question declined';

  @override
  String get questionModalQuestionDeclinedHint => 'Choose an answer to undo.';

  @override
  String get questionModalDeclineAllTitle => 'Decline all questions?';

  @override
  String get questionModalDeclineAllMessage =>
      'None of your draft answers will be sent. Your coding session will remain active.';

  @override
  String get questionModalKeepAnswering => 'Keep answering';

  @override
  String get questionModalCustomHint => 'Type your own answer';

  @override
  String get questionModalOther => 'Other';

  @override
  String get questionModalCustomEmpty => 'Type your answer, or choose an option.';

  @override
  String get questionModalChooseAnswer => 'Choose an answer to submit.';

  @override
  String get questionModalSubmit => 'Submit answers';

  @override
  String get questionModalNext => 'Next';

  @override
  String get questionModalResolveAll => 'Answer or decline every question to submit.';

  @override
  String get questionModalResolveAllCompact => 'Answer or decline all';

  @override
  String get questionModalStatusUnanswered => 'unanswered';

  @override
  String get questionModalStatusAnswered => 'answered';

  @override
  String get questionModalStatusDeclined => 'declined';

  @override
  String questionModalStepIndicator(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String questionModalStepSemantics(int current, int total, String status) {
    return 'Question $current of $total, $status';
  }

  @override
  String get questionBannerSingle => '1 pending question';

  @override
  String questionBannerMultiple(int count) {
    return '$count pending questions';
  }

  @override
  String get sessionDetailSubtaskUnnamed => 'Background task';

  @override
  String get sessionDetailQueuedMessage => 'Queued';

  @override
  String get sessionDetailQueuedCommand => 'Queued command';

  @override
  String get sessionDetailUnavailableCommand => 'Command unavailable';

  @override
  String get sessionDetailQueueCancellationFailed =>
      'Cancellation was not confirmed. The message may already have been sent.';

  @override
  String get sessionDetailSendingMessage => 'Sending';

  @override
  String sessionDetailSendingToHarness(String harnessName) {
    return 'Sending to $harnessName…';
  }

  @override
  String get sessionDetailSendFailed => 'Couldn’t send';

  @override
  String get sessionDetailSendFailedOptionsChanged =>
      'An option this message uses is no longer available. Remove it and send it again.';

  @override
  String get sessionDetailSendFailedModelUnavailable =>
      'This model isn’t available on this harness. Pick another model, then retry.';

  @override
  String get sessionDetailSendFailedSessionOpenElsewhere =>
      'This session is open in another app on your computer, so Sesori can’t write to it. Quit that app, then retry.';

  @override
  String sessionDetailSendFailedSessionOpenInHarness(String harnessName) {
    return 'This session is open in another $harnessName app on your computer, so Sesori can’t write to it. Quit that app, then retry.';
  }

  @override
  String get sessionDetailPromptOptionsUpdated => 'Prompt options changed. Updated settings and retrying your message.';

  @override
  String get sessionDetailPromptOptionsRecoveryFailed =>
      'Couldn’t apply updated prompt options. Your message remains queued.';

  @override
  String get sessionDetailAuthenticationRequired => 'Provider login required';

  @override
  String get sessionDetailCommandUnavailable =>
      'That command is no longer available. Remove it from the queue to continue.';

  @override
  String get sessionDetailCancelQueued => 'Cancel';

  @override
  String get sessionDetailRemoveQueued => 'Remove';

  @override
  String get sessionDetailPickerAgent => 'Agent';

  @override
  String get sessionDetailPickerVariant => 'Variant';

  @override
  String get sessionDetailFastMode => 'Fast mode';

  @override
  String get sessionDetailYoloChip => 'YOLO';

  @override
  String get sessionApprovalAsk => 'Ask for approval';

  @override
  String get sessionApprovalYolo => 'Approve everything (YOLO)';

  @override
  String sessionApprovalDefaultOption(String option) {
    return '$option (default)';
  }

  @override
  String get sessionApprovalUpdateFailed => 'Could not change approval for this session. Try again.';

  @override
  String get sessionEditsAutoAccepted => 'Accepting edits';

  @override
  String get sessionEditsAutoAcceptedTurnOff => 'Turn off';

  @override
  String get sessionStopAcceptingEditsFailed => 'Could not turn off accepting edits. Try again.';

  @override
  String get sessionDetailYoloTitle => 'YOLO mode is on';

  @override
  String get sessionDetailYoloOpenSettings => 'Open Settings';

  @override
  String get sessionDetailFastModeConfirmTitle => 'Switch speed?';

  @override
  String get sessionDetailFastModeConfirmEnableBody =>
      'Switching speed drops the prompt cache, so the next message re-reads the whole conversation. Fast mode also uses more of your usage.';

  @override
  String get sessionDetailFastModeConfirmDisableBody =>
      'Switching speed drops the prompt cache, so the next message re-reads the whole conversation.';

  @override
  String get sessionDetailFastModeConfirmAction => 'Switch';

  @override
  String get sessionDetailFastModeCancel => 'Cancel';

  @override
  String get sessionDetailFastModeUnavailableTitle => 'Fast mode is unavailable';

  @override
  String get sessionDetailFastModeUnavailableExtraUsageDisabled =>
      'Turn on extra usage for your account to use fast mode.';

  @override
  String get sessionDetailFastModeUnavailableNotOnPlan => 'Your plan doesn\'t include fast mode.';

  @override
  String get sessionDetailFastModeUnavailableDisabledByOrganization => 'Your organization has turned off fast mode.';

  @override
  String get sessionDetailFastModeUnavailableUnknown => 'Fast mode can\'t be used with this account right now.';

  @override
  String orbitsPickerFastModeNotOffered(String model) {
    return '$model has no fast mode.';
  }

  @override
  String get orbitsPickerFastToggle => 'Fast';

  @override
  String get orbitsPickerNoEffort => 'no effort setting';

  @override
  String get modelPickerNoEffort => 'No effort setting';

  @override
  String modelPickerLevel(String level) {
    return '$level effort';
  }

  @override
  String orbitsPickerAllModels(int count) {
    return 'All $count models';
  }

  @override
  String orbitsPickerLevel(String model, String level) {
    return '$model, $level effort';
  }

  @override
  String orbitsPickerLevelOff(String model) {
    return '$model, effort off';
  }

  @override
  String get sessionDetailModelSearch => 'Search models...';

  @override
  String get subAgentsTitle => 'Sub-agents';

  @override
  String subAgentsSummary(int count, int running) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-agents',
      one: '1 sub-agent',
    );
    return '$_temp0, $running working';
  }

  @override
  String get backgroundTaskStatusIdle => 'Idle';

  @override
  String get backgroundTaskStatusBusy => 'Running';

  @override
  String get backgroundTaskStatusRetry => 'Retrying';

  @override
  String get sessionListEmptyArchived => 'No archived sessions';

  @override
  String get sessionListArchive => 'Archive';

  @override
  String get sessionListPastRuns => 'Past runs';

  @override
  String get sessionListMarkRead => 'Mark as read';

  @override
  String get sessionListMarkUnread => 'Mark as unread';

  @override
  String get sessionListDelete => 'Delete';

  @override
  String get sessionListArchived => 'Session archived';

  @override
  String get sessionListArchiveUndo => 'Undo';

  @override
  String get sessionListArchiveRunningTitle => 'Archive a running session?';

  @override
  String sessionListArchiveRunningMessage(String title) {
    return '“$title” is still running. Archiving stops it and makes it permanently read-only.';
  }

  @override
  String get sessionListArchivePinnedTitle => 'Archive a pinned session?';

  @override
  String sessionListArchivePinnedMessage(String title) {
    return '“$title” is pinned. Archiving removes it from your lists for good and drops the pin.';
  }

  @override
  String get sessionListArchivePinnedRunningNotice => 'It is still running, and archiving stops it.';

  @override
  String get sessionListPinned => 'Pinned';

  @override
  String get sessionListPin => 'Pin';

  @override
  String get sessionListUnpin => 'Unpin';

  @override
  String get sessionListPinUnsupported => 'Update this computer to pin sessions';

  @override
  String get sessionListPinFailed => 'Failed to pin session';

  @override
  String get sessionListUnpinFailed => 'Failed to unpin session';

  @override
  String get sessionListPinMoveFailed => 'Couldn\'t save the pinned order';

  @override
  String get sessionListPinnedEdit => 'Edit';

  @override
  String get sessionListPinnedEditDone => 'Done';

  @override
  String get sessionListSendToSession => 'Merge into…';

  @override
  String get sendSessionTitle => 'Merge into another session';

  @override
  String get sendSessionTo => 'Into';

  @override
  String get sendSessionChooseTarget => 'Choose a session';

  @override
  String get sendSessionArchiveAfter => 'Archive this session after merging';

  @override
  String get sendSessionSend => 'Merge';

  @override
  String get sessionPickerTitle => 'Choose a session';

  @override
  String get sessionPickerSearchHint => 'Search sessions';

  @override
  String get sessionPickerNoMatches => 'No sessions match';

  @override
  String get sessionPickerRunning => 'Running';

  @override
  String get sessionPickerRunningStopsTurn => 'Running: merging stops its current turn';

  @override
  String sendSessionSourceBusy(String source) {
    return '“$source” is still working. Merge it when it finishes.';
  }

  @override
  String get sendSessionStop => 'Stop';

  @override
  String sendSessionStopFailed(String source) {
    return 'Couldn\'t stop “$source”';
  }

  @override
  String sendSessionSending(String source, String target) {
    return 'Merging into “$target”. “$source” is writing a summary first.';
  }

  @override
  String sendSessionSent(String target) {
    return 'Merged into “$target”';
  }

  @override
  String sendSessionSentArchived(String target, String source) {
    return 'Merged into “$target”. Archived “$source”.';
  }

  @override
  String get sendSessionOpen => 'Open';

  @override
  String get sendSessionUnsupported => 'Update Sesori on this computer to merge sessions.';

  @override
  String sendSessionUnconfirmed(String target) {
    return 'Couldn\'t confirm the merge. Check “$target”.';
  }

  @override
  String sendSessionFailed(String source) {
    return 'Couldn\'t merge “$source”';
  }

  @override
  String get sendSessionFailedSameSession => 'Couldn\'t merge: a session can\'t be merged into itself.';

  @override
  String sendSessionFailedSourceArchived(String source) {
    return 'Couldn\'t merge: “$source” is archived.';
  }

  @override
  String sendSessionFailedTargetArchived(String target) {
    return 'Couldn\'t merge: “$target” is archived.';
  }

  @override
  String sendSessionFailedSourceNotRoot(String source) {
    return 'Couldn\'t merge: “$source” is a sub-agent\'s session.';
  }

  @override
  String sendSessionFailedSourceBusy(String source) {
    return 'Couldn\'t merge: “$source” is still working.';
  }

  @override
  String sendSessionFailedSourceAwaitingInput(String source) {
    return 'Couldn\'t merge: “$source” is waiting for your answer.';
  }

  @override
  String sendSessionFailedSourceUnavailable(String source) {
    return 'Couldn\'t merge: “$source” didn\'t respond.';
  }

  @override
  String sendSessionFailedSourceOptionsUnavailable(String source) {
    return 'Couldn\'t merge: “$source” uses a model or setting that\'s no longer available. Send it a message with another model, then try again.';
  }

  @override
  String sendSessionFailedSourceEmpty(String source) {
    return 'Couldn\'t merge: “$source” has nothing to merge yet.';
  }

  @override
  String get sendSessionFailedSummaryStopped => 'Couldn\'t merge: the summary was stopped.';

  @override
  String get sendSessionFailedSummaryFailed => 'Couldn\'t merge: the summary failed.';

  @override
  String get sendSessionFailedSummaryTimedOut => 'Couldn\'t merge: the summary took too long.';

  @override
  String get sendSessionFailedSummaryMissing => 'Couldn\'t merge: the summary came back empty.';

  @override
  String sendSessionFailedTranscriptUnavailable(String source) {
    return 'Couldn\'t merge: “$source”\'s conversation couldn\'t be read.';
  }

  @override
  String sendSessionFailedTargetRefused(String target) {
    return 'Couldn\'t merge: “$target” didn\'t accept it.';
  }

  @override
  String sendSessionFailedTargetRefusedReason(String reason) {
    return 'Couldn\'t merge: $reason';
  }

  @override
  String sendSessionFailedTargetOptionsUnavailable(String target) {
    return 'Couldn\'t merge: “$target” uses a model or setting that\'s no longer available. Send it a message with another model, then try again.';
  }

  @override
  String get sessionListDeletePinnedNotice => 'It is pinned.';

  @override
  String get sessionListArchiveRefusedTitle => 'The worktree can’t be deleted safely';

  @override
  String get sessionListCleanupDeleteAnyway => 'Delete anyway';

  @override
  String get sessionListCleanupWorktreeKept => 'Another session is still using the worktree, so it was left in place.';

  @override
  String sessionListDeleteNamedTitle(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get sessionListDeleteWorktreeNotice => 'Its worktree will be deleted too. The branch is kept.';

  @override
  String get sessionListDeleteFolderNotice =>
      'Its folder and every file in it will be deleted too, unless a fork of it still uses the folder.';

  @override
  String get sessionListDeleted => 'Session deleted';

  @override
  String get sessionListDeleteConfirmTitle => 'Delete session?';

  @override
  String get sessionListDeleteConfirmMessage =>
      'This will permanently remove the session and all its messages. This cannot be undone.';

  @override
  String get sessionListDeleteConfirmAction => 'Delete';

  @override
  String get sessionListDeleteConfirmCancel => 'Cancel';

  @override
  String get loginTitle => 'Welcome to';

  @override
  String get loginSubtitle => 'Sesori';

  @override
  String get loginAgreementText =>
      'By signing in, you accept our [Terms of Use](https://sesori.com/terms) and [Privacy Policy](https://sesori.com/privacy).';

  @override
  String get loginWithGithub => 'Sign in with GitHub';

  @override
  String get appleIdTokenMissing => 'Apple Sign-In failed. Please try again.';

  @override
  String get loginWithApple => 'Sign in with Apple';

  @override
  String get loginWithGoogle => 'Sign in with Google';

  @override
  String get signInWithEmail => 'Sign in with email';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get emailRequired => 'Email is required';

  @override
  String get emailInvalid => 'Please enter a valid email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordRequired => 'Password is required';

  @override
  String get passwordShow => 'Show password';

  @override
  String get passwordHide => 'Hide password';

  @override
  String get signIn => 'Sign in';

  @override
  String get loginAuthenticationFailedTitle => 'Authentication failed';

  @override
  String get loginError => 'Sign in failed. Please try again.';

  @override
  String get loginAuthenticating => 'Signing in...';

  @override
  String get loginPolling => 'Confirm the sign-in in your browser to continue.';

  @override
  String get loginTimeout => 'Authorization timed out. Please try again.';

  @override
  String get loginBrowserOpenFailed => 'Could not open browser';

  @override
  String get loginDeclined => 'Sign-in was declined. The browser page did not confirm this sign-in.';

  @override
  String get loginCancel => 'Cancel';

  @override
  String get loginOtherWaysToSignIn => 'Other ways to sign in';

  @override
  String get desktopLoginTagline => 'Watch and steer your coding sessions from your desk or your phone.';

  @override
  String get desktopLoginTitle => 'Sign in';

  @override
  String get desktopLoginSubtitle => 'Use the same account as on your phone.';

  @override
  String get desktopLoginContinueWithGithub => 'Continue with GitHub';

  @override
  String get desktopLoginContinueWithApple => 'Continue with Apple';

  @override
  String get desktopLoginContinueWithGoogle => 'Continue with Google';

  @override
  String get desktopLoginLastUsed => 'Last used';

  @override
  String get desktopLoginEmailSubtitle => 'For accounts created with an email and password.';

  @override
  String get desktopLoginWaitingTitle => 'Continue in your browser';

  @override
  String desktopLoginWaitingMessage(String provider, String device) {
    return 'We opened $provider sign-in in your browser. The page will ask you to confirm “$device”. Come back here when it is done.';
  }

  @override
  String desktopLoginExpiresIn(String time) {
    return 'The link expires in $time';
  }

  @override
  String get desktopLoginOpenAgain => 'Open again';

  @override
  String get desktopLoginCopyLink => 'Copy link';

  @override
  String get desktopLoginLinkCopied => 'Link copied to clipboard';

  @override
  String get desktopLoginCancelHandoff => 'Cancel and choose another way';

  @override
  String get desktopLoginBrowserFailedTitle => 'Couldn’t open your browser';

  @override
  String get desktopLoginBrowserFailedMessage =>
      'Copy the link, open it in any browser on this computer, and finish signing in there. We are still waiting.';

  @override
  String get desktopLoginTryAgain => 'Try again';

  @override
  String get desktopLoginExpiredTitle => 'The sign-in link expired';

  @override
  String get desktopLoginExpiredMessage =>
      'Nothing was confirmed in the browser within 5 minutes. Choose a way to sign in again.';

  @override
  String get desktopLoginDeclinedTitle => 'Sign-in was declined';

  @override
  String get desktopLoginDeclinedMessage =>
      'The browser page did not confirm this sign-in. Choose a way to sign in again.';

  @override
  String get sessionListRunning => 'Running';

  @override
  String get sessionListCreating => 'Creating…';

  @override
  String get sessionListLaunchingAlert => 'This session is still being created. You can open it once it\'s ready.';

  @override
  String sessionListResumes(String time) {
    return 'Resumes $time';
  }

  @override
  String sessionListResumesAtDescription(String time) {
    return 'Resumes at $time';
  }

  @override
  String get sessionListNewActivity => 'New activity';

  @override
  String get sessionListRunningRetrying => 'Running (retrying)';

  @override
  String get sessionListAwaitingInput => 'Awaiting input';

  @override
  String sessionListSending(String target) {
    return 'Merging into “$target”…';
  }

  @override
  String get sessionListWaiting => 'Waiting';

  @override
  String get sessionListInterrupted => 'Interrupted';

  @override
  String sessionListRecurringTaskRun(String name) {
    return 'Run of recurring task $name';
  }

  @override
  String sessionListScheduledTaskRun(String name) {
    return 'Run of scheduled task $name';
  }

  @override
  String sessionListArmedNext(String time) {
    return 'next $time';
  }

  @override
  String sessionListArmedAt(String time) {
    return 'at $time';
  }

  @override
  String sessionListArmedDescription(String name, String time) {
    return 'Wakes again for $name at $time';
  }

  @override
  String get sessionListScheduledRun => 'Scheduled run';

  @override
  String sessionListOnceTaskRun(String name) {
    return 'Run of one-time task $name';
  }

  @override
  String sessionListBackgroundTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count background tasks',
      one: '1 background task',
    );
    return '$_temp0';
  }

  @override
  String get voiceRecord => 'Record voice';

  @override
  String get voiceCancelTranscription => 'Cancel transcription';

  @override
  String get voiceCancelRecording => 'Cancel recording';

  @override
  String get voiceReleaseToSend => 'Release to send · slide up to cancel';

  @override
  String get voiceReleaseToEdit => 'Release to edit';

  @override
  String get voicePutWordsInBox => 'Put the words in the box';

  @override
  String get voiceListening => 'Listening';

  @override
  String get voiceEditBeforeSending => 'Edit before sending';

  @override
  String get voiceReleaseToCancel => 'Release to cancel';

  @override
  String get voiceTranscribing => 'Transcribing...';

  @override
  String get voiceFinishing => 'Finishing...';

  @override
  String get voiceDictationCutOff => 'Dictation was cut off. Check your words before sending.';

  @override
  String get voiceDictationLimitReached => 'Dictation limit reached';

  @override
  String get voiceSavedNotice => 'Couldn\'t transcribe. Your recording is saved.';

  @override
  String get voiceRecordingSaved => 'Recording saved';

  @override
  String get voiceRetry => 'Retry';

  @override
  String get voiceDiscard => 'Discard';

  @override
  String get voiceErrorPermission => 'Microphone permission is required for voice input';

  @override
  String get voiceErrorRecording => 'Recording failed. Please try again.';

  @override
  String get voiceErrorTranscription => 'Transcription failed. Record again or type instead.';

  @override
  String get voiceErrorSavedRecordingMissing =>
      'The saved recording is no longer available. Record again or type instead.';

  @override
  String get voiceErrorNotAuthenticated => 'Sign in to use voice input';

  @override
  String get voiceRecordingLimitReached => 'Recording limit reached (15 minutes)';

  @override
  String get addProject => 'Add project';

  @override
  String addFolderAsProject(String folder) {
    return 'Add $folder';
  }

  @override
  String get createNewFolder => 'Create new folder';

  @override
  String get newFolderTitle => 'New folder';

  @override
  String get newFolderHint => 'Folder name';

  @override
  String get newFolderCreate => 'Create';

  @override
  String get newFolderExists => 'A file or folder with that name already exists here';

  @override
  String get newFolderFailed => 'Could not create the folder';

  @override
  String get newFolderUnsupported => 'Update Sesori Bridge on your computer to create folders from here.';

  @override
  String get folderBrowserNoFolders => 'No folders here';

  @override
  String get folderBrowserNoFoldersDetail => 'Only folders are listed, so any files in it stay hidden.';

  @override
  String get folderPickerHome => 'Home';

  @override
  String get folderPickerRoot => 'Root';

  @override
  String get folderBrowserParentFolder => 'Parent folder';

  @override
  String get fetchDirectoryFailed => 'Could not load directory contents';

  @override
  String get fetchDirectoryRetry => 'Retry';

  @override
  String get gitRepoBadge => 'Git';

  @override
  String get projectHidden => 'Project hidden';

  @override
  String get projectHideFailed => 'Failed to hide project';

  @override
  String get hideProject => 'Hide project';

  @override
  String get hide => 'Hide';

  @override
  String get projectDiscovered => 'Project discovered';

  @override
  String get addProjectEnableGitTitle => 'Enable Git tracking?';

  @override
  String get addProjectEnableGitBody =>
      'Sesori will commit all non-ignored files to enable history and parallel sessions with dedicated worktrees.';

  @override
  String get addProjectContinueWithoutGit => 'Continue without Git';

  @override
  String get addProjectEnableGit => 'Enable Git';

  @override
  String get addProjectGitSetupIncompleteTitle => 'Project opened, Git setup incomplete';

  @override
  String get addProjectGitSetupIncompleteBody =>
      'The folder is open and ready for sessions, but Sesori could not finish Git setup. Git files may have been created. Dedicated worktrees stay unavailable until the repository has an initial commit.';

  @override
  String get addProjectGitSetupIncompleteAcknowledge => 'I understand';

  @override
  String get projectDiscoverFailed => 'Failed to discover project';

  @override
  String get fetchDirectoryPermissionDenied =>
      'The bridge can\'t access this folder. On macOS, grant Full Disk Access to the process running the bridge (the Sesori app/helper or Terminal) in System Settings → Privacy & Security → Full Disk Access, then retry.';

  @override
  String get addProjectPermissionDenied =>
      'The bridge can\'t access that folder. Grant the process running the bridge (the Sesori app/helper or Terminal) Full Disk Access on your Mac, then try again.';

  @override
  String get filesystemAccessDegradedTitle => 'Limited folder access';

  @override
  String get filesystemAccessDegradedBody =>
      'The bridge can\'t read some folders. On macOS, grant Full Disk Access to the process running the bridge (the Sesori app/helper or Terminal) in System Settings → Privacy & Security.';

  @override
  String get questionReplyFailed => 'Failed to send answer. Please try again.';

  @override
  String get questionRejectFailed => 'Failed to reject question. Please try again.';

  @override
  String get permissionReplyFailed => 'Failed to send permission response. Please try again.';

  @override
  String get needsYouAnswer => 'Answer';

  @override
  String get needsYouReview => 'Review';

  @override
  String get permissionBannerSingle => '1 pending permission request';

  @override
  String permissionBannerMultiple(int count) {
    return '$count pending permission requests';
  }

  @override
  String get rename => 'Rename';

  @override
  String get renameSessionTitle => 'Rename session';

  @override
  String get renameProjectTitle => 'Rename project';

  @override
  String get renameSessionHint => 'Session title';

  @override
  String get renameProjectHint => 'Project name';

  @override
  String get renameSave => 'Save';

  @override
  String get renameSessionFailed => 'Failed to rename session';

  @override
  String get renameProjectFailed => 'Failed to rename project';

  @override
  String get newSessionDedicatedWorkspace => 'New worktree';

  @override
  String get newSessionCurrentCheckout => 'Current checkout';

  @override
  String get newSessionPluginChooserLabel => 'Coding tool';

  @override
  String get newSessionPluginDegraded => 'Needs attention';

  @override
  String get newSessionPluginUnavailable => 'Unavailable';

  @override
  String get newSessionPluginFailed => 'Failed';

  @override
  String newSessionPluginFailedWithReason(String reason) {
    return 'Failed · $reason';
  }

  @override
  String get newSessionHarnessSettings => 'Harness settings';

  @override
  String get newSessionNoHarnessTitle => 'No coding harness installed';

  @override
  String get newSessionNoHarnessDescription =>
      'The connected bridge has no coding harness it can run. Install one from Harness settings.';

  @override
  String get newSessionOptionsLoadingSemantics => 'Loading session options';

  @override
  String get newSessionOptionsRetry => 'Retry loading models';

  @override
  String get newSessionOptionsLoad => 'Load models';

  @override
  String newSessionAuthenticationRequiredTitle(String plugin) {
    return '$plugin login required';
  }

  @override
  String get newSessionProjectUnavailable =>
      'Couldn’t verify whether this project supports worktrees. Try again before creating the session.';

  @override
  String get sessionDetailArchivedNotice => 'This session is archived and read-only.';

  @override
  String get sessionDetailCannotContinueTitle => 'Can\'t continue this session';

  @override
  String get sessionDetailHarnessFallbackName => 'This harness';

  @override
  String sessionDetailHarnessDisabledReason(String harnessName) {
    return '$harnessName is disabled.';
  }

  @override
  String sessionDetailHarnessAuthenticationReason(String harnessName) {
    return 'Sign in to $harnessName to continue.';
  }

  @override
  String sessionDetailHarnessRuntimeMissingReason(String harnessName) {
    return '$harnessName is not installed or cannot be used.';
  }

  @override
  String sessionDetailHarnessUnavailableReason(String harnessName) {
    return '$harnessName is unavailable.';
  }

  @override
  String sessionDetailHarnessStoppingReason(String harnessName) {
    return '$harnessName is stopping.';
  }

  @override
  String sessionDetailHarnessNotInspectedReason(String harnessName) {
    return '$harnessName has not been checked yet.';
  }

  @override
  String sessionDetailHarnessUnknownReason(String harnessName) {
    return '$harnessName reported an unknown status.';
  }

  @override
  String get sessionDetailHarnessMissingReason => 'This session’s harness is not available on the connected bridge.';

  @override
  String get sessionDetailHarnessCheckFailedReason => 'Couldn’t check whether this session’s harness is available.';

  @override
  String get sessionDetailContentLoadFailedReason =>
      'The harness is available, but chat content or options could not be loaded. Reopen the chat to try again.';

  @override
  String get sessionDetailHarnessCheckingReason => 'Checking whether this session’s harness is available…';

  @override
  String get sessionDetailHarnessHistoryUnavailable =>
      'Chat history for this session still needs the harness. Enable it to load the transcript.';

  @override
  String get sessionDetailHarnessRefreshWarning =>
      'Harness status could not be refreshed. The last known status is shown.';

  @override
  String get sessionDetailOpenHarnessSettings => 'Open harness settings';

  @override
  String get sessionListArchiveConfirmAction => 'Archive';

  @override
  String get sessionListForceDeleteTitle => 'Force delete?';

  @override
  String get sessionListForceMessage => 'The following issues were found:';

  @override
  String get sessionListCleanupIssueUnstagedChanges => 'Worktree has unstaged changes';

  @override
  String get sessionListCleanupIssueSharedWorktree => 'Another active session uses this worktree';

  @override
  String get sessionListCleanupIssueCommitsOnNoBranch => 'Commits on no branch would be lost';

  @override
  String sessionListCleanupIssueBranchMismatch(String actual, String expected) {
    return 'Worktree is on branch \'$actual\' instead of expected \'$expected\'';
  }

  @override
  String get sessionListDeleteFailed => 'Failed to delete session';

  @override
  String get sessionListArchiveFailed => 'Failed to archive session';

  @override
  String get diffPermissionRequestTitle => 'Allow this action?';

  @override
  String get diffPermissionAlwaysAllowEllipsis => 'Always approve…';

  @override
  String get diffPermissionAlwaysBack => 'Back';

  @override
  String get desktopBridgeStoppedTitle => 'Bridge stopped';

  @override
  String get desktopUpdatesCheckNow => 'Check now';

  @override
  String get desktopSidebarOfflineHint => 'Sessions will return when the bridge is back.';

  @override
  String get desktopSidebarNoProjects => 'No projects yet';

  @override
  String get diffPermissionAlwaysTitle => 'Always approve this kind of request?';

  @override
  String get diffPermissionAlwaysConsequence => 'Future matching requests will run without asking.';

  @override
  String get diffPermissionAlwaysHint =>
      'What counts as matching depends on the harness, and Sesori can\'t show its exact rule. You can change it in the harness\'s own settings.';

  @override
  String diffPermissionAlwaysHintNamed(String harness) {
    return 'What counts as matching depends on $harness, and Sesori can\'t show its exact rule. You can change it in $harness\'s settings.';
  }

  @override
  String get diffPermissionReject => 'Don’t allow';

  @override
  String get diffPermissionOnce => 'Allow';

  @override
  String get diffPermissionAlwaysAllow => 'Always approve';

  @override
  String get newSessionLoadingMessage1 => 'Getting everything ready…';

  @override
  String get newSessionLoadingMessage2 => 'Connecting the pieces…';

  @override
  String get newSessionLoadingMessage3 => 'Almost ready…';

  @override
  String get newSessionCreationDuplicateWarning =>
      'Sesori couldn\'t confirm whether a session was created. It may still appear in the session list, and sending again may create a duplicate.';

  @override
  String get newSessionLaunchingInBackground => 'Your new session will appear in the list once it\'s launched';

  @override
  String newSessionFailedAfterLeaving(int count, String projects) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn\'t create $count new sessions in $projects',
      one: 'Couldn\'t create your new session in $projects',
    );
    return '$_temp0';
  }

  @override
  String newSessionFailedAfterLeavingUnnamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn\'t create $count new sessions',
      one: 'Couldn\'t create your new session',
    );
    return '$_temp0';
  }

  @override
  String get commandSourceCommand => 'Command';

  @override
  String get commandSourceMcp => 'MCP';

  @override
  String get commandSourceSkill => 'Skill';

  @override
  String get commandSourceCustom => 'Custom';

  @override
  String invocationCardRan(String name) {
    return 'You ran /$name';
  }

  @override
  String invocationCardSemantics(String source, String name) {
    String _temp0 = intl.Intl.selectLogic(
      source,
      {
        'command': 'You ran command $name',
        'skill': 'You ran skill $name',
        'mcp': 'You ran MCP prompt $name',
        'other': 'You ran $name',
      },
    );
    return '$_temp0';
  }

  @override
  String get timestampJustNow => 'just now';

  @override
  String timestampMinutesAgo(int minutes) {
    return '${minutes}m ago';
  }

  @override
  String timestampHoursAgo(int hours) {
    return '${hours}h ago';
  }

  @override
  String timestampDaysAgo(int days) {
    return '${days}d ago';
  }

  @override
  String get timestampCompactNow => 'now';

  @override
  String timestampCompactMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String timestampCompactHours(int hours) {
    return '${hours}h';
  }

  @override
  String timestampCompactDays(int days) {
    return '${days}d';
  }

  @override
  String get sessionDetailModelFallback => 'Model';

  @override
  String get sessionDetailAgentFallback => 'Agent';

  @override
  String get sessionDetailRetryLabel => 'Retry';

  @override
  String get sessionDetailContextCompacted => 'Context compacted';

  @override
  String get sessionDetailCompactionSummaryTitle => 'Compaction summary';

  @override
  String get sessionDetailCompactingContext => 'Compacting context';

  @override
  String get sessionDetailCompactionFailed => 'Compaction failed';

  @override
  String get sessionDetailCompactionNothingToCompact => 'nothing to compact yet';

  @override
  String get sessionDetailCompactionAlreadyCompacted => 'already compacted';

  @override
  String get sessionDetailCompactionCancelled => 'stopped';

  @override
  String get sessionDetailTurnStopped => 'Stopped';

  @override
  String get sessionDetailTurnInterrupted => 'Interrupted';

  @override
  String get sessionDetailTurnInterruptedReason => 'Sesori\'s bridge stopped during this turn';

  @override
  String get sessionDetailContinueInterruptedTurn => 'Continue';

  @override
  String get sessionDetailContinueEditOpen => 'Finish or cancel your edit first.';

  @override
  String get sessionDetailContinueSessionWorking => 'The agent is already working.';

  @override
  String get sessionDetailContinuePromptPending => 'Your message is already on its way.';

  @override
  String get sessionDetailContinueAlreadyContinued => 'This turn already continued.';

  @override
  String get sessionDetailCompactionTurnEnded => 'the turn ended first';

  @override
  String sessionDetailCompactionFreedTokens(String tokens) {
    return 'freed $tokens tokens';
  }

  @override
  String get sessionDetailCompactionAuto => 'auto';

  @override
  String get sessionDetailCopy => 'Copy';

  @override
  String get sessionDetailCopySelectedText => 'Copy selected text';

  @override
  String get sessionDetailSelectText => 'Select text';

  @override
  String get sessionDetailEditAndResend => 'Edit and resend';

  @override
  String get sessionDetailEditResend => 'Resend';

  @override
  String get sessionDetailEditBannerTitle => 'Editing your message';

  @override
  String get sessionDetailEditBannerStopping => 'Stopping the session…';

  @override
  String get sessionDetailEditBannerSending => 'Resending…';

  @override
  String get sessionDetailEditBannerBody => 'Resend replaces it and everything after it. Files stay as they are.';

  @override
  String get sessionDetailEditCancel => 'Cancel';

  @override
  String get sessionDetailEditUnavailableOk => 'OK';

  @override
  String get sessionDetailEditMidTurnTitle => 'This message can\'t be edited';

  @override
  String get sessionDetailEditMidTurnBody =>
      'It was sent while the agent was working, so it joined that turn. Edit the message that started the turn instead.';

  @override
  String get sessionDetailEditMidTurnForkBody =>
      'It was sent while the agent was working, so it joined that turn. Edit the message that started the turn instead, or fork from here to send it again in a new session.';

  @override
  String transcriptForkedFrom(String title) {
    return 'Forked from $title';
  }

  @override
  String get transcriptForkedFromUntitled => 'Forked from an untitled session';

  @override
  String get sessionDetailEditCommandTitle => 'Commands can\'t be edited';

  @override
  String get sessionDetailEditCommandBody =>
      'An edit resends text and attachments only, so it can\'t run a command, skill or MCP prompt again. Run it again from the composer instead.';

  @override
  String get sessionDetailEditBusyTitle => 'The agent is still working';

  @override
  String get sessionDetailEditBusyBody =>
      'Resending replaces this conversation from the edited message on, so the session has to stop first.';

  @override
  String get sessionDetailEditStopAndResend => 'Stop and resend';

  @override
  String get sessionDetailEditRefused => 'Couldn\'t edit this message';

  @override
  String get sessionDetailEditRefusedBody => 'The session didn\'t accept the edit. Nothing changed.';

  @override
  String get sessionDetailEditSendingLock => 'Your edit is on its way. You can type again in a moment.';

  @override
  String get sessionDetailEditOptionsChanged =>
      'The available models or agents changed. Check your selection and resend.';

  @override
  String get sessionDetailEditStopFailed => 'The session didn\'t stop, so the edit wasn\'t sent.';

  @override
  String get sessionDetailEditFailed => 'Couldn\'t confirm the edit. Resend to try again; it won\'t apply twice.';

  @override
  String sessionDetailEditBannerLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attachments couldn\'t be brought back',
      one: '1 attachment couldn\'t be brought back',
    );
    return '$_temp0';
  }

  @override
  String get sessionDetailForkFromHere => 'Fork from here';

  @override
  String get sessionListFork => 'Fork';

  @override
  String get sessionForkForking => 'Forking…';

  @override
  String get sessionForkNothingToFork => 'Nothing to fork yet';

  @override
  String get sessionForkNothingToForkBody => 'The session hasn\'t finished a reply yet.';

  @override
  String get sessionForkRefused => 'Couldn\'t fork this session';

  @override
  String get sessionForkRefusedBody => 'The session didn\'t accept the fork. Nothing changed.';

  @override
  String get sessionForkFailed => 'Couldn\'t confirm the fork. Check your session list before trying again.';

  @override
  String get sessionForkWorktreeMissingTitle => 'This session\'s worktree is gone';

  @override
  String get sessionForkWorktreeMissingBody =>
      'Its earlier work can\'t be restored. The fork can start in a new worktree from where this session began.';

  @override
  String get sessionForkWorktreeMissingCreate => 'Create new worktree';

  @override
  String get sessionForkCancel => 'Cancel';

  @override
  String get sessionDetailMessageCopied => 'Copied to clipboard';

  @override
  String get sessionSidebarCollapse => 'Collapse sidebar';

  @override
  String get sessionSidebarExpand => 'Expand sidebar';

  @override
  String get projectsOnboardingWhyLede => 'Your LLM of choice runs on your computer.';

  @override
  String get projectsOnboardingWhyBody =>
      'The Bridge securely connects it to Sesori on your phone. It comes with Sesori Desktop, or you can install it from the terminal.';

  @override
  String get projectsOnboardingWhySecureTitle => 'Secure access';

  @override
  String get projectsOnboardingWhySecureSubtitle => 'Your sessions are end-to-end encrypted.';

  @override
  String get projectsOnboardingWhyAnywhereTitle => 'Connect from anywhere';

  @override
  String get projectsOnboardingWhyAnywhereSubtitle => 'No shared Wi-Fi required.';

  @override
  String get projectsOnboardingWhyNotifiedTitle => 'Get notified';

  @override
  String get projectsOnboardingWhyNotifiedSubtitle => 'Know when a session needs you.';

  @override
  String get projectsOnboardingWhyFaqHeader => 'FAQs';

  @override
  String get projectsOnboardingWhyFaqDirectQuestion => 'Why can\'t the app connect directly?';

  @override
  String get projectsOnboardingWhyFaqDirectAnswer =>
      'Your AI assistant runs on your computer, not our servers. The Bridge is the secure link that lets your phone reach it from anywhere.';

  @override
  String get projectsOnboardingWhyFaqPcOnQuestion => 'Does my PC stay on?';

  @override
  String get projectsOnboardingWhyFaqPcOnAnswer =>
      'Your computer needs to be on and running Sesori for live sessions. You can start or stop it whenever you like.';

  @override
  String get projectsOnboardingWhyFaqReadQuestion => 'Can Sesori read my sessions?';

  @override
  String get projectsOnboardingWhyFaqReadAnswer =>
      'No. Everything between your phone and computer is end-to-end encrypted — the relay only passes along sealed data it can\'t read.';

  @override
  String catalogScanRunningTitle(int finished, int total) {
    return 'Scanning · $finished of $total finished';
  }

  @override
  String catalogScanPreparingOneDetail(String harness) {
    return 'Preparing $harness scan…';
  }

  @override
  String catalogScanStartingDetail(String harness) {
    return 'Starting $harness…';
  }

  @override
  String catalogScanReadingDetail(String harness) {
    return 'Reading $harness sessions…';
  }

  @override
  String catalogScanReadingCountDetail(String harness, int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions found',
      one: '1 session found',
    );
    return '$harness — $_temp0';
  }

  @override
  String catalogScanSavingDetail(String harness) {
    return 'Saving $harness scan results…';
  }

  @override
  String catalogScanWaitingTitle(String harness, int finished, int total) {
    return 'Waiting for $harness · $finished of $total finished';
  }

  @override
  String catalogScanWaitingDetail(String harness) {
    return '$harness must finish starting before scanning can continue. You can keep browsing.';
  }

  @override
  String get catalogScanCompleteTitle => 'Scan complete';

  @override
  String get catalogScanNothingNew => 'No new sessions';

  @override
  String catalogScanNewSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new sessions',
      one: '1 new session',
    );
    return '$_temp0';
  }

  @override
  String catalogScanNewProjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new projects',
      one: '1 new project',
    );
    return '$_temp0';
  }

  @override
  String catalogScanSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String catalogScanProjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return '$_temp0';
  }

  @override
  String catalogScanCountsJoined(String sessions, String projects) {
    return '$sessions in $projects';
  }

  @override
  String get catalogScanPartlyFailedTitle => 'Scanning finished';

  @override
  String catalogScanPartlyFailedDetail(int failed, int total) {
    return '$failed of $total harnesses could not be scanned';
  }

  @override
  String get catalogScanFailedTitle => 'Scan failed';

  @override
  String get catalogScanFailedDetail => 'Check bridge logs';

  @override
  String catalogScanImportFailedAlert(int count, String harnesses) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn\'t import from $count harnesses: $harnesses',
      one: 'Couldn\'t import from $harnesses',
    );
    return '$_temp0';
  }

  @override
  String get harnessManagementRefreshSetupDescription => 'Recheck installation, sign-in and runtime status.';

  @override
  String harnessManagementRestartDescription(String name) {
    return 'Restart $name. Active sessions need your confirmation.';
  }

  @override
  String get harnessManagementIdleTimeoutDescription =>
      'Stop this harness after the selected time without an active session.';

  @override
  String get harnessesNeedsAttention => 'Needs attention';

  @override
  String get harnessesNotInstalled => 'Not installed';

  @override
  String get harnessesStatusSetupSection => 'Status & setup';

  @override
  String get harnessesActionsSection => 'Actions';

  @override
  String get harnessesAutomationSection => 'Automation';

  @override
  String get harnessesStatusLabel => 'Status';

  @override
  String get harnessesVersionLabel => 'Version';

  @override
  String get harnessesActivityLabel => 'Activity';

  @override
  String get harnessesInstallingStatus => 'Installing';

  @override
  String harnessesInstallTitle(String name) {
    return 'Install $name';
  }

  @override
  String harnessesInstallingTitle(String name) {
    return 'Installing $name';
  }

  @override
  String get harnessesInstallDescription => 'Install this harness on your connected computer to use it in Sesori.';

  @override
  String get harnessesStartInstallation => 'Start installation';

  @override
  String get harnessesRestartInstallation => 'Restart installation';

  @override
  String get harnessesInstallationFailed => 'Installation failed';

  @override
  String get harnessesInstallationFailedDescription => 'Start the installation again when you’re ready.';

  @override
  String harnessesEnabledLabel(String name) {
    return '$name enabled';
  }

  @override
  String harnessesUpdatingLabel(String name) {
    return 'Updating $name';
  }

  @override
  String harnessesForceRestartTitle(String name) {
    return 'Restart $name?';
  }

  @override
  String harnessesForceRestartDescription(String name) {
    return '$name may be active in a session. Force restarting can interrupt active work.';
  }

  @override
  String get harnessesForceRestartAction => 'Force restart';

  @override
  String get harnessesStatusIdle => 'Idle';

  @override
  String get harnessesStatusRunning => 'Running';

  @override
  String get archivedSessionsTitle => 'Archived sessions';

  @override
  String get archivedSessionsClose => 'Close archived sessions';

  @override
  String get allSessionsFailed => 'Couldn’t load sessions';

  @override
  String get projectPickerAllProjects => 'All projects';

  @override
  String get projectPickerNoProject => 'No project';

  @override
  String get projectPickerChooseProject => 'Choose a project';

  @override
  String get archivedSessionsToday => 'Today';

  @override
  String get archivedSessionsYesterday => 'Yesterday';

  @override
  String get archivedSessionsThisWeek => 'This week';

  @override
  String get archivedSessionsLastWeek => 'Last week';

  @override
  String get archivedSessionsThisMonth => 'This month';

  @override
  String get sessionAutoContinuationMenu => 'Auto continuation';

  @override
  String get sessionAutoContinuationAfterQuotaResets => 'After quota resets';

  @override
  String get sessionAutoContinuationEnable => 'Enable auto continuation';

  @override
  String get sessionAutoContinuationDisable => 'Disable';

  @override
  String get sessionAutoContinuationOn => 'Auto continuation on';

  @override
  String get sessionAutoContinuationChip => 'Auto-continue';

  @override
  String get sessionAutoContinuationQuotaReached => 'Quota reached';

  @override
  String get sessionAutoContinuationOlderBridge => 'Update your bridge to use auto continuation.';

  @override
  String get sessionAutoContinuationUnavailable => 'Auto continuation is unavailable for this harness or provider.';

  @override
  String sessionAutoContinuationOffer(String time) {
    return 'Continue at $time and two minutes after each later quota reset. Keep your bridge running.';
  }

  @override
  String sessionAutoContinuationScheduled(String time) {
    return 'Continues at $time. Keep your bridge running.';
  }

  @override
  String get sessionAutoContinuationResetUnknown => 'Reset time unavailable. Auto continuation cannot be scheduled.';

  @override
  String get sessionAutoContinuationPausedWork =>
      'Paused while this session has active or queued work. Checks resume automatically.';

  @override
  String get sessionAutoContinuationPausedInput =>
      'Paused until you answer the pending question or permission request.';

  @override
  String get sessionAutoContinuationPausedUnavailable =>
      'Paused while the harness is unavailable. Checks resume automatically.';

  @override
  String get sessionAutoContinuationPausedUnknown =>
      'Paused because the session could not be checked. Checks resume automatically.';

  @override
  String get sessionAutoContinuationUnconfirmed =>
      'The last attempt could not be confirmed. It will not be sent again automatically.';

  @override
  String sessionAutoContinuationSubmitted(String time) {
    return 'Continuation sent at $time. Enabled for future quota resets.';
  }

  @override
  String get sessionAutoContinuationFailed =>
      'The continuation could not be sent. This attempt will not be retried automatically.';

  @override
  String get sessionAutoContinuationStatusUnknown => 'Status unavailable. A scheduled time cannot be confirmed.';

  @override
  String get sessionAutoContinuationUpdateFailed =>
      'Could not confirm the change. Reconnect and check auto continuation before trying again.';

  @override
  String sessionWakeUpChip(String time) {
    return 'Wakes $time';
  }

  @override
  String get sessionWakeUpsTitle => 'Wake-ups';

  @override
  String get sessionWakeUpCancel => 'Cancel';

  @override
  String get sessionWakeUpRepeats => 'Repeats';

  @override
  String get sessionWakeUpRunsCommand => 'Runs a command';

  @override
  String get sessionWakeUpCancelFailed => 'Could not cancel the wake-up. It may still run. Reconnect and try again.';

  @override
  String sessionPullRequestWatchesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pull requests',
      one: '1 pull request',
    );
    return '$_temp0';
  }

  @override
  String get sessionPullRequestWatchStopFailed => 'Could not stop watching the pull request. Reconnect and try again.';

  @override
  String get pullRequestWatchStageToMerge => 'To merge';

  @override
  String get pullRequestWatchStageAgentOnIt => 'Agent on it';

  @override
  String get pullRequestWatchStageWaiting => 'Waiting for checks or review';

  @override
  String get pullRequestWatchStageWaitingThenMerges => 'Waiting for checks or review, then merges automatically';

  @override
  String get pullRequestWatchStageMergesAutomatically => 'Merges automatically';

  @override
  String get pullRequestWatchStageMerged => 'Merged';

  @override
  String get pullRequestWatchesTitle => 'Pull requests';

  @override
  String pullRequestWatchesButtonToMerge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pull requests, $count to merge',
      one: 'Pull requests, 1 to merge',
    );
    return '$_temp0';
  }

  @override
  String pullRequestWatchesToMergeStatus(int count) {
    return '$count to merge';
  }

  @override
  String get pullRequestWatchesClose => 'Close Pull requests';

  @override
  String get pullRequestWatchesGroupWaiting => 'Waiting';

  @override
  String get pullRequestWatchNeedCiFailing => 'CI failing';

  @override
  String get pullRequestWatchNeedConflict => 'Merge conflict';

  @override
  String get pullRequestWatchNeedNewReviewComments => 'Review comments the agent hasn\'t answered';

  @override
  String get pullRequestWatchNeedCiFailingInList => 'CI failing';

  @override
  String get pullRequestWatchNeedConflictInList => 'merge conflict';

  @override
  String get pullRequestWatchNeedNewReviewCommentsInList => 'review comments the agent hasn\'t answered';

  @override
  String get pullRequestWatchAutoMergeMark => 'Auto-merge';

  @override
  String get pullRequestWatchAutoMergedMark => 'Auto-merged';

  @override
  String get pullRequestWatchAutoMergeSwitch => 'Auto-merge';

  @override
  String get pullRequestWatchAutoMergeDescription => 'Merge once checks and reviews pass';

  @override
  String get pullRequestWatchOpenOnGitHub => 'Open on GitHub';

  @override
  String get pullRequestWatchGoToSession => 'Go to session';

  @override
  String get pullRequestWatchNeedCiFailingDetail => 'A check failed on the latest push.';

  @override
  String get pullRequestWatchNeedConflictDetail =>
      'The branch conflicts with its base. The agent resolves it on its next turn.';

  @override
  String get pullRequestWatchNeedNewReviewCommentsDetail =>
      'Comments without a Sesori reply yet. The agent answers them on its next turn.';

  @override
  String get pullRequestWatchAutoMergeFailed => 'Could not change auto-merge. Reconnect and try again.';

  @override
  String get pullRequestWatchMergeFailed => 'Could not merge the pull request';

  @override
  String get pullRequestWatchMergeRefused => 'GitHub did not merge it. Auto-merge stays off.';

  @override
  String get pullRequestWatchMergeHeadMoved => 'New commits arrived since it was marked ready. Auto-merge stays off.';

  @override
  String get pullRequestWatchMergeUnconfirmed => 'GitHub did not confirm the merge. Check the pull request on GitHub.';

  @override
  String get pullRequestWatchMergeOtherReason => 'Auto-merge stays off. Check the pull request on GitHub.';

  @override
  String get pullRequestWatchStop => 'Stop watching';

  @override
  String get pullRequestWatchesEmpty => 'No pull requests are watched on this computer. Ask an agent to watch one.';

  @override
  String get pullRequestWatchesLoadFailed => 'Could not load the pull requests.';

  @override
  String get pullRequestWatchesRetry => 'Retry';

  @override
  String get pullRequestWatchesUnsupported => 'Update Sesori on this computer to see its pull requests.';

  @override
  String sessionListWatchingPullRequests(int others, String number, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      others,
      locale: localeName,
      other: 'Watching pull request $number, $status, and $others more',
      one: 'Watching pull request $number, $status, and 1 more',
      zero: 'Watching pull request $number, $status',
    );
    return '$_temp0';
  }

  @override
  String get sessionAutoContinuationAlreadySubmitted =>
      'Auto continuation disabled. The previous continuation was already sent; future automatic sends are disabled.';

  @override
  String get bridgeUpdateHowTo => 'How to update';

  @override
  String get bridgeUpdateTitle => 'Update Sesori Bridge';

  @override
  String get bridgeUpdateIntro => 'On the computer running the bridge:';

  @override
  String get bridgeUpdateStepUpdate => '1. Update the bridge';

  @override
  String get bridgeUpdateStepRestart => '2. Restart it. In its terminal, press Ctrl+C, then run:';

  @override
  String get bridgeUpdateRestartService => 'Running it as a service (launchd, systemd)? Restart the service instead.';

  @override
  String get bridgeUpdateReinstallIntro => 'If step 1 fails or the command isn\'t found, reinstall:';

  @override
  String get bridgeUpdateMethodMacLinux => 'macOS / Linux';

  @override
  String get bridgeUpdateMethodWindows => 'Windows (PowerShell)';

  @override
  String get bridgeUpdateMethodNpm => 'npm';

  @override
  String get bridgeUpdateMethodBun => 'bun';

  @override
  String get bridgeUpdateReinstallRestart => 'Then start the bridge again.';

  @override
  String get bridgeUpdateCopyCommand => 'Copy command';

  @override
  String get bridgeUpdateDesktopTitle => 'Update Sesori Desktop';

  @override
  String get bridgeUpdateDesktopIntro => 'This bridge runs inside Sesori Desktop, which updates itself.';

  @override
  String get bridgeUpdateDesktopRestart =>
      'On that computer, choose Restart to update in Sesori\'s tray menu or Settings.';

  @override
  String get bridgeUpdateDesktopCheck =>
      'Not there yet? Choose Check for updates in Settings. Linux DEB and RPM installs get new versions through the system\'s software updates.';

  @override
  String get mcpTitle => 'MCP servers and connectors';

  @override
  String get mcpMenuLabel => 'MCP';

  @override
  String get mcpRefresh => 'Refresh';

  @override
  String get mcpReadOnly => 'Server and tool information';

  @override
  String get mcpRefreshing => 'Refreshing…';

  @override
  String get mcpRefreshUnrecognized => 'A newer app is needed to refresh. Showing the last inventory.';

  @override
  String get mcpRefreshNotFound => 'Inventory could not be found. Showing the last inventory.';

  @override
  String get mcpOffline => 'Offline. Showing the last inventory.';

  @override
  String get mcpRefreshFailed => 'Could not refresh. Showing the last inventory.';

  @override
  String get mcpLoading => 'Loading inventory…';

  @override
  String get mcpWaiting => 'Waiting for the bridge connection.';

  @override
  String get mcpNotFound =>
      'Inventory could not be found. Check that the session still exists and your bridge is up to date.';

  @override
  String get mcpReadFailed => 'Could not read inventory. Try refreshing.';

  @override
  String get mcpUnknownResponse => 'Some inventory information requires a newer app.';

  @override
  String get mcpUnavailable => 'Inventory is unavailable.';

  @override
  String get mcpUnsupportedHarness => 'This integration does not expose MCP inventory yet.';

  @override
  String get mcpUnsupportedScope =>
      'This integration does not expose inventory here. Open MCP from a running session to inspect its servers.';

  @override
  String get mcpLiveSessionRequired =>
      'Open a running session to inspect its MCP servers. Reading inventory will not start a session.';

  @override
  String get mcpPluginInactive => 'This integration isn\'t running. Start a session with it, then refresh.';

  @override
  String get mcpPluginInactiveAction => 'This integration isn\'t running. Start a session with it, then try again.';

  @override
  String get mcpServers => 'Configured servers';

  @override
  String get mcpConnectors => 'Offered connectors';

  @override
  String get mcpUnknown => 'Unknown';

  @override
  String get mcpOfferAvailable => 'Available';

  @override
  String get mcpSetupRequired => 'Setup required';

  @override
  String get mcpOpenSetup => 'Open setup';

  @override
  String get mcpSetupInHarness => 'Set up this connector with your coding tool.';

  @override
  String get mcpSetupOpening => 'Opening setup in your browser…';

  @override
  String get mcpSetupOpened => 'Finish in your browser, then refresh.';

  @override
  String get mcpSetupOpenFailed => 'Could not open setup. Try again.';

  @override
  String get mcpInventoryReady => 'Inspect servers and connectors.';

  @override
  String get mcpOfferNotFound => 'This connector is no longer in the inventory.';

  @override
  String get mcpEmptyCatalog => 'No entries were returned.';

  @override
  String get mcpCatalogNotSupported => 'This integration does not support this catalog.';

  @override
  String get mcpCatalogUnavailable => 'This catalog is currently unavailable.';

  @override
  String get mcpServerDetails => 'Server details';

  @override
  String get mcpServerNotFound => 'This server is no longer in the inventory.';

  @override
  String get mcpConnection => 'Connection';

  @override
  String get mcpAuthorization => 'Authentication';

  @override
  String get mcpAuthNotRequired => 'Not required';

  @override
  String get mcpAuthRequired => 'Sign-in required';

  @override
  String get mcpAuthenticated => 'Authenticated';

  @override
  String get mcpOrigin => 'Endpoint origin';

  @override
  String get mcpConfiguration => 'Configuration source';

  @override
  String get mcpHarnessScope => 'Harness';

  @override
  String get mcpProjectScope => 'Project';

  @override
  String get mcpSessionScope => 'Session';

  @override
  String get mcpTools => 'Discovered tools';

  @override
  String get mcpNoTools => 'Discovery succeeded with no tools.';

  @override
  String get mcpToolsUnavailable => 'Tool discovery information is unavailable.';

  @override
  String get mcpToolsFailed => 'Tool discovery failed.';

  @override
  String get mcpConnectionFailed => 'Connection failed';

  @override
  String get mcpPending => 'Pending';

  @override
  String get mcpConnecting => 'Connecting';

  @override
  String get mcpConnected => 'Connected';

  @override
  String get mcpDisabled => 'Disabled';

  @override
  String get mcpConfigurationAccess => 'Configuration access';

  @override
  String get mcpUserManaged => 'User managed';

  @override
  String get mcpReadOnlyConfiguration => 'Read only';

  @override
  String get mcpManageConnection => 'Manage connection';

  @override
  String get mcpNativeRequestTitle => 'MCP request';

  @override
  String get mcpFormReady => 'Review the fields, then send your answers. Closing leaves this request pending.';

  @override
  String get mcpFormReplySent => 'The coding agent accepted your response.';

  @override
  String get mcpFormReplyFailed =>
      'Your response could not be confirmed. Your answers are kept here; you can try again.';

  @override
  String get mcpFormInvalid => 'Check the highlighted fields. Your other answers are kept.';

  @override
  String get mcpFormRequired => 'Required';

  @override
  String get mcpFormOptional => 'Optional';

  @override
  String get mcpFormClearAnswer => 'Clear answer';

  @override
  String get mcpFormAnswerHint => 'Enter an answer';

  @override
  String get mcpFormYes => 'Yes';

  @override
  String get mcpFormNo => 'No';

  @override
  String get mcpFormWholeNumber => 'Whole number';

  @override
  String mcpFormMinimum(num value) {
    return 'Minimum: $value';
  }

  @override
  String mcpFormMaximum(num value) {
    return 'Maximum: $value';
  }

  @override
  String mcpFormMinCharacters(int count) {
    return 'Minimum characters: $count';
  }

  @override
  String mcpFormMaxCharacters(int count) {
    return 'Maximum characters: $count';
  }

  @override
  String mcpFormMinChoices(int count) {
    return 'Choose at least $count';
  }

  @override
  String mcpFormMaxChoices(int count) {
    return 'Choose at most $count';
  }

  @override
  String get mcpFormIssueRequired => 'An answer is required.';

  @override
  String get mcpFormIssueType => 'Enter a value of the requested type.';

  @override
  String get mcpFormIssueChoice => 'Choose one of the offered options.';

  @override
  String get mcpFormIssueRange => 'This value is outside the allowed range.';

  @override
  String get mcpFormIssueLength => 'Check the answer length or number of choices.';

  @override
  String get mcpFormIssueFormat => 'Use the requested format.';

  @override
  String get mcpFormIssueUnknown => 'The coding agent could not validate this answer.';

  @override
  String get mcpNativeRequestClientUnsupported =>
      'This client cannot complete this MCP request. You can cancel it here.';

  @override
  String get mcpCancelRequest => 'Cancel request';

  @override
  String get mcpExternalLoading => 'Reading the pending MCP request…';

  @override
  String get mcpExternalDisconnected => 'The connection changed. Close this request and reopen it after reconnecting.';

  @override
  String get mcpExternalReady => 'Open the browser if needed, then choose how to respond.';

  @override
  String get mcpExternalBrowserOpening => 'Opening the browser…';

  @override
  String get mcpExternalBrowserOpened => 'Browser opened. This does not confirm authorization. Return here to respond.';

  @override
  String get mcpExternalBrowserFailed => 'The browser could not open. You can try again.';

  @override
  String get mcpExternalSubmitting => 'Sending your response to the coding agent…';

  @override
  String get mcpExternalReplySent => 'The coding agent accepted your response. Authorization may still be in progress.';

  @override
  String get mcpExternalSettled => 'This request is no longer pending.';

  @override
  String get mcpExternalReplyFailed =>
      'The response could not be confirmed. The request may have settled in the coding agent.';

  @override
  String get mcpExternalDestinationUnavailable => 'This request cannot be opened or accepted.';

  @override
  String get mcpExternalReplyExplanation =>
      'Continue sends acceptance to the coding agent. Decline refuses the request. Cancel stops this request. Closing this window leaves it pending.';

  @override
  String get mcpExternalContinue => 'Continue in coding agent';

  @override
  String get mcpExternalAcceptConsent => 'Accept connection request';

  @override
  String get mcpExternalDecline => 'Decline request';

  @override
  String get pendingRequestBannerSingle => '1 pending request';

  @override
  String pendingRequestBannerMultiple(int count) {
    return '$count pending requests';
  }

  @override
  String get mcpReconnect => 'Reconnect';

  @override
  String get mcpEnable => 'Enable';

  @override
  String get mcpDisable => 'Disable';

  @override
  String get mcpSignIn => 'Sign in';

  @override
  String get mcpForgetCredentials => 'Forget credentials';

  @override
  String get mcpOpenBrowser => 'Open browser';

  @override
  String get mcpCancelSignIn => 'Cancel sign-in';

  @override
  String get mcpCheckSignIn => 'Check sign-in';

  @override
  String get mcpActionReady => 'Choose a supported action.';

  @override
  String get mcpActionPending => 'Applying native action…';

  @override
  String get mcpActionCompleted => 'Native action completed. Check the inventory for connection state.';

  @override
  String get mcpActionFailed => 'The native action failed. Refresh the inventory before trying again.';

  @override
  String get mcpActionUncertain => 'The action could not be confirmed. Refreshing inventory before you try again.';

  @override
  String get mcpActionNotSupported => 'This server does not support this action.';

  @override
  String get mcpActionNotImplemented => 'This integration does not yet support this action.';

  @override
  String get mcpNativeConfigurationRequired => 'Finish native configuration or project trust on the bridge host.';

  @override
  String get mcpCapabilityUnknown =>
      'This bridge does not report action availability. Update the bridge to manage authentication.';

  @override
  String get mcpEffectHarness => 'Affects sessions using this harness profile.';

  @override
  String get mcpEffectProject => 'Affects sessions in this project.';

  @override
  String get mcpEffectSession => 'Affects this live session.';

  @override
  String get mcpForgetMessage =>
      'Clear the native saved credentials. Server configuration stays in place; a current connection may remain active.';

  @override
  String get mcpAuthStarting => 'Preparing native sign-in…';

  @override
  String get mcpAuthIdle => 'No sign-in is in progress for this server.';

  @override
  String get mcpAuthChallengeReady => 'Sign-in is ready. Open the browser to continue.';

  @override
  String get mcpAuthSettling => 'Waiting for native sign-in to settle…';

  @override
  String get mcpAuthCompleted => 'Native sign-in completed. Refresh or reconnect to inspect available tools.';

  @override
  String get mcpAuthCancelled => 'Sign-in cancelled.';

  @override
  String get mcpAuthFailed => 'Native sign-in failed. Check the bridge logs and try again.';

  @override
  String get mcpAuthDeclined => 'Sign-in was declined.';

  @override
  String get mcpAuthExpired => 'Sign-in expired. Start again when ready.';

  @override
  String get mcpAuthUncertain => 'The request response was lost. Native state is reported above.';

  @override
  String get mcpAuthOtherServer => 'Another server has an active sign-in.';

  @override
  String get mcpAuthIdentityUnavailable => 'Bridge identity is unavailable. Refresh the bridge connection.';

  @override
  String get mcpAuthReadFailed => 'Sign-in could not be refreshed. Check again to recover native state.';

  @override
  String get mcpAuthBrowserBusy =>
      'Another sign-in is using the browser. Your challenge is retained; open the browser when it is free.';

  @override
  String get mcpAuthBrowserFailed =>
      'The browser could not continue. Your challenge is retained; open the browser to try again.';

  @override
  String get mcpAuthUpgradeBridge => 'Update the bridge to manage MCP sign-in.';

  @override
  String get mcpAuthBusy => 'The bridge is already signing in or clearing credentials.';

  @override
  String get mcpAuthNativeSettlement => 'This native sign-in cannot be cancelled remotely. Wait for native settlement.';

  @override
  String get mcpAuthUnavailable => 'This sign-in action is unavailable. Check native state before trying again.';

  @override
  String get mcpAuthBrowserOpening => 'Opening the sign-in browser…';

  @override
  String get mcpAuthBrowserWaiting => 'Waiting for the browser return and native confirmation…';

  @override
  String get mcpCancel => 'Cancel';

  @override
  String get scheduledTasksTitle => 'Scheduled';

  @override
  String get scheduledTasksClose => 'Close Scheduled';

  @override
  String get scheduledTasksRecurringHeading => 'Recurring';

  @override
  String get scheduledTasksOnceHeading => 'Once';

  @override
  String get scheduledTasksEmpty => 'No scheduled tasks on this computer yet.';

  @override
  String get scheduledTasksLoadFailed => 'Couldn’t load scheduled tasks';

  @override
  String get scheduledTasksRetry => 'Try again';

  @override
  String get scheduledTasksBridgeOutdated => 'Update this computer to schedule tasks';

  @override
  String scheduledTasksToggleFailed(String name) {
    return 'Couldn’t change “$name”. Try again.';
  }

  @override
  String scheduledTaskDaily(String time) {
    return 'Every day at $time';
  }

  @override
  String scheduledTaskWeekdays(String time) {
    return 'Weekdays at $time';
  }

  @override
  String scheduledTaskWeekly(String days, String time) {
    return '$days at $time';
  }

  @override
  String scheduledTaskEveryHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Every $hours hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String get scheduledTaskNewerApp => 'Edit on a newer app';

  @override
  String get scheduledTaskPaused => 'Paused';

  @override
  String get scheduledTaskToday => 'Today';

  @override
  String get scheduledTaskTomorrow => 'Tomorrow';

  @override
  String get scheduledTaskYesterday => 'Yesterday';

  @override
  String scheduledTaskDayAndTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String scheduledTaskInZone(String time, String zone) {
    return '$time ($zone)';
  }

  @override
  String get scheduledTaskWhen => 'When';

  @override
  String get scheduledTaskNextRun => 'Next run';

  @override
  String get scheduledTaskCommand => 'Runs first';

  @override
  String get scheduledTaskNoNextRun => 'Not scheduled';

  @override
  String get scheduledTaskRunNow => 'Run now';

  @override
  String get scheduledTaskRunStarted => 'Run started';

  @override
  String get scheduledTaskRunNowPending => 'Already starting the run…';

  @override
  String get scheduledTaskRunNowFailed => 'Couldn’t start the run. Try again.';

  @override
  String get scheduledTaskPreviousRunActive => 'The previous run is still going. Try again once it finishes.';

  @override
  String get scheduledTaskRunNowUnsupported => 'This computer can’t run this task yet.';

  @override
  String get scheduledTaskPause => 'Pause';

  @override
  String get scheduledTaskResume => 'Resume';

  @override
  String get scheduledTaskPauseFailed => 'Couldn’t pause the task. Try again.';

  @override
  String get scheduledTaskResumeFailed => 'Couldn’t resume the task. Try again.';

  @override
  String get scheduledTaskRename => 'Rename';

  @override
  String get scheduledTaskRenameTitle => 'Rename task';

  @override
  String get scheduledTaskRenameHint => 'Task name';

  @override
  String get scheduledTaskRenameFailed => 'Couldn’t rename the task';

  @override
  String get scheduledTaskDelete => 'Delete task';

  @override
  String scheduledTaskDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get scheduledTaskDeleteMessage => 'It won’t run again. Sessions it already started stay.';

  @override
  String get scheduledTaskDeleteCancel => 'Cancel';

  @override
  String get scheduledTaskDeleteConfirm => 'Delete';

  @override
  String get scheduledTaskDeleteFailed => 'Couldn’t delete the task. Try again.';

  @override
  String get scheduledTaskReadOnly => 'This task uses settings this app doesn’t know. Edit it on a newer app.';

  @override
  String get scheduledTaskGone => 'This task is no longer scheduled.';

  @override
  String get scheduledTaskRunsHeading => 'Runs';

  @override
  String get scheduledTaskNoRuns => 'No runs yet';

  @override
  String get scheduledTaskRunRan => 'Ran';

  @override
  String get scheduledTaskRunRanLate => 'Ran late';

  @override
  String get scheduledTaskRunSkipped => 'Skipped: the previous run was still going';

  @override
  String get scheduledTaskRunMissed => 'Missed: the computer was off';

  @override
  String scheduledTaskRunFailed(String reason) {
    return 'Couldn’t start: $reason';
  }

  @override
  String get scheduledTaskRunUnknown => 'Updated app needed to show this run';

  @override
  String get scheduledTaskFailureProjectMissing => 'the project is gone';

  @override
  String get scheduledTaskFailureHarnessUnavailable => 'the harness isn’t available';

  @override
  String get scheduledTaskFailureModelUnavailable => 'its model isn’t offered anymore';

  @override
  String get scheduledTaskFailureStartFailed => 'the session didn’t start';

  @override
  String get scheduledTaskFailureUnknown => 'an unknown reason';

  @override
  String get scheduledTaskRunFailureTitle => 'Why this run couldn’t start';

  @override
  String get scheduledTaskRunFailureProject => 'This task’s project folder wasn’t found on the computer.';

  @override
  String get scheduledTaskRunFailureHarness => 'This task’s harness wasn’t available on the computer.';

  @override
  String get scheduledTaskRunFailureModel => 'The harness didn’t offer this task’s model anymore.';

  @override
  String scheduledTaskRunFailureProjectAt(String path) {
    return 'The folder $path wasn’t found on the computer.';
  }

  @override
  String scheduledTaskRunFailureHarnessNamed(String harness) {
    return '$harness wasn’t available on the computer.';
  }

  @override
  String scheduledTaskRunFailureModelNamed(String harness, String model) {
    return '$harness didn’t offer $model anymore.';
  }

  @override
  String get scheduledTaskRunFailureStart =>
      'The computer couldn’t start the session. Sesori Bridge’s log on that computer has the error.';

  @override
  String get scheduledTaskRunFailureUnknown =>
      'The computer gave a reason this app doesn’t know. Update the app to see it.';

  @override
  String get scheduledTaskRunFailureNextProject => 'Put the folder back, or pick another project in the task editor.';

  @override
  String get scheduledTaskRunFailureNextHarness =>
      'Check it in harness settings, or pick another harness in the task editor.';

  @override
  String get scheduledTaskRunFailureNextModel => 'Pick another model in the task editor.';

  @override
  String get scheduledTaskRunFailureNextStart => 'Run now tries again.';

  @override
  String get scheduledTaskRunFailureClose => 'Close';

  @override
  String get scheduledTaskRunSessionDeleted => 'This run’s session was deleted.';

  @override
  String get scheduledTaskNew => 'New task';

  @override
  String get scheduledTaskEditTitle => 'Edit task';

  @override
  String get scheduledTaskEdit => 'Edit';

  @override
  String get scheduledTaskSave => 'Save task';

  @override
  String get scheduledTaskEachRun => 'Each run';

  @override
  String get scheduledTaskRepeatOnce => 'Once';

  @override
  String get scheduledTaskRepeatDaily => 'Every day';

  @override
  String get scheduledTaskRepeatWeekdays => 'Weekdays';

  @override
  String get scheduledTaskRepeatWeekly => 'Weekly';

  @override
  String get scheduledTaskRepeatEveryHours => 'Every few hours';

  @override
  String get scheduledTaskTime => 'Time';

  @override
  String get scheduledTaskDateAndTime => 'Date and time';

  @override
  String get scheduledTaskStarting => 'Starting';

  @override
  String get scheduledTaskFewerHours => 'Fewer hours';

  @override
  String get scheduledTaskMoreHours => 'More hours';

  @override
  String get scheduledTaskMissedHeading => 'If the computer was off';

  @override
  String get scheduledTaskRunWhenBack => 'Run when it’s back';

  @override
  String get scheduledTaskWaitForNext => 'Wait for the next time';

  @override
  String get scheduledTaskStartsNewSession => 'New session';

  @override
  String get scheduledTaskContinuesSession => 'Continue in the same session';

  @override
  String get scheduledTaskAutoCompact => 'Auto-compact';

  @override
  String get scheduledTaskAutoCompactDetail =>
      'Compacts the session before its prompt cache goes cold, so the next run starts small.';

  @override
  String scheduledTaskAutoCompactUnsupported(String harness) {
    return '$harness can\'t compact on request';
  }

  @override
  String get scheduledTaskApprovalsHeading => 'Approvals';

  @override
  String get scheduledTaskApprovalsAsk => 'Ask me';

  @override
  String get scheduledTaskApprovalsAll => 'Approve everything';

  @override
  String get scheduledTaskSaving => 'Saving…';

  @override
  String get scheduledTaskSaveFailed => 'Couldn’t save the task. Try again.';

  @override
  String get scheduledTaskOnceInPast => 'Pick a time that hasn’t passed';

  @override
  String get scheduledTaskNoDays => 'Pick at least one day';

  @override
  String get scheduledTaskInvalidSchedule => 'This computer can’t use this schedule';

  @override
  String get scheduledTaskEmptyPrompt => 'Write what the task should do';

  @override
  String get scheduledTaskUnknownProject => 'This project isn’t on the computer anymore';

  @override
  String get scheduledTaskUnknownHarness => 'This harness isn’t available on the computer';

  @override
  String get sideQuestionAsk => 'Ask a side question';

  @override
  String get sideQuestionBridgeUpdateRequired => 'Update Sesori on this computer to ask side questions.';

  @override
  String sideQuestionHarnessUnsupported(String harness) {
    return '$harness can\'t answer side questions in Sesori yet.';
  }

  @override
  String get sideChatTitle => 'Side question';

  @override
  String get sideChatEarlier => 'Earlier side chats';

  @override
  String get sideChatNew => 'New side chat';

  @override
  String get sideChatWaitForAnswer => 'Wait for the answer to arrive first.';

  @override
  String get sideChatMerge => 'Merge into chat';

  @override
  String get sideChatMerged => 'Side chat merged into the main chat';

  @override
  String get sideChatMergeBridgeUpdateRequired => 'Update Sesori on this computer to merge side chats.';

  @override
  String get sideChatMergeFailed => 'Couldn\'t merge this side chat. Try again.';

  @override
  String get sessionDetailSideChatMerged => 'Side chat merged';

  @override
  String sessionDetailSideChatMergedExchanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exchanges',
      one: '1 exchange',
    );
    return '$_temp0';
  }

  @override
  String sideChatQuestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String get sideChatFootnote =>
      'Answers from what this session already knows. No tools, and nothing is added to the chat.';

  @override
  String get sideChatArchived => 'This session is archived. Its side chats are read-only.';

  @override
  String get sideChatLoadFailed => 'Couldn\'t load the side chats.';

  @override
  String get sideChatRetry => 'Retry';

  @override
  String get sideChatCopyAnswer => 'Copy answer';

  @override
  String sideChatRefusedHarnessUpdateRequired(String harness) {
    return 'Update $harness on this computer to ask side questions.';
  }

  @override
  String get sideChatRefusedNoTurnYet =>
      'Send this session a message first. Side questions answer from what it already knows.';

  @override
  String get sideChatRefusedTooLong => 'This side chat is too long to continue. Start a new one.';

  @override
  String get sideChatRefusedNoAnswer => 'No answer came back.';

  @override
  String sideChatRefusedRepeatedRunningReply(String harness) {
    return 'Couldn\'t answer while $harness was busy. Ask again.';
  }

  @override
  String get sideChatRefusedUnknown => 'This side question couldn\'t be answered.';

  @override
  String get sideChatAskFailed => 'Couldn\'t reach your computer to ask.';

  @override
  String get sideQuestionComposerLabel => 'Side question';

  @override
  String get sideQuestionComposerLeave => 'Back to a message';

  @override
  String get sideQuestionComposerHint => 'Ask a side question…';

  @override
  String get sideQuestionCommandDescription => 'Ask a side question';

  @override
  String get sideQuestionCommandSource => 'Sesori';

  @override
  String sessionDetailArchivedSideChats(int count) {
    return 'Side chats ($count)';
  }

  @override
  String get questionPageClose => 'Close page';

  @override
  String get questionPageActions => 'Page actions';

  @override
  String get questionPageDismiss => 'Dismiss page';

  @override
  String get questionPageDismissConfirmTitle => 'Dismiss without sending your answers?';

  @override
  String get questionPageDismissConfirmAction => 'Dismiss';

  @override
  String get questionPageDismissConfirmCancel => 'Cancel';

  @override
  String questionPageSource(String source) {
    return 'From $source';
  }

  @override
  String questionPageLeft(int count) {
    return '$count left';
  }

  @override
  String get questionPageAllAnswered => 'All answered';

  @override
  String questionPageSubmitGapsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Submit with $count unanswered questions?',
      one: 'Submit with 1 unanswered question?',
    );
    return '$_temp0';
  }

  @override
  String questionPageSubmitGapsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The agent sees them as \"no answer\" and may ask again.',
      one: 'The agent sees it as \"no answer\" and may ask again.',
    );
    return '$_temp0';
  }

  @override
  String get questionPageSubmitGapsGoToFirst => 'Go to first';

  @override
  String get questionPageSubmitGapsConfirm => 'Submit anyway';

  @override
  String get questionPageSubmit => 'Submit';

  @override
  String get questionPageDone => 'Done';

  @override
  String get questionPageAnswered => 'Answered';

  @override
  String get questionPageAnsweredElsewhere => 'Answered on another device';

  @override
  String get questionPageDismissed => 'Dismissed';

  @override
  String get questionPageMissing => 'This page is no longer available.';

  @override
  String get questionPageUnsupported => 'This page needs an updated Sesori app.';

  @override
  String get questionPageLoadFailed => 'Couldn\'t load this page.';

  @override
  String get questionPageRetry => 'Try again';

  @override
  String get questionPageRequired => 'Required';

  @override
  String get questionPageRecommended => 'Recommended';

  @override
  String get questionPageNeedsAnswer => 'Answer this question to submit.';

  @override
  String get questionPageAnswerRefused => 'This answer wasn\'t accepted. Check it and submit again.';

  @override
  String questionPageInvalid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions need your attention',
      one: '1 question needs your attention',
    );
    return '$_temp0';
  }

  @override
  String get questionPageUnsupportedQuestion => 'This question needs an updated Sesori app. You can submit without it.';

  @override
  String get questionPageAnswerHint => 'Type your answer';

  @override
  String get questionPageNoAnswer => 'No answer';

  @override
  String get questionPageNoteHint => 'Add a note (optional)';

  @override
  String get questionPageClosingNoteTitle => 'Anything else?';

  @override
  String get questionPageClosingNoteHint => 'Anything the agent should know (optional)';

  @override
  String get questionPageSubmitFailed => 'Couldn\'t send your answers. Try again.';

  @override
  String get questionPageDismissFailed => 'Couldn\'t dismiss the page. Try again.';

  @override
  String get questionPageUnknownResult => 'Sesori didn\'t understand the reply. Update the app and try again.';

  @override
  String get questionPageChanged =>
      'Sesori updated this page while you had it open. Your answers are kept; check them and send again.';

  @override
  String get questionPageImageUnavailable => 'Image unavailable';

  @override
  String sesoriHomeTitle(String profile) {
    return 'Sesori · $profile';
  }

  @override
  String get sesoriProfilesSwitchHint => 'Switch profile';

  @override
  String get sesoriProfilesOthersWaiting => 'Switch profile. Another profile has something waiting';

  @override
  String get sesoriProfilesTitle => 'Profiles';

  @override
  String get sesoriProfileOpen => 'Open';

  @override
  String sesoriProfileMembers(int agents, int skills) {
    String _temp0 = intl.Intl.pluralLogic(
      agents,
      locale: localeName,
      other: 'Sesori + $agents agents',
      one: 'Sesori + 1 agent',
      zero: 'Sesori alone',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skills,
      locale: localeName,
      other: '$skills skills',
      one: '1 skill',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String sesoriProfileWaiting(String profile, int count) {
    return '$profile, $count waiting';
  }

  @override
  String get sesoriNewProfile => 'New profile';

  @override
  String get sesoriNewProfileRowSubtitle => 'A fresh Sesori with no agents, skills or duties';

  @override
  String get sesoriProfilesFooter =>
      'Every profile keeps running in the background. The badge counts its questions and To-dos.';

  @override
  String get sesoriNewProfileIntro =>
      'It gets its own Sesori, agents, skills, duties, questions and To-dos. Nothing from your other profiles is shared, so their chats stay clean.';

  @override
  String get sesoriNewProfileNameLabel => 'Name';

  @override
  String get sesoriNewProfileNameHint => 'e.g. Game idea';

  @override
  String get sesoriNewProfileNameRequired => 'Name the profile first.';

  @override
  String get sesoriNewProfileHarnesses => 'Sesori here thinks with';

  @override
  String get sesoriNewProfileFooter => 'Sign-ins are shared by every profile. Everything else is separate.';

  @override
  String sesoriHarnessBusy(String harness) {
    return 'Sesori is starting on $harness. Wait for it to finish first.';
  }

  @override
  String get sesoriTabChat => 'Chat';

  @override
  String get sesoriTabQuestions => 'Questions';

  @override
  String get sesoriTabTodos => 'To-dos';

  @override
  String get sesoriTabPullRequests => 'PRs';

  @override
  String sesoriTabWaiting(String tab, int count) {
    return '$tab, $count waiting';
  }

  @override
  String get sesoriAgents => 'Agents';

  @override
  String get sesoriCalendar => 'Calendar';

  @override
  String get sesoriAgentsLoadFailed => 'Couldn\'t load the agents.';

  @override
  String get sesoriAgentsFooter => 'Sesori creates, retires and assigns agents. Ask it in the chat.';

  @override
  String get sesoriOrchestrator => 'Orchestrator';

  @override
  String get sesoriAgentIdle => 'idle';

  @override
  String get sesoriAgentWorking => 'working';

  @override
  String sesoriAgentSubTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-tasks',
      one: '1 sub-task',
    );
    return '$_temp0';
  }

  @override
  String sesoriAgentPaused(String reason) {
    return 'paused · $reason';
  }

  @override
  String get sesoriAgentRestarting => 'restarting';

  @override
  String sesoriAgentNextFire(String when) {
    return 'next: $when';
  }

  @override
  String get sesoriAgentTabMessages => 'Messages';

  @override
  String get sesoriAgentTabWork => 'Work';

  @override
  String get sesoriAgentTabSkills => 'Skills';

  @override
  String get sesoriAgentLoadFailed => 'Couldn\'t load this agent.';

  @override
  String get sesoriAgentMissing => 'This agent is gone.';

  @override
  String get sesoriAgentMissingBody => 'Sesori may have retired it.';

  @override
  String sesoriAgentMessagesSubtitle(String name) {
    return 'What Sesori and $name said to each other';
  }

  @override
  String sesoriAgentMessagesEmpty(String name) {
    return '$name and Sesori haven\'t talked yet.';
  }

  @override
  String get sesoriAgentMessageWaiting => 'Not delivered yet';

  @override
  String sesoriAskAbout(String name) {
    return 'Ask Sesori about $name';
  }

  @override
  String sesoriAskAboutDraft(String name) {
    return 'About $name: ';
  }

  @override
  String sesoriWorkOpen(int count) {
    return 'Open · $count';
  }

  @override
  String get sesoriWorkRecurring => 'Recurring';

  @override
  String sesoriWorkDone(int count) {
    return 'Done · $count';
  }

  @override
  String get sesoriWorkShowDone => 'Show';

  @override
  String get sesoriWorkHideDone => 'Hide';

  @override
  String get sesoriWorkEmpty => 'No work yet.';

  @override
  String sesoriWorkSubtasksDone(int done, int total) {
    return '$done of $total done';
  }

  @override
  String sesoriDutyChecksEvery(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Checks every $minutes min',
      one: 'Checks every minute',
    );
    return '$_temp0';
  }

  @override
  String sesoriDutyNext(String when) {
    return 'next $when';
  }

  @override
  String get sesoriDutyOff => 'off';

  @override
  String get sesoriSkillsInstructions => 'Instructions';

  @override
  String get sesoriShowAll => 'Show all';

  @override
  String get sesoriShowLess => 'Show less';

  @override
  String sesoriSkillsOwn(String name) {
    return '$name\'s own';
  }

  @override
  String get sesoriSkillsShared => 'From everyone';

  @override
  String sesoriSkillsEmpty(String name) {
    return '$name has no skills yet.';
  }

  @override
  String sesoriSkillLearned(String date) {
    return 'learned $date';
  }

  @override
  String sesoriSkillSharedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'shared with $count other agents',
      one: 'shared with 1 other agent',
    );
    return '$_temp0';
  }

  @override
  String get sesoriCalendarAll => 'All';

  @override
  String sesoriCalendarToday(String day) {
    return 'Today · $day';
  }

  @override
  String sesoriCalendarTomorrow(String day) {
    return 'Tomorrow · $day';
  }

  @override
  String get sesoriCalendarEmpty => 'Nothing is planned for the next two weeks.';

  @override
  String get sesoriCalendarChecks => 'Checks';

  @override
  String get sesoriCalendarFooter => 'Agents create, move and label these. Ask Sesori in the chat to change them.';

  @override
  String get sesoriCalendarLoadFailed => 'Couldn\'t load the calendar.';

  @override
  String get sesoriPullRequests => 'Pull requests';

  @override
  String get sesoriPullRequestsLoadFailed => 'Couldn\'t load the pull requests.';

  @override
  String get sesoriPullRequestsRefreshFailed => 'Couldn\'t refresh the pull requests';

  @override
  String get sesoriAgentRefreshFailed => 'Couldn\'t refresh this agent';

  @override
  String get sesoriAgentsRefreshFailed => 'Couldn\'t refresh the agents';

  @override
  String get sesoriCalendarRefreshFailed => 'Couldn\'t refresh the calendar';

  @override
  String get sesoriRefreshFailedReason => 'Your computer didn\'t answer. Showing what loaded last.';

  @override
  String get sesoriPullRequestsEmpty => 'No watched pull requests.';

  @override
  String get sesoriPullRequestsNeedsYou => 'Needs you';

  @override
  String get sesoriPullRequestsInReview => 'In review';

  @override
  String get sesoriPullRequestsReady => 'Ready';

  @override
  String sesoriPullRequestsMerged(int count) {
    return 'Merged · $count';
  }

  @override
  String get sesoriPullRequestsFooter =>
      'Agents watch these and fix what comes up. Ask Sesori in the chat to stop watching one or to merge it.';

  @override
  String get sesoriPullRequestOpenHint => 'Opens on GitHub';

  @override
  String get sesoriCadenceOnce => 'once';

  @override
  String get sesoriCadenceDaily => 'daily';

  @override
  String get sesoriCadenceWeekdays => 'weekdays';

  @override
  String get sesoriCadenceWeekly => 'weekly';

  @override
  String sesoriCadenceEveryHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'every $hours h',
      one: 'hourly',
    );
    return '$_temp0';
  }

  @override
  String sesoriInboxOpenCount(int count) {
    return '$count open';
  }

  @override
  String get sesoriInboxLoadFailed => 'Couldn\'t load them from your computer.';

  @override
  String get sesoriInboxSendFailed => 'Couldn\'t reach your computer. Try again.';

  @override
  String get sesoriInboxQuestionChanged =>
      'Sesori updated this question, so your answer wasn\'t sent. Check it and answer again.';

  @override
  String get sesoriPriorityUrgent => 'Urgent';

  @override
  String get sesoriPriorityHigh => 'High';

  @override
  String get sesoriPriorityNormal => 'Normal';

  @override
  String get sesoriPriorityWhenever => 'Whenever';

  @override
  String sesoriQuestionFrom(String agent) {
    return 'from $agent';
  }

  @override
  String sesoriQuestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String get sesoriQuestionAnswer => 'Answer';

  @override
  String get sesoriQuestionReply => 'Reply…';

  @override
  String get sesoriQuestionsEmpty => 'No questions wait for you.';

  @override
  String get sesoriQuestionsAnswered => 'Answered';

  @override
  String sesoriAnswerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count answers',
      one: '1 answer',
      zero: 'No answers',
    );
    return '$_temp0';
  }

  @override
  String get sesoriTodosTitle => 'Your to-dos';

  @override
  String get sesoriTodosEmpty => 'No To-dos wait for you.';

  @override
  String sesoriTodoFor(String agent) {
    return 'for $agent';
  }

  @override
  String get sesoriTodoDone => 'Done';

  @override
  String get sesoriTodoCantDo => 'Can\'t do';

  @override
  String get sesoriTodoCantDoTitle => 'Can\'t do this?';

  @override
  String get sesoriTodoCantDoLabel => 'Why not?';

  @override
  String get sesoriTodoCantDoHint => 'The agent reads this to plan around it';

  @override
  String get sesoriTodoCantDoNoteRequired => 'Tell the agent why, so it can plan around it.';

  @override
  String get sesoriTodoSheetSend => 'Send';

  @override
  String get sesoriTodoSheetCancel => 'Cancel';

  @override
  String get sesoriTodoTitle => 'To-do';

  @override
  String get sesoriTodosHistory => 'Closed';

  @override
  String get sesoriTodoAsk => 'Ask';

  @override
  String get sesoriTodoAskTitle => 'Ask Sesori about this';

  @override
  String get sesoriTodoAskLabel => 'Your question';

  @override
  String get sesoriTodoAskHint => 'Sesori answers by updating the To-do';

  @override
  String get sesoriTodoAskRequired => 'Write your question first.';

  @override
  String get sesoriTodoAlreadyClosed => 'This To-do is already closed.';

  @override
  String get sesoriTodoTextTooLong => 'Keep it to 4,000 characters or fewer.';

  @override
  String get sesoriTodoGone => 'This To-do is no longer in this profile\'s To-dos.';

  @override
  String get sesoriTodoReloading => 'Your To-dos are loading. Try again in a moment.';

  @override
  String get sesoriLinkCantOpen => 'This link can\'t be opened';

  @override
  String get sesoriTodoAskedTag => 'Asked';

  @override
  String get sesoriTodoUpdatedTag => 'Updated';

  @override
  String sesoriTodoAsked(String question) {
    return 'Asked · $question';
  }

  @override
  String get sesoriTodoAnsweredNoReply => 'Sesori updated the To-do.';

  @override
  String get sesoriTodoOutcomeDone => 'Done';

  @override
  String sesoriTodoOutcomeDoneNote(String note) {
    return 'Done · $note';
  }

  @override
  String sesoriTodoOutcomeCantDo(String note) {
    return 'Can\'t do · $note';
  }

  @override
  String sesoriTodoOutcomeWithdrawn(String reason) {
    return 'Withdrawn by Sesori · $reason';
  }

  @override
  String get sesoriConnecting => 'Waiting for your computer…';

  @override
  String get sesoriConnectingBody =>
      'Sesori opens once your computer is connected. Not set up yet? Open sessions to connect it.';

  @override
  String get sesoriOpenSessions => 'Open sessions';

  @override
  String get sesoriUpdateTitle => 'Update Sesori on this computer';

  @override
  String sesoriUpdateBody(String version) {
    return 'This computer runs Sesori $version. Sesori\'s chat needs version 2.0 or newer.';
  }

  @override
  String get sesoriLoadFailed => 'Couldn\'t load Sesori from your computer.';

  @override
  String get sesoriRetry => 'Try again';

  @override
  String get sesoriRestartingTitle => 'Sesori is restarting…';

  @override
  String get sesoriRestartingBody => 'Sesori\'s chat comes back when the bridge on your computer starts again.';

  @override
  String get sesoriFirstRunTitle => 'Meet Sesori';

  @override
  String get sesoriFirstRunIntro => 'Sesori runs your agents and keeps you posted. Pick the AI it thinks with.';

  @override
  String get sesoriFirstRunFound => 'Found on this computer';

  @override
  String get sesoriFirstRunReady => 'Ready';

  @override
  String get sesoriFirstRunNotSetUp => 'Not set up';

  @override
  String get sesoriFirstRunHow => 'How';

  @override
  String get sesoriFirstRunUse => 'Use';

  @override
  String sesoriFirstRunFailed(String harness) {
    return 'Couldn\'t start Sesori on $harness. Try again or pick another.';
  }

  @override
  String get sesoriFirstRunNone => 'No AI on this computer can run Sesori yet.';

  @override
  String get sesoriFirstRunSetUpAi => 'Set up an AI';

  @override
  String get sesoriFirstRunFooter => 'Sesori\'s AI is shown in Settings.';

  @override
  String get sesoriDefaultProfileName => 'Main';

  @override
  String settingsSesoriSection(String profile) {
    return 'Sesori · $profile';
  }

  @override
  String get settingsSesoriAi => 'Sesori\'s AI';

  @override
  String get settingsSesoriNoProfile => 'Open a Sesori profile to change its settings.';

  @override
  String get settingsSesoriRetry => 'Retry';

  @override
  String get settingsCheckInsTitle => 'Check-ins';

  @override
  String get settingsCheckInsOff => 'Off';

  @override
  String settingsCheckInsEverySummary(String interval) {
    return 'Every $interval';
  }

  @override
  String settingsCheckInsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String settingsCheckInsHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String get settingsCheckInsSesoriSection => 'Sesori checks in by itself';

  @override
  String get settingsCheckInsEvery => 'Every';

  @override
  String get settingsCheckInsMoreOften => 'Check in more often';

  @override
  String get settingsCheckInsLessOften => 'Check in less often';

  @override
  String get settingsCheckInsOnlyBetween => 'Only between';

  @override
  String get settingsCheckInsFrom => 'From';

  @override
  String get settingsCheckInsUntil => 'Until';

  @override
  String get settingsCheckInsDailyLimit => 'Daily limit';

  @override
  String settingsCheckInsPerDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count a day',
      one: '1 a day',
      zero: 'Off',
    );
    return '$_temp0';
  }

  @override
  String get settingsCheckInsLowerLimit => 'Lower the daily limit';

  @override
  String get settingsCheckInsRaiseLimit => 'Raise the daily limit';

  @override
  String get settingsCheckInsSaveFailed => 'Couldn\'t save. Your last saved settings are back.';

  @override
  String get settingsCheckInsEmptyWindow => 'Pick a start and an end that differ.';

  @override
  String get settingsCheckInsLoadFailed => 'Couldn\'t load check-ins';

  @override
  String get settingsCheckInsAgents => 'Agents';

  @override
  String get settingsCheckInsAgentRunning => 'Running';

  @override
  String settingsCheckInsAgentPaused(String reason) {
    return 'Paused by itself · $reason';
  }

  @override
  String get settingsCheckInsNoAgents => 'No agents yet';

  @override
  String get settingsCheckInsAgentsLoadFailed => 'Couldn\'t load agents';

  @override
  String get settingsCheckInsFooter =>
      'Agents set their own rhythm within your limits and can pause themselves when stuck.';

  @override
  String get settingsSkillsTitle => 'Skills';

  @override
  String get settingsSkillsEveryone => 'Everyone · Sesori and all agents';

  @override
  String get settingsSkillsSesoriOnly => 'Sesori only';

  @override
  String get settingsSkillsAgents => 'Agents';

  @override
  String settingsSkillsLearnedBySesori(String day) {
    return 'Learned by Sesori · $day';
  }

  @override
  String settingsSkillsLearnedByAgent(String agent, String day) {
    return 'Learned by $agent · $day';
  }

  @override
  String settingsSkillsLearnedByRemovedAgent(String day) {
    return 'Learned by a removed agent · $day';
  }

  @override
  String settingsSkillsAgentCount(String agent, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skills',
      one: '1 skill',
    );
    return '$agent · $_temp0';
  }

  @override
  String settingsSkillsAgentNewest(String skill, String day) {
    return 'Newest: $skill · $day';
  }

  @override
  String get settingsSkillsEmpty => 'What Sesori and its agents learn shows here.';
}
