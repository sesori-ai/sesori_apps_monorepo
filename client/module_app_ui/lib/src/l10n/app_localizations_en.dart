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
      'When an agent opens a protected folder, macOS asks on this Mac. If you\'re on your phone, nobody can answer, and the agent waits. Full Disk Access lets it carry on.';

  @override
  String get desktopFileAccessOpenSettings => 'Open System Settings';

  @override
  String get desktopFileAccessSettingsOpenFailed => 'Could not open System Settings';

  @override
  String get desktopFileAccessNotNow => 'Not now';

  @override
  String get desktopFileAccessGranted => 'Protected files are accessible';

  @override
  String get desktopFileAccessDenied => 'Not granted — folder prompts may pause agents';

  @override
  String get desktopFileAccessUnknown => 'Access could not be confirmed';

  @override
  String get desktopFileAccessStepsTurnOnInList => 'Turn on Sesori in the list. Not there? Press + and choose it.';

  @override
  String get desktopFileAccessStepsAddByHand =>
      'Choose Full Disk Access, press + under the list and choose Sesori, then “Bypass System Protections”. The red warning is macOS\'s normal one.';

  @override
  String get desktopFileAccessSetupTitle => 'Keep agents going while you\'re away';

  @override
  String get desktopFileAccessSetupBody =>
      'When an agent opens a protected folder, macOS asks on this Mac. If you\'re on your phone, nobody can answer, and the agent waits. Full Disk Access lets it carry on.';

  @override
  String get desktopFileAccessSetupStepOpen => 'Open System Settings › Privacy & Security › Full Disk Access.';

  @override
  String get desktopFileAccessSetupStepTurnOn =>
      'Turn on Sesori. Not in the list? Press + and choose it. macOS may ask for your password.';

  @override
  String get desktopFileAccessSetupStepReturn => 'Come back here. Sesori notices on its own.';

  @override
  String get desktopFileAccessSetupStepAdd => 'Press + under the list and choose Sesori in Applications.';

  @override
  String get desktopFileAccessSetupStepBypass =>
      'Choose “Bypass System Protections”, confirm each item, then turn on Full Disk Access. The red warning is macOS\'s normal one for full access.';

  @override
  String get desktopFileAccessSetupStepPasswordReturn =>
      'Enter your password and come back here. Sesori notices on its own.';

  @override
  String get desktopFileAccessSetupWaiting => 'Waiting for Full Disk Access. Sesori continues by itself once it\'s on.';

  @override
  String get desktopFileAccessSetupLater => 'You can turn it on later in Settings › Bridge.';

  @override
  String get desktopFileAccessSetupGrantedTitle => 'You\'re all set';

  @override
  String get desktopFileAccessSetupGrantedBody => 'Agents won\'t stop for folder prompts any more.';

  @override
  String desktopShortcutHint(String label, String shortcut) {
    return '$label ($shortcut)';
  }

  @override
  String get desktopCommandPaletteHint => 'Search commands, agents and profiles';

  @override
  String get desktopCommandPaletteCommands => 'Commands';

  @override
  String get desktopCommandPalettePanel => 'Panel';

  @override
  String get desktopSesoriPanelHide => 'Hide side panel';

  @override
  String get desktopSesoriPanelShow => 'Show side panel';

  @override
  String get desktopSesoriPanelResize => 'Drag to resize, click to hide';

  @override
  String get desktopGoBack => 'Go back';

  @override
  String get desktopSessionParentBreadcrumb => 'Main session';

  @override
  String get listSearchNoMatches => 'No matches';

  @override
  String get listSearchClear => 'Clear search';

  @override
  String get desktopBridgeOtherRuns =>
      'Another bridge is running on this computer. Take over to use Sesori\'s own. This stops the other bridge. If it comes back, turn off the service that starts it.';

  @override
  String get desktopBridgeOtherStillRuns =>
      'The other bridge couldn\'t be stopped and is still running. Try again, or quit it yourself.';

  @override
  String get desktopBridgeCopyRuns =>
      'Another copy of this computer\'s bridge is running, here or on a cloned machine. Stop it where it was started. If it comes back, turn off the service that starts it.';

  @override
  String get desktopBridgeTakeOver => 'Take over';

  @override
  String get desktopBridgeLoginRequired => 'Your Sesori account is required before the local bridge can start.';

  @override
  String get desktopBridgeOffMessageWaits => 'This computer\'s bridge is off, so your message is waiting.';

  @override
  String get desktopBridgeOffMessageFailed => 'This computer\'s bridge is off. Start it, then retry your message.';

  @override
  String get desktopBridgeStart => 'Start bridge';

  @override
  String get desktopBridgeCrashGiveUp => 'The local bridge stopped after repeated crashes.';

  @override
  String get desktopBridgeOpenLogs => 'Open logs';

  @override
  String get desktopLogsOpenFailed => 'Could not open the logs folder';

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
  String get desktopUpdatesChecking => 'Checking for updates…';

  @override
  String get desktopUpdatesUpToDate => 'You\'re up to date';

  @override
  String get desktopUpdatesCheckFailed => 'Couldn\'t check for updates. Try again later.';

  @override
  String get desktopUpdatesDownloadFailed => 'Couldn\'t download the update. Try again later.';

  @override
  String desktopUpdatesFound(String version) {
    return 'Update found: $version';
  }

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
  String get desktopUpdatesRestartLockedToggling => 'Wait for the bridge to finish turning on or off, then restart.';

  @override
  String get desktopUpdatesRestartLockedSigningOut => 'Wait for sign-out to finish, then restart.';

  @override
  String get desktopUpdatesRestartLockedLaunchAtLogin => 'Wait for the launch at login change to finish, then restart.';

  @override
  String get desktopUpdatesRestartLockedQuitting => 'Sesori is already quitting.';

  @override
  String get desktopUpdatesRestartLockedRestarting => 'Already restarting. Sesori reopens on its own.';

  @override
  String get desktopUpdatesRestartChecking => 'Checking what a restart stops…';

  @override
  String desktopUpdatesRestartStopping(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stopping $count agents…',
      one: 'Stopping 1 agent…',
      zero: 'Restarting…',
    );
    return '$_temp0';
  }

  @override
  String desktopUpdatesRestartStoppingDescription(int count, String version) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sesori\'s agents go on after the restart. Then Sesori installs $version and reopens.',
      one: 'Sesori\'s agents go on after the restart. Then Sesori installs $version and reopens.',
      zero: 'Sesori closes and reopens with version $version.',
    );
    return '$_temp0';
  }

  @override
  String desktopUpdatedStartingBridge(String version) {
    return 'Updated to Sesori $version · Starting the bridge…';
  }

  @override
  String desktopUpdated(String version) {
    return 'Updated to Sesori $version';
  }

  @override
  String get desktopSettingsConnectedBridge => 'Connected bridge';

  @override
  String get desktopSettingsConnectedBridgeDescription =>
      'These settings apply to the bridge you\'re connected to, including one on another computer.';

  @override
  String get desktopSettingsThisComputer => 'This computer';

  @override
  String get projectListLoadingSemantics => 'Loading projects';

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
  String get projectsOnboardingConnectLabel => 'Connect your computer';

  @override
  String get projectsOnboardingConnectHeadline => 'Open Sesori';

  @override
  String get projectsOnboardingConnectHeadlineRest => 'on your computer.';

  @override
  String get projectsOnboardingConnectBody =>
      'Get Sesori Desktop for macOS or Linux and sign in there with this same account. This phone finds it on its own, with no codes.';

  @override
  String projectsOnboardingSignedInAs(String email, String provider) {
    return 'Signed in as $email with $provider';
  }

  @override
  String get projectsOnboardingListening => 'Listening for your computer';

  @override
  String get projectsOnboardingWindowsLine => 'On Windows? Use the terminal command below.';

  @override
  String get projectsOnboardingConnectedLabel => 'Connected';

  @override
  String get projectsOnboardingConnectedHeadline => 'Your computer';

  @override
  String get projectsOnboardingConnectedHeadlineRest => 'is connected.';

  @override
  String get projectsOnboardingStillWaitingTitle => 'Still waiting?';

  @override
  String get projectsOnboardingStillWaitingOpen =>
      'Sesori Desktop is open on your computer, or the terminal command is running.';

  @override
  String projectsOnboardingStillWaitingAccount(String provider) {
    return 'You signed in there with $provider, the account you use here.';
  }

  @override
  String get projectsOnboardingStillWaitingOnline => 'Your computer is awake and online.';

  @override
  String get projectsOnboardingStillWaitingRefresh => 'Pull down here to check again.';

  @override
  String get projectsOnboardingDesktopTitle => 'Get Sesori Desktop';

  @override
  String get projectsOnboardingDesktopBody =>
      'It runs on macOS and Linux: sign in there and this phone connects. On Windows, use the terminal bridge below.';

  @override
  String get projectsOnboardingDesktopSendLink => 'Send link to my computer';

  @override
  String get projectsOnboardingDesktopCopyLink => 'Copy link';

  @override
  String get projectsOnboardingDesktopLinkCopied => 'Link copied to clipboard';

  @override
  String get projectsOnboardingEmailLink => 'Email me the link';

  @override
  String get projectsOnboardingEmailLinkSentTitle => 'Email sent';

  @override
  String projectsOnboardingEmailLinkSentBody(String email) {
    return 'We sent the link to $email. Open it on your computer.';
  }

  @override
  String get projectsOnboardingEmailLinkNoEmailTitle => 'No email on your account';

  @override
  String get projectsOnboardingEmailLinkNoEmailBody =>
      'Your account has no email address to send to. Send or copy the link above instead.';

  @override
  String get projectsOnboardingEmailLinkLimitTitle => 'Daily limit reached';

  @override
  String get projectsOnboardingEmailLinkLimitBody =>
      'You can\'t get more emails with the link today. Try again tomorrow, or send or copy the link above.';

  @override
  String get projectsOnboardingEmailLinkFailedTitle => 'Couldn\'t send the email';

  @override
  String get projectsOnboardingEmailLinkFailedBody => 'Something went wrong. Try again in a moment.';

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
  String get projectsOnboardingStartStepNewWindow => 'Open a new terminal window, then run:';

  @override
  String get projectsOnboardingStartStepInfo => 'Leave it running while you use Sesori from your phone.';

  @override
  String get projectsOnboardingStepInfoSemantics => 'More information';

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
  String computerMenuWaiting(int count) {
    return '$count waiting';
  }

  @override
  String computerMenuOfflineLastSeen(String lastSeen) {
    return 'Offline · last seen $lastSeen';
  }

  @override
  String linkedComputerAlertTitle(String name) {
    return '$name is now linked';
  }

  @override
  String computerRemovedAlertTitle(String name) {
    return '“$name” was removed from your account.';
  }

  @override
  String get computerRemovedAlertUnnamedTitle => 'The computer you used was removed from your account.';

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
  String get homeComputerButtonLooking => 'Still looking for your computer.';

  @override
  String get homeComputerButtonNoneSetup => 'No computer connected yet. Follow the steps below.';

  @override
  String homeComputerButtonNoneOffline(String action) {
    return 'No computer connected. Tap \"$action\".';
  }

  @override
  String get homeComputerButtonLoadFailed => 'Couldn\'t load your computers.';

  @override
  String get computersTitle => 'Computers';

  @override
  String get computersLoading => 'Loading your computers';

  @override
  String get computersLoadFailed => 'Couldn\'t load your computers';

  @override
  String get computersRetry => 'Retry';

  @override
  String get computersEmpty => 'No computer connected yet.';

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
  String get connectionRefused => 'Sesori couldn\'t connect securely to your computer.';

  @override
  String get connectionRefusedNeedsUpdate => 'Update Sesori on your computer, then reconnect.';

  @override
  String get connectionReconnectingTitle => 'Reconnecting…';

  @override
  String get bridgeDisconnectedTitle => 'Bridge disconnected';

  @override
  String connectionRestartingTitle(String computerName) {
    return '$computerName is restarting to update';
  }

  @override
  String get connectionRestartSlowTitle => 'This is taking longer than usual';

  @override
  String connectionRestartSlowDesktop(String computerName) {
    return 'If Sesori Desktop doesn\'t come back, open it on $computerName.';
  }

  @override
  String connectionRestartSlowBridge(String computerName) {
    return 'If the bridge doesn\'t come back, check it on $computerName.';
  }

  @override
  String connectionRestartNotBackTitle(String computerName) {
    return '$computerName hasn\'t come back since the restart';
  }

  @override
  String connectionRestartNotBackDesktop(String computerName) {
    return 'The app can\'t see why from here. Open Sesori Desktop on $computerName to check.';
  }

  @override
  String connectionRestartNotBackBridge(String computerName) {
    return 'The app can\'t see why from here. Check the bridge on $computerName.';
  }

  @override
  String connectionRestartNotBackDesktopShort(String computerName) {
    return '$computerName hasn\'t come back since the restart. Open Sesori Desktop there to check.';
  }

  @override
  String connectionRestartNotBackBridgeShort(String computerName) {
    return '$computerName hasn\'t come back since the restart. Check the bridge there.';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String settingsAccountSignedInWith(String provider) {
    return 'Signed in with $provider';
  }

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountMessage => 'This signs you out on all devices and computers. You can\'t undo it.';

  @override
  String get deleteAccountDeletedLabel => 'What gets deleted';

  @override
  String get deleteAccountDeletedSignIn => 'Your sign-in and device list';

  @override
  String get deleteAccountDeletedNotifications => 'Notification settings';

  @override
  String get deleteAccountDeletedFeedback => 'Feedback';

  @override
  String get deleteAccountKeptLabel => 'What stays on your computer';

  @override
  String get deleteAccountKeptWork => 'Chats, projects and agents';

  @override
  String get deleteAccountKeptSignIns => 'Sign-ins of your AI tools';

  @override
  String get deleteAccountLater =>
      'Issue reports, their copies in our issue tracker and your usage statistics are deleted afterwards.';

  @override
  String get deleteAccountCancel => 'Cancel';

  @override
  String get deleteAccountContinue => 'Continue';

  @override
  String get deleteAccountSignInTitle => 'Sign in again';

  @override
  String get deleteAccountSignInMessage => 'Confirm it\'s you. Your account is deleted right after.';

  @override
  String deleteAccountProviderAccount(String provider) {
    return '$provider account';
  }

  @override
  String get deleteAccountDifferentAccount => 'That\'s a different account. Sign in with this one:';

  @override
  String get deleteAccountSignInAction => 'Sign in and delete';

  @override
  String get deleteAccountDeletingTitle => 'Deleting account';

  @override
  String get deleteAccountDeletingMessage => 'This takes a few seconds.';

  @override
  String get deleteAccountFailedTitle => 'Not deleted';

  @override
  String get deleteAccountFailedMessage => 'Something went wrong. Your account is still there.';

  @override
  String get deleteAccountUnclearTitle => 'We couldn\'t reach Sesori';

  @override
  String get deleteAccountUnclearMessage => 'Your account may already be deleted. Try again to find out.';

  @override
  String get deleteAccountClose => 'Close';

  @override
  String get deleteAccountRetry => 'Try again';

  @override
  String get accountDeletedTitle => 'Account deleted';

  @override
  String get accountDeletedAppleAccessLeft =>
      'Apple didn\'t confirm that Sesori\'s access was removed. You can remove Sesori in your Apple account settings.';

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
  String get settingsDesktopRestartRunningTitle => 'Restarting to update';

  @override
  String settingsDesktopRestartReady(String version) {
    return 'Sesori Desktop $version is ready';
  }

  @override
  String get settingsDesktopRestartScheduled => 'Restarts when idle';

  @override
  String get settingsDesktopRestartScheduledLegacy => 'Restarts after 15 quiet minutes';

  @override
  String get settingsDesktopRestartCancel => 'Cancel';

  @override
  String settingsDesktopRestartWaiting(String what) {
    return 'Waiting for $what';
  }

  @override
  String restartWaitCommands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commands',
      one: '1 command',
    );
    return '$_temp0';
  }

  @override
  String restartWaitSubAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-agents',
      one: '1 sub-agent',
    );
    return '$_temp0';
  }

  @override
  String restartWaitRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count answers from you',
      one: '1 answer from you',
    );
    return '$_temp0';
  }

  @override
  String restartWaitSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions to finish',
      one: '1 session to finish',
    );
    return '$_temp0';
  }

  @override
  String restartWaitQuiet(String harnesses) {
    return '15 quiet minutes in $harnesses';
  }

  @override
  String get restartWaitActivityUnknown => 'a clear read of what\'s running';

  @override
  String settingsDesktopRestartStopping(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stopping $count agents…',
      one: 'Stopping 1 agent…',
      zero: 'Restarting Sesori Desktop…',
    );
    return '$_temp0';
  }

  @override
  String settingsDesktopRestartInstalling(String version) {
    return 'Installing $version and restarting…';
  }

  @override
  String get settingsDesktopRestartReconnecting => 'Reconnecting…';

  @override
  String settingsDesktopRestartUpdated(String version) {
    return 'Updated to $version';
  }

  @override
  String get settingsDesktopRestartSheetTitle => 'Restart to update?';

  @override
  String settingsDesktopRestartSheetReady(String version) {
    return 'Sesori Desktop $version is downloaded and ready to install.';
  }

  @override
  String settingsDesktopRestartSheetScheduled(String version) {
    return 'Sesori Desktop restarts into $version once no session has run for 15 minutes.';
  }

  @override
  String settingsDesktopRestartSheetScheduledLossAware(String version) {
    return 'Sesori Desktop restarts into $version once nothing would be lost.';
  }

  @override
  String settingsDesktopRestartSheetWaiting(String version, String what) {
    return 'Version $version is waiting for $what.';
  }

  @override
  String get restartImpactUnknown => 'Commands that are still running may stop.';

  @override
  String restartImpactCommands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restarting stops $count commands. They don\'t start again by themselves.',
      one: 'Restarting stops 1 command. It doesn\'t start again by itself.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactNamedCommands(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restarting stops $count commands: $names. They don\'t start again by themselves.',
      one: 'Restarting stops 1 command: $names. It doesn\'t start again by itself.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactResumableSubAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-agents stop. Their agents may be able to pick them up again.',
      one: '1 sub-agent stops. Its agent may be able to pick it up again.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactSubAgents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-agents stop. Their agents may have to start them again.',
      one: '1 sub-agent stops. Its agent may have to start it again.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactCutOffChats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count older chats stop before they have finished.',
      one: '1 older chat stops before it has finished.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests waiting for your answer go away. The agents have to ask again.',
      one: '1 request waiting for your answer goes away. The agent has to ask again.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactSecrets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secrets kept only until a restart: you\'ll have to enter them again.',
      one: '1 secret kept only until a restart: you\'ll have to enter it again.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactScheduledJobs(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count scheduled jobs stop: $names.',
      one: '1 scheduled job stops: $names.',
    );
    return '$_temp0';
  }

  @override
  String restartImpactUnseenToo(String harnesses) {
    return 'Commands running in $harnesses may stop too. Sesori can\'t see them.';
  }

  @override
  String restartImpactUnseen(String harnesses) {
    return 'Commands running in $harnesses may stop. Sesori can\'t see them.';
  }

  @override
  String restartImpactUnsentFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files you attached but haven\'t sent are removed. The text stays.',
      one: '1 file you attached but haven\'t sent is removed. The text stays.',
    );
    return '$_temp0';
  }

  @override
  String restartStoppingCommands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stopping $count commands…',
      one: 'Stopping 1 command…',
    );
    return '$_temp0';
  }

  @override
  String restartStoppingAgentsAndCommands(String agents, String commands) {
    return 'Stopping $agents and $commands…';
  }

  @override
  String restartStoppingAgentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents',
      one: '1 agent',
    );
    return '$_temp0';
  }

  @override
  String restartStoppingCommandCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commands',
      one: '1 command',
    );
    return '$_temp0';
  }

  @override
  String get restartImpactAgentsGoOn => 'Sesori\'s agents go on by themselves.';

  @override
  String get restartImpactAgentsRepeatStep => 'Agents go on after the restart and repeat the step they were in.';

  @override
  String restartImpactNamesAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String restartImpactNamesAndMore(String names, int count) {
    return '$names and $count more';
  }

  @override
  String restartImpactNamesOr(String first, String last) {
    return '$first or $last';
  }

  @override
  String get settingsDesktopRestartSheetIdleRule => 'Restart when idle waits until no session has run for 15 minutes.';

  @override
  String get settingsDesktopRestartSheetLossRule => 'Restart when idle waits until nothing would be lost.';

  @override
  String settingsDesktopRestartSheetLossAndQuietRule(String harnesses) {
    return 'Restart when idle waits until nothing would be lost, and for 15 quiet minutes in $harnesses.';
  }

  @override
  String get settingsDesktopRestartSheetFilesRule => 'It doesn\'t wait for files you haven\'t sent.';

  @override
  String get settingsDesktopRestartSheetSecretAndFilesRule =>
      'It doesn\'t wait for secrets kept only until a restart or files you haven\'t sent.';

  @override
  String get settingsDesktopRestartSheetSecretRule => 'It doesn\'t wait for secrets kept only until a restart.';

  @override
  String get settingsDesktopRestartNow => 'Restart now';

  @override
  String get settingsDesktopRestartWhenIdle => 'Restart when idle';

  @override
  String get settingsDesktopRestartCancelScheduled => 'Cancel scheduled restart';

  @override
  String get settingsDesktopRestartSheetCancel => 'Cancel';

  @override
  String get settingsDesktopRestartSheetKeepWaiting => 'Keep waiting';

  @override
  String get settingsDesktopRestartFailed => 'Couldn\'t reach Sesori Desktop. Try again.';

  @override
  String settingsDesktopRestartNotRestarted(String computerName) {
    return 'Sesori Desktop didn\'t restart. Try again, or restart it on $computerName.';
  }

  @override
  String get settingsDesktopRestartCancelFailed => 'Couldn\'t cancel the scheduled restart. Try again.';

  @override
  String get settingsHostUpdateTitle => 'Updates';

  @override
  String get settingsHostUpdateIdle => 'Check for updates';

  @override
  String get settingsHostUpdateChecking => 'Checking and installing…';

  @override
  String get settingsHostUpdateUpToDate => 'Up to date';

  @override
  String settingsHostUpdateInstalled(String version) {
    return 'Sesori Bridge $version installed · Restart the bridge on that computer to finish';
  }

  @override
  String get settingsHostUpdateSystemManaged => 'Updates come through the system\'s software updates';

  @override
  String get settingsHostUpdateNeedsActionOnComputer =>
      'Installing this update needs a password on that Mac. Choose Check for updates in Sesori there.';

  @override
  String get settingsHostUpdateDevelopmentBuild => 'This is a development build, so it doesn\'t update itself';

  @override
  String get settingsHostUpdateNotManagedInstall =>
      'This bridge wasn\'t set up by the installer, so it can\'t update itself';

  @override
  String get settingsHostUpdateNpmPackage =>
      'This bridge runs straight from its npm package, so it can\'t update itself';

  @override
  String settingsHostUpdateFailed(String detail) {
    return 'Couldn\'t update: $detail';
  }

  @override
  String get settingsHostUpdateLoadFailed => 'Couldn\'t load the update status. Tap to try again.';

  @override
  String get settingsHostUpdateBridgeTooOld => 'Update the bridge to check from here';

  @override
  String get settingsHostUpdateUnknown => 'Couldn\'t read the update status';

  @override
  String get settingsHostUpdateBusy => 'Already checking for updates';

  @override
  String get settingsHostUpdateOffline => 'That computer is offline';

  @override
  String get settingsHostUpdateCheckFailed => 'Couldn\'t reach that computer. Try again.';

  @override
  String get settingsHostRestartSheetTitle => 'Restart Sesori Bridge';

  @override
  String settingsHostRestartSheetIntro(String version, String computerName) {
    return 'Sesori Bridge $version is installed on $computerName. It starts the next time the bridge restarts. Sessions running on that computer stop when it restarts.';
  }

  @override
  String get settingsHostRestartSheetThatComputer => 'that computer';

  @override
  String get settingsHostRestartSheetTerminal => 'In the bridge\'s terminal, press Ctrl+C, then run:';

  @override
  String get settingsHostRestartSheetDone => 'Done';

  @override
  String settingsHostUpdateInstalledRestartable(String version) {
    return 'Sesori Bridge $version installed · Restart to update';
  }

  @override
  String settingsHostRestartSheetRestartableIntro(String version, String computerName) {
    return 'Sesori Bridge $version is installed on $computerName.';
  }

  @override
  String get settingsHostRestartSheetRestartableAfter => 'systemd starts the bridge again on the new version.';

  @override
  String get settingsHostRestartNow => 'Restart now';

  @override
  String get settingsHostRestartCancel => 'Cancel';

  @override
  String get settingsHostRestartFailed => 'Couldn\'t restart the bridge. Try again.';

  @override
  String settingsHostRestartNotRestarted(String computerName) {
    return 'The bridge didn\'t restart. Try again, or restart it on $computerName.';
  }

  @override
  String get settingsHostRestartUnavailable =>
      'This bridge can\'t restart from here any more. Restart it on that computer.';

  @override
  String get settingsHostRestartStopping => 'Restarting Sesori Bridge…';

  @override
  String settingsHostRestartStarting(String version) {
    return 'Starting Sesori Bridge $version…';
  }

  @override
  String get settingsHostRestartReconnecting => 'Reconnecting…';

  @override
  String settingsHostRestartUpdated(String version) {
    return 'Updated to $version';
  }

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
  String get settingsSectionBridge => 'Bridge';

  @override
  String get settingsYoloTitle => 'YOLO mode';

  @override
  String get settingsYoloDescription =>
      'Approves tool permissions in sessions started outside Sesori, unless a session is set to ask. Sesori and its agents automatically approve tool permissions regardless of this setting.';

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
  String harnessManagementInstallDownloadingMegabytesOfTotal(int received, int total) {
    return 'Downloading $received / $total MB';
  }

  @override
  String harnessManagementInstallDownloadingMegabytes(int received) {
    return 'Downloading $received MB';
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
  String harnessAuthenticationSheetTitle(String harness) {
    return 'Log in to $harness';
  }

  @override
  String get harnessAuthenticationSecurityDescription =>
      'Only continue if you started this login. Sesori will open the harness provider\'s secure website; verify the address before entering the code.';

  @override
  String get harnessAuthenticationSecuritySemantics =>
      'Security notice. Only continue if you started this login. Verify the website address before entering the code.';

  @override
  String get harnessAuthenticationBrowserInstructions =>
      'Only continue if you started this login. Verify the provider\'s website address before signing in.';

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
  String harnessAuthenticationAppliesAfterRestart(String harness) {
    return '$harness switches after it restarts.';
  }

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
  String get harnessAuthenticationCodeNotCopied => 'The code wasn\'t copied. Enter it by hand on the website.';

  @override
  String get harnessAuthenticationCopyCodeAndOpen => 'Copy code to clipboard and open secure website';

  @override
  String get harnessAuthenticationWaiting => 'Waiting for you to sign in…';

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
  String get harnessAuthenticationLinkWaiting => 'Sign in on the page, then come back here.';

  @override
  String get harnessAuthenticationMatchingCode => 'The page should show this code';

  @override
  String harnessAuthenticationPageSite(String address) {
    return 'The page is on $address.';
  }

  @override
  String get harnessAuthenticationPageClosed => 'The sign-in page closed before you finished.';

  @override
  String get harnessAuthenticationOpenPageAgain => 'Open the sign-in page again';

  @override
  String get harnessAuthenticationUseCode => 'Use a code instead';

  @override
  String get harnessAuthenticationGettingCode => 'Getting a code…';

  @override
  String get harnessAuthenticationRequestFailed => 'Check your connection and try again.';

  @override
  String harnessAuthenticationFailedOnComputer(String harness) {
    return '$harness sign-in failed on your computer. Try again.';
  }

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
  String get harnessesSetupChecking => 'Checking…';

  @override
  String get harnessesSetupUnavailable => 'Unavailable';

  @override
  String get harnessesStatusDisabled => 'Disabled';

  @override
  String get harnessesStatusBlocked => 'Blocked';

  @override
  String get harnessesStatusStarting => 'Starting';

  @override
  String get harnessesStatusDegraded => 'Needs attention';

  @override
  String get harnessesStatusStopping => 'Stopping';

  @override
  String get harnessesStatusFailed => 'Failed';

  @override
  String get harnessesStatusUnknown => 'Unknown';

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
  String get settingsBasicUsageAnalyticsDescription =>
      'Share basic feature usage and token counts, never your code or messages.';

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
  String get settingsPrivacyNote =>
      'Sesori doesn\'t collect or store your session histories. The AI providers you choose process what your agents send them.';

  @override
  String get legalDocumentRetry => 'Retry';

  @override
  String get startupProblemMessage => 'Sesori couldn\'t finish starting.';

  @override
  String get startupProblemRetry => 'Retry';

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
  String get notificationCategoryConnectionStatus => 'Connection status';

  @override
  String get notificationCategoryConnectionStatusDescription => 'Bridge online and offline status changes';

  @override
  String get notificationCategorySystemUpdate => 'Setup reminders';

  @override
  String get notificationSectionSesori => 'Sesori';

  @override
  String get notificationInboxThreshold => 'Questions and To-dos';

  @override
  String get notificationInboxThresholdSheetSubtitle => 'Choose which priorities notify this device.';

  @override
  String get notificationInboxThresholdOff => 'Off';

  @override
  String get notificationInboxThresholdUrgent => 'Urgent only';

  @override
  String get notificationInboxThresholdHigh => 'High and urgent';

  @override
  String get notificationInboxThresholdNormal => 'Normal and above';

  @override
  String get notificationInboxThresholdAll => 'All';

  @override
  String get notificationInboxThresholdDefault => 'Default';

  @override
  String get notificationAgentRequested => 'Alerts you asked for';

  @override
  String get notificationAgentRequestedDescription => 'When an agent finds something you asked to hear about';

  @override
  String get notificationAgentUrgent => 'Urgent alerts';

  @override
  String get notificationAgentUrgentDescription => 'When an agent sees something critical that can\'t wait';

  @override
  String get notificationPermissionOffTitle => 'Notifications are off for Sesori';

  @override
  String get notificationPermissionOffDescription =>
      'If you\'d like alerts on this phone, you can turn them on in Settings.';

  @override
  String get notificationPermissionOpenSettings => 'Open settings';

  @override
  String get sessionListUnknownDate => 'Unknown date';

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
  String sesoriTalkToSesori(String names) {
    return '$names messaged Sesori';
  }

  @override
  String sesoriTalkFromSesori(String names) {
    return 'Sesori messaged $names';
  }

  @override
  String get sesoriTalkFromSesoriToAgent => 'Sesori messaged an agent';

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
  String agentMessageFromSesori(String agentName) {
    return 'Sesori → $agentName';
  }

  @override
  String agentMessageToSesori(String agentName) {
    return '$agentName → Sesori';
  }

  @override
  String agentMessageReplyFrom(String name) {
    return 'Reply from $name';
  }

  @override
  String get agentMessageActions => 'Message actions';

  @override
  String get agentMessagePreview => 'Preview';

  @override
  String agentMessageOpenAgent(String agentName) {
    return 'Open $agentName';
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
  String sesoriNoticeDutyOutputAddedBody(String itemName) {
    return 'Added new output to “$itemName”.';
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
    return 'You sent “$title” back to refine';
  }

  @override
  String sesoriNoticeHarnessChanged(String harnessName) {
    return 'Moved to $harnessName';
  }

  @override
  String get sesoriNoticeHarnessChangedBody => 'Earlier conversation';

  @override
  String sesoriOneOffTaskStarted(String name) {
    return 'Started “$name”';
  }

  @override
  String sesoriOneOffTaskDone(String name, String harnessName) {
    return '“$name” is done · $harnessName';
  }

  @override
  String sesoriOneOffTaskNotFinished(String name, String harnessName) {
    return '“$name” didn\'t finish · $harnessName';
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
  String sessionDetailStopNotAcceptedUnconfirmedMessage(String harness) {
    return '$harness is still working on a turn from before Sesori restarted, and it didn’t confirm the stop. Try again, or wait for it to finish.';
  }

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
  String get sessionDetailToolRanScript => 'Ran a script';

  @override
  String get sessionDetailToolRunScript => 'Run a script';

  @override
  String sesoriToolMessagedAgent(String agentName) {
    return 'Messaged $agentName';
  }

  @override
  String get sesoriToolMessagedAnAgent => 'Messaged an agent';

  @override
  String get sesoriToolMessagedSesori => 'Messaged Sesori';

  @override
  String get sesoriToolSentPage => 'Sent a page';

  @override
  String get sesoriToolFiledQuestionPage => 'Filed a question page';

  @override
  String sesoriToolFiledNamedQuestionPage(String title) {
    return 'Filed page “$title”';
  }

  @override
  String get sesoriToolFiledTodo => 'Filed a To-do';

  @override
  String get sesoriToolCreatedDuty => 'Created a duty';

  @override
  String sesoriToolCreatedNamedDuty(String name) {
    return 'Created duty “$name”';
  }

  @override
  String get sesoriToolCreatedAgent => 'Created an agent';

  @override
  String get sesoriToolSetAgentModel => 'Changed an agent\'s model';

  @override
  String get sesoriToolWatchingPr => 'Watching a PR';

  @override
  String sesoriToolWatchingPrNumber(String pr) {
    return 'Watching #$pr';
  }

  @override
  String get sesoriToolRepliedOnPr => 'Replied on a PR';

  @override
  String get sesoriToolScheduledWakeup => 'Scheduled a wake-up';

  @override
  String get sesoriToolReadBrief => 'Read its brief';

  @override
  String sesoriToolCalling(String tool) {
    return 'Sesori › $tool';
  }

  @override
  String sesoriToolUsed(String tool) {
    return 'Used Sesori: $tool';
  }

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
  String filePreviewMegabytes(String count) {
    return '$count MB';
  }

  @override
  String filePreviewGigabytes(String count) {
    return '$count GB';
  }

  @override
  String filePreviewOverLimit(String name, String size) {
    return '$name is $size';
  }

  @override
  String get filePreviewOverLimitBody => 'Files over 20 MB load only when you ask.';

  @override
  String filePreviewLoadAnyway(String size) {
    return 'Load anyway · $size';
  }

  @override
  String filePreviewPlay(String size) {
    return 'Play · $size';
  }

  @override
  String filePreviewLoaded(String loaded, String total) {
    return '$loaded of $total';
  }

  @override
  String get filePreviewCancel => 'Cancel';

  @override
  String get filePreviewConnectionLost => 'Connection lost. It goes on by itself once it’s back.';

  @override
  String get filePreviewChanged => 'It changed on your computer while it was loading.';

  @override
  String get filePreviewOtherComputer => 'This file is on another computer.';

  @override
  String get filePreviewTryAgain => 'Try again';

  @override
  String get filePreviewNoSpacePhone => 'Not enough free space on this phone';

  @override
  String get filePreviewNoSpaceComputer => 'Not enough free space on this computer';

  @override
  String filePreviewNoSpaceBody(String name, String size, String free) {
    return '$name needs $size, and $free are free. Free up some space, then try again.';
  }

  @override
  String filePreviewFirstPart(String loaded, String total) {
    return 'First $loaded of $total';
  }

  @override
  String get filePreviewLoadMore => 'Load more';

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
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString prompts',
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
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString matches',
      one: '1 match',
      zero: 'No matches',
    );
    return '$_temp0';
  }

  @override
  String get transcriptPromptsSearchingEarlier => 'Searching earlier prompts…';

  @override
  String get transcriptPromptsSearchEarlierFailed => 'Couldn\'t search this chat';

  @override
  String get transcriptPromptsSearchRetry => 'Retry';

  @override
  String get transcriptPromptsGoToDate => 'Go to a date';

  @override
  String get transcriptPromptsGo => 'Go';

  @override
  String get transcriptPromptsLoadFailed => 'Couldn\'t load your prompts. Check your connection and try again.';

  @override
  String get transcriptSearchHint => 'Search messages';

  @override
  String get transcriptSearchAll => 'All';

  @override
  String get transcriptSearchAuthorYou => 'You';

  @override
  String get transcriptSearchRepliesPending => 'Only your messages can be searched right now.';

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
  String get sessionDetailQueueCancellationFailed =>
      'Cancellation was not confirmed. The message may already have been sent.';

  @override
  String get sessionDetailQueueRemovalFailed => 'Couldn’t remove the message. Try again.';

  @override
  String get sessionDetailTakeBackFailed => 'Couldn’t take the message back. Try again.';

  @override
  String get sessionDetailTakeBackOtherEditOpen => 'Finish or cancel your other edit first.';

  @override
  String get sessionDetailTakeBackAlreadySent => 'This message was already sent.';

  @override
  String get sessionDetailRemovingMessage => 'Removing…';

  @override
  String get sessionDetailSendingMessage => 'Sending';

  @override
  String sessionDetailSendingToHarness(String harnessName) {
    return 'Sending to $harnessName…';
  }

  @override
  String get sessionDetailSendFailed => 'Couldn’t send';

  @override
  String get sessionDetailMayNotHaveBeenSent => 'May not have been sent';

  @override
  String get sessionDetailSendFailedOptionsChanged =>
      'An option this message uses is no longer available. Remove it and send it again.';

  @override
  String sessionDetailSendFailedModelUnavailable(String model) {
    return 'The model “$model” is no longer available. Check the model and effort below, then retry.';
  }

  @override
  String sessionDetailSendFailedEffortUnavailable(String effort) {
    return 'The effort “$effort” is no longer available. Check the model and effort below, then retry.';
  }

  @override
  String sessionDetailSendFailedAgentUnavailable(String agent) {
    return 'The agent “$agent” is no longer available. Pick another one, then retry.';
  }

  @override
  String sessionDetailSendFailedCommandUnavailable(String command) {
    return 'The command “/$command” is no longer available. Remove this message and send it another way.';
  }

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
  String get sessionDetailCancelQueued => 'Cancel';

  @override
  String get sessionDetailRemoveQueued => 'Remove';

  @override
  String get sessionDetailEditQueued => 'Edit';

  @override
  String get sessionDetailOptionsModel => 'Model';

  @override
  String get sessionDetailOptionsMode => 'Mode';

  @override
  String get sessionDetailOptionsModelAndMode => 'Model and mode';

  @override
  String get sessionDetailOptionsLocked => 'You can change these once the session has started.';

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
  String get sessionListPinned => 'Pinned';

  @override
  String get sessionListDeleteConfirmCancel => 'Cancel';

  @override
  String get loginLabel => 'Welcome to Sesori';

  @override
  String get loginHeadlineLead => 'Your computer\'s AI,';

  @override
  String get loginHeadlineTail => 'in your pocket.';

  @override
  String get loginBody =>
      'Sesori runs AI agents on your Mac, Linux or Windows computer, using Claude Code, Codex or another AI tool you have. You\'ll connect it next.';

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
  String get loginAuthenticationFailedTitle => 'Sign-in failed';

  @override
  String get loginError => 'Please try again.';

  @override
  String get loginEmailPasswordMismatch => 'That email and password don\'t match.';

  @override
  String get loginTooManyTries => 'Too many tries. Wait a minute and try again.';

  @override
  String get loginServerUnreachable => 'Couldn\'t reach Sesori. Check your connection and try again.';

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
  String get loginOpenPageAgain => 'Open the page again';

  @override
  String get loginCancel => 'Cancel';

  @override
  String get loginOtherWaysToSignIn => 'Other ways to sign in';

  @override
  String get sesoriTagline => 'Your agents, in one conversation';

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
  String get sessionListAwaitingInput => 'Awaiting input';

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
  String get voiceEngineAdvancedModel => 'Google\'s new model';

  @override
  String get voiceEngineNotDownloaded => 'Today\'s recognizer: the model isn\'t downloaded yet';

  @override
  String get voiceEngineNeedsUnmeteredNetwork =>
      'Today\'s recognizer: the model needs an unmetered network to download';

  @override
  String get voiceEngineNotOnThisPhone => 'Today\'s recognizer: the model isn\'t available on this phone';

  @override
  String get voiceEngineFailed => 'Today\'s recognizer: the model failed';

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
  String get voiceErrorTooMany => 'Too many recordings in a short time. Wait a minute, then try again.';

  @override
  String get voiceStopRecording => 'Stop recording';

  @override
  String get voiceFinishFirst => 'Finish recording first.';

  @override
  String get voiceRetryFirst => 'Retry or discard your recording first.';

  @override
  String get voiceTooLateTitle => 'This is already closed. What you said wasn\'t added.';

  @override
  String get voicePageChangedTitle => 'This page has changed. What you said wasn\'t added.';

  @override
  String get voiceTodoChangedTitle => 'This To-do has changed. What you said wasn\'t added.';

  @override
  String get voiceElsewhereTitle => 'This is on another computer now. What you said wasn\'t added.';

  @override
  String get voiceTooLateCopy => 'Copy text';

  @override
  String get voiceHoldToSpeak => 'Hold the button while you speak.';

  @override
  String get voiceRecordingLimitReached => 'Recording limit reached (15 minutes)';

  @override
  String get questionReplyFailed => 'Failed to send answer. Please try again.';

  @override
  String get questionRejectFailed => 'Failed to reject question. Please try again.';

  @override
  String get permissionReplyFailed => 'Failed to send permission response. Please try again.';

  @override
  String get permissionReplyTooLate => 'Too late: nobody answered in time, so this step wasn\'t run';

  @override
  String get permissionReplyTooLateOrRefused => 'Too late: refused or not answered in time, so this step wasn\'t run';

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
  String get renameSave => 'Save';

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
  String sessionDetailHarnessInstallingReason(String harnessName) {
    return '$harnessName is installing…';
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
    return 'Checking $harnessName…';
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
  String get diffPermissionAlwaysTitle => 'Always approve this kind of request?';

  @override
  String get diffPermissionAlwaysConsequence => 'Future matching requests will run without asking.';

  @override
  String get diffPermissionAlwaysHint =>
      'What counts as matching depends on the harness. You can change it in the harness\'s own settings.';

  @override
  String diffPermissionAlwaysHintNamed(String harness) {
    return 'What counts as matching depends on $harness. You can change it in $harness\'s settings.';
  }

  @override
  String diffPermissionAlwaysHintMatching(String harness) {
    return 'What counts as matching depends on $harness.';
  }

  @override
  String diffPermissionAlwaysHintThisChat(String harness) {
    return 'What counts as matching depends on $harness. It lasts for this chat.';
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
  String get sessionDetailTurnStopped => 'Stopped';

  @override
  String get sessionDetailTurnPermissionRefused => 'You didn\'t allow this step';

  @override
  String get sessionDetailFormDeclined => 'Sesori declined a form';

  @override
  String sessionDetailFormDeclinedSecret(String server) {
    return '$server asked for something secret';
  }

  @override
  String get sessionDetailFormDeclinedSecretUnnamed => 'A tool asked for something secret';

  @override
  String sessionDetailFormDeclinedUnsupported(String server) {
    return 'It can\'t show what $server asked for';
  }

  @override
  String get sessionDetailFormDeclinedUnsupportedUnnamed => 'It can\'t show what a tool asked for';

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
  String get sessionDetailContinueAlreadyContinued => 'This answer was already continued.';

  @override
  String get sessionDetailCompactionStopped => 'Compaction stopped';

  @override
  String get sessionDetailCompactionTurnEnded => 'the turn ended first';

  @override
  String sessionDetailCompactionFreedTokens(String tokens) {
    return 'freed $tokens tokens';
  }

  @override
  String get sessionDetailCompactionAuto => 'auto';

  @override
  String get chatLinkCopyLink => 'Copy link';

  @override
  String get chatLinkCopyPath => 'Copy path';

  @override
  String get chatLinkRevealMacOS => 'Reveal in Finder';

  @override
  String get chatLinkRevealWindows => 'Show in File Explorer';

  @override
  String get chatLinkRevealLinux => 'Show in file manager';

  @override
  String get chatLinkRevealFailed => 'Couldn’t show this file';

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
  String get sessionDetailMessageCopied => 'Copied to clipboard';

  @override
  String get projectsOnboardingWhyLede => 'Your AI agents run on your computer.';

  @override
  String get projectsOnboardingWhyBody =>
      'The Bridge securely connects them to Sesori on your phone. It comes with Sesori Desktop, or you can install it from the terminal.';

  @override
  String get projectsOnboardingWhySecureTitle => 'Secure access';

  @override
  String get projectsOnboardingWhySecureSubtitle => 'Your chats are end-to-end encrypted.';

  @override
  String get projectsOnboardingWhyAnywhereTitle => 'Connect from anywhere';

  @override
  String get projectsOnboardingWhyAnywhereSubtitle => 'No shared Wi-Fi required.';

  @override
  String get projectsOnboardingWhyNotifiedTitle => 'Get notified';

  @override
  String get projectsOnboardingWhyNotifiedSubtitle => 'Know when an agent needs you.';

  @override
  String get projectsOnboardingWhyFaqHeader => 'FAQs';

  @override
  String get projectsOnboardingWhyFaqDirectQuestion => 'Why can\'t the app connect directly?';

  @override
  String get projectsOnboardingWhyFaqDirectAnswer =>
      'Sesori and its agents run on your computer, not our servers. The Bridge is the secure link that lets your phone reach them from anywhere.';

  @override
  String get projectsOnboardingWhyFaqPcOnQuestion => 'Does my computer stay on?';

  @override
  String get projectsOnboardingWhyFaqPcOnAnswer =>
      'Your computer needs to be on and running Sesori for your agents to keep working. You can start or stop it whenever you like.';

  @override
  String get projectsOnboardingWhyFaqReadQuestion => 'Can Sesori\'s servers read my chats?';

  @override
  String get projectsOnboardingWhyFaqReadAnswer =>
      'Your chats between phone and computer are end-to-end encrypted: the relay only passes along sealed data it can\'t read. Notifications show a short preview, which passes through our push service and Apple or Google. The AI providers you choose process what your agents send them.';

  @override
  String get projectsOnboardingWhyFaqHistoryQuestion => 'Does Sesori keep my session histories?';

  @override
  String get projectsOnboardingWhyFaqHistoryAnswer =>
      'Sesori doesn\'t collect or store your session histories. The AI providers you choose process what your agents send them. Our privacy policy lists who processes what.';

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
  String harnessesNewerVersion(String version) {
    return '$version is available.\nUpdate it the way you installed it.';
  }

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
  String get harnessesStatusReady => 'Ready to use';

  @override
  String get harnessesStatusWorking => 'Working';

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
  String sessionAutoContinuationOffInSettings(String time) {
    return 'Resets at $time. Turn on Continue after usage limits reset in Settings › Check-ins to continue by itself.';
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
  String get pullRequestWatchAutoMergeSwitch => 'Auto-merge';

  @override
  String get pullRequestWatchAutoMergeDescription => 'Merge once checks and reviews pass';

  @override
  String get pullRequestWatchOpenOnGitHub => 'Open on GitHub';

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
  String get mcpOpenBrowserNoChallenge => 'No sign-in is waiting for the browser. Tap Sign in first.';

  @override
  String get mcpRequestInProgress => 'Wait for the current request to finish.';

  @override
  String get mcpCancelNothingRunning => 'No sign-in of this server is running.';

  @override
  String get mcpCancelInProgress => 'The sign-in is already being cancelled.';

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
  String scheduledTaskDayAndTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String scheduledTaskInZone(String time, String zone) {
    return '$time ($zone)';
  }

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
  String get questionPageReject => 'Reject page';

  @override
  String get questionPageRejectConfirmTitle => 'Reject without sending your answers?';

  @override
  String get questionPageRejectConfirmAction => 'Reject';

  @override
  String get questionPageRejectTitle => 'Reject this page?';

  @override
  String get questionPageRejectNoteLabel => 'Note for Sesori (optional)';

  @override
  String get questionPageRejectNoteHint => 'Why not, or what to do instead';

  @override
  String questionPageRejectNoteTooLong(int max, int length) {
    return 'Keep the note to $max characters or fewer ($length now)';
  }

  @override
  String get questionPageWithdrawnTitle => 'Withdrawn by Sesori';

  @override
  String get questionPageOutcomeClose => 'Close';

  @override
  String questionPageWithdrawn(String reason) {
    return 'Withdrawn by Sesori · $reason';
  }

  @override
  String get questionPageRejectConfirmCancel => 'Cancel';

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
      other: 'The agent sees them as skipped and may ask again.',
      one: 'The agent sees it as skipped and may ask again.',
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
  String questionPageAnswersSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You sent $count answers',
      one: 'You sent 1 answer',
      zero: 'You sent no answers',
    );
    return '$_temp0';
  }

  @override
  String get questionPageAnsweredElsewhere => 'Answered on another device';

  @override
  String get questionPageClosedElsewhere => 'Closed on another device';

  @override
  String get questionPageRejected => 'Rejected';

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
  String get questionPageNeedsPick => 'Pick an option to submit. Your note is kept.';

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
  String get questionPageSecretEphemeralTag => 'Deleted after a day';

  @override
  String get questionPageSecretPersistentTag => 'Kept until you remove it';

  @override
  String get questionPageSecretKeyHint => 'Paste the key';

  @override
  String get questionPageSecretUsername => 'Username';

  @override
  String get questionPageSecretUsernameHint => 'Username or email';

  @override
  String get questionPageSecretPassword => 'Password';

  @override
  String get questionPageSecretShow => 'Show';

  @override
  String get questionPageSecretHide => 'Hide';

  @override
  String get questionPageSecretClear => 'Clear';

  @override
  String get questionPageSecretEphemeralHelper =>
      'Goes only to your computer and is kept in its memory for a day at most. Never saved or shown in the chat.';

  @override
  String get questionPageSecretPersistentHelper =>
      'Goes only to your computer and is stored encrypted there. Never shown in the chat.';

  @override
  String get questionPageSecretHelper => 'Goes only to your computer. Never shown in the chat.';

  @override
  String get secretStorageLinux => 'Kept in a file only your account can read. Not encrypted.';

  @override
  String get questionPageSecretProvided => 'Secret provided';

  @override
  String get questionPageSecretProvidedEphemeral => 'Kept for a day at most, or less once the agent is done with it.';

  @override
  String get questionPageSecretProvidedPersistent =>
      'Stored on your computer until you remove it in Settings › Secrets.';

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
  String get questionPageRejectFailed => 'Couldn\'t reject the page. Try again.';

  @override
  String get questionPageSubmitFailedChanged => 'Couldn\'t send, and the page was updated. Check your answers.';

  @override
  String get questionPageRejectFailedChanged => 'Couldn\'t reject, and the page was updated. Check it first.';

  @override
  String get questionPageUnknownResult => 'Couldn\'t read the reply. Update the app and try again.';

  @override
  String get questionPageSecretNotKept => 'Couldn\'t save the secret. Restart Sesori on your computer.';

  @override
  String get questionPageSecretTooLong => 'Too long to save on this computer.';

  @override
  String get questionPageChanged => 'This page was updated. Your answers are kept; check them.';

  @override
  String get questionPageSubmitSkipRest => 'Submit and skip the rest';

  @override
  String questionPageSendAnswers(int count, int total) {
    return 'Send $count of $total answers';
  }

  @override
  String get questionPageNothingAnswered => 'Answer a question first, or use Refine to write to Sesori.';

  @override
  String get questionPageRefineTitle => 'Refine this page';

  @override
  String get questionPageRefineLabel => 'What should Sesori know or change?';

  @override
  String questionPageRefineHelper(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sesori changes the page and gives it back. Your $count answers stay as they are and aren\'t sent yet.',
      one: 'Sesori changes the page and gives it back. Your answer stays as it is and isn\'t sent yet.',
      zero: 'Sesori changes the page and gives it back.',
    );
    return '$_temp0';
  }

  @override
  String get questionPageRefineSecrets => 'Secrets you typed aren\'t kept. Enter them again when the page is back.';

  @override
  String get questionPageRefineNeedsNote => 'Write what Sesori should know or change';

  @override
  String get questionPageRefineFailed => 'Couldn\'t send your message. Try again.';

  @override
  String get questionPageRefineFailedChanged =>
      'Couldn\'t send your message, and the page was updated. Check it first.';

  @override
  String get questionPageAlreadyWithSesori => 'Sesori is already working on this page. Nothing was sent.';

  @override
  String get questionPageDecisionOnly => 'This page only takes a decision. Pick one and submit.';

  @override
  String get questionPageChangedMarked => 'This page was updated. Check the questions marked Updated.';

  @override
  String get questionPageUpdatedHeading => 'This page was updated';

  @override
  String questionPageSentEarlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count answers sent',
      one: '1 answer sent',
    );
    return '$_temp0';
  }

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
  String get sesoriTabInbox => 'Inbox';

  @override
  String get sesoriTabPullRequests => 'PRs';

  @override
  String sesoriTabWaiting(String tab, int count) {
    return '$tab, $count waiting';
  }

  @override
  String sesoriInboxUpdatedTitle(String title) {
    return '$title, updated';
  }

  @override
  String sesoriInboxUnreadTitle(String title) {
    return '$title, unread';
  }

  @override
  String sesoriTabUnread(String tab, int count) {
    return '$tab, $count unread';
  }

  @override
  String get sesoriHomeMore => 'More';

  @override
  String get sesoriHomeMoreUpdateReady => 'More, a Sesori Desktop update is ready';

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
  String get sesoriWorkListTitle => 'Sesori\'s work list';

  @override
  String get sesoriWorkListRowSubtitle => 'What Sesori is doing and what\'s next';

  @override
  String get sesoriWorkListEmpty => 'Sesori\'s list is empty.';

  @override
  String get sesoriWorkListFooter => 'Only Sesori changes this list. Your own To-dos are in the Inbox.';

  @override
  String get sesoriWorkListLoadFailed => 'Couldn\'t load Sesori\'s work list.';

  @override
  String get sesoriWorkListRefreshFailed => 'Couldn\'t refresh Sesori\'s work list';

  @override
  String get sesoriWorkListRestarting => 'Sesori is restarting.';

  @override
  String get sesoriWorkListRestartingBody => 'Its work list shows once it\'s back.';

  @override
  String get sesoriAgentIdle => 'idle';

  @override
  String get sesoriAgentUsedUp => 'no allowance left';

  @override
  String sesoriAgentUsedUpForModel(String model) {
    return 'no allowance left for $model';
  }

  @override
  String sesoriAgentResets(String when) {
    return 'resets $when';
  }

  @override
  String get sesoriAgentFailed => 'in an error';

  @override
  String get sesoriAgentWorking => 'working';

  @override
  String get sesoriAgentAwaitingInput => 'waiting for you';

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
  String get sesoriAgentRetired => 'retired';

  @override
  String get sesoriAgentsRetired => 'Retired';

  @override
  String sesoriAgentPaused(String reason) {
    return 'paused · $reason';
  }

  @override
  String get sesoriAgentPausedByYou => 'paused by you';

  @override
  String sesoriAgentPausedBySesori(String reason) {
    return 'paused by Sesori · $reason';
  }

  @override
  String sesoriAgentPausedByItself(String reason) {
    return 'paused by itself · $reason';
  }

  @override
  String get sesoriAgentStop => 'Stop';

  @override
  String get sesoriAgentPause => 'Pause';

  @override
  String get sesoriAgentResume => 'Resume';

  @override
  String get sesoriAgentModelDefault => 'Harness default';

  @override
  String get sesoriAgentModelLoadFailed => 'Could not load the models. Reconnect and try again.';

  @override
  String get sesoriAgentModelSetFailed => 'Could not change the model. Reconnect and try again.';

  @override
  String sesoriAgentHarnessUnavailable(String harness) {
    return '$harness cannot start now. Check it in Settings > Harnesses.';
  }

  @override
  String sesoriAgentMoved(String name, String harness) {
    return '$name moved to $harness';
  }

  @override
  String sesoriAiTitle(String name) {
    return '$name\'s AI';
  }

  @override
  String sesoriAiSwitchNote(String name, String harness) {
    return '$name continues in a new conversation on $harness, with this one handed over.';
  }

  @override
  String get sesoriAiSwitchTurnStops => 'Its running turn stops.';

  @override
  String get sesoriAiAccountTurnStops => 'Picking another account stops its running turn first.';

  @override
  String sesoriAiSwitch(String harness) {
    return 'Switch to $harness';
  }

  @override
  String get sesoriAiSwitchBusy => 'Still switching. Wait for it to finish.';

  @override
  String sesoriAiSwitchFailed(String harness) {
    return 'Couldn\'t switch to $harness';
  }

  @override
  String get sesoriAiSwitchRefused =>
      'Its running turn didn\'t stop, or another switch is in progress. Try again in a moment.';

  @override
  String sesoriAiSwitchUnavailable(String harness) {
    return '$harness can\'t run it now. Check it in Settings > Harnesses.';
  }

  @override
  String sesoriAiSwitchLoading(String harness) {
    return 'Loading $harness models…';
  }

  @override
  String get sesoriAiAgentRetired => 'This agent is retired';

  @override
  String get sesoriAiOlderBridge => 'Update Sesori on your computer to change this';

  @override
  String get sesoriAiSwitchOlderBridge => 'Update Sesori on this computer to switch harnesses.';

  @override
  String get sesoriAgentStopFailed => 'Could not stop the agent. Reconnect and try again.';

  @override
  String get sesoriAgentPauseFailed => 'Could not pause the agent. Reconnect and try again.';

  @override
  String get sesoriAgentResumeFailed => 'Could not resume the agent. Reconnect and try again.';

  @override
  String get sesoriAgentPauseOlderBridge => 'Update your bridge to pause and resume agents.';

  @override
  String get sesoriAgentRestarting => 'restarting';

  @override
  String sesoriAgentNextFire(String when) {
    return 'next: $when';
  }

  @override
  String get sesoriAgentTabWork => 'Work';

  @override
  String get sesoriAgentTabSkills => 'Skills';

  @override
  String get sesoriAgentLoadFailed => 'Couldn\'t load this agent.';

  @override
  String get sesoriAgentMissing => 'This agent is gone.';

  @override
  String get sesoriAgentMissingBody => 'It moved to another profile, or its profile closed.';

  @override
  String sesoriWorkOpen(int count) {
    return 'Open · $count';
  }

  @override
  String get sesoriWorkRecurring => 'Duties';

  @override
  String sesoriWorkDone(int count) {
    return 'Done · $count';
  }

  @override
  String get sesoriWorkShowDone => 'Show';

  @override
  String get sesoriWorkHideDone => 'Hide';

  @override
  String get sesoriInboxShowSettled => 'Show';

  @override
  String get sesoriInboxHideSettled => 'Hide';

  @override
  String get sesoriWorkEmpty => 'No work yet.';

  @override
  String get sesoriWorktrees => 'Worktrees';

  @override
  String get sesoriWorktreeRemove => 'Remove';

  @override
  String get sesoriWorktreeRemovable => 'Merged, safe to remove';

  @override
  String get sesoriWorktreeFolderGone => 'Its folder is gone';

  @override
  String sesoriWorktreeKept(String reason) {
    return 'Kept: $reason';
  }

  @override
  String get sesoriWorktreeReasonOutsideRoot => 'outside Sesori\'s worktrees folder';

  @override
  String get sesoriWorktreeReasonOtherAgentInside => 'in use by another agent';

  @override
  String get sesoriWorktreeReasonAgentPaused => 'agent paused';

  @override
  String get sesoriWorktreeReasonAgentRunning => 'agent working';

  @override
  String get sesoriWorktreeReasonAgentHasOpenWork => 'agent has open work';

  @override
  String get sesoriWorktreeReasonUncommittedChanges => 'has local changes';

  @override
  String get sesoriWorktreeReasonOwnEnvFiles => 'has its own .env file';

  @override
  String get sesoriWorktreeReasonCommitsOnNoBranch => 'has commits on no branch';

  @override
  String get sesoriWorktreeReasonNoPullRequest => 'no PR for its branch';

  @override
  String get sesoriWorktreeReasonPullRequestOpen => 'PR not merged';

  @override
  String get sesoriWorktreeReasonPullRequestClosed => 'PR closed without merging';

  @override
  String get sesoriWorktreeReasonCommitsAfterMerge => 'commits after the PR merged';

  @override
  String get sesoriWorktreeReasonPullRequestUnchecked => 'could not check its PR';

  @override
  String get sesoriWorktreeReasonRemovalFailed => 'git could not remove it';

  @override
  String get sesoriWorktreeReasonUnknown => 'update Sesori to see why';

  @override
  String get sesoriWorktreeRemoved => 'Removed the worktree. Its branch stays.';

  @override
  String get sesoriWorktreeForgotten => 'Its folder was already gone, so Sesori stopped tracking it.';

  @override
  String get sesoriWorktreeKeptTitle => 'Kept the worktree';

  @override
  String get sesoriWorktreeRemoveFailed => 'Could not remove the worktree. Reconnect and try again.';

  @override
  String sesoriWorkSubtasksDone(int done, int total) {
    return '$done of $total done';
  }

  @override
  String sesoriWorkBlocked(int count) {
    return 'Blocked · $count';
  }

  @override
  String get sesoriWorkWaitingOn => 'Waiting on';

  @override
  String sesoriWorkLinkPullRequest(String number) {
    return 'PR #$number';
  }

  @override
  String sesoriWorkLinkItem(String item, String agent) {
    return '“$item” ($agent)';
  }

  @override
  String sesoriWorkLinkItemUnowned(String item) {
    return '“$item”';
  }

  @override
  String sesoriWorkLinkTodo(String title) {
    return 'To-do “$title”';
  }

  @override
  String sesoriWorkLinkQuestion(String title) {
    return 'Question “$title”';
  }

  @override
  String sesoriWorkLinkTime(String when) {
    return 'Until $when';
  }

  @override
  String get sesoriWorkLinkUnknown => 'Something a newer app shows';

  @override
  String sesoriWorkLinkRejected(String link) {
    return '$link · rejected';
  }

  @override
  String sesoriWorkLinkCantDo(String link) {
    return '$link · can\'t do';
  }

  @override
  String get sesoriWorkSesoriDecides => 'Sesori decides';

  @override
  String get sesoriWorkLineDone => 'Done';

  @override
  String get sesoriWorkLineNotDone => 'Not done';

  @override
  String get sesoriWorkLineWaiting => 'Waiting';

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
  String get sesoriCalendarOff => 'Off';

  @override
  String get sesoriCalendarFooter => 'Agents create, move and tag these. Ask Sesori in the chat to change them.';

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
  String get sesoriAiLoadFailed => 'Couldn\'t load this agent\'s AI settings. Try again.';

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
      'Agents watch these and fix what comes up. Open one to turn on auto-merge or stop watching it.';

  @override
  String get sesoriPullRequestListLoading => 'Pull requests are still loading, so this one can\'t change yet.';

  @override
  String get sesoriPullRequestListLoadFailed =>
      'Pull requests couldn\'t load, so this one can\'t change here. Reconnect and try again.';

  @override
  String get sesoriPullRequestDetailsHint => 'Opens its details';

  @override
  String get sesoriPullRequestNoLongerWatched => 'This pull request is no longer watched.';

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
  String get sesoriInboxFilterOpen => 'Open';

  @override
  String get sesoriInboxFilterSnoozed => 'Snoozed';

  @override
  String get sesoriInboxFilterDone => 'Done';

  @override
  String get sesoriInboxItemFilter => 'Filter';

  @override
  String get sesoriInboxItemFilterKind => 'Kind';

  @override
  String get sesoriInboxItemFilterAgent => 'Agent';

  @override
  String get sesoriInboxItemFilterPriority => 'Priority';

  @override
  String get sesoriInboxItemFilterAll => 'All';

  @override
  String get sesoriInboxItemFilterEveryone => 'Everyone';

  @override
  String get sesoriInboxItemFilterQuestions => 'Questions';

  @override
  String get sesoriInboxItemFilterTodos => 'To-dos';

  @override
  String get sesoriInboxItemFilterApprovals => 'Approvals';

  @override
  String get sesoriInboxItemFilterBugReports => 'Bug reports';

  @override
  String get sesoriInboxItemFilterClear => 'Clear';

  @override
  String sesoriInboxItemFilterShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count items',
      one: 'Show 1 item',
    );
    return '$_temp0';
  }

  @override
  String get sesoriInboxItemFilterShow => 'Show items';

  @override
  String sesoriInboxItemFilterRemove(String name) {
    return 'Remove filter: $name';
  }

  @override
  String sesoriInboxItemFilterNone(String priority, String type) {
    String _temp0 = intl.Intl.selectLogic(
      priority,
      {
        'urgent': 'urgent ',
        'high': 'high-priority ',
        'normal': 'normal-priority ',
        'whenever': 'whenever-priority ',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      type,
      {
        'question': 'questions',
        'todo': 'to-dos',
        'approval': 'approvals',
        'bugReport': 'bug reports',
        'other': 'items',
      },
    );
    return 'No $_temp0$_temp1';
  }

  @override
  String sesoriInboxItemFilterNoneFrom(String priority, String type, String agent) {
    String _temp0 = intl.Intl.selectLogic(
      priority,
      {
        'urgent': 'urgent ',
        'high': 'high-priority ',
        'normal': 'normal-priority ',
        'whenever': 'whenever-priority ',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      type,
      {
        'question': 'questions',
        'todo': 'to-dos',
        'approval': 'approvals',
        'bugReport': 'bug reports',
        'other': 'items',
      },
    );
    return 'No $_temp0$_temp1 from $agent';
  }

  @override
  String sesoriInboxItemFilterHidesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open items',
      one: '1 open item',
    );
    return 'Your filter hides $_temp0.';
  }

  @override
  String sesoriInboxItemFilterHidesSnoozed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count snoozed items',
      one: '1 snoozed item',
    );
    return 'Your filter hides $_temp0.';
  }

  @override
  String sesoriInboxItemFilterHidesDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count done items',
      one: '1 done item',
    );
    return 'Your filter hides $_temp0.';
  }

  @override
  String sesoriInboxItemFilterHidesWithSesori(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Your filter hides $_temp0 with Sesori.';
  }

  @override
  String get sesoriInboxItemFilterClearAll => 'Clear filter';

  @override
  String get sesoriInboxEmpty => 'Nothing waits for you.';

  @override
  String get sesoriInboxWithSesoriEmpty => 'Nothing is with Sesori.';

  @override
  String get sesoriInboxSnoozedEmpty => 'Nothing is snoozed.';

  @override
  String get sesoriInboxDoneEmpty => 'Nothing is done yet.';

  @override
  String sesoriQuestionChoices(String choices) {
    return 'Answer: $choices';
  }

  @override
  String get sesoriInboxLoadFailed => 'Couldn\'t load them from your computer.';

  @override
  String get sesoriInboxSendFailed => 'Couldn\'t reach your computer. Try again.';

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
  String get sesoriQuestionsAnswered => 'Answered';

  @override
  String get sesoriShowOlderFailed => 'Couldn\'t load older ones. Try again';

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
  String sesoriTodoFor(String agent) {
    return 'for $agent';
  }

  @override
  String sesoriTodoFrom(String agent) {
    return 'from $agent';
  }

  @override
  String sesoriTodoMcpSignIn(String server) {
    return 'Sign in to $server';
  }

  @override
  String sesoriTodoMcpSignInHelp(String server) {
    return 'Opens $server in a browser. This To-do closes by itself once you\'re signed in.';
  }

  @override
  String get sesoriTodoNotNow => 'Not now';

  @override
  String mcpSignInTitle(String server) {
    return 'Sign in to $server';
  }

  @override
  String mcpSignInForAgent(String agent) {
    return 'for $agent';
  }

  @override
  String mcpSignInPurpose(String agent, String server) {
    return '$agent will use your $server account.';
  }

  @override
  String get mcpSignInStepPreparing => 'Getting your computer ready…';

  @override
  String mcpSignInStepPreparingDetail(String agent) {
    return 'Starting $agent\'s session';
  }

  @override
  String get mcpSignInStepReady => 'Computer ready';

  @override
  String get mcpSignInStepApprove => 'Approve access in your browser';

  @override
  String mcpSignInStepApproveDetail(String harness, String agent) {
    return 'The page may say “$harness”: that\'s the tool $agent runs on.';
  }

  @override
  String get mcpSignInBrowserOpening => 'Opening the sign-in page…';

  @override
  String get mcpSignInBrowserBlocked => 'Another sign-in page is open. Close it, then open this one again.';

  @override
  String get mcpSignInBrowserFailed => 'The sign-in page didn\'t open. Open it again.';

  @override
  String get mcpSignInBrowserLost =>
      'The sign-in page lost its connection to Sesori. Close it, then open it again below.';

  @override
  String get mcpSignInStepFinish => 'Finish on your computer';

  @override
  String get mcpSignInOpen => 'Open the sign-in page';

  @override
  String get mcpSignInAt => 'Sign-in at';

  @override
  String mcpSignInElsewhere(String serverHost) {
    return '$serverHost then gets access to your account there.';
  }

  @override
  String get mcpSignInOpenAgain => 'Open the sign-in page again';

  @override
  String get mcpSignInCancel => 'Cancel';

  @override
  String mcpSignInCannotCancel(String harness) {
    return '$harness can\'t stop this sign-in from here';
  }

  @override
  String get mcpSignInCannotCancelDetail =>
      'It ends by itself if you don\'t approve it. You can close this and leave it.';

  @override
  String mcpSignInConnected(String server) {
    return '$server is connected';
  }

  @override
  String mcpSignInConnectedDetail(String agent, String server) {
    return '$agent can use your $server account now. We marked the To-do done and told $agent.';
  }

  @override
  String get mcpSignInDone => 'Done';

  @override
  String get mcpSignInStopped => 'Sign-in wasn\'t finished';

  @override
  String mcpSignInCancelledDetail(String server) {
    return 'You closed the $server page before approving. Nothing changed.';
  }

  @override
  String mcpSignInDeclinedDetail(String server) {
    return 'You declined access on the $server page. Nothing changed.';
  }

  @override
  String mcpSignInExpiredDetail(String server) {
    return 'The $server page expired before you approved. Nothing changed.';
  }

  @override
  String get mcpSignInTryAgain => 'Try again';

  @override
  String get mcpSignInNotNow => 'Not now';

  @override
  String mcpSignInFailed(String server) {
    return 'Couldn\'t connect $server';
  }

  @override
  String mcpSignInProblemSessionNotStarted(String agent) {
    return '$agent\'s session didn\'t start on your computer.';
  }

  @override
  String get mcpSignInProblemOtherSignIn =>
      'Another sign-in is running on your computer. Finish or cancel it, then try again.';

  @override
  String mcpSignInProblemServerNotFound(String agent, String server) {
    return '$agent\'s session has no server called $server.';
  }

  @override
  String mcpSignInProblemNotSupported(String harness, String server) {
    return '$harness can\'t sign in to $server from the app.';
  }

  @override
  String get mcpSignInProblemBridgeTooOld => 'Update Sesori on your computer to sign in from the app.';

  @override
  String get mcpSignInProblemOffline => 'Your computer isn\'t connected. Check that it\'s on and Sesori is running.';

  @override
  String mcpSignInProblemFailedOnComputer(String server) {
    return 'Your computer couldn\'t finish the sign-in. It may be offline, or $server refused the request.';
  }

  @override
  String get mcpSignInProblemUnknown => 'Something went wrong while signing in.';

  @override
  String get mcpSignInDetailsLabel => 'Details for Sesori';

  @override
  String get mcpSignInAskSesori => 'Ask Sesori for help';

  @override
  String mcpSignInHelpNote(String server, String details) {
    return 'Signing in to $server failed: $details. Can you help?';
  }

  @override
  String sesoriTodoNotificationReason(String reason) {
    return 'Why: $reason';
  }

  @override
  String get sesoriTodoOpenChat => 'Open chat';

  @override
  String get sesoriTodoDismiss => 'Dismiss';

  @override
  String get sesoriTodoDone => 'Done';

  @override
  String get sesoriTodoReject => 'Reject';

  @override
  String get sesoriTodoRefine => 'Refine';

  @override
  String get sesoriTodoNoteLabel => 'Note (optional)';

  @override
  String get sesoriTodoNoteHint => 'Anything Sesori should know, or what should change';

  @override
  String get sesoriTodoNoteHelp => 'Each button sends your note. Refine sends the To-do back to Sesori to change it.';

  @override
  String get sesoriIssueReportSend => 'Send report to Sesori';

  @override
  String get sesoriIssueReportDontSend => 'Don\'t send';

  @override
  String get sesoriTodoIssueReportHelp =>
      'Nothing reaches Sesori until you review and confirm the report. Don\'t send closes it and passes your note to the agent.';

  @override
  String get sesoriIssueReportTag => 'Agent bug report for Sesori';

  @override
  String sesoriIssueReportFiledBy(String agent) {
    return 'Filed by $agent';
  }

  @override
  String get sesoriIssueReportFiledBySesori => 'Filed by Sesori';

  @override
  String get sesoriIssueReportOutcomeSent => 'Sent to Sesori';

  @override
  String get sesoriIssueReportOutcomeNotSent => 'Not sent';

  @override
  String get sesoriTodoTitle => 'To-do';

  @override
  String get sesoriTodoAlreadyClosed => 'This To-do is already closed.';

  @override
  String get sesoriInboxWithSesori => 'With Sesori';

  @override
  String get sesoriInboxWithSesoriWorking => 'Sesori is working on it';

  @override
  String get sesoriInboxResultHeading => 'What Sesori did';

  @override
  String get sesoriInboxMarkUnread => 'Mark as unread';

  @override
  String get sesoriInboxRemindMe => 'Snooze';

  @override
  String get sesoriInboxRemindInAnHour => 'In 1 hour';

  @override
  String get sesoriInboxRemindTomorrow => 'Tomorrow';

  @override
  String get sesoriInboxRemindNextWeek => 'Next week';

  @override
  String sesoriInboxBackToday(String time) {
    return 'Back at $time';
  }

  @override
  String sesoriInboxBackTomorrow(String time) {
    return 'Back tomorrow $time';
  }

  @override
  String sesoriInboxBackOn(String day, String time) {
    return 'Back $day $time';
  }

  @override
  String get sesoriInboxItemChangeFailed => 'Couldn\'t reach your computer. Try again.';

  @override
  String get sesoriInboxItemChangeBusy => 'Still saving your last change to this. Try again in a moment.';

  @override
  String get sesoriInboxItemWithSesori => 'Sesori is already working on this.';

  @override
  String get sesoriPageAlreadyAnswered => 'This page is already answered.';

  @override
  String get sesoriPageAlreadyClosed => 'This page is already closed.';

  @override
  String get sesoriInboxItemGone => 'This is no longer waiting in your Inbox.';

  @override
  String get sesoriApprovalsHeading => 'Waiting for your approval';

  @override
  String get sesoriApprovalTag => 'Approval';

  @override
  String get sesoriApprovalApprove => 'Approve';

  @override
  String get sesoriApprovalAllowOnce => 'Allow once';

  @override
  String get sesoriApprovalAllowForATime => 'Allow for a time';

  @override
  String sesoriApprovalAllowFor(String time) {
    return 'Allow for $time';
  }

  @override
  String get sesoriSecretTimeTitle => 'Allow for how long?';

  @override
  String sesoriSecretTimeMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String sesoriSecretTimeHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String sesoriSecretTimeDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get sesoriSecretTimeAnotherEnd => 'Another end';

  @override
  String get sesoriSecretTimePickEnd => 'Pick a day and time';

  @override
  String get sesoriSecretTimeAllowUntilThen => 'Allow until then';

  @override
  String sesoriSecretTimeUntilToday(String time) {
    return 'Until $time today';
  }

  @override
  String sesoriSecretTimeUntilTomorrow(String time) {
    return 'Until tomorrow $time';
  }

  @override
  String sesoriSecretTimeUntilDay(String day, String time) {
    return 'Until $day, $time';
  }

  @override
  String get sesoriApprovalDeny => 'Deny';

  @override
  String get sesoriApprovalAlwaysAllow => 'Always allow';

  @override
  String get sesoriApprovalUnsupported => 'Update the Sesori app to answer this.';

  @override
  String get sesoriApprovalAlreadyAnswered => 'This approval is already answered.';

  @override
  String get sesoriApprovalReason => 'Reason';

  @override
  String get sesoriApprovalSecret => 'Secret';

  @override
  String get sesoriApprovalFolder => 'Folder';

  @override
  String get sesoriApprovalCommand => 'Command';

  @override
  String get sesoriApprovalRunsAsYou =>
      'Runs on your computer as you, outside the agent\'s own permission checks. Anything in the output that looks like the secret is hidden before the agent sees it.';

  @override
  String get sesoriApprovalRunsOnce =>
      'It runs once. Always allow lets later runs with this secret go ahead without asking, until you stop it in Settings › Secrets.';

  @override
  String sesoriApprovalCoversTime(String time, String agent) {
    return 'For $time, every command from $agent with this secret runs without asking, also those waiting now.';
  }

  @override
  String get sesoriApprovalFromSesori => 'Sesori';

  @override
  String get sesoriApprovalStopInSettings => 'You can stop it in Settings › Secrets.';

  @override
  String get sesoriApprovalRunsOnceOrTime =>
      'It runs once. Allow for a time or Always allow lets waiting and later runs with this secret go ahead without asking, until the time is up or you stop it in Settings › Secrets.';

  @override
  String get sesoriApprovalSecretSaveRunsAsYou =>
      'Runs once on your computer as you, outside the agent\'s own permission checks. What it prints is saved as this secret; the agent gets only the secret\'s id, title and length, never its value.';

  @override
  String get sesoriApprovalUsedFor => 'Used for';

  @override
  String get sesoriApprovalReplyTokenUse => 'Posting PR replies with the token\'s account';

  @override
  String get sesoriApprovalReplyTokenRunsAsYou =>
      'Runs on your computer as you, outside the agent\'s own permission checks. The token it prints is used for the reply and never shown in the chat.';

  @override
  String get sesoriApprovalReplyTokenEachReply => 'Sesori runs it each time it posts a PR reply, until you change it.';

  @override
  String get sesoriApprovalOutcomeApproved => 'Approved';

  @override
  String get sesoriApprovalOutcomeDenied => 'Denied';

  @override
  String get sesoriSetupTag => 'Setup';

  @override
  String sesoriSetupFor(String agents) {
    return 'for $agents';
  }

  @override
  String get sesoriSetupForAll => 'for all agents';

  @override
  String get sesoriSetupNeedsKey => 'needs a key';

  @override
  String sesoriSetupWhy(String why) {
    return 'Sesori: “$why”';
  }

  @override
  String get sesoriSetupOldAddress => 'Old web address';

  @override
  String get sesoriSetupNewAddress => 'New web address';

  @override
  String get sesoriSetupPurpose => 'What it\'s for';

  @override
  String get sesoriSetupTools => 'Tools';

  @override
  String get sesoriSetupToolsRun => 'All its tools run without asking';

  @override
  String sesoriSetupKey(String server) {
    return '$server key';
  }

  @override
  String get sesoriSetupKeyAgain => 'Enter the key again for the new address.';

  @override
  String get sesoriSetupKeyPrivacy => 'The key is kept safely on your computer. Agents never see it.';

  @override
  String get sesoriSetupKeyOnComputer => 'The key goes only to your computer.';

  @override
  String sesoriSetupSignInFirst(String server) {
    return '$server wants you to sign in first. Nothing was added yet.';
  }

  @override
  String sesoriSetupSignInFirstChange(String server) {
    return '$server wants you to sign in first. Nothing was changed yet.';
  }

  @override
  String sesoriSetupBrowserNext(String server) {
    return 'Next, $server opens in your browser. Your sign‑in is kept safely on your computer. Agents never see it.';
  }

  @override
  String sesoriSetupBrowserNextOnComputer(String server) {
    return 'Next, $server opens in your browser. Your sign‑in stays on your computer.';
  }

  @override
  String get sesoriSetupNote => 'Note to Sesori (optional)';

  @override
  String get sesoriSetupAllow => 'Allow and add';

  @override
  String get sesoriSetupAllowSignIn => 'Allow and sign in';

  @override
  String get sesoriSetupAllowChange => 'Allow and change';

  @override
  String get sesoriSetupDecline => 'Decline';

  @override
  String sesoriSetupKeyNeeded(String server) {
    return '$server asks for a key, but this request is for a server without one. Nothing was added. Decline it and tell Sesori that a key is needed.';
  }

  @override
  String sesoriSetupKeyNeededChange(String server) {
    return '$server asks for a key, but this request is for a server without one. Nothing was changed. Decline it and tell Sesori that a key is needed.';
  }

  @override
  String sesoriSetupBrowserUnavailable(String server) {
    return 'Sesori can\'t sign in to $server in the browser. Nothing was added. Decline, and tell Sesori in the note if $server gives out keys.';
  }

  @override
  String sesoriSetupBrowserUnavailableChange(String server) {
    return 'Sesori can\'t sign in to $server in the browser. Nothing was changed. Decline, and tell Sesori in the note if $server gives out keys.';
  }

  @override
  String get sesoriSetupRedirect =>
      'This address leads to a different one. Nothing was added. Decline it and ask Sesori for the final address.';

  @override
  String get sesoriSetupRedirectChange =>
      'This address leads to a different one. Nothing was changed. Decline it and ask Sesori for the final address.';

  @override
  String sesoriSetupOldAddressStays(String problem) {
    return '$problem The old address stays.';
  }

  @override
  String get sesoriSetupUnconfirmed =>
      'The connection to your computer was lost. The server may have been added. If it was, this request closes by itself once you\'re connected again.';

  @override
  String get sesoriSetupUnconfirmedChange =>
      'The connection to your computer was lost. The address may have been changed. If it was, this request closes by itself once you\'re connected again.';

  @override
  String get sesoriSetupOutcomeAllowed => 'Allowed';

  @override
  String get sesoriSetupOutcomeDeclined => 'Declined';

  @override
  String get sesoriSecretFormKey => 'Key';

  @override
  String get sesoriSecretFormLogin => 'Login';

  @override
  String get sesoriTodoTextTooLong => 'Keep it to 4,000 characters or fewer.';

  @override
  String get sesoriTodoLoadFailed => 'Couldn\'t load your To-dos, so this one can\'t be changed yet.';

  @override
  String get sesoriTodoGone => 'This To-do is no longer in this profile\'s To-dos.';

  @override
  String get sesoriTodoReloading => 'Your To-dos are loading. Try again in a moment.';

  @override
  String get externalLinkOpenFailed => 'Could not open the link';

  @override
  String get sesoriLinkCantOpen => 'This link can\'t be opened';

  @override
  String get questionPageFileLinkNeedsFullPath => 'A file link here needs the file\'s full path.';

  @override
  String get sesoriChatTodoGone => 'This To-do is no longer in your lists';

  @override
  String get sesoriTodoKnownClosed => 'This To-do is closed.';

  @override
  String get sesoriQuestionsPartAnswered => 'Part answered';

  @override
  String get sesoriTodoRefiningTag => 'Refining';

  @override
  String get sesoriTodoRefineSent => 'You asked Sesori to refine this';

  @override
  String sesoriTodoRefineSentNote(String note) {
    return 'Refine · $note';
  }

  @override
  String get sesoriInboxReturnedTag => 'Back from snooze';

  @override
  String get sesoriTodoUpdatedTag => 'Updated';

  @override
  String get sesoriTodoAnsweredNoReply => 'This To-do was updated.';

  @override
  String get sesoriTodoOutcomeDone => 'Done';

  @override
  String get sesoriTodoOutcomeRejected => 'Rejected';

  @override
  String get sesoriConnecting => 'Waiting for your computer…';

  @override
  String get sesoriChatPlaceholderSemantics => 'Loading Sesori\'s chat';

  @override
  String get sesoriChatLoadingNote => 'Sesori\'s chat is still loading.';

  @override
  String get sesoriComputerOfflineNote => 'Your computer is offline. This works again once it\'s back.';

  @override
  String get sesoriComputerOfflineBody => 'Sesori\'s chat picks up here once it\'s back.';

  @override
  String get sesoriComputerOfflineHowToStart => 'How to start it';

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
  String get sesoriFirstRunReady => 'Ready';

  @override
  String get sesoriFirstRunNotSetUp => 'Not set up';

  @override
  String get sesoriFirstRunChecking => 'Checking…';

  @override
  String get sesoriFirstRunInstalling => 'Installing, try again when it finishes';

  @override
  String get sesoriFirstRunNotInstalled => 'Not installed';

  @override
  String get sesoriFirstRunOutdated => 'Needs an update';

  @override
  String get sesoriFirstRunNeedsSignIn => 'Needs sign-in';

  @override
  String get sesoriFirstRunUnusable => 'Can\'t run on this computer';

  @override
  String get sesoriFirstRunStartFailed => 'Failed to start';

  @override
  String get sesoriFirstRunRestarting => 'Restarting, try again shortly';

  @override
  String get sesoriFirstRunTurnedOff => 'Turned off';

  @override
  String get sesoriFirstRunSignIn => 'Sign in';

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
  String get sesoriFirstRunPrivacy =>
      'Sesori doesn\'t collect or store your session histories. The AI providers you choose process what your agents send them.';

  @override
  String get sesoriFirstRunGreeting => 'Hi, I\'m Sesori.';

  @override
  String get sesoriFirstRunYourComputer => 'your computer';

  @override
  String sesoriFirstRunNothingFound(String computer) {
    return '$computer is connected. To work there, I need an AI tool on it.';
  }

  @override
  String get sesoriFirstRunNothingFoundUnnamed => 'Your computer is connected. To work there, I need an AI tool on it.';

  @override
  String sesoriFirstRunCheckingTools(String computer) {
    return 'Checking which AI tools $computer has…';
  }

  @override
  String get sesoriFirstRunCheckingToolsNote => 'This can take a moment.';

  @override
  String get sesoriFirstRunNothingOffer => 'Pick one to set up. You can add others later.';

  @override
  String sesoriFirstRunSignedOutFound(String harness, String computer) {
    return '$harness is on $computer, but it isn\'t signed in.';
  }

  @override
  String get sesoriFirstRunSignedOutOffer => 'Sign in to use it, or pick another tool.';

  @override
  String sesoriFirstRunOneReadyFound(String harness, String computer) {
    return '$harness is ready on $computer.';
  }

  @override
  String get sesoriFirstRunOneReadyOffer => 'I\'ll use it for your work. You can add more tools anytime.';

  @override
  String sesoriFirstRunSeveralReadyFound(int count, String computer) {
    return '$count AI tools are ready on $computer.';
  }

  @override
  String get sesoriFirstRunSeveralReadyOffer => 'Which one should I use first? You can switch anytime.';

  @override
  String sesoriFirstRunGettingReady(String harness, String computer) {
    return 'Getting $harness ready on $computer…';
  }

  @override
  String get sesoriFirstRunGettingReadyNote => 'This can take a minute the first time.';

  @override
  String get sesoriFirstRunBestLabel => 'Best experience';

  @override
  String get sesoriFirstRunBestTitle => 'Claude Code or Codex';

  @override
  String get sesoriFirstRunBestBody => 'Uses your Claude or ChatGPT plan.';

  @override
  String get sesoriFirstRunSetUp => 'Set up';

  @override
  String get sesoriFirstRunInstall => 'Install';

  @override
  String get sesoriFirstRunFoundLabel => 'Found';

  @override
  String get sesoriFirstRunSignedOutBody => 'Installed. Sign in to start.';

  @override
  String get sesoriFirstRunOpenCodeBody => 'Free models, no account needed.';

  @override
  String get sesoriFirstRunFreeLabel => 'Free';

  @override
  String get sesoriOpeningCardOtherIdeas => 'Other ideas';

  @override
  String get sesoriOpeningCardSendFailed => 'That didn\'t reach Sesori. Tap your answer again.';

  @override
  String get sesoriOpeningCardChanged => 'Sesori updated this question. Tap your answer.';

  @override
  String get sesoriOpeningCardLoadFailed => 'Couldn\'t open this question. Tap an answer to try again.';

  @override
  String get sesoriFirstRunOtherOptions => 'Other options';

  @override
  String sesoriFirstRunMoreTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more AI tools',
      one: '1 more AI tool',
    );
    return '$_temp0';
  }

  @override
  String get sesoriFirstRunOtherTitle => 'Other AI tools';

  @override
  String sesoriFirstRunOtherSubtitle(String computer) {
    return 'Sesori sets up any of these on $computer.';
  }

  @override
  String get sesoriFirstRunInstalledNeedsSignIn => 'Installed · needs sign-in';

  @override
  String sesoriFirstRunFreeModelsStatus(String status) {
    return 'Free models · $status';
  }

  @override
  String get sesoriFirstRunBestTag => 'Best';

  @override
  String sesoriFirstRunInstallsHere(String computer) {
    return 'Anything you pick installs on $computer from here.';
  }

  @override
  String sesoriFirstRunUseHarness(String harness) {
    return 'Use $harness';
  }

  @override
  String get sesoriFirstSetupChooseTitle => 'Claude Code or Codex?';

  @override
  String get sesoriFirstSetupChooseBody => 'Pick the one you already have a plan for.';

  @override
  String sesoriFirstSetupToolBody(String maker, String plan) {
    return 'From $maker. Uses your $plan plan.';
  }

  @override
  String sesoriFirstSetupInstall(String harness) {
    return 'Install $harness';
  }

  @override
  String sesoriFirstSetupSetUp(String harness) {
    return 'Set up $harness';
  }

  @override
  String sesoriFirstSetupRunsInstaller(String maker, String computer) {
    return 'Runs $maker\'s official installer on $computer. $maker\'s terms apply.';
  }

  @override
  String sesoriFirstSetupInstallsRelease(String maker, String computer) {
    return 'Installs $maker\'s official release on $computer. $maker\'s terms apply.';
  }

  @override
  String get sesoriFirstSetupBack => 'Back';

  @override
  String sesoriFirstSetupCheckingTitle(String harness, String computer) {
    return 'I\'m checking $harness on $computer.';
  }

  @override
  String sesoriFirstSetupInstallingTitle(String harness, String computer) {
    return 'I\'m installing $harness on $computer.';
  }

  @override
  String get sesoriFirstSetupSignInNext => 'You\'ll sign in next.';

  @override
  String get sesoriFirstSetupStartNext => 'I\'ll get started once it\'s there.';

  @override
  String get sesoriFirstSetupInstalling => 'Installing… usually a minute or two';

  @override
  String sesoriFirstSetupLeaveWithInstaller(String maker) {
    return 'With $maker\'s official installer. You can leave this page, it keeps going.';
  }

  @override
  String sesoriFirstSetupLeaveWithRelease(String maker) {
    return '$maker\'s official release. You can leave this page, it keeps going.';
  }

  @override
  String get sesoriFirstSetupLeave => 'You can leave this page, it keeps going.';

  @override
  String sesoriFirstSetupInstalledTitle(String harness, String computer) {
    return '$harness is installed on $computer.';
  }

  @override
  String get sesoriFirstSetupSignInLeft => 'One step left: sign in.';

  @override
  String sesoriFirstSetupSignInNote(String maker) {
    return 'Opens $maker\'s own sign-in page. Sesori never sees your password.';
  }

  @override
  String get sesoriFirstSetupSignInCancelled =>
      'The sign-in was cancelled, so nothing changed. Sign in whenever you\'re ready.';

  @override
  String sesoriFirstSetupSigningInTitle(String maker) {
    return 'Sign in on $maker\'s page.';
  }

  @override
  String get sesoriFirstSetupCarryOn => 'I\'ll carry on by myself once you\'re done.';

  @override
  String get sesoriFirstSetupPasteCode => 'Then paste the code it shows you here.';

  @override
  String get sesoriFirstSetupPasteButton => 'Paste code';

  @override
  String get sesoriFirstSetupPasteEmpty => 'Nothing to paste. Copy the code on the sign-in page first.';

  @override
  String get sesoriFirstSetupSubmitCode => 'Continue';

  @override
  String get sesoriFirstSetupCodeRefused => 'That code was wrong or has expired. Open the page again for a new one.';

  @override
  String get sesoriFirstSetupSignInEnded => 'This sign-in has ended. Open the page again to start over.';

  @override
  String get sesoriFirstSetupSignInInterrupted => 'The sign-in was interrupted. Sign in again whenever you\'re ready.';

  @override
  String get sesoriFirstSetupWaitingForSignIn => 'Waiting for your sign-in…';

  @override
  String get sesoriFirstSetupOpenPageAgain => 'Open the page again';

  @override
  String sesoriFirstSetupDeviceCodeTitle(String maker) {
    return 'Enter this code on $maker\'s page.';
  }

  @override
  String get sesoriFirstSetupCopyCodeAndOpen => 'Copy code and open the page';

  @override
  String get sesoriFirstSetupCancelSignIn => 'Cancel sign-in';

  @override
  String sesoriFirstSetupReadyTitle(String harness, String computer) {
    return '$harness is ready on $computer.';
  }

  @override
  String get sesoriFirstSetupGettingStarted => 'Getting started…';

  @override
  String sesoriFirstSetupFailedTitle(String harness, String computer) {
    return '$harness didn\'t install on $computer.';
  }

  @override
  String get sesoriFirstSetupFailedBody => 'Try again, or install it yourself.';

  @override
  String get sesoriFirstSetupFailedBodyRetry => 'Try again, or pick another tool.';

  @override
  String sesoriFirstSetupStopped(String computer) {
    return 'Check $computer\'s internet connection.';
  }

  @override
  String get sesoriFirstSetupRefused => 'The request didn\'t go through. Give it a moment.';

  @override
  String sesoriFirstSetupByHandTitle(String harness, String computer) {
    return 'Install $harness on $computer.';
  }

  @override
  String get sesoriFirstSetupByHandBody => 'It takes one command.';

  @override
  String sesoriFirstSetupUpdateTitle(String harness, String computer) {
    return 'Update $harness on $computer.';
  }

  @override
  String sesoriFirstSetupOrRunCommand(String computer) {
    return 'Or run this in a terminal on $computer:';
  }

  @override
  String sesoriFirstSetupRunCommand(String computer) {
    return 'Run this in a terminal on $computer:';
  }

  @override
  String get sesoriFirstSetupTwoCommands => 'The first is for macOS and Linux, the second for Windows.';

  @override
  String get sesoriFirstSetupNoticing => 'I\'ll notice when it\'s there and go on to the sign-in.';

  @override
  String get sesoriFirstSetupNoticingUpdate => 'I\'ll notice when it\'s updated and carry on.';

  @override
  String get sesoriFirstSetupCopyCommand => 'Copy command';

  @override
  String get sesoriFirstSetupCommandCopied => 'Command copied';

  @override
  String get sesoriFirstSetupCopyFailed => 'Couldn\'t copy. Select the text instead.';

  @override
  String get sesoriFirstSetupPickAnother => 'Pick another tool';

  @override
  String sesoriFirstSetupBlockedTitle(String harness, String computer) {
    return '$harness can\'t start on $computer yet.';
  }

  @override
  String get sesoriFirstSetupBlockedBody => 'Its settings say what to do.';

  @override
  String get sesoriFirstSetupTurnedOffBody => 'Turn it on, and I\'ll carry on from there.';

  @override
  String sesoriFirstSetupTurnOn(String harness) {
    return 'Turn on $harness';
  }

  @override
  String sesoriFirstSetupHintBody(String computer) {
    return 'Fix this on $computer, then try again.';
  }

  @override
  String get sesoriFirstSetupStillBlocked => 'That didn\'t help. It still can\'t start.';

  @override
  String get sesoriFirstSetupOpenToolSettings => 'Open its settings';

  @override
  String get sesoriDefaultProfileName => 'Main';

  @override
  String settingsSesoriSection(String profile) {
    return 'Sesori · $profile';
  }

  @override
  String get settingsSesoriAi => 'Sesori\'s AI';

  @override
  String get settingsSesoriAiLoadFailed => 'Couldn\'t load Sesori\'s AI settings. Try again.';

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
  String get settingsCheckInsContinueAfterLimit => 'Continue after usage limits reset';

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
  String get settingsCheckInsAgentPausedByYou => 'Paused by you';

  @override
  String settingsCheckInsAgentPausedBySesori(String reason) {
    return 'Paused by Sesori · $reason';
  }

  @override
  String settingsCheckInsAgentPausedOther(String reason) {
    return 'Paused · $reason';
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
  String get settingsMcpServersTitle => 'MCP servers';

  @override
  String get settingsMcpServersOlderBridge => 'Update Sesori on your computer to use this';

  @override
  String get settingsMcpServersIntro =>
      'Tools your agents can use in other services. Add a server once and sign in once, for all your agents.';

  @override
  String get settingsMcpServersAdd => 'Add server';

  @override
  String get settingsMcpServersSection => 'Added in Sesori';

  @override
  String get settingsMcpServersFooter =>
      'Servers you set up in Claude Code, Codex or OpenCode itself stay there, and only that tool uses them.';

  @override
  String get settingsMcpServersLoadFailed => 'Couldn\'t load the MCP servers';

  @override
  String get settingsMcpServersAllAgents => 'All agents';

  @override
  String get settingsMcpServersSomeAgents => 'Some agents';

  @override
  String get settingsMcpServersNoAgents => 'No agents';

  @override
  String settingsMcpServersToolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tools',
      one: '1 tool',
    );
    return '$_temp0';
  }

  @override
  String get settingsMcpServersKeyRefused =>
      'The server refused your key. To use a new one, remove the server and add it again.';

  @override
  String get settingsMcpServersSignInAsked =>
      'The server no longer answers without a key. Remove it and add it again with one.';

  @override
  String get settingsMcpServersSignInWanted => 'The server now wants you to sign in';

  @override
  String get settingsMcpServersSignInAgain => 'Sign in again';

  @override
  String get settingsMcpServersStatusUnknown => 'Update the app to see its state';

  @override
  String settingsMcpServersActions(String server) {
    return 'Actions for $server';
  }

  @override
  String get settingsMcpServersRemove => 'Remove server';

  @override
  String settingsMcpServersRemoveTitle(String server) {
    return 'Remove “$server”?';
  }

  @override
  String get settingsMcpServersRemoveMessageKey =>
      'Agents can\'t use it anymore, and your computer deletes its key. To add it again, you\'ll need the key.';

  @override
  String get settingsMcpServersRemoveMessage => 'Agents can\'t use it anymore.';

  @override
  String get settingsMcpServersRemoveMessageBrowser =>
      'Agents can\'t use it anymore, and your computer deletes your sign-in.';

  @override
  String get settingsMcpServersRemoveFailed => 'Couldn\'t reach your computer. Try again.';

  @override
  String get settingsMcpServersAddTitle => 'Add an MCP server';

  @override
  String get settingsMcpServersAddress => 'Web address';

  @override
  String get settingsMcpServersName => 'Name';

  @override
  String get settingsMcpServersSignIn => 'Sign in';

  @override
  String get settingsMcpServersUseKey => 'Use a key instead';

  @override
  String get settingsMcpServersNoKey => 'Try without a key';

  @override
  String get settingsMcpServersKey => 'Key';

  @override
  String get settingsMcpServersAccess => 'Who can use it';

  @override
  String get settingsMcpServersPrivacyBrowser =>
      'Agents send this server what they need for their work. If you sign in, your sign‑in is kept safely on your computer. Agents never see it.';

  @override
  String get settingsMcpServersPrivacyBrowserOnComputer =>
      'Agents send this server what they need for their work. If you sign in, your sign‑in stays on your computer.';

  @override
  String get settingsMcpServersPrivacyKey => 'Agents send this server what they need for their work.';

  @override
  String get settingsMcpServersContinue => 'Continue';

  @override
  String settingsMcpServersSignInEnded(String server) {
    return '$server ended the sign-in. Agents can\'t use it until you sign in again.';
  }

  @override
  String settingsMcpServersSignInStarted(String server) {
    return '$server now wants you to sign in. Agents can\'t use it until you do.';
  }

  @override
  String get settingsMcpServersTrying => 'Trying the server. This can take up to a minute.';

  @override
  String get settingsMcpServersCancel => 'Cancel';

  @override
  String get settingsMcpServersNameMissing => 'Enter a name with at most 60 characters.';

  @override
  String get settingsMcpServersNameTaken => 'You already have a server with this name. Choose another.';

  @override
  String get settingsMcpServersAddressInvalid =>
      'Enter the full address, starting with https://. An address with http:// only works for a server on your computer.';

  @override
  String get settingsMcpServersKeyMissing => 'Enter the key.';

  @override
  String get settingsMcpServersKeyInvalid => 'This key has characters that can\'t be sent. Copy it again.';

  @override
  String get settingsMcpServersKeyTooLong => 'This key is too long to save on your computer.';

  @override
  String get settingsMcpServersNoSecretStore =>
      'Your computer has no safe place to keep a key right now, so it can only add servers without a sign-in. Restart Sesori there and try again.';

  @override
  String settingsMcpServersKeyNotAccepted(String server) {
    return '$server didn\'t accept this key. Nothing was added. Check it and try again.';
  }

  @override
  String settingsMcpServersKeyNeeded(String server) {
    return '$server needs a key. If it doesn\'t offer one, Sesori can\'t use it yet.';
  }

  @override
  String settingsMcpServersAccessRefused(String server) {
    return '$server refused access. Nothing was added. It may need a key.';
  }

  @override
  String get settingsMcpServersUnreachable => 'Your computer couldn\'t reach this address. Check it and try again.';

  @override
  String get settingsMcpServersTimedOut => 'This server took too long to answer. Nothing was added. Try again.';

  @override
  String get settingsMcpServersRedirect => 'This address leads to another one. Enter the final address.';

  @override
  String get settingsMcpServersNotAServer => 'This address didn\'t answer like an MCP server. Check it and try again.';

  @override
  String get settingsMcpServersServerError => 'This server reported an error. Nothing was added. Try again later.';

  @override
  String get settingsMcpServersTooLarge => 'This server sends more than Sesori can take, so it can\'t be added.';

  @override
  String get settingsMcpServersCompressed =>
      'This server only sends compressed answers, which Sesori can\'t read. It can\'t be added.';

  @override
  String get settingsMcpServersStopped => 'Sesori stopped before the server was added. Try again.';

  @override
  String get settingsMcpServersNotAdded => 'The server wasn\'t added. Try again.';

  @override
  String settingsMcpServersSignInAddressRefused(String server) {
    return '$server wants you to sign in at an address that isn\'t safe. Nothing was saved.';
  }

  @override
  String settingsMcpServersSignInDeclined(String server) {
    return 'You didn\'t allow access to $server. Nothing was saved.';
  }

  @override
  String get settingsMcpServersSignInExpired => 'This sign-in is no longer valid. Start again.';

  @override
  String get settingsMcpServersSignInReturnRefused => 'The browser came back from another sign-in. Try again.';

  @override
  String settingsMcpServersSignInFailed(String server) {
    return 'Signing in to $server didn\'t work. Nothing was saved. Try again.';
  }

  @override
  String settingsMcpServersSignInTooLong(String server) {
    return 'Your computer can\'t save the sign-in to $server: it\'s too long.';
  }

  @override
  String get settingsMcpServersSignInServerChanged =>
      'This server was changed or removed while you signed in. Nothing was saved.';

  @override
  String get settingsMcpServersSignInUnconfirmed =>
      'The connection to your computer was lost. You may be signed in already. Check the list before you try again.';

  @override
  String get settingsMcpServersUnconfirmed =>
      'The connection to your computer was lost. The server may have been added. Check the list before you try again.';

  @override
  String get settingsSecretsTitle => 'Secrets';

  @override
  String get settingsSecretsIntro =>
      'Keys and logins your agents asked for on this computer. Values are never shown here or sent to your phone again.';

  @override
  String get settingsSecretsEphemeralSection => 'Deleted after a day';

  @override
  String get settingsSecretsPersistentSection => 'Kept until you remove them';

  @override
  String get settingsSecretsDetailsTitle => 'Secret';

  @override
  String get settingsSecretsAsksEachTimeTag => 'Asks each time';

  @override
  String settingsSecretsUntilTag(String when) {
    return 'Until $when';
  }

  @override
  String get settingsSecretsPermissionSection => 'When an agent wants to use it';

  @override
  String get settingsSecretsPermissionForTimeHint => 'Without asking, until the time is up';

  @override
  String get settingsSecretsPermissionChange => 'Change';

  @override
  String settingsSecretsTimeLeftDays(String until, int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: ' ${hours}h',
      zero: '',
    );
    return '$until, ${days}d$_temp0 left';
  }

  @override
  String settingsSecretsTimeLeftHours(String until, int hours, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: ' ${minutes}m',
      zero: '',
    );
    return '$until, ${hours}h$_temp0 left';
  }

  @override
  String settingsSecretsTimeLeftMinutes(String until, int minutes) {
    return '$until, ${minutes}m left';
  }

  @override
  String settingsSecretsTimeEnded(String time) {
    return 'The allowed time ended at $time';
  }

  @override
  String get settingsSecretsTimeEndedHint => 'Commands ask you again. One that was already running was not stopped.';

  @override
  String settingsSecretsTimeCovers(String agents) {
    return '$agents can use it without asking until then, also for commands waiting now.';
  }

  @override
  String settingsSecretsAgents(String first, String last) {
    return '$first and $last';
  }

  @override
  String get settingsSecretsFactUsableBy => 'Can be used by';

  @override
  String get settingsSecretsFactAskedBy => 'Asked by';

  @override
  String get settingsSecretsFactType => 'Type';

  @override
  String get settingsSecretsFactLastUsed => 'Last used';

  @override
  String get settingsSecretsFactNeverUsed => 'Never';

  @override
  String get settingsSecretsFactDeleted => 'Deleted';

  @override
  String get settingsSecretsFactDeletedByUser => 'When you remove it';

  @override
  String settingsSecretsFactDeletedIn(String time) {
    return 'In $time';
  }

  @override
  String get settingsSecretsPermissionAlwaysAllow => 'Always allow';

  @override
  String get settingsSecretsPermissionAlwaysAllowHint => 'Commands use it without asking you';

  @override
  String get settingsSecretsPermissionAskEachTime => 'Ask each time';

  @override
  String get settingsSecretsPermissionAskEachTimeHint => 'You approve each command first';

  @override
  String get settingsSecretsAlwaysAllowedTag => 'Always allowed';

  @override
  String get settingsSecretsEdit => 'Edit name and note';

  @override
  String get settingsSecretsEditTitle => 'Edit secret';

  @override
  String get settingsSecretsNameLabel => 'Name';

  @override
  String get settingsSecretsNoteLabel => 'Note';

  @override
  String get settingsSecretsNoteHint => 'What it is for';

  @override
  String settingsSecretsTooLong(int max) {
    return 'Too long. Use at most $max characters.';
  }

  @override
  String get settingsSecretsLabelRefused => 'Your computer doesn\'t accept this name or note. Change it and try again.';

  @override
  String get settingsSecretsRemove => 'Remove';

  @override
  String settingsSecretsRemoveTitle(String title) {
    return 'Remove “$title”?';
  }

  @override
  String settingsSecretsRemoveMessageKey(String agent) {
    return 'Your computer deletes it now. $agent has to ask you again the next time it needs this key.';
  }

  @override
  String settingsSecretsRemoveMessageLogin(String agent) {
    return 'Your computer deletes it now. $agent has to ask you again the next time it needs this login.';
  }

  @override
  String get settingsSecretsRemoveMessageNoAgent =>
      'Your computer deletes it now. The agent has to ask you again the next time it needs it.';

  @override
  String get settingsSecretsEmptyTitle => 'No secrets yet';

  @override
  String get settingsSecretsEmptyBody =>
      'When an agent asks you for a key or a login, it shows up here. You can remove it at any time.';

  @override
  String get settingsSecretsLoadFailed => 'Couldn\'t load the secrets';

  @override
  String get settingsSecretsNeedBridgeUpdate => 'Update Sesori on your computer to manage secrets.';

  @override
  String get settingsSecretsChangeFailed => 'Couldn\'t reach your computer. Try again.';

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

  @override
  String get settingsSupportReportIssue => 'Report an issue';

  @override
  String get issueReportPageTitle => 'Report an issue';

  @override
  String get issueReportTitleLabel => 'Title';

  @override
  String get issueReportTitleHint => 'What went wrong?';

  @override
  String get issueReportTitleRequired => 'Add a title.';

  @override
  String get issueReportDescriptionLabel => 'Description';

  @override
  String get issueReportDescriptionHint => 'What happened, and what did you expect?';

  @override
  String get issueReportDescriptionRequired => 'Describe what happened.';

  @override
  String issueReportTooLong(int max) {
    return 'Keep this under $max characters.';
  }

  @override
  String get issueReportAttachments => 'Attachments';

  @override
  String get issueReportVersions => 'Versions';

  @override
  String get issueReportVersionsLoading => 'Reading versions…';

  @override
  String get issueReportVersionApp => 'App';

  @override
  String get issueReportVersionOs => 'OS';

  @override
  String get issueReportVersionBridge => 'Bridge';

  @override
  String get issueReportVersionHarness => 'Harness';

  @override
  String get issueReportExcerpt => 'Error excerpt';

  @override
  String get issueReportContact => 'You may email me about this report';

  @override
  String get issueReportContactEmailLabel => 'Your email address';

  @override
  String get issueReportContactEmailHelp =>
      'Your account has no email address, so we can only answer if you add one here.';

  @override
  String get issueReportAccountNote => 'Your report goes to the Sesori team with your account.';

  @override
  String get issueReportSend => 'Send';

  @override
  String get issueReportConfirmTitle => 'Send this report?';

  @override
  String get issueReportConfirmIntro =>
      'This is exactly what the Sesori team gets. Known paths, names and secrets are replaced with placeholders.';

  @override
  String get issueReportConfirmPlatform => 'Platform';

  @override
  String get issueReportConfirmContact => 'Email contact';

  @override
  String get issueReportConfirmContactAllowed => 'You may email me';

  @override
  String issueReportConfirmContactAllowedAt(String email) {
    return 'You may email me at $email';
  }

  @override
  String get issueReportConfirmContactNoEmail => 'No email address given';

  @override
  String get issueReportConfirmContactDenied => 'Don\'t email me';

  @override
  String get issueReportConfirmBack => 'Keep editing';

  @override
  String get issueReportFailedRateLimited => 'You\'ve sent several reports in the last hour. Try again later.';

  @override
  String get issueReportFailedRejected => 'The report wasn\'t accepted. Shorten its fields and try again.';

  @override
  String get issueReportFailedUnavailable => 'The report wasn\'t sent. Check your connection and try again.';

  @override
  String get issueReportFailedServerError =>
      'The report wasn\'t sent because of a problem on our side. Try again later.';

  @override
  String get issueReportSentTitle => 'Report sent';

  @override
  String get issueReportSentBody => 'Thank you. The Sesori team reads every report.';

  @override
  String get issueReportDone => 'Done';

  @override
  String weeklyAllowanceEntry(String harness, int percent) {
    return '$harness $percent%';
  }

  @override
  String weeklyAllowanceLine(String entries) {
    return '$entries left this week';
  }

  @override
  String weeklyAllowanceDetail(String harness, int percent, String resetsAt) {
    return '$harness: $percent% of the weekly allowance left, resets $resetsAt';
  }

  @override
  String weeklyAllowanceDetailNoReset(String harness, int percent) {
    return '$harness: $percent% of the weekly allowance left';
  }

  @override
  String get harnessAccountsTitle => 'Accounts';

  @override
  String get harnessAccountsComputerLogin => 'This computer\'s login';

  @override
  String get harnessAccountsSignedIn => 'Signed in';

  @override
  String get harnessAccountsSignedOut => 'Not signed in';

  @override
  String get harnessAccountsSignInUnknown => 'Sign-in status unknown';

  @override
  String get harnessAccountsAdd => 'Add account';

  @override
  String get harnessAccountsSignInAgain => 'Sign in again';

  @override
  String get harnessAccountsRemove => 'Remove';

  @override
  String harnessAccountsActions(String label) {
    return 'Actions for $label';
  }

  @override
  String get harnessAccountsWindowsUnavailable => 'Accounts aren\'t available on Windows yet.';

  @override
  String get harnessAccountsNameLabel => 'Name';

  @override
  String get harnessAccountsNameHintEmail => 'Leave empty to use the account\'s email';

  @override
  String get harnessAccountsNameHintNumbered => 'Leave empty to name it Account N';

  @override
  String get harnessAccountsAddSignIn => 'Sign in';

  @override
  String harnessAccountsRemoveTitle(String label) {
    return 'Remove \"$label\"?';
  }

  @override
  String harnessAccountsRemoveSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions use this account. They\'ll use this computer\'s login from their next turn.',
      one: '1 session uses this account. It\'ll use this computer\'s login from its next turn.',
      zero: 'No sessions use this account.',
    );
    return '$_temp0';
  }

  @override
  String get harnessAccountsRemoveClaudeSignIn =>
      'Claude keeps this sign-in active. To end it, open claude.ai › Settings › Account › Where you\'re logged in.';

  @override
  String get harnessAccountsRemoveCountFailed => 'Couldn\'t check how many sessions use this account.';

  @override
  String harnessAccountName(String harness, String account) {
    return '$harness ($account)';
  }

  @override
  String get harnessAccountsFinishSignIn => 'Finish sign-in';

  @override
  String get harnessAccountsNewAccountTitle => 'New account';

  @override
  String get harnessAccountsCancelSignIn => 'Cancel sign-in';

  @override
  String get harnessAccountsRename => 'Rename';

  @override
  String get harnessAccountsRenameTitle => 'Rename account';

  @override
  String get harnessAccountsRenameSave => 'Save';

  @override
  String get harnessAccountsRenameFailed => 'Couldn\'t rename the account. Try again.';

  @override
  String get harnessAccountsRenameAfterSignIn => 'You can rename it once its sign-in finishes.';

  @override
  String get harnessAccountsFinishSignInFirst => 'Finish or cancel the current sign-in first.';

  @override
  String get harnessSignInWaitsForAction => 'Wait for the current action to finish before signing in.';

  @override
  String get harnessSignInWaitsForInstall => 'Wait for the install to finish before signing in.';

  @override
  String get harnessSignInNeedsReadyHarness => 'Signing in needs the harness set up and ready first.';

  @override
  String get harnessWaitsForAction => 'Wait for the current action to finish.';

  @override
  String get harnessWaitsForInstall => 'Wait for the install to finish.';

  @override
  String get harnessSwitchNeedsInstall => 'Install this harness before turning it on.';

  @override
  String get sesoriAgentAccount => 'Account';

  @override
  String sesoriAgentAccountIntro(String name) {
    return 'Pick the login $name uses from its next turn. A running turn stops first.';
  }

  @override
  String sesoriAgentAccountSet(String account) {
    return 'Uses $account from its next turn';
  }

  @override
  String get sesoriAgentAccountBusy => 'The account is still switching. Wait for it to finish.';

  @override
  String get sesoriAgentAccountSwitchFailed => 'Couldn\'t switch the account';

  @override
  String get sesoriAgentAccountNotFound => 'The agent or the account is no longer there. Refresh and try again.';

  @override
  String get sesoriAgentAccountTurnNotStopped =>
      'Its running turn didn\'t stop. Wait for the turn to finish, then try again.';

  @override
  String get sesoriAgentAccountMoveInProgress => 'Another switch or move is in progress. Try again when it ends.';

  @override
  String get sesoriAgentAccountProcessKept => 'Its harness is still holding its process. Try again in a moment.';

  @override
  String get sesoriAgentAccountRefused => 'The computer refused the switch for now. Try again in a moment.';

  @override
  String get sesoriAgentAccountFailed => 'Reconnect and try again.';

  @override
  String get sesoriNotificationAskTitle => 'Turn on notifications?';

  @override
  String get sesoriNotificationAskBody => 'So I can tell you when I have a question or need your OK.';

  @override
  String get sesoriNotificationAskContinue => 'Continue';

  @override
  String get sesoriHomeSearch => 'Search';

  @override
  String get sesoriVoice => 'Talk by voice';

  @override
  String get settingsSectionDeveloper => 'Developer';

  @override
  String get settingsVoiceOmnioTitle => 'Omnio voice test';

  @override
  String get settingsVoiceOmnioSubtitle => 'Talk to Sesori by voice through Soniox Omnio';

  @override
  String get omnioVoiceTitle => 'Voice';

  @override
  String get omnioVoiceConnecting => 'Connecting…';

  @override
  String get omnioVoiceListening => 'Listening. Go ahead and talk.';

  @override
  String get omnioVoiceStop => 'Stop';

  @override
  String get omnioVoiceTryAgain => 'Talk again';

  @override
  String get omnioVoiceEndedStopped => 'Conversation ended.';

  @override
  String omnioVoiceEndedByOmnio(String reason) {
    return 'Omnio ended the conversation: $reason.';
  }

  @override
  String omnioVoiceEndedError(String errorType) {
    return 'Omnio reported an error: $errorType.';
  }

  @override
  String get omnioVoiceCreateFailed => 'Couldn\'t start the conversation.';

  @override
  String get omnioVoiceConnectFailed => 'Couldn\'t connect to Omnio.';

  @override
  String get omnioVoiceStopUnconfirmed => 'Conversation ended. Omnio didn\'t confirm the stop.';

  @override
  String get omnioVoiceConnectionLost => 'The connection to Omnio dropped.';

  @override
  String get omnioVoiceEndedBackgrounded => 'The call ended when Sesori left the screen.';

  @override
  String get omnioVoiceReadyTimeout => 'Omnio didn\'t get ready in time.';

  @override
  String get omnioVoiceMetricPrimer => 'Chat read';

  @override
  String get omnioVoiceMetricCreated => 'Conversation created';

  @override
  String get omnioVoiceMetricReady => 'Omnio ready';

  @override
  String omnioVoiceMetricMs(int milliseconds) {
    return '$milliseconds ms';
  }

  @override
  String get omnioVoiceMetricNotReached => 'Not reached';

  @override
  String get omnioVoiceMetricFirstOutput => 'First reply started';

  @override
  String get omnioVoiceMetricFirstAudio => 'First audio heard';

  @override
  String get omnioVoiceMetricSummaryWritten => 'Summary written in';

  @override
  String get omnioVoiceMetricSummaryInContext => 'Summary sent';

  @override
  String get omnioVoiceMetricSummaryRejected => 'Summary rejected';

  @override
  String get omnioVoiceMetricSpokeBeforeSummary => 'Spoke before summary';

  @override
  String get omnioVoiceMetricSummaryToolCalls => 'Summary requests';

  @override
  String omnioVoiceMetricSummaryToolCount(int calls, int timedOut) {
    return '$calls ($timedOut timed out)';
  }

  @override
  String get omnioVoiceMetricAskCalls => 'Questions to the Orchestrator';

  @override
  String get omnioVoiceMetricInterruptions => 'Interruptions';

  @override
  String get omnioVoiceMetricYes => 'Yes';

  @override
  String get omnioVoiceMetricNo => 'No';

  @override
  String get omnioVoiceMetricFailedStep => 'Failed step';

  @override
  String get omnioVoiceFailedStepAudioSession => 'Audio session';

  @override
  String get omnioVoiceFailedStepPeerConnection => 'Peer connection';

  @override
  String get omnioVoiceFailedStepMicrophone => 'Microphone';

  @override
  String get omnioVoiceFailedStepOffer => 'Creating the offer';

  @override
  String get omnioVoiceFailedStepIceGathering => 'ICE gathering';

  @override
  String get omnioVoiceFailedStepOfferSend => 'Sending the offer';

  @override
  String get omnioVoiceFailedStepAnswer => 'Applying the answer';

  @override
  String omnioVoiceFailedStepOfferRefused(int statusCode) {
    return 'Offer refused ($statusCode)';
  }

  @override
  String get omnioVoiceMetricIceGathering => 'ICE gathering';

  @override
  String get omnioVoiceIceGatheringNotStarted => 'Not started';

  @override
  String get omnioVoiceIceGatheringComplete => 'Complete';

  @override
  String get omnioVoiceIceGatheringRelayReady => 'Relay ready';

  @override
  String get omnioVoiceIceGatheringTimedOut => 'Timed out';

  @override
  String get omnioVoiceMetricRelayCandidates => 'Relay candidates';
}
