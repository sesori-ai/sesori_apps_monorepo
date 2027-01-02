import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @sessionDetailHarnessLegacyWarning.
  ///
  /// In en, this message translates to:
  /// **'Update your bridge to check harness availability.'**
  String get sessionDetailHarnessLegacyWarning;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Sesori Mobile'**
  String get appTitle;

  /// No description provided for @connectErrorUnexpectedFormat.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response format'**
  String get connectErrorUnexpectedFormat;

  /// No description provided for @connectErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred'**
  String get connectErrorUnknown;

  /// No description provided for @apiErrorNotAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'Not authenticated — check your connection'**
  String get apiErrorNotAuthenticated;

  /// No description provided for @apiErrorServerRejected.
  ///
  /// In en, this message translates to:
  /// **'The server returned an error. Please try again.'**
  String get apiErrorServerRejected;

  /// No description provided for @apiErrorNetworkDown.
  ///
  /// In en, this message translates to:
  /// **'Connection failed — check your network and try again.'**
  String get apiErrorNetworkDown;

  /// macOS protected-file access for this computer, not a remote bridge.
  ///
  /// In en, this message translates to:
  /// **'Full Disk Access'**
  String get desktopFileAccessTitle;

  /// The docked home card's reason for Full Disk Access: agents stall at macOS prompts nobody can answer from the phone. Same framing as desktopFileAccessSetupBody.
  ///
  /// In en, this message translates to:
  /// **'When an agent opens a protected folder, macOS asks on this Mac. If you\'re on your phone, nobody can answer, and the agent waits. Full Disk Access lets it carry on.'**
  String get desktopFileAccessDescription;

  /// No description provided for @desktopFileAccessOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open System Settings'**
  String get desktopFileAccessOpenSettings;

  /// Alert after Open System Settings for Full Disk Access failed.
  ///
  /// In en, this message translates to:
  /// **'Could not open System Settings'**
  String get desktopFileAccessSettingsOpenFailed;

  /// No description provided for @desktopFileAccessNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get desktopFileAccessNotNow;

  /// No description provided for @desktopFileAccessGranted.
  ///
  /// In en, this message translates to:
  /// **'Protected files are accessible'**
  String get desktopFileAccessGranted;

  /// No description provided for @desktopFileAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'Not granted — folder prompts may pause agents'**
  String get desktopFileAccessDenied;

  /// No description provided for @desktopFileAccessUnknown.
  ///
  /// In en, this message translates to:
  /// **'Access could not be confirmed'**
  String get desktopFileAccessUnknown;

  /// Before macOS 27.3: how to turn on Full Disk Access, in one line on the docked home card and the Settings row.
  ///
  /// In en, this message translates to:
  /// **'Turn on Sesori in the list. Not there? Press + and choose it.'**
  String get desktopFileAccessStepsTurnOnInList;

  /// macOS 27.3 and later: how to turn on Full Disk Access, in one line on the docked home card and the Settings row. The quoted button is macOS's own.
  ///
  /// In en, this message translates to:
  /// **'Choose Full Disk Access, press + under the list and choose Sesori, then “Bypass System Protections”. The red warning is macOS\'s normal one.'**
  String get desktopFileAccessStepsAddByHand;

  /// Title of the macOS desktop first run's Full Disk Access screen, shown before the AI picker while access is denied.
  ///
  /// In en, this message translates to:
  /// **'Keep agents going while you\'re away'**
  String get desktopFileAccessSetupTitle;

  /// Why the first run asks for Full Disk Access: agents, not Sesori finding projects, and the phone can't answer macOS prompts.
  ///
  /// In en, this message translates to:
  /// **'When an agent opens a protected folder, macOS asks on this Mac. If you\'re on your phone, nobody can answer, and the agent waits. Full Disk Access lets it carry on.'**
  String get desktopFileAccessSetupBody;

  /// First of the Full Disk Access screen's steps. Names the macOS System Settings path as macOS shows it.
  ///
  /// In en, this message translates to:
  /// **'Open System Settings › Privacy & Security › Full Disk Access.'**
  String get desktopFileAccessSetupStepOpen;

  /// Second of the Full Disk Access screen's three steps before macOS 27.3.
  ///
  /// In en, this message translates to:
  /// **'Turn on Sesori. Not in the list? Press + and choose it. macOS may ask for your password.'**
  String get desktopFileAccessSetupStepTurnOn;

  /// Third of the Full Disk Access screen's three steps before macOS 27.3: the app re-checks when its window is focused again.
  ///
  /// In en, this message translates to:
  /// **'Come back here. Sesori notices on its own.'**
  String get desktopFileAccessSetupStepReturn;

  /// Second of the Full Disk Access screen's four steps on macOS 27.3 and later.
  ///
  /// In en, this message translates to:
  /// **'Press + under the list and choose Sesori in Applications.'**
  String get desktopFileAccessSetupStepAdd;

  /// Third of the Full Disk Access screen's four steps on macOS 27.3 and later. The quoted button is macOS's own.
  ///
  /// In en, this message translates to:
  /// **'Choose “Bypass System Protections”, confirm each item, then turn on Full Disk Access. The red warning is macOS\'s normal one for full access.'**
  String get desktopFileAccessSetupStepBypass;

  /// Last of the Full Disk Access screen's four steps on macOS 27.3 and later.
  ///
  /// In en, this message translates to:
  /// **'Enter your password and come back here. Sesori notices on its own.'**
  String get desktopFileAccessSetupStepPasswordReturn;

  /// Beside a small spinner under Open System Settings on the Full Disk Access screen, once that button was pressed.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Full Disk Access. Sesori continues by itself once it\'s on.'**
  String get desktopFileAccessSetupWaiting;

  /// Quiet note under Not now on the Full Disk Access screen; the status row lives in the desktop Settings' Bridge page.
  ///
  /// In en, this message translates to:
  /// **'You can turn it on later in Settings › Bridge.'**
  String get desktopFileAccessSetupLater;

  /// Title once Full Disk Access turns on after the first run asked for it.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set'**
  String get desktopFileAccessSetupGrantedTitle;

  /// Line under the granted title on the Full Disk Access screen.
  ///
  /// In en, this message translates to:
  /// **'Agents won\'t stop for folder prompts any more.'**
  String get desktopFileAccessSetupGrantedBody;

  /// Desktop control tooltip with its available platform-specific keyboard shortcut.
  ///
  /// In en, this message translates to:
  /// **'{label} ({shortcut})'**
  String desktopShortcutHint(String label, String shortcut);

  /// Placeholder of the desktop command palette's search field, which also finds the side panel's tabs.
  ///
  /// In en, this message translates to:
  /// **'Search commands, agents and profiles'**
  String get desktopCommandPaletteHint;

  /// Desktop command palette heading over the app-wide commands.
  ///
  /// In en, this message translates to:
  /// **'Commands'**
  String get desktopCommandPaletteCommands;

  /// Desktop command palette heading over the tabs of the side panel beside Sesori's chat (Inbox, Calendar, Agents, Pull requests).
  ///
  /// In en, this message translates to:
  /// **'Panel'**
  String get desktopCommandPalettePanel;

  /// Tooltip of the button that hides the panel of Questions, To-dos, Calendar and Agents beside Sesori's chat on desktop.
  ///
  /// In en, this message translates to:
  /// **'Hide side panel'**
  String get desktopSesoriPanelHide;

  /// Tooltip of the button that shows the panel of Questions, To-dos, Calendar and Agents beside Sesori's chat on desktop.
  ///
  /// In en, this message translates to:
  /// **'Show side panel'**
  String get desktopSesoriPanelShow;

  /// Tooltip on the edge of the panel beside Sesori's chat on desktop.
  ///
  /// In en, this message translates to:
  /// **'Drag to resize, click to hide'**
  String get desktopSesoriPanelResize;

  /// Desktop command palette command that leaves a pushed page.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get desktopGoBack;

  /// Desktop subtask toolbar breadcrumb that returns to the session that started the subtask.
  ///
  /// In en, this message translates to:
  /// **'Main session'**
  String get desktopSessionParentBreadcrumb;

  /// Shown under a list's search field when no loaded title matches the query.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get listSearchNoMatches;

  /// Accessibility label of the button that empties a list's search field.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get listSearchClear;

  /// Shown with Take over when a bridge that this app did not start runs on this computer.
  ///
  /// In en, this message translates to:
  /// **'Another bridge is running on this computer. Take over to use Sesori\'s own. This stops the other bridge. If it comes back, turn off the service that starts it.'**
  String get desktopBridgeOtherRuns;

  /// Replaces desktopBridgeOtherRuns after Take over or Turn Bridge Off failed to end the other bridge.
  ///
  /// In en, this message translates to:
  /// **'The other bridge couldn\'t be stopped and is still running. Try again, or quit it yourself.'**
  String get desktopBridgeOtherStillRuns;

  /// Shown with Take over when another copy of this computer's own bridge (a second bridge process here, or a machine cloned from this one sharing its bridge id) took its place at the relay. Other computers never cause it.
  ///
  /// In en, this message translates to:
  /// **'Another copy of this computer\'s bridge is running, here or on a cloned machine. Stop it where it was started. If it comes back, turn off the service that starts it.'**
  String get desktopBridgeCopyRuns;

  /// Action to reclaim local or relay bridge ownership.
  ///
  /// In en, this message translates to:
  /// **'Take over'**
  String get desktopBridgeTakeOver;

  /// Recovery card notice for supervised bridge authentication recovery.
  ///
  /// In en, this message translates to:
  /// **'Your Sesori account is required before the local bridge can start.'**
  String get desktopBridgeLoginRequired;

  /// Card under a chat whose sent message can't go out because the user turned this computer's bridge off; its button is Start bridge.
  ///
  /// In en, this message translates to:
  /// **'This computer\'s bridge is off, so your message is waiting.'**
  String get desktopBridgeOffMessageWaits;

  /// The same card when the unsent message is marked "Couldn't send": after the bridge starts it still needs Retry in the chat.
  ///
  /// In en, this message translates to:
  /// **'This computer\'s bridge is off. Start it, then retry your message.'**
  String get desktopBridgeOffMessageFailed;

  /// Action to recover authentication and start the local bridge.
  ///
  /// In en, this message translates to:
  /// **'Start bridge'**
  String get desktopBridgeStart;

  /// Recovery card notice when automatic bridge crash recovery stops.
  ///
  /// In en, this message translates to:
  /// **'The local bridge stopped after repeated crashes.'**
  String get desktopBridgeCrashGiveUp;

  /// Action to open the local bridge's diagnostic logs.
  ///
  /// In en, this message translates to:
  /// **'Open logs'**
  String get desktopBridgeOpenLogs;

  /// Alert after Open logs failed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the logs folder'**
  String get desktopLogsOpenFailed;

  /// Heading for controls of the bridge supervised on this computer, not the desktop relay client.
  ///
  /// In en, this message translates to:
  /// **'Local bridge'**
  String get desktopLocalBridgeTitle;

  /// Action that turns off the supervised local bridge without quitting Sesori.
  ///
  /// In en, this message translates to:
  /// **'Stop bridge'**
  String get desktopBridgeStop;

  /// Secondary popover action opening bridge configuration.
  ///
  /// In en, this message translates to:
  /// **'Bridge settings…'**
  String get desktopBridgeSettings;

  /// Desktop settings tab for app-wide preferences.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get desktopSettingsGeneral;

  /// Heading over the launch-at-login row in desktop General settings.
  ///
  /// In en, this message translates to:
  /// **'Startup'**
  String get desktopSettingsStartup;

  /// Native login-item switch in desktop General settings.
  ///
  /// In en, this message translates to:
  /// **'Launch Sesori at login'**
  String get desktopSettingsLaunchAtLogin;

  /// Explains native app startup, not a connected bridge's configuration.
  ///
  /// In en, this message translates to:
  /// **'Start Sesori in the background when you sign in to this computer.'**
  String get desktopSettingsLaunchAtLoginDescription;

  /// Section title for the desktop app's own updates.
  ///
  /// In en, this message translates to:
  /// **'Desktop updates'**
  String get desktopUpdatesTitle;

  /// Shown for source builds, which cannot update themselves.
  ///
  /// In en, this message translates to:
  /// **'Development build'**
  String get desktopUpdatesDevelopmentBuild;

  /// Explains that a development build updates from its checkout.
  ///
  /// In en, this message translates to:
  /// **'Update from your source checkout. Automatic updates are unavailable for this build.'**
  String get desktopUpdatesDevelopmentBuildDescription;

  /// Switch for background update checks.
  ///
  /// In en, this message translates to:
  /// **'Automatic updates'**
  String get desktopUpdatesAutomatic;

  /// Explains the automatic updates switch.
  ///
  /// In en, this message translates to:
  /// **'Look for new versions in the background.'**
  String get desktopUpdatesAutomaticDescription;

  /// Runs one update check now.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get desktopUpdatesCheck;

  /// Replaces the Check for updates description while a check runs.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get desktopUpdatesChecking;

  /// Shown for a few seconds after a check finds no newer version.
  ///
  /// In en, this message translates to:
  /// **'You\'re up to date'**
  String get desktopUpdatesUpToDate;

  /// Shown for a few seconds after a check fails, for example offline.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates. Try again later.'**
  String get desktopUpdatesCheckFailed;

  /// Shown for a few seconds after an update was found but its download or verification failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the update. Try again later.'**
  String get desktopUpdatesDownloadFailed;

  /// Title of the update row while a newer version downloads.
  ///
  /// In en, this message translates to:
  /// **'Update found: {version}'**
  String desktopUpdatesFound(String version);

  /// An internal build's version; internal builds share the product version, so the build number tells them apart.
  ///
  /// In en, this message translates to:
  /// **'{version} (build {build})'**
  String desktopUpdatesInternalBuildVersion(String version, int build);

  /// Linux package installs receive updates from the system package manager.
  ///
  /// In en, this message translates to:
  /// **'Your system\'s software updater installs new versions from Sesori\'s signed repository.'**
  String get desktopUpdatesCheckPackageDescription;

  /// Restarts the desktop app into an installed update.
  ///
  /// In en, this message translates to:
  /// **'Restart to update'**
  String get desktopUpdatesRestart;

  /// Shown when a newer installed or downloaded version waits for a restart.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready. Restart Sesori to start using it.'**
  String desktopUpdatesRestartDescription(String version);

  /// Why Restart to update can't run yet: the bridge is starting or stopping.
  ///
  /// In en, this message translates to:
  /// **'Wait for the bridge to finish turning on or off, then restart.'**
  String get desktopUpdatesRestartLockedToggling;

  /// Why Restart to update can't run yet: a sign-out is in progress.
  ///
  /// In en, this message translates to:
  /// **'Wait for sign-out to finish, then restart.'**
  String get desktopUpdatesRestartLockedSigningOut;

  /// Why Restart to update can't run yet: the launch-at-login setting is being changed.
  ///
  /// In en, this message translates to:
  /// **'Wait for the launch at login change to finish, then restart.'**
  String get desktopUpdatesRestartLockedLaunchAtLogin;

  /// Why Restart to update can't run: the app is already quitting.
  ///
  /// In en, this message translates to:
  /// **'Sesori is already quitting.'**
  String get desktopUpdatesRestartLockedQuitting;

  /// Answers another click on Restart to update while the app already restarts into the update.
  ///
  /// In en, this message translates to:
  /// **'Already restarting. Sesori reopens on its own.'**
  String get desktopUpdatesRestartLockedRestarting;

  /// Tooltip of Restart to update while Sesori asks its bridge what the restart would stop.
  ///
  /// In en, this message translates to:
  /// **'Checking what a restart stops…'**
  String get desktopUpdatesRestartChecking;

  /// Restart to update's label after the click, while Sesori stops this computer's running agents before it quits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Restarting…} =1{Stopping 1 agent…} other{Stopping {count} agents…}}'**
  String desktopUpdatesRestartStopping(int count);

  /// Under the Settings row's stopping label after Restart to update was clicked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Sesori closes and reopens with version {version}.} =1{Sesori\'s agents go on after the restart. Then Sesori installs {version} and reopens.} other{Sesori\'s agents go on after the restart. Then Sesori installs {version} and reopens.}}'**
  String desktopUpdatesRestartStoppingDescription(int count, String version);

  /// Shown after Sesori relaunched into an update, until this computer's bridge connects.
  ///
  /// In en, this message translates to:
  /// **'Updated to Sesori {version} · Starting the bridge…'**
  String desktopUpdatedStartingBridge(String version);

  /// Shown for a moment after Sesori relaunched into an update and the bridge connected.
  ///
  /// In en, this message translates to:
  /// **'Updated to Sesori {version}'**
  String desktopUpdated(String version);

  /// Settings owned by the connected bridge, which may be on another computer.
  ///
  /// In en, this message translates to:
  /// **'Connected bridge'**
  String get desktopSettingsConnectedBridge;

  /// Scope explanation above connected-bridge configuration.
  ///
  /// In en, this message translates to:
  /// **'These settings apply to the bridge you\'re connected to, including one on another computer.'**
  String get desktopSettingsConnectedBridgeDescription;

  /// Separates local supervised-bridge status and diagnostics from connected-bridge settings.
  ///
  /// In en, this message translates to:
  /// **'This computer'**
  String get desktopSettingsThisComputer;

  /// No description provided for @projectListLoadingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loading projects'**
  String get projectListLoadingSemantics;

  /// No description provided for @projectListRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get projectListRetry;

  /// Status shown beside the animated sparkle on a project row that has at least one session an agent is currently working in.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Running} other{{count} running}}'**
  String projectListRunning(int count);

  /// Status shown beside a static sparkle on a project row with unseen agent activity the user hasn't opened yet.
  ///
  /// In en, this message translates to:
  /// **'New activity'**
  String get projectListNewActivity;

  /// Label for the button below the PC status line that opens the bridge explainer bottom sheet; also used as that sheet's title.
  ///
  /// In en, this message translates to:
  /// **'Why is this needed?'**
  String get projectsOnboardingPcStatusWhy;

  /// Label for the glass pill button below the PC status line that opens a menu of support channels.
  ///
  /// In en, this message translates to:
  /// **'Need help?'**
  String get projectsOnboardingNeedHelp;

  /// Need-help menu item that opens the user's mail app to contact support.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get projectsOnboardingNeedHelpEmail;

  /// Need-help menu item that opens the Sesori Discord. 'Discord' is a brand name; do not translate.
  ///
  /// In en, this message translates to:
  /// **'Discord'**
  String get projectsOnboardingNeedHelpDiscord;

  /// Need-help menu item that opens the Sesori profile on X (formerly Twitter), where users can send a direct message. 'X' is a brand name; do not translate.
  ///
  /// In en, this message translates to:
  /// **'DM on X'**
  String get projectsOnboardingNeedHelpX;

  /// Segmented-control label that selects the macOS/Linux/WSL install commands, shown both in the onboarding and in the bridge-offline install-commands disclosure.
  ///
  /// In en, this message translates to:
  /// **'macOS, Linux, WSL'**
  String get projectsOnboardingInstallUnixLabel;

  /// Install-method tab label for the macOS/Linux/WSL box. Literal command name 'curl'; do not translate.
  ///
  /// In en, this message translates to:
  /// **'curl'**
  String get projectsOnboardingInstallUnixMethod;

  /// Segmented-control label that selects the Windows PowerShell install commands, shown both in the onboarding and in the bridge-offline install-commands disclosure.
  ///
  /// In en, this message translates to:
  /// **'Windows PowerShell'**
  String get projectsOnboardingInstallWindowsLabel;

  /// Install-method tab label for the Windows PowerShell box (native installer).
  ///
  /// In en, this message translates to:
  /// **'native'**
  String get projectsOnboardingInstallWindowsMethod;

  /// Install-method tab label shared by both boxes (npm runner). Literal tool name 'npm'; do not translate.
  ///
  /// In en, this message translates to:
  /// **'npm'**
  String get projectsOnboardingInstallMethodNpm;

  /// Install-method tab label shared by both boxes (bun runner). Literal tool name 'bun'; do not translate.
  ///
  /// In en, this message translates to:
  /// **'bun'**
  String get projectsOnboardingInstallMethodBun;

  /// No description provided for @projectsOnboardingCommandCopied.
  ///
  /// In en, this message translates to:
  /// **'Command copied to clipboard'**
  String get projectsOnboardingCommandCopied;

  /// No description provided for @projectsOnboardingCopyCommand.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get projectsOnboardingCopyCommand;

  /// Accessibility label for the button that opens the native share sheet with the selected install command.
  ///
  /// In en, this message translates to:
  /// **'Share command'**
  String get projectsOnboardingShareCommand;

  /// Small label above the headline of the connect-your-computer screen, shown before any computer was paired. Displayed in capitals.
  ///
  /// In en, this message translates to:
  /// **'Connect your computer'**
  String get projectsOnboardingConnectLabel;

  /// First, stronger half of the connect-your-computer headline; projectsOnboardingConnectHeadlineRest follows it in a softer tone.
  ///
  /// In en, this message translates to:
  /// **'Open Sesori'**
  String get projectsOnboardingConnectHeadline;

  /// Second, softer half of the connect-your-computer headline, after projectsOnboardingConnectHeadline.
  ///
  /// In en, this message translates to:
  /// **'on your computer.'**
  String get projectsOnboardingConnectHeadlineRest;

  /// Body under the connect-your-computer headline: install the desktop app, sign in with the same account, and the phone connects by itself.
  ///
  /// In en, this message translates to:
  /// **'Get Sesori Desktop for macOS or Linux and sign in there with this same account. This phone finds it on its own, with no codes.'**
  String get projectsOnboardingConnectBody;

  /// Line on the connect-your-computer screen naming the account to sign in with on the computer. When the account's email is unknown, settingsAccountSignedInWith shows instead.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email} with {provider}'**
  String projectsOnboardingSignedInAs(String email, String provider);

  /// Status line on the connect-your-computer screen while the phone waits for a computer to connect.
  ///
  /// In en, this message translates to:
  /// **'Listening for your computer'**
  String get projectsOnboardingListening;

  /// One line under the desktop link buttons: Sesori Desktop has no Windows build, so Windows users use the terminal command in the 'Prefer the terminal?' section.
  ///
  /// In en, this message translates to:
  /// **'On Windows? Use the terminal command below.'**
  String get projectsOnboardingWindowsLine;

  /// Small label above the headline once the computer has connected, shown for a moment before the next screen. Displayed in capitals.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get projectsOnboardingConnectedLabel;

  /// First, stronger half of the headline once the computer has connected; projectsOnboardingConnectedHeadlineRest follows it in a softer tone.
  ///
  /// In en, this message translates to:
  /// **'Your computer'**
  String get projectsOnboardingConnectedHeadline;

  /// Second, softer half of the headline once the computer has connected.
  ///
  /// In en, this message translates to:
  /// **'is connected.'**
  String get projectsOnboardingConnectedHeadlineRest;

  /// Title of the quiet checklist that appears on the connect-your-computer screen after about two minutes without a computer connecting.
  ///
  /// In en, this message translates to:
  /// **'Still waiting?'**
  String get projectsOnboardingStillWaitingTitle;

  /// Still waiting checklist item: Sesori must be running on the computer.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop is open on your computer, or the terminal command is running.'**
  String get projectsOnboardingStillWaitingOpen;

  /// Still waiting checklist item: the computer must be signed in with the same account as the phone.
  ///
  /// In en, this message translates to:
  /// **'You signed in there with {provider}, the account you use here.'**
  String projectsOnboardingStillWaitingAccount(String provider);

  /// Still waiting checklist item: the computer must be awake and connected to the internet.
  ///
  /// In en, this message translates to:
  /// **'Your computer is awake and online.'**
  String get projectsOnboardingStillWaitingOnline;

  /// Still waiting checklist item: pulling down on the connect screen retries the connection.
  ///
  /// In en, this message translates to:
  /// **'Pull down here to check again.'**
  String get projectsOnboardingStillWaitingRefresh;

  /// Title of the card that leads the connect-your-computer onboarding, recommending the Sesori Desktop app.
  ///
  /// In en, this message translates to:
  /// **'Get Sesori Desktop'**
  String get projectsOnboardingDesktopTitle;

  /// One-line explanation under the Get Sesori Desktop title: which systems it supports, and that signing in to the desktop app connects the phone.
  ///
  /// In en, this message translates to:
  /// **'It runs on macOS and Linux: sign in there and this phone connects. On Windows, use the terminal bridge below.'**
  String get projectsOnboardingDesktopBody;

  /// Primary button on the Get Sesori Desktop card; opens the native share sheet (e.g. AirDrop) with the Sesori Desktop download link.
  ///
  /// In en, this message translates to:
  /// **'Send link to my computer'**
  String get projectsOnboardingDesktopSendLink;

  /// Secondary button on the Get Sesori Desktop card; copies the Sesori Desktop download link to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get projectsOnboardingDesktopCopyLink;

  /// Popup confirmation after copying the Sesori Desktop download link.
  ///
  /// In en, this message translates to:
  /// **'Link copied to clipboard'**
  String get projectsOnboardingDesktopLinkCopied;

  /// Secondary button on the connect-your-computer screen, under 'Copy link'. Asks the server to email the Sesori Desktop link and the terminal commands to the signed-in account's own address.
  ///
  /// In en, this message translates to:
  /// **'Email me the link'**
  String get projectsOnboardingEmailLink;

  /// Title of the inline confirmation under 'Email me the link' once the email went out.
  ///
  /// In en, this message translates to:
  /// **'Email sent'**
  String get projectsOnboardingEmailLinkSentTitle;

  /// Text of the inline confirmation under 'Email me the link', naming the address the server sent to.
  ///
  /// In en, this message translates to:
  /// **'We sent the link to {email}. Open it on your computer.'**
  String projectsOnboardingEmailLinkSentBody(String email);

  /// Title of the inline notice under 'Email me the link' when the signed-in account has no email address.
  ///
  /// In en, this message translates to:
  /// **'No email on your account'**
  String get projectsOnboardingEmailLinkNoEmailTitle;

  /// Text of the inline notice when the account has no email address; points to the 'Send link to my computer' and 'Copy link' buttons above.
  ///
  /// In en, this message translates to:
  /// **'Your account has no email address to send to. Send or copy the link above instead.'**
  String get projectsOnboardingEmailLinkNoEmailBody;

  /// Title of the inline notice under 'Email me the link' when the account already had the link emailed as often as a day allows.
  ///
  /// In en, this message translates to:
  /// **'Daily limit reached'**
  String get projectsOnboardingEmailLinkLimitTitle;

  /// Text of the inline notice when the daily email limit is reached; points to the 'Send link to my computer' and 'Copy link' buttons above.
  ///
  /// In en, this message translates to:
  /// **'You can\'t get more emails with the link today. Try again tomorrow, or send or copy the link above.'**
  String get projectsOnboardingEmailLinkLimitBody;

  /// Title of the inline notice under 'Email me the link' when the email could not be sent (network or email service failure).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the email'**
  String get projectsOnboardingEmailLinkFailedTitle;

  /// Text of the inline notice when the email could not be sent; tapping 'Email me the link' again retries.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again in a moment.'**
  String get projectsOnboardingEmailLinkFailedBody;

  /// Disclosure button on the connect-your-computer onboarding that reveals the terminal install and start commands for the bridge, an alternative to Sesori Desktop.
  ///
  /// In en, this message translates to:
  /// **'Prefer the terminal?'**
  String get projectsOnboardingPreferTerminal;

  /// Heading inside the 'Prefer the terminal?' disclosure, above the numbered install/start command steps, introducing the commands to run on the user's computer.
  ///
  /// In en, this message translates to:
  /// **'Run these in a terminal on your computer:'**
  String get projectsOnboardingRunOnComputer;

  /// Title of the first numbered onboarding step, rendered as '1. Install the bridge' above the install-command box.
  ///
  /// In en, this message translates to:
  /// **'Install the bridge'**
  String get projectsOnboardingInstallStepTitle;

  /// Popover text explaining what the 'Install the bridge' step does, opened from the info icon next to that step.
  ///
  /// In en, this message translates to:
  /// **'This adds the Sesori bridge command to your machine.'**
  String get projectsOnboardingInstallStepInfo;

  /// Title of the second numbered onboarding step, rendered as '2. Start the bridge' above the start-command box.
  ///
  /// In en, this message translates to:
  /// **'Start the bridge'**
  String get projectsOnboardingStartStepTitle;

  /// Line above the command that starts the bridge: the window the installer ran in does not know the new command yet.
  ///
  /// In en, this message translates to:
  /// **'Open a new terminal window, then run:'**
  String get projectsOnboardingStartStepNewWindow;

  /// Popover text explaining the 'Start the bridge' step, opened from the info icon next to that step.
  ///
  /// In en, this message translates to:
  /// **'Leave it running while you use Sesori from your phone.'**
  String get projectsOnboardingStartStepInfo;

  /// Accessibility label for the info icon button next to an onboarding step title, which opens a popover explaining that step.
  ///
  /// In en, this message translates to:
  /// **'More information'**
  String get projectsOnboardingStepInfoSemantics;

  /// Heading of the bridge-offline Projects screen, under the connection graphic, while the offline computer's name is not known.
  ///
  /// In en, this message translates to:
  /// **'Bridge offline'**
  String get projectsBridgeOfflineTitle;

  /// Heading of the bridge-offline Projects screen, under the connection graphic, naming the computer the app is pointed at, e.g. 'dev-laptop is offline'.
  ///
  /// In en, this message translates to:
  /// **'{name} is offline'**
  String projectsBridgeOfflineComputerTitle(String name);

  /// Quiet line under the bridge-offline heading saying when the bridge was last seen, e.g. 'Last seen 5h ago'. Omitted when the bridge has never reported a last-seen time. The placeholder is already-formatted text from the app's shared relative-time vocabulary (the same one the project rows use), which is compact for recent instants and becomes a plain date past the relative window.
  ///
  /// In en, this message translates to:
  /// **'Last seen {lastSeen}'**
  String projectsBridgeOfflineLastSeen(String lastSeen);

  /// Header of the card on the bridge-offline Projects screen that lists the account's other online computers, each a one-tap switch.
  ///
  /// In en, this message translates to:
  /// **'Other computers'**
  String get projectsBridgeOfflineOtherComputers;

  /// Line in the 'Other computers' card on the bridge-offline Projects screen when none of the account's other computers is online.
  ///
  /// In en, this message translates to:
  /// **'No other computers online'**
  String get projectsBridgeOfflineNoOtherComputersOnline;

  /// Last row of the 'Other computers' card on the bridge-offline Projects screen when more computers are online than the card lists; it opens the computer menu. The count is how many online computers the card does not list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+ 1 other} other{+ {count} others}}'**
  String projectsBridgeOfflineMoreComputers(int count);

  /// State line under a computer's name in the computer menu opened from the name under 'Projects', when that computer's bridge is connected.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get computerMenuOnline;

  /// State line under a computer's name in the computer menu when that computer's bridge is not connected and has never reported a last-seen time.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get computerMenuOffline;

  /// Screen reader label of the badge on another computer's row in the computer menu, counting the questions and To-dos that wait for the user on that computer.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String computerMenuWaiting(int count);

  /// State line under a computer's name in the computer menu when that computer's bridge is not connected, e.g. 'Offline · last seen 5h ago'. The placeholder is already-formatted text from the app's shared relative-time vocabulary.
  ///
  /// In en, this message translates to:
  /// **'Offline · last seen {lastSeen}'**
  String computerMenuOfflineLastSeen(String lastSeen);

  /// Popup alert shown while the app is open when a computer is newly linked to the account, e.g. 'workstation is now linked'. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'{name} is now linked'**
  String linkedComputerAlertTitle(String name);

  /// Popup alert shown once when the app moves away from the computer it was using, because that computer was removed from the account on another device. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was removed from your account.'**
  String computerRemovedAlertTitle(String name);

  /// Like computerRemovedAlertTitle, for a computer whose name the app doesn't know.
  ///
  /// In en, this message translates to:
  /// **'The computer you used was removed from your account.'**
  String get computerRemovedAlertUnnamedTitle;

  /// Action on the 'is now linked' popup alert that switches the app to the newly linked computer.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get linkedComputerAlertSwitch;

  /// Accessibility hint on the computer name under 'Projects', which opens the menu for switching to another computer.
  ///
  /// In en, this message translates to:
  /// **'Switch computer'**
  String get computerMenuSwitchHint;

  /// Last item of the computer menu, below a divider. Opens the Computers page, where the user can switch to, rename and remove the account's computers.
  ///
  /// In en, this message translates to:
  /// **'Manage computers…'**
  String get computerMenuManage;

  /// Accessibility label and pointer tooltip of the computer button in the phone home's top bar, which opens the computer menu, while the app is fully connected to that computer. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'Computer: {name}, online'**
  String homeComputerButtonOnline(String name);

  /// Accessibility label and pointer tooltip of the computer button in the phone home's top bar while the app's connection to that computer is not up yet or is being restored. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'Computer: {name}, connecting'**
  String homeComputerButtonConnecting(String name);

  /// Accessibility label and pointer tooltip of the computer button in the phone home's top bar while that computer's bridge is not running. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'Computer: {name}, offline'**
  String homeComputerButtonOffline(String name);

  /// Accessibility label of the computer button in the phone home's top bar before the app knows which computer it is paired with.
  ///
  /// In en, this message translates to:
  /// **'Computer'**
  String get homeComputerButtonUnnamed;

  /// Short notice after a tap on the phone's computer button while the app is still looking up which computer it is paired with.
  ///
  /// In en, this message translates to:
  /// **'Still looking for your computer.'**
  String get homeComputerButtonLooking;

  /// Short notice after a tap on the phone's computer button when the account never had a computer; the setup steps are on screen below the button.
  ///
  /// In en, this message translates to:
  /// **'No computer connected yet. Follow the steps below.'**
  String get homeComputerButtonNoneSetup;

  /// Short notice after a tap on the phone's computer button on the offline page when there is no computer to list. The action is the label of the button on that page, 'How to start it'.
  ///
  /// In en, this message translates to:
  /// **'No computer connected. Tap \"{action}\".'**
  String homeComputerButtonNoneOffline(String action);

  /// Short notice after a tap on the phone's computer button when the app is connected but the account's list of computers could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your computers.'**
  String get homeComputerButtonLoadFailed;

  /// Title of the page that lists every computer on the account, opened from 'Manage computers…'.
  ///
  /// In en, this message translates to:
  /// **'Computers'**
  String get computersTitle;

  /// Screen-reader label of the spinner on the Computers page
  ///
  /// In en, this message translates to:
  /// **'Loading your computers'**
  String get computersLoading;

  /// Title on the Computers page when the list could not be loaded; the reason and a retry button follow
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your computers'**
  String get computersLoadFailed;

  /// Button that loads the Computers page's list again
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get computersRetry;

  /// Shown on the Computers page when the account has no computer, for example after the only one was removed.
  ///
  /// In en, this message translates to:
  /// **'No computer connected yet.'**
  String get computersEmpty;

  /// Accessibility label of the '⋯' button on a row of the Computers page, which opens that computer's actions. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String computersActions(String name);

  /// Item of a computer's '⋯' menu on the Computers page that switches the app to that computer.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get computersSwitch;

  /// Item of a computer's '⋯' menu on the Computers page that opens the rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Rename…'**
  String get computersRename;

  /// Title of the dialog that gives a computer a name of its own on every device.
  ///
  /// In en, this message translates to:
  /// **'Rename computer'**
  String get computersRenameTitle;

  /// Label of the name field in the rename-computer dialog. Leaving it empty names the computer by its hostname again.
  ///
  /// In en, this message translates to:
  /// **'Computer name'**
  String get computersRenameLabel;

  /// Button in the rename-computer dialog, shown only for a computer with a name of its own, that drops that name so the computer is named by its hostname again.
  ///
  /// In en, this message translates to:
  /// **'Use hostname'**
  String get computersRenameUseHostname;

  /// Error alert shown when renaming a computer fails; the computer keeps its previous name.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename computer'**
  String get computersRenameFailed;

  /// Item of a computer's '⋯' menu on the Computers page. For an offline computer it asks to confirm removing it from the account; on desktop, for the computer in use, it explains why that one cannot be removed.
  ///
  /// In en, this message translates to:
  /// **'Remove…'**
  String get computersRemove;

  /// Line under the disabled 'Remove…' item of an online computer's menu on the Computers page; only offline computers can be removed. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'Quit Sesori on {name} to remove it'**
  String computersRemoveOnlineHint(String name);

  /// Title of the dialog that confirms removing an offline computer from the account. The name is the computer's name.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String computersRemoveTitle(String name);

  /// Body of the dialog that confirms removing an offline computer from the account. There is no undo.
  ///
  /// In en, this message translates to:
  /// **'It disappears from every device. Starting Sesori on it signs it back in as a new computer.'**
  String get computersRemoveMessage;

  /// Button that closes the remove-computer dialog without removing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get computersRemoveCancel;

  /// Destructive button of the remove-computer dialog that removes the computer from the account.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get computersRemoveConfirm;

  /// Error alert shown when removing a computer fails; the computer stays on the account.
  ///
  /// In en, this message translates to:
  /// **'Failed to remove computer'**
  String get computersRemoveFailed;

  /// Title of the desktop dialog shown by 'Remove…' on the row of the computer the app runs on, which cannot be removed.
  ///
  /// In en, this message translates to:
  /// **'This computer can\'t be removed'**
  String get computersThisComputerTitle;

  /// Body of the desktop dialog shown by 'Remove…' on the row of the computer the app runs on.
  ///
  /// In en, this message translates to:
  /// **'You\'re using this computer, so it can\'t be removed. Turning off its bridge makes it unreachable from every device, this one included.'**
  String get computersThisComputerMessage;

  /// Button that closes the dialog explaining that the computer in use cannot be removed.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get computersThisComputerClose;

  /// Desktop button in the dialog explaining that the computer in use cannot be removed. Turns off this computer's bridge; hidden while the bridge is already off.
  ///
  /// In en, this message translates to:
  /// **'Turn off bridge'**
  String get computersTurnOffBridge;

  /// Label for the disclosure on the bridge-offline Projects screen that expands to reveal the bridge install commands, for a computer running the command-line bridge.
  ///
  /// In en, this message translates to:
  /// **'Install commands'**
  String get projectsBridgeOfflineInstallCommands;

  /// Label for the disclosure on the bridge-offline Projects screen when the app does not know how the computer's bridge was installed. It expands to reveal the Sesori Desktop download card above the bridge install commands.
  ///
  /// In en, this message translates to:
  /// **'Install options'**
  String get projectsBridgeOfflineInstallOptions;

  /// Label for the disclosure on the bridge-offline Projects screen, when the offline computer runs Sesori Desktop, that expands to reveal the Sesori Desktop download card.
  ///
  /// In en, this message translates to:
  /// **'Reinstall Sesori Desktop'**
  String get projectsBridgeOfflineReinstallDesktop;

  /// Label above the command box on the bridge-offline Projects screen that shows the command to start an already-installed bridge; carries a trailing info icon.
  ///
  /// In en, this message translates to:
  /// **'Make sure the Bridge is running'**
  String get projectsBridgeOfflineStartBridge;

  /// Instruction on the bridge-offline Projects screen when the offline computer runs Sesori Desktop, whose bridge starts with the app, so no command is shown. Names the computer, e.g. 'Open Sesori Desktop on dev-laptop.'
  ///
  /// In en, this message translates to:
  /// **'Open Sesori Desktop on {name}.'**
  String projectsBridgeOfflineOpenDesktop(String name);

  /// First of two labelled instructions on the bridge-offline Projects screen when the app does not know whether the offline computer runs Sesori Desktop or the command-line bridge; this one covers Sesori Desktop.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop: open the app.'**
  String get projectsBridgeOfflineDesktopOption;

  /// Label above the start-the-bridge command box on the bridge-offline Projects screen when the app does not know whether the offline computer runs Sesori Desktop or the command-line bridge; this one covers the command-line bridge.
  ///
  /// In en, this message translates to:
  /// **'Terminal:'**
  String get projectsBridgeOfflineTerminalOption;

  /// Desktop project recovery action that starts or retries the supervised local bridge.
  ///
  /// In en, this message translates to:
  /// **'Start the bridge'**
  String get projectsDesktopStartBridge;

  /// Desktop-only explanation shown while the local supervised bridge is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Start the local bridge to load your projects and sessions in Sesori.'**
  String get projectsDesktopStartBridgeInfo;

  /// Desktop-only explanation under '<computer> is offline' when the computer being viewed is another computer, not this one, and that computer runs the command-line bridge.
  ///
  /// In en, this message translates to:
  /// **'Start the bridge on that computer to load its projects and sessions here.'**
  String get projectsDesktopRemoteOfflineInfo;

  /// Desktop-only explanation under '<computer> is offline' when the computer being viewed is another computer that runs Sesori Desktop, whose bridge starts with the app.
  ///
  /// In en, this message translates to:
  /// **'Open Sesori Desktop on that computer to load its projects and sessions here.'**
  String get projectsDesktopRemoteOfflineOpenDesktop;

  /// Desktop-only explanation under '<computer> is offline' when the computer being viewed is another computer and the app does not know whether it runs Sesori Desktop or the command-line bridge.
  ///
  /// In en, this message translates to:
  /// **'Open Sesori Desktop or start the bridge on that computer to load its projects and sessions here.'**
  String get projectsDesktopRemoteOfflineUnknownKind;

  /// Desktop-only line that fades in under the home loader when launching this computer's own bridge has taken longer than 10 seconds and the app has not reached it yet.
  ///
  /// In en, this message translates to:
  /// **'Still starting this computer\'s bridge…'**
  String get projectsDesktopBridgeStillStarting;

  /// Desktop command palette command that switches to another computer of the account.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}'**
  String desktopSwitchToComputer(String name);

  /// Desktop command palette command that switches back to this computer while another is viewed.
  ///
  /// In en, this message translates to:
  /// **'Switch to this computer'**
  String get desktopSwitchToThisComputer;

  /// No description provided for @connectionLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get connectionLostTitle;

  /// No description provided for @connectionLostReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get connectionLostReconnect;

  /// Shown under Connection lost when the app refuses the computer's relay handshake, unless the computer needs an update.
  ///
  /// In en, this message translates to:
  /// **'Sesori couldn\'t connect securely to your computer.'**
  String get connectionRefused;

  /// Shown under Connection lost when the computer runs a Sesori version too old for the app's secure connection.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on your computer, then reconnect.'**
  String get connectionRefusedNeedsUpdate;

  /// No description provided for @connectionReconnectingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get connectionReconnectingTitle;

  /// No description provided for @bridgeDisconnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Bridge disconnected'**
  String get bridgeDisconnectedTitle;

  /// Connection banner while a computer restarts into an update this app asked for, instead of Bridge disconnected.
  ///
  /// In en, this message translates to:
  /// **'{computerName} is restarting to update'**
  String connectionRestartingTitle(String computerName);

  /// Connection banner when a restart into an update has not come back within a minute.
  ///
  /// In en, this message translates to:
  /// **'This is taking longer than usual'**
  String get connectionRestartSlowTitle;

  /// Under This is taking longer than usual, for a Sesori Desktop restart.
  ///
  /// In en, this message translates to:
  /// **'If Sesori Desktop doesn\'t come back, open it on {computerName}.'**
  String connectionRestartSlowDesktop(String computerName);

  /// Under This is taking longer than usual, for a command-line bridge restart that its service manager brings back.
  ///
  /// In en, this message translates to:
  /// **'If the bridge doesn\'t come back, check it on {computerName}.'**
  String connectionRestartSlowBridge(String computerName);

  /// Connection banner and waiting page when a restart into an update has not come back within five minutes.
  ///
  /// In en, this message translates to:
  /// **'{computerName} hasn\'t come back since the restart'**
  String connectionRestartNotBackTitle(String computerName);

  /// Under hasn't come back since the restart, for a Sesori Desktop restart.
  ///
  /// In en, this message translates to:
  /// **'The app can\'t see why from here. Open Sesori Desktop on {computerName} to check.'**
  String connectionRestartNotBackDesktop(String computerName);

  /// Under hasn't come back since the restart, for a command-line bridge restart.
  ///
  /// In en, this message translates to:
  /// **'The app can\'t see why from here. Check the bridge on {computerName}.'**
  String connectionRestartNotBackBridge(String computerName);

  /// The desktop's one-line connection pill when a Sesori Desktop restart has not come back within five minutes.
  ///
  /// In en, this message translates to:
  /// **'{computerName} hasn\'t come back since the restart. Open Sesori Desktop there to check.'**
  String connectionRestartNotBackDesktopShort(String computerName);

  /// The desktop's one-line connection pill when a command-line bridge restart has not come back within five minutes.
  ///
  /// In en, this message translates to:
  /// **'{computerName} hasn\'t come back since the restart. Check the bridge there.'**
  String connectionRestartNotBackBridgeShort(String computerName);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAccountSignedInWith.
  ///
  /// In en, this message translates to:
  /// **'Signed in with {provider}'**
  String settingsAccountSignedInWith(String provider);

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'This signs you out on all devices and computers. You can\'t undo it.'**
  String get deleteAccountMessage;

  /// No description provided for @deleteAccountDeletedLabel.
  ///
  /// In en, this message translates to:
  /// **'What gets deleted'**
  String get deleteAccountDeletedLabel;

  /// No description provided for @deleteAccountDeletedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in and device list'**
  String get deleteAccountDeletedSignIn;

  /// No description provided for @deleteAccountDeletedNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get deleteAccountDeletedNotifications;

  /// No description provided for @deleteAccountDeletedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get deleteAccountDeletedFeedback;

  /// No description provided for @deleteAccountKeptLabel.
  ///
  /// In en, this message translates to:
  /// **'What stays on your computer'**
  String get deleteAccountKeptLabel;

  /// No description provided for @deleteAccountKeptWork.
  ///
  /// In en, this message translates to:
  /// **'Chats, projects and agents'**
  String get deleteAccountKeptWork;

  /// No description provided for @deleteAccountKeptSignIns.
  ///
  /// In en, this message translates to:
  /// **'Sign-ins of your AI tools'**
  String get deleteAccountKeptSignIns;

  /// No description provided for @deleteAccountLater.
  ///
  /// In en, this message translates to:
  /// **'Issue reports, their copies in our issue tracker and your usage statistics are deleted afterwards.'**
  String get deleteAccountLater;

  /// No description provided for @deleteAccountCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get deleteAccountCancel;

  /// No description provided for @deleteAccountContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get deleteAccountContinue;

  /// No description provided for @deleteAccountSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get deleteAccountSignInTitle;

  /// No description provided for @deleteAccountSignInMessage.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you. Your account is deleted right after.'**
  String get deleteAccountSignInMessage;

  /// Line under the account's name, such as GitHub account.
  ///
  /// In en, this message translates to:
  /// **'{provider} account'**
  String deleteAccountProviderAccount(String provider);

  /// Shown above the row with the account being deleted.
  ///
  /// In en, this message translates to:
  /// **'That\'s a different account. Sign in with this one:'**
  String get deleteAccountDifferentAccount;

  /// No description provided for @deleteAccountSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in and delete'**
  String get deleteAccountSignInAction;

  /// No description provided for @deleteAccountDeletingTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting account'**
  String get deleteAccountDeletingTitle;

  /// No description provided for @deleteAccountDeletingMessage.
  ///
  /// In en, this message translates to:
  /// **'This takes a few seconds.'**
  String get deleteAccountDeletingMessage;

  /// No description provided for @deleteAccountFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not deleted'**
  String get deleteAccountFailedTitle;

  /// No description provided for @deleteAccountFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Your account is still there.'**
  String get deleteAccountFailedMessage;

  /// No description provided for @deleteAccountUnclearTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach Sesori'**
  String get deleteAccountUnclearTitle;

  /// No description provided for @deleteAccountUnclearMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account may already be deleted. Try again to find out.'**
  String get deleteAccountUnclearMessage;

  /// No description provided for @deleteAccountClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get deleteAccountClose;

  /// No description provided for @deleteAccountRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get deleteAccountRetry;

  /// No description provided for @accountDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get accountDeletedTitle;

  /// No description provided for @accountDeletedAppleAccessLeft.
  ///
  /// In en, this message translates to:
  /// **'Apple didn\'t confirm that Sesori\'s access was removed. You can remove Sesori in your Apple account settings.'**
  String get accountDeletedAppleAccessLeft;

  /// No description provided for @settingsLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get settingsLogout;

  /// Title of the confirmation dialog shown before the user logs out.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get settingsLogoutConfirmTitle;

  /// Body of the log-out confirmation dialog: logging out removes this device's access to the user's bridges until they sign in again.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need to sign in again to reach your bridges from this device.'**
  String get settingsLogoutConfirmMessage;

  /// Button that closes the log-out confirmation dialog and keeps the user signed in.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsLogoutConfirmCancel;

  /// One line above the bridge settings group while no bridge is connected; the rows below it are dimmed.
  ///
  /// In en, this message translates to:
  /// **'Connect to a bridge to change these settings.'**
  String get settingsBridgeOffline;

  /// Bridge settings row that restarts the connected computer's Sesori Desktop into an update it has already downloaded.
  ///
  /// In en, this message translates to:
  /// **'Restart to update'**
  String get settingsDesktopRestartTitle;

  /// Title of the same row while the restart runs.
  ///
  /// In en, this message translates to:
  /// **'Restarting to update'**
  String get settingsDesktopRestartRunningTitle;

  /// Subtitle of the restart-to-update row: the downloaded update's version waits for a restart.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop {version} is ready'**
  String settingsDesktopRestartReady(String version);

  /// Subtitle of the restart-to-update row while a loss-aware restart (bridge >= 2.0.4) waits and the computer hasn't said what for yet.
  ///
  /// In en, this message translates to:
  /// **'Restarts when idle'**
  String get settingsDesktopRestartScheduled;

  /// Subtitle of the restart-to-update row for a legacy bridge (< 2.0.4) that can't report a hold and only waits a fixed 15 quiet minutes.
  ///
  /// In en, this message translates to:
  /// **'Restarts after 15 quiet minutes'**
  String get settingsDesktopRestartScheduledLegacy;

  /// Small button on the restart-to-update row that withdraws a restart waiting for the computer to be idle.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsDesktopRestartCancel;

  /// Subtitle of the restart-to-update row while a restart waits until it loses nothing. what is one or two command or job names, restartImpactNamesAndMore or one of the restartWait texts.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {what}'**
  String settingsDesktopRestartWaiting(String what);

  /// What a restart waits for, in settingsDesktopRestartWaiting: shell commands running in the background, when none can be named.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 command} other{{count} commands}}'**
  String restartWaitCommands(int count);

  /// What a restart waits for, in settingsDesktopRestartWaiting: sub-agents at work.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sub-agent} other{{count} sub-agents}}'**
  String restartWaitSubAgents(int count);

  /// What a restart waits for, in settingsDesktopRestartWaiting: approvals and questions the user hasn't answered.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 answer from you} other{{count} answers from you}}'**
  String restartWaitRequests(int count);

  /// What a restart waits for, in settingsDesktopRestartWaiting: sessions in the middle of a turn that aren't Sesori's agents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session to finish} other{{count} sessions to finish}}'**
  String restartWaitSessions(int count);

  /// What a restart waits for, in settingsDesktopRestartWaiting: tools that don't tell Sesori about their commands. harnesses is one tool or restartImpactNamesAnd.
  ///
  /// In en, this message translates to:
  /// **'15 quiet minutes in {harnesses}'**
  String restartWaitQuiet(String harnesses);

  /// What a restart waits for, in settingsDesktopRestartWaiting: a plugin's activity couldn't be read, so the wait depends on that read recovering rather than on a timed quiet window or a named blocker.
  ///
  /// In en, this message translates to:
  /// **'a clear read of what\'s running'**
  String get restartWaitActivityUnknown;

  /// Subtitle of the restart-to-update row after the computer accepted a restart now, while Sesori Desktop stops its running agents; counts down live.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Restarting Sesori Desktop…} =1{Stopping 1 agent…} other{Stopping {count} agents…}}'**
  String settingsDesktopRestartStopping(int count);

  /// Subtitle of the restart-to-update row while the computer's Sesori Desktop is offline, installing the update and relaunching.
  ///
  /// In en, this message translates to:
  /// **'Installing {version} and restarting…'**
  String settingsDesktopRestartInstalling(String version);

  /// Subtitle of the restart-to-update row once the computer is back, until its new version reports.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get settingsDesktopRestartReconnecting;

  /// Title of the restart-to-update row, without a subtitle, for a moment after the computer came back on the update.
  ///
  /// In en, this message translates to:
  /// **'Updated to {version}'**
  String settingsDesktopRestartUpdated(String version);

  /// Title of the sheet that confirms restarting the connected computer's Sesori Desktop into its update.
  ///
  /// In en, this message translates to:
  /// **'Restart to update?'**
  String get settingsDesktopRestartSheetTitle;

  /// First sentence of the restart sheet.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop {version} is downloaded and ready to install.'**
  String settingsDesktopRestartSheetReady(String version);

  /// First sentence of the restart sheet while a restart waits for the computer to be idle.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop restarts into {version} once no session has run for 15 minutes.'**
  String settingsDesktopRestartSheetScheduled(String version);

  /// Like settingsDesktopRestartSheetScheduled, for a computer whose restart waits until it loses nothing, while it hasn't said yet what it waits for.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop restarts into {version} once nothing would be lost.'**
  String settingsDesktopRestartSheetScheduledLossAware(String version);

  /// First sentence of the restart sheet while a restart waits until it loses nothing. what is built like in settingsDesktopRestartWaiting.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is waiting for {what}.'**
  String settingsDesktopRestartSheetWaiting(String version, String what);

  /// Restart sheet line for a computer whose Sesori can't say what a restart stops.
  ///
  /// In en, this message translates to:
  /// **'Commands that are still running may stop.'**
  String get restartImpactUnknown;

  /// Restart sheet line: the shell commands running in the background that a restart ends, when none can be named.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Restarting stops 1 command. It doesn\'t start again by itself.} other{Restarting stops {count} commands. They don\'t start again by themselves.}}'**
  String restartImpactCommands(int count);

  /// Restart sheet line: the shell commands running in the background that a restart ends. names is restartImpactNamesAnd, restartImpactNamesAndMore or one command.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Restarting stops 1 command: {names}. It doesn\'t start again by itself.} other{Restarting stops {count} commands: {names}. They don\'t start again by themselves.}}'**
  String restartImpactNamedCommands(int count, String names);

  /// Restart sheet line: the sub-agents a restart stops, all of which their agents may resume.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sub-agent stops. Its agent may be able to pick it up again.} other{{count} sub-agents stop. Their agents may be able to pick them up again.}}'**
  String restartImpactResumableSubAgents(int count);

  /// Restart sheet line: the sub-agents a restart stops, when some can't be resumed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sub-agent stops. Its agent may have to start it again.} other{{count} sub-agents stop. Their agents may have to start them again.}}'**
  String restartImpactSubAgents(int count);

  /// Restart sheet line: the chats in the middle of a turn that aren't Sesori's agents, so nobody goes on with them after the restart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 older chat stops before it has finished.} other{{count} older chats stop before they have finished.}}'**
  String restartImpactCutOffChats(int count);

  /// Restart sheet line: approvals and questions that wait for the user and are lost in a restart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 request waiting for your answer goes away. The agent has to ask again.} other{{count} requests waiting for your answer go away. The agents have to ask again.}}'**
  String restartImpactRequests(int count);

  /// Restart sheet line: the secrets the user chose to keep only until a restart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 secret kept only until a restart: you\'ll have to enter it again.} other{{count} secrets kept only until a restart: you\'ll have to enter them again.}}'**
  String restartImpactSecrets(int count);

  /// Restart sheet line: the scheduled scripts running now. names is built like in restartImpactNamedCommands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 scheduled job stops: {names}.} other{{count} scheduled jobs stop: {names}.}}'**
  String restartImpactScheduledJobs(int count, String names);

  /// Restart sheet line, after the commands a restart stops: tools at work that don't tell Sesori about their commands. harnesses is one tool or restartImpactNamesOr.
  ///
  /// In en, this message translates to:
  /// **'Commands running in {harnesses} may stop too. Sesori can\'t see them.'**
  String restartImpactUnseenToo(String harnesses);

  /// Like restartImpactUnseenToo, when no other command is listed.
  ///
  /// In en, this message translates to:
  /// **'Commands running in {harnesses} may stop. Sesori can\'t see them.'**
  String restartImpactUnseen(String harnesses);

  /// A line in the restart sheet of this computer's own app: files attached to messages that weren't sent or delivered yet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file you attached but haven\'t sent is removed. The text stays.} other{{count} files you attached but haven\'t sent are removed. The text stays.}}'**
  String restartImpactUnsentFiles(int count);

  /// Shown while a restart into an update stops background commands and no agent runs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Stopping 1 command…} other{Stopping {count} commands…}}'**
  String restartStoppingCommands(int count);

  /// Shown while a restart into an update stops agents and background commands, from restartStoppingAgentCount and restartStoppingCommandCount.
  ///
  /// In en, this message translates to:
  /// **'Stopping {agents} and {commands}…'**
  String restartStoppingAgentsAndCommands(String agents, String commands);

  /// The agents in restartStoppingAgentsAndCommands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 agent} other{{count} agents}}'**
  String restartStoppingAgentCount(int count);

  /// The commands in restartStoppingAgentsAndCommands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 command} other{{count} commands}}'**
  String restartStoppingCommandCount(int count);

  /// Last restart sheet line, when no agent is in the middle of a turn.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s agents go on by themselves.'**
  String get restartImpactAgentsGoOn;

  /// Last restart sheet line, while an agent is in the middle of a turn.
  ///
  /// In en, this message translates to:
  /// **'Agents go on after the restart and repeat the step they were in.'**
  String get restartImpactAgentsRepeatStep;

  /// Joins the two names in a restart sheet line.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String restartImpactNamesAnd(String first, String last);

  /// Names in a restart sheet line, then how many aren't named, such as "flutter test, npm run dev and 3 more".
  ///
  /// In en, this message translates to:
  /// **'{names} and {count} more'**
  String restartImpactNamesAndMore(String names, int count);

  /// Joins tool names in a restart sheet line; first can already be a comma-separated list.
  ///
  /// In en, this message translates to:
  /// **'{first} or {last}'**
  String restartImpactNamesOr(String first, String last);

  /// Explains the Restart when idle button in the restart sheet, for a computer whose Sesori can't say what a restart stops.
  ///
  /// In en, this message translates to:
  /// **'Restart when idle waits until no session has run for 15 minutes.'**
  String get settingsDesktopRestartSheetIdleRule;

  /// Explains the Restart when idle button in the restart sheet.
  ///
  /// In en, this message translates to:
  /// **'Restart when idle waits until nothing would be lost.'**
  String get settingsDesktopRestartSheetLossRule;

  /// Like settingsDesktopRestartSheetLossRule, when tools at work don't tell Sesori about their commands. harnesses is one tool or restartImpactNamesAnd.
  ///
  /// In en, this message translates to:
  /// **'Restart when idle waits until nothing would be lost, and for 15 quiet minutes in {harnesses}.'**
  String settingsDesktopRestartSheetLossAndQuietRule(String harnesses);

  /// Follows what Restart when idle waits for, when a message that wasn't sent yet has files.
  ///
  /// In en, this message translates to:
  /// **'It doesn\'t wait for files you haven\'t sent.'**
  String get settingsDesktopRestartSheetFilesRule;

  /// Stands in for settingsDesktopRestartSheetSecretRule and settingsDesktopRestartSheetFilesRule when both apply.
  ///
  /// In en, this message translates to:
  /// **'It doesn\'t wait for secrets kept only until a restart or files you haven\'t sent.'**
  String get settingsDesktopRestartSheetSecretAndFilesRule;

  /// Follows settingsDesktopRestartSheetLossRule, settingsDesktopRestartSheetLossAndQuietRule or, while a restart waits, settingsDesktopRestartSheetWaiting as long as such a secret exists.
  ///
  /// In en, this message translates to:
  /// **'It doesn\'t wait for secrets kept only until a restart.'**
  String get settingsDesktopRestartSheetSecretRule;

  /// Restart sheet button that restarts the connected computer's Sesori Desktop at once.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get settingsDesktopRestartNow;

  /// Restart sheet button that restarts Sesori Desktop once it loses nothing.
  ///
  /// In en, this message translates to:
  /// **'Restart when idle'**
  String get settingsDesktopRestartWhenIdle;

  /// Restart sheet button that withdraws a restart waiting for the computer to be idle.
  ///
  /// In en, this message translates to:
  /// **'Cancel scheduled restart'**
  String get settingsDesktopRestartCancelScheduled;

  /// Closes the restart sheet without restarting.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsDesktopRestartSheetCancel;

  /// Closes the restart sheet while a restart waits, keeping it scheduled.
  ///
  /// In en, this message translates to:
  /// **'Keep waiting'**
  String get settingsDesktopRestartSheetKeepWaiting;

  /// Error toast when a restart request didn't reach the connected computer's Sesori Desktop.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Sesori Desktop. Try again.'**
  String get settingsDesktopRestartFailed;

  /// Restart to update row after the computer accepted a restart that never happened. Falls back to 'that computer' for the name.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop didn\'t restart. Try again, or restart it on {computerName}.'**
  String settingsDesktopRestartNotRestarted(String computerName);

  /// Error toast when withdrawing a scheduled restart failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t cancel the scheduled restart. Try again.'**
  String get settingsDesktopRestartCancelFailed;

  /// Bridge settings row that checks the connected computer's Sesori for an update and installs it.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get settingsHostUpdateTitle;

  /// Subtitle of the updates row before any check: a tap checks for an update and installs it.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsHostUpdateIdle;

  /// Subtitle of the updates row while the computer checks for an update and installs one it finds.
  ///
  /// In en, this message translates to:
  /// **'Checking and installing…'**
  String get settingsHostUpdateChecking;

  /// Subtitle of the updates row when the computer's last check found nothing newer.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get settingsHostUpdateUpToDate;

  /// Subtitle of the updates row once a command-line bridge installed an update that applies when the bridge restarts.
  ///
  /// In en, this message translates to:
  /// **'Sesori Bridge {version} installed · Restart the bridge on that computer to finish'**
  String settingsHostUpdateInstalled(String version);

  /// Subtitle of the updates row when the computer's Sesori Desktop is a Linux package the system updates.
  ///
  /// In en, this message translates to:
  /// **'Updates come through the system\'s software updates'**
  String get settingsHostUpdateSystemManaged;

  /// Subtitle of the updates row when installing Sesori Desktop's update needs an administrator password on the Mac.
  ///
  /// In en, this message translates to:
  /// **'Installing this update needs a password on that Mac. Choose Check for updates in Sesori there.'**
  String get settingsHostUpdateNeedsActionOnComputer;

  /// Subtitle of the updates row when the computer runs a development build of Sesori.
  ///
  /// In en, this message translates to:
  /// **'This is a development build, so it doesn\'t update itself'**
  String get settingsHostUpdateDevelopmentBuild;

  /// Subtitle of the updates row when the bridge runs from a copy the installer doesn't manage.
  ///
  /// In en, this message translates to:
  /// **'This bridge wasn\'t set up by the installer, so it can\'t update itself'**
  String get settingsHostUpdateNotManagedInstall;

  /// Subtitle of the updates row when the bridge runs its npm package directly instead of the installed copy.
  ///
  /// In en, this message translates to:
  /// **'This bridge runs straight from its npm package, so it can\'t update itself'**
  String get settingsHostUpdateNpmPackage;

  /// Subtitle of the updates row when the computer's last check or install failed; detail is the computer's reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update: {detail}'**
  String settingsHostUpdateFailed(String detail);

  /// Subtitle of the updates row when reading the computer's update status failed; a tap reads it again.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the update status. Tap to try again.'**
  String get settingsHostUpdateLoadFailed;

  /// Subtitle of the updates row when the bridge predates checking for updates from the app.
  ///
  /// In en, this message translates to:
  /// **'Update the bridge to check from here'**
  String get settingsHostUpdateBridgeTooOld;

  /// Subtitle of the updates row when the computer reports an update status this app version doesn't know.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the update status'**
  String get settingsHostUpdateUnknown;

  /// Toast when the updates row is tapped while a check is running.
  ///
  /// In en, this message translates to:
  /// **'Already checking for updates'**
  String get settingsHostUpdateBusy;

  /// Toast when the updates row is tapped while no bridge is connected.
  ///
  /// In en, this message translates to:
  /// **'That computer is offline'**
  String get settingsHostUpdateOffline;

  /// Toast when asking the computer to check for updates failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach that computer. Try again.'**
  String get settingsHostUpdateCheckFailed;

  /// Title of the sheet that explains how to restart a command-line bridge into its installed update.
  ///
  /// In en, this message translates to:
  /// **'Restart Sesori Bridge'**
  String get settingsHostRestartSheetTitle;

  /// Intro of the restart sheet for a command-line bridge with an installed update.
  ///
  /// In en, this message translates to:
  /// **'Sesori Bridge {version} is installed on {computerName}. It starts the next time the bridge restarts. Sessions running on that computer stop when it restarts.'**
  String settingsHostRestartSheetIntro(String version, String computerName);

  /// Names the computer in the restart sheet's intro when its name isn't known.
  ///
  /// In en, this message translates to:
  /// **'that computer'**
  String get settingsHostRestartSheetThatComputer;

  /// Restart sheet step: restart the bridge from its terminal.
  ///
  /// In en, this message translates to:
  /// **'In the bridge\'s terminal, press Ctrl+C, then run:'**
  String get settingsHostRestartSheetTerminal;

  /// Button that closes the restart sheet.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get settingsHostRestartSheetDone;

  /// Subtitle of the updates row once a command-line bridge run by a systemd service that restarts it installed an update; a tap offers the restart.
  ///
  /// In en, this message translates to:
  /// **'Sesori Bridge {version} installed · Restart to update'**
  String settingsHostUpdateInstalledRestartable(String version);

  /// Intro of the restart sheet when the app can restart a command-line bridge that systemd brings back.
  ///
  /// In en, this message translates to:
  /// **'Sesori Bridge {version} is installed on {computerName}.'**
  String settingsHostRestartSheetRestartableIntro(String version, String computerName);

  /// Ends the restart sheet of a bridge that systemd starts again, below what the restart stops.
  ///
  /// In en, this message translates to:
  /// **'systemd starts the bridge again on the new version.'**
  String get settingsHostRestartSheetRestartableAfter;

  /// Button that restarts a command-line bridge into its installed update.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get settingsHostRestartNow;

  /// Button that closes the restart sheet without restarting.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsHostRestartCancel;

  /// Toast when asking a command-line bridge to restart failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restart the bridge. Try again.'**
  String get settingsHostRestartFailed;

  /// Updates row after a command-line bridge accepted a restart that never happened. Falls back to 'that computer' for the name.
  ///
  /// In en, this message translates to:
  /// **'The bridge didn\'t restart. Try again, or restart it on {computerName}.'**
  String settingsHostRestartNotRestarted(String computerName);

  /// Toast when the bridge refused a restart, for example because its service no longer restarts it.
  ///
  /// In en, this message translates to:
  /// **'This bridge can\'t restart from here any more. Restart it on that computer.'**
  String get settingsHostRestartUnavailable;

  /// Subtitle of the bridge updates row after a command-line bridge accepted a restart, while it stops.
  ///
  /// In en, this message translates to:
  /// **'Restarting Sesori Bridge…'**
  String get settingsHostRestartStopping;

  /// Subtitle of the bridge updates row while the restarting command-line bridge is offline and its service starts it on the new version.
  ///
  /// In en, this message translates to:
  /// **'Starting Sesori Bridge {version}…'**
  String settingsHostRestartStarting(String version);

  /// Subtitle of the bridge updates row once the restarted bridge is coming back, until its status loads.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get settingsHostRestartReconnecting;

  /// Subtitle of the bridge updates row for a moment after the restarted bridge came back on the update.
  ///
  /// In en, this message translates to:
  /// **'Updated to {version}'**
  String settingsHostRestartUpdated(String version);

  /// Toast when Sesori Desktop no longer has the update a restart was asked for.
  ///
  /// In en, this message translates to:
  /// **'This update is no longer ready to install.'**
  String get settingsDesktopRestartUpdateGone;

  /// Screen reader label of the Settings button while the connected computer's Sesori Desktop has an update ready.
  ///
  /// In en, this message translates to:
  /// **'Settings, a Sesori Desktop update is ready'**
  String get settingsUpdateReadySemantics;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsSectionAccount;

  /// No description provided for @settingsNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsTitle;

  /// No description provided for @settingsHarnessesTitle.
  ///
  /// In en, this message translates to:
  /// **'Harnesses'**
  String get settingsHarnessesTitle;

  /// No description provided for @settingsSectionBridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge'**
  String get settingsSectionBridge;

  /// No description provided for @settingsYoloTitle.
  ///
  /// In en, this message translates to:
  /// **'YOLO mode'**
  String get settingsYoloTitle;

  /// Plain statement of what YOLO mode does, under its Settings toggle and in the session page's YOLO explanation.
  ///
  /// In en, this message translates to:
  /// **'Approves tool permissions in sessions started outside Sesori, unless a session is set to ask. Sesori and its agents automatically approve tool permissions regardless of this setting.'**
  String get settingsYoloDescription;

  /// No description provided for @settingsYoloUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Update the connected bridge to configure this setting.'**
  String get settingsYoloUnsupported;

  /// No description provided for @settingsYoloLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the bridge setting. Check your connection and try again.'**
  String get settingsYoloLoadFailed;

  /// No description provided for @settingsYoloUncertain.
  ///
  /// In en, this message translates to:
  /// **'The update status is unknown. Refresh before trying again.'**
  String get settingsYoloUncertain;

  /// No description provided for @settingsYoloUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the bridge setting. Check your connection and try again.'**
  String get settingsYoloUpdateFailed;

  /// No description provided for @settingsYoloRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry YOLO setting'**
  String get settingsYoloRetry;

  /// Settings toggle that stops the connected bridge's computer from going to sleep while the bridge runs.
  ///
  /// In en, this message translates to:
  /// **'Keep computer awake'**
  String get settingsPreventSleepTitle;

  /// Footnote under the Keep computer awake toggle: what it does, and that a closed laptop lid may still put the computer to sleep.
  ///
  /// In en, this message translates to:
  /// **'Stops the computer from sleeping while the bridge runs. Some laptops still sleep when the lid closes.'**
  String get settingsPreventSleepDescription;

  /// Shown under the Keep computer awake toggle while it is on but the bridge's computer refused to stay awake.
  ///
  /// In en, this message translates to:
  /// **'The computer couldn\'t be kept awake, so it can still sleep.'**
  String get settingsPreventSleepNotHeld;

  /// No description provided for @settingsPreventSleepUncertain.
  ///
  /// In en, this message translates to:
  /// **'The update status is unknown. Refresh before trying again.'**
  String get settingsPreventSleepUncertain;

  /// No description provided for @settingsPreventSleepUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the bridge setting. Check your connection and try again.'**
  String get settingsPreventSleepUpdateFailed;

  /// No description provided for @settingsPreventSleepRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry keep computer awake setting'**
  String get settingsPreventSleepRetry;

  /// Settings toggle that makes the connected bridge also update itself to internal pre-release builds.
  ///
  /// In en, this message translates to:
  /// **'Internal builds'**
  String get settingsReleaseTrackTitle;

  /// Footnote under the Internal builds toggle: what it does, and that the bridge only reads it when it starts.
  ///
  /// In en, this message translates to:
  /// **'Updates the bridge to pre-release builds too, which may be unstable. Applies the next time the bridge starts.'**
  String get settingsReleaseTrackDescription;

  /// No description provided for @settingsReleaseTrackUncertain.
  ///
  /// In en, this message translates to:
  /// **'The update status is unknown. Refresh before trying again.'**
  String get settingsReleaseTrackUncertain;

  /// No description provided for @settingsReleaseTrackUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the bridge setting. Check your connection and try again.'**
  String get settingsReleaseTrackUpdateFailed;

  /// No description provided for @settingsReleaseTrackRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry internal builds setting'**
  String get settingsReleaseTrackRetry;

  /// No description provided for @harnessManagementDefaultsSection.
  ///
  /// In en, this message translates to:
  /// **'Global harness settings'**
  String get harnessManagementDefaultsSection;

  /// No description provided for @harnessManagementDefaultTimeout.
  ///
  /// In en, this message translates to:
  /// **'Default idle timeout'**
  String get harnessManagementDefaultTimeout;

  /// No description provided for @harnessManagementDefaultTimeoutDescription.
  ///
  /// In en, this message translates to:
  /// **'Apply to all harnesses and replace individual overrides.'**
  String get harnessManagementDefaultTimeoutDescription;

  /// No description provided for @harnessManagementEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get harnessManagementEnabled;

  /// No description provided for @harnessManagementRefreshSetup.
  ///
  /// In en, this message translates to:
  /// **'Check setup'**
  String get harnessManagementRefreshSetup;

  /// No description provided for @harnessManagementInstallDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get harnessManagementInstallDownloading;

  /// No description provided for @harnessManagementInstallDownloadingPercent.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String harnessManagementInstallDownloadingPercent(int percent);

  /// No description provided for @harnessManagementInstallDownloadingMegabytesOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Downloading {received} / {total} MB'**
  String harnessManagementInstallDownloadingMegabytesOfTotal(int received, int total);

  /// No description provided for @harnessManagementInstallDownloadingMegabytes.
  ///
  /// In en, this message translates to:
  /// **'Downloading {received} MB'**
  String harnessManagementInstallDownloadingMegabytes(int received);

  /// No description provided for @harnessManagementInstallVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying download…'**
  String get harnessManagementInstallVerifying;

  /// No description provided for @harnessManagementInstallExtracting.
  ///
  /// In en, this message translates to:
  /// **'Extracting…'**
  String get harnessManagementInstallExtracting;

  /// No description provided for @harnessManagementInstallFinishing.
  ///
  /// In en, this message translates to:
  /// **'Finishing up…'**
  String get harnessManagementInstallFinishing;

  /// No description provided for @harnessManagementInstallInProgress.
  ///
  /// In en, this message translates to:
  /// **'Installing…'**
  String get harnessManagementInstallInProgress;

  /// No description provided for @harnessManagementRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart harness'**
  String get harnessManagementRestart;

  /// No description provided for @harnessManagementIdleTimeout.
  ///
  /// In en, this message translates to:
  /// **'Idle timeout'**
  String get harnessManagementIdleTimeout;

  /// No description provided for @harnessManagementExternalTitle.
  ///
  /// In en, this message translates to:
  /// **'Managed outside Sesori'**
  String get harnessManagementExternalTitle;

  /// No description provided for @harnessManagementExternalDescription.
  ///
  /// In en, this message translates to:
  /// **'This harness process is controlled externally. Sesori will not start, stop, restart, or suspend it.'**
  String get harnessManagementExternalDescription;

  /// No description provided for @harnessManagementDefaultTimeoutDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Set default idle timeout'**
  String get harnessManagementDefaultTimeoutDialogTitle;

  /// No description provided for @harnessManagementTimeoutDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Set {harnessName} idle timeout'**
  String harnessManagementTimeoutDialogTitle(String harnessName);

  /// No description provided for @harnessManagementTimeoutMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get harnessManagementTimeoutMinutesLabel;

  /// No description provided for @harnessManagementTimeoutUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Use bridge default'**
  String get harnessManagementTimeoutUseDefault;

  /// No description provided for @harnessManagementTimeoutNoTimeout.
  ///
  /// In en, this message translates to:
  /// **'No timeout'**
  String get harnessManagementTimeoutNoTimeout;

  /// No description provided for @harnessManagementTimeoutCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get harnessManagementTimeoutCustom;

  /// No description provided for @harnessManagementTimeoutHelp.
  ///
  /// In en, this message translates to:
  /// **'Custom timeouts must be a whole number greater than zero.'**
  String get harnessManagementTimeoutHelp;

  /// No description provided for @harnessManagementReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get harnessManagementReview;

  /// No description provided for @harnessManagementCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get harnessManagementCancel;

  /// No description provided for @harnessManagementSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get harnessManagementSave;

  /// No description provided for @harnessManagementForceDisableTitle.
  ///
  /// In en, this message translates to:
  /// **'Force disable {harnessName}?'**
  String harnessManagementForceDisableTitle(String harnessName);

  /// No description provided for @harnessManagementForceDescription.
  ///
  /// In en, this message translates to:
  /// **'Active work may be interrupted. This action is sent once and cannot be undone.'**
  String get harnessManagementForceDescription;

  /// No description provided for @harnessManagementForceAction.
  ///
  /// In en, this message translates to:
  /// **'Force action'**
  String get harnessManagementForceAction;

  /// No description provided for @harnessManagementActionFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Harness action failed'**
  String get harnessManagementActionFailedTitle;

  /// No description provided for @harnessManagementDismissActionError.
  ///
  /// In en, this message translates to:
  /// **'Dismiss action error'**
  String get harnessManagementDismissActionError;

  /// No description provided for @harnessManagementInvalidTimeout.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number greater than zero.'**
  String get harnessManagementInvalidTimeout;

  /// No description provided for @harnessManagementNotFound.
  ///
  /// In en, this message translates to:
  /// **'The harness is no longer registered on this bridge.'**
  String get harnessManagementNotFound;

  /// No description provided for @harnessManagementConflict.
  ///
  /// In en, this message translates to:
  /// **'The bridge rejected the action because the harness state changed.'**
  String get harnessManagementConflict;

  /// No description provided for @harnessManagementUncertain.
  ///
  /// In en, this message translates to:
  /// **'The connection changed before the result could be confirmed. Refresh before trying again.'**
  String get harnessManagementUncertain;

  /// No description provided for @harnessManagementRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get harnessManagementRequestFailed;

  /// No description provided for @harnessAuthenticationLogIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get harnessAuthenticationLogIn;

  /// No description provided for @harnessAuthenticationSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to {harness}'**
  String harnessAuthenticationSheetTitle(String harness);

  /// No description provided for @harnessAuthenticationSecurityDescription.
  ///
  /// In en, this message translates to:
  /// **'Only continue if you started this login. Sesori will open the harness provider\'s secure website; verify the address before entering the code.'**
  String get harnessAuthenticationSecurityDescription;

  /// No description provided for @harnessAuthenticationSecuritySemantics.
  ///
  /// In en, this message translates to:
  /// **'Security notice. Only continue if you started this login. Verify the website address before entering the code.'**
  String get harnessAuthenticationSecuritySemantics;

  /// No description provided for @harnessAuthenticationBrowserInstructions.
  ///
  /// In en, this message translates to:
  /// **'Only continue if you started this login. Verify the provider\'s website address before signing in.'**
  String get harnessAuthenticationBrowserInstructions;

  /// No description provided for @harnessAuthenticationPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing sign-in…'**
  String get harnessAuthenticationPreparing;

  /// No description provided for @harnessAuthenticationPreparingDescription.
  ///
  /// In en, this message translates to:
  /// **'The provider page will open after the bridge prepares this sign-in.'**
  String get harnessAuthenticationPreparingDescription;

  /// No description provided for @harnessAuthenticationOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the secure provider page…'**
  String get harnessAuthenticationOpening;

  /// No description provided for @harnessAuthenticationWaitingForBrowser.
  ///
  /// In en, this message translates to:
  /// **'Complete sign-in in the provider page. Sesori will return automatically.'**
  String get harnessAuthenticationWaitingForBrowser;

  /// No description provided for @harnessAuthenticationFinalizing.
  ///
  /// In en, this message translates to:
  /// **'Finishing sign-in with the bridge…'**
  String get harnessAuthenticationFinalizing;

  /// No description provided for @harnessAuthenticationSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Sign-in completed successfully.'**
  String get harnessAuthenticationSucceeded;

  /// Line under a completed sign-in of this computer's login when the harness was busy, so it keeps its old login until it restarts.
  ///
  /// In en, this message translates to:
  /// **'{harness} switches after it restarts.'**
  String harnessAuthenticationAppliesAfterRestart(String harness);

  /// No description provided for @harnessAuthenticationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled. No account was connected.'**
  String get harnessAuthenticationCancelled;

  /// No description provided for @harnessAuthenticationRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get harnessAuthenticationRetry;

  /// No description provided for @harnessAuthenticationDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get harnessAuthenticationDone;

  /// No description provided for @harnessAuthenticationClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get harnessAuthenticationClose;

  /// No description provided for @harnessAuthenticationCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'One-time code'**
  String get harnessAuthenticationCodeLabel;

  /// No description provided for @harnessAuthenticationCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy one-time code'**
  String get harnessAuthenticationCopyCode;

  /// No description provided for @harnessAuthenticationCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get harnessAuthenticationCodeCopied;

  /// No description provided for @harnessAuthenticationCodeNotCopied.
  ///
  /// In en, this message translates to:
  /// **'The code wasn\'t copied. Enter it by hand on the website.'**
  String get harnessAuthenticationCodeNotCopied;

  /// Main button of the sign-in sheet that shows a one-time code. One tap copies the code, then opens the provider's page.
  ///
  /// In en, this message translates to:
  /// **'Copy code to clipboard and open secure website'**
  String get harnessAuthenticationCopyCodeAndOpen;

  /// No description provided for @harnessAuthenticationWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to sign in…'**
  String get harnessAuthenticationWaiting;

  /// No description provided for @harnessAuthenticationCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel login'**
  String get harnessAuthenticationCancel;

  /// No description provided for @harnessAuthenticationCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get harnessAuthenticationCancelling;

  /// No description provided for @harnessAuthenticationCancellingUncertain.
  ///
  /// In en, this message translates to:
  /// **'Cancellation was sent, but the response was lost. Waiting for the bridge to confirm…'**
  String get harnessAuthenticationCancellingUncertain;

  /// No description provided for @harnessAuthenticationFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Harness login failed'**
  String get harnessAuthenticationFailedTitle;

  /// No description provided for @harnessAuthenticationDismissError.
  ///
  /// In en, this message translates to:
  /// **'Dismiss login error'**
  String get harnessAuthenticationDismissError;

  /// No description provided for @harnessAuthenticationNotFound.
  ///
  /// In en, this message translates to:
  /// **'The harness is no longer registered on this bridge.'**
  String get harnessAuthenticationNotFound;

  /// No description provided for @harnessAuthenticationUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Update the connected bridge to log in from this device.'**
  String get harnessAuthenticationUnsupported;

  /// No description provided for @harnessAuthenticationUpdateRequired.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori to continue this harness login.'**
  String get harnessAuthenticationUpdateRequired;

  /// No description provided for @harnessAuthenticationConflict.
  ///
  /// In en, this message translates to:
  /// **'The harness is busy with another management action. Refresh before trying again.'**
  String get harnessAuthenticationConflict;

  /// No description provided for @harnessAuthenticationUncertain.
  ///
  /// In en, this message translates to:
  /// **'The connection changed before the result could be confirmed. Refresh before trying again.'**
  String get harnessAuthenticationUncertain;

  /// No description provided for @harnessAuthenticationInvalidChallenge.
  ///
  /// In en, this message translates to:
  /// **'The bridge returned an invalid login website. Check the bridge logs for details.'**
  String get harnessAuthenticationInvalidChallenge;

  /// No description provided for @harnessAuthenticationBrowserBusy.
  ///
  /// In en, this message translates to:
  /// **'Finish the current sign-in first, then try again.'**
  String get harnessAuthenticationBrowserBusy;

  /// No description provided for @harnessAuthenticationBrowserFailed.
  ///
  /// In en, this message translates to:
  /// **'The secure website could not be opened. Try again.'**
  String get harnessAuthenticationBrowserFailed;

  /// No description provided for @harnessAuthenticationLinkWaiting.
  ///
  /// In en, this message translates to:
  /// **'Sign in on the page, then come back here.'**
  String get harnessAuthenticationLinkWaiting;

  /// Above a code the user compares with the one on the maker's sign-in page. It is not typed anywhere.
  ///
  /// In en, this message translates to:
  /// **'The page should show this code'**
  String get harnessAuthenticationMatchingCode;

  /// Shown for Grok Build, whose sign-in page has another maker's address. {address} is a host name, such as cursor.com.
  ///
  /// In en, this message translates to:
  /// **'The page is on {address}.'**
  String harnessAuthenticationPageSite(String address);

  /// No description provided for @harnessAuthenticationPageClosed.
  ///
  /// In en, this message translates to:
  /// **'The sign-in page closed before you finished.'**
  String get harnessAuthenticationPageClosed;

  /// No description provided for @harnessAuthenticationOpenPageAgain.
  ///
  /// In en, this message translates to:
  /// **'Open the sign-in page again'**
  String get harnessAuthenticationOpenPageAgain;

  /// No description provided for @harnessAuthenticationUseCode.
  ///
  /// In en, this message translates to:
  /// **'Use a code instead'**
  String get harnessAuthenticationUseCode;

  /// No description provided for @harnessAuthenticationGettingCode.
  ///
  /// In en, this message translates to:
  /// **'Getting a code…'**
  String get harnessAuthenticationGettingCode;

  /// No description provided for @harnessAuthenticationRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get harnessAuthenticationRequestFailed;

  /// Shown when the computer answered but could not run the harness's sign-in, so the connection is fine.
  ///
  /// In en, this message translates to:
  /// **'{harness} sign-in failed on your computer. Try again.'**
  String harnessAuthenticationFailedOnComputer(String harness);

  /// No description provided for @harnessAuthenticationPastedCodeInstructions.
  ///
  /// In en, this message translates to:
  /// **'Only continue if you started this login. Sesori will sign {harnessName} on the connected computer into your account. Open the sign-in page, verify its address, approve access, then paste the code shown after approval.'**
  String harnessAuthenticationPastedCodeInstructions(String harnessName);

  /// No description provided for @harnessAuthenticationOpenSignInPage.
  ///
  /// In en, this message translates to:
  /// **'Open sign-in page'**
  String get harnessAuthenticationOpenSignInPage;

  /// No description provided for @harnessAuthenticationPastedCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code from the sign-in page'**
  String get harnessAuthenticationPastedCodeLabel;

  /// No description provided for @harnessAuthenticationSubmitCode.
  ///
  /// In en, this message translates to:
  /// **'Submit code'**
  String get harnessAuthenticationSubmitCode;

  /// No description provided for @harnessAuthenticationPastedCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Paste the complete code shown after approval, without spaces.'**
  String get harnessAuthenticationPastedCodeInvalid;

  /// No description provided for @harnessAuthenticationPastedCodeNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The code could not be confirmed. Submit it again.'**
  String get harnessAuthenticationPastedCodeNotConfirmed;

  /// No description provided for @harnessesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No harnesses registered'**
  String get harnessesEmptyTitle;

  /// No description provided for @harnessesEmptyDescription.
  ///
  /// In en, this message translates to:
  /// **'The connected bridge hasn\'t registered any coding harnesses.'**
  String get harnessesEmptyDescription;

  /// No description provided for @harnessesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading harnesses'**
  String get harnessesLoading;

  /// No description provided for @harnessesUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your bridge needs an update'**
  String get harnessesUnsupportedTitle;

  /// No description provided for @harnessesUnsupportedDescription.
  ///
  /// In en, this message translates to:
  /// **'Update the connected bridge to view and manage its harnesses.'**
  String get harnessesUnsupportedDescription;

  /// No description provided for @harnessesLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load harnesses'**
  String get harnessesLoadFailedTitle;

  /// No description provided for @harnessesLoadFailedDescription.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get harnessesLoadFailedDescription;

  /// No description provided for @harnessesRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get harnessesRetry;

  /// No description provided for @harnessesRefreshFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh harnesses'**
  String get harnessesRefreshFailedTitle;

  /// No description provided for @harnessesRefreshFailedDescription.
  ///
  /// In en, this message translates to:
  /// **'Showing the last information received from the bridge.'**
  String get harnessesRefreshFailedDescription;

  /// No description provided for @harnessesDismissRefreshError.
  ///
  /// In en, this message translates to:
  /// **'Dismiss refresh error'**
  String get harnessesDismissRefreshError;

  /// No description provided for @harnessesNoIdleTimeout.
  ///
  /// In en, this message translates to:
  /// **'No timeout'**
  String get harnessesNoIdleTimeout;

  /// No description provided for @harnessesIdleTimeoutMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String harnessesIdleTimeoutMinutes(int minutes);

  /// No description provided for @harnessesSetupNotInspected.
  ///
  /// In en, this message translates to:
  /// **'Not inspected'**
  String get harnessesSetupNotInspected;

  /// No description provided for @harnessesSetupChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get harnessesSetupChecking;

  /// No description provided for @harnessesSetupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get harnessesSetupUnavailable;

  /// No description provided for @harnessesStatusDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get harnessesStatusDisabled;

  /// No description provided for @harnessesStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get harnessesStatusBlocked;

  /// No description provided for @harnessesStatusStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get harnessesStatusStarting;

  /// No description provided for @harnessesStatusDegraded.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get harnessesStatusDegraded;

  /// No description provided for @harnessesStatusStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping'**
  String get harnessesStatusStopping;

  /// No description provided for @harnessesStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get harnessesStatusFailed;

  /// No description provided for @harnessesStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get harnessesStatusUnknown;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @desktopSettingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get desktopSettingsTheme;

  /// No description provided for @desktopSettingsTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get desktopSettingsTextSize;

  /// No description provided for @desktopSettingsTextSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get desktopSettingsTextSizeSmall;

  /// No description provided for @desktopSettingsTextSizeDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get desktopSettingsTextSizeDefault;

  /// No description provided for @desktopSettingsTextSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get desktopSettingsTextSizeLarge;

  /// No description provided for @desktopSettingsTextSizeLarger.
  ///
  /// In en, this message translates to:
  /// **'Larger'**
  String get desktopSettingsTextSizeLarger;

  /// No description provided for @settingsSectionAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get settingsSectionAnalytics;

  /// No description provided for @settingsBasicUsageAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Basic usage analytics'**
  String get settingsBasicUsageAnalyticsTitle;

  /// No description provided for @settingsBasicUsageAnalyticsDescription.
  ///
  /// In en, this message translates to:
  /// **'Share basic feature usage and token counts, never your code or messages.'**
  String get settingsBasicUsageAnalyticsDescription;

  /// No description provided for @settingsBasicUsageAnalyticsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading preference…'**
  String get settingsBasicUsageAnalyticsLoading;

  /// No description provided for @settingsBasicUsageAnalyticsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving preference…'**
  String get settingsBasicUsageAnalyticsSaving;

  /// No description provided for @settingsBasicUsageAnalyticsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Analytics preference failed to load.'**
  String get settingsBasicUsageAnalyticsLoadFailed;

  /// No description provided for @settingsBasicUsageAnalyticsSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync preference.'**
  String get settingsBasicUsageAnalyticsSyncFailed;

  /// No description provided for @settingsBasicUsageAnalyticsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry preference sync'**
  String get settingsBasicUsageAnalyticsRetry;

  /// Notice shown when the user taps the analytics preference or its retry button while logout is in progress
  ///
  /// In en, this message translates to:
  /// **'Can\'t change this while signing out.'**
  String get settingsBasicUsageAnalyticsSigningOut;

  /// Notice shown when the user taps the analytics preference while it is still loading
  ///
  /// In en, this message translates to:
  /// **'Still loading this setting.'**
  String get settingsBasicUsageAnalyticsLoadingNotice;

  /// Notice shown when the user taps the analytics preference while the previous change is still saving
  ///
  /// In en, this message translates to:
  /// **'Saving your choice…'**
  String get settingsBasicUsageAnalyticsSavingNotice;

  /// Notice shown when the user taps the analytics preference after it failed to load; Retry is the button in the same row
  ///
  /// In en, this message translates to:
  /// **'This setting didn\'t load. Tap Retry.'**
  String get settingsBasicUsageAnalyticsLoadFailedNotice;

  /// Notice shown when the user taps Log out while logout is already in progress
  ///
  /// In en, this message translates to:
  /// **'Already signing out…'**
  String get settingsLogoutInProgress;

  /// Theme option that always renders the app in the light theme
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsAppearanceLight;

  /// Theme option that always renders the app in the dark theme
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsAppearanceDark;

  /// Theme option that follows the device appearance setting
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsAppearanceSystem;

  /// No description provided for @settingsSectionPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsSectionPreferences;

  /// No description provided for @settingsDefaultInputDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose how you default talk to Sesori.'**
  String get settingsDefaultInputDescription;

  /// Settings entry and page title for choosing the default session composer input
  ///
  /// In en, this message translates to:
  /// **'Default input'**
  String get settingsDefaultInputTitle;

  /// Default input option that leads with voice dictation
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get settingsDefaultInputVoice;

  /// Default input option that leads with typed text
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get settingsDefaultInputText;

  /// Placeholder shown in the typed-input preview
  ///
  /// In en, this message translates to:
  /// **'Ask Sesori'**
  String get settingsDefaultInputTextPreview;

  /// No description provided for @settingsSectionSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get settingsSectionSupport;

  /// No description provided for @settingsSupportEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get settingsSupportEmail;

  /// No description provided for @settingsSupportDiscord.
  ///
  /// In en, this message translates to:
  /// **'Discord'**
  String get settingsSupportDiscord;

  /// No description provided for @settingsSupportX.
  ///
  /// In en, this message translates to:
  /// **'DM on X'**
  String get settingsSupportX;

  /// Settings Support row that opens the CEO's booking page
  ///
  /// In en, this message translates to:
  /// **'Book a call with the CEO'**
  String get settingsSupportBookCall;

  /// Title of the sheet inviting a new user to book a call with the CEO; Remote Config can replace it
  ///
  /// In en, this message translates to:
  /// **'Talk to the CEO'**
  String get founderCallTitle;

  /// Body of the CEO call invitation, written in the CEO's voice; Remote Config can replace it
  ///
  /// In en, this message translates to:
  /// **'Got 15 minutes? Tell me what you need from Sesori.'**
  String get founderCallMessage;

  /// Button that opens the CEO's booking page; Remote Config can replace it
  ///
  /// In en, this message translates to:
  /// **'Book a call'**
  String get founderCallBook;

  /// Button that closes the CEO call invitation
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get founderCallNotNow;

  /// The CEO's first name under the invitation's title; a name, so keep it as written
  ///
  /// In en, this message translates to:
  /// **'Alex'**
  String get founderCallName;

  /// Accessibility label of the close button on the CEO call invitation
  ///
  /// In en, this message translates to:
  /// **'Close invitation'**
  String get founderCallClose;

  /// Settings account row that opens the rating sheet
  ///
  /// In en, this message translates to:
  /// **'Rate Sesori'**
  String get settingsRateSesori;

  /// Second line of the Rate Sesori settings row
  ///
  /// In en, this message translates to:
  /// **'Tell us how Sesori feels'**
  String get settingsRateSesoriSubtitle;

  /// No description provided for @feedbackRatingTitle.
  ///
  /// In en, this message translates to:
  /// **'Are you enjoying Sesori?'**
  String get feedbackRatingTitle;

  /// Positive answer on the rating sheet; starts the celebration
  ///
  /// In en, this message translates to:
  /// **'Yes, love it!'**
  String get feedbackLove;

  /// Negative answer on the rating sheet
  ///
  /// In en, this message translates to:
  /// **'Could be better'**
  String get feedbackCouldBeBetter;

  /// Accessibility label of the rating sheet's close button
  ///
  /// In en, this message translates to:
  /// **'Close feedback'**
  String get feedbackClose;

  /// Title of the rating sheet step shown after the user said they love the app
  ///
  /// In en, this message translates to:
  /// **'Thanks! Leave a review?'**
  String get feedbackReviewTitle;

  /// Body of the review confirmation step
  ///
  /// In en, this message translates to:
  /// **'It takes a minute and helps other developers find Sesori.'**
  String get feedbackReviewBody;

  /// Confirms opening the store review page
  ///
  /// In en, this message translates to:
  /// **'Leave a review'**
  String get feedbackLeaveReview;

  /// Closes the rating sheet without opening the store
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get feedbackNotNow;

  /// Title of the private feedback step after Could be better
  ///
  /// In en, this message translates to:
  /// **'What should we improve?'**
  String get feedbackPrivateTitle;

  /// Private feedback issue pill
  ///
  /// In en, this message translates to:
  /// **'Hard to navigate'**
  String get feedbackIssueHardToNavigate;

  /// Private feedback issue pill
  ///
  /// In en, this message translates to:
  /// **'Connection drops'**
  String get feedbackIssueConnectionDrops;

  /// Private feedback issue pill
  ///
  /// In en, this message translates to:
  /// **'Notifications don’t arrive'**
  String get feedbackIssueNotificationsMissing;

  /// Private feedback issue pill
  ///
  /// In en, this message translates to:
  /// **'App feels slow'**
  String get feedbackIssueAppSlow;

  /// Placeholder of the private feedback text field
  ///
  /// In en, this message translates to:
  /// **'Example: Hard to navigate'**
  String get feedbackMessageHint;

  /// Quiet line below the private feedback text field saying who receives it
  ///
  /// In en, this message translates to:
  /// **'Sent privately to the Sesori team.'**
  String get feedbackRecipient;

  /// Accessibility label of the private feedback send button
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get feedbackSend;

  /// Inline error after private feedback failed to send
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send feedback. Your draft is still here.'**
  String get feedbackSendFailed;

  /// Retries sending private feedback
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get feedbackRetry;

  /// Closes the private feedback step without sending
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get feedbackCancel;

  /// Toast after private feedback was sent
  ///
  /// In en, this message translates to:
  /// **'Feedback sent. Thank you!'**
  String get feedbackSent;

  /// Counter shown when the private feedback text nears its length limit
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 character left} other{{count} characters left}}'**
  String feedbackCharactersLeft(int count);

  /// No description provided for @settingsSectionLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get settingsSectionLegal;

  /// No description provided for @settingsLegalTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get settingsLegalTerms;

  /// No description provided for @settingsLegalPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsLegalPrivacy;

  /// Privacy note in the Legal section of Settings, above the Privacy policy row. Locked 2.0 privacy wording: don't reword it, and never imply that nothing leaves the user's computer.
  ///
  /// In en, this message translates to:
  /// **'Sesori doesn\'t collect or store your session histories. The AI providers you choose process what your agents send them.'**
  String get settingsPrivacyNote;

  /// Button that re-fetches a legal document after the load failed
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get legalDocumentRetry;

  /// Shown on the launch screen when app startup failed or took too long, above a retry button
  ///
  /// In en, this message translates to:
  /// **'Sesori couldn\'t finish starting.'**
  String get startupProblemMessage;

  /// Button on the launch screen that runs app startup again after it failed or took too long
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get startupProblemRetry;

  /// No description provided for @settingsClose.
  ///
  /// In en, this message translates to:
  /// **'Close settings'**
  String get settingsClose;

  /// Product name shown under the app icon in the settings footer. Brand name; do not translate.
  ///
  /// In en, this message translates to:
  /// **'Sesori'**
  String get settingsAppName;

  /// App version footer at the bottom of the settings screen
  ///
  /// In en, this message translates to:
  /// **'v{version} ({buildNumber})'**
  String settingsVersion(String version, String buildNumber);

  /// No description provided for @notificationSectionAi.
  ///
  /// In en, this message translates to:
  /// **'AI notifications'**
  String get notificationSectionAi;

  /// No description provided for @notificationSectionSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get notificationSectionSystem;

  /// No description provided for @notificationPreferencesUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification preferences unavailable'**
  String get notificationPreferencesUnavailableTitle;

  /// No description provided for @notificationPreferencesUnavailableDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage notification preferences.'**
  String get notificationPreferencesUnavailableDescription;

  /// No description provided for @notificationPreferencesLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load notification preferences'**
  String get notificationPreferencesLoadFailedTitle;

  /// No description provided for @notificationPreferencesLoadFailedDescription.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get notificationPreferencesLoadFailedDescription;

  /// No description provided for @notificationPreferencesRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get notificationPreferencesRetry;

  /// No description provided for @notificationPreferenceUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating notification preference'**
  String get notificationPreferenceUpdating;

  /// No description provided for @notificationCategoryAiInteraction.
  ///
  /// In en, this message translates to:
  /// **'AI interactions'**
  String get notificationCategoryAiInteraction;

  /// No description provided for @notificationCategoryAiInteractionDescription.
  ///
  /// In en, this message translates to:
  /// **'Questions and permission requests from active AI sessions'**
  String get notificationCategoryAiInteractionDescription;

  /// No description provided for @notificationCategoryConnectionStatus.
  ///
  /// In en, this message translates to:
  /// **'Connection status'**
  String get notificationCategoryConnectionStatus;

  /// No description provided for @notificationCategoryConnectionStatusDescription.
  ///
  /// In en, this message translates to:
  /// **'Bridge online and offline status changes'**
  String get notificationCategoryConnectionStatusDescription;

  /// No description provided for @notificationCategorySystemUpdate.
  ///
  /// In en, this message translates to:
  /// **'Setup reminders'**
  String get notificationCategorySystemUpdate;

  /// No description provided for @notificationSectionSesori.
  ///
  /// In en, this message translates to:
  /// **'Sesori'**
  String get notificationSectionSesori;

  /// Settings row and sheet title for which question page and To-do priorities notify this device.
  ///
  /// In en, this message translates to:
  /// **'Questions and To-dos'**
  String get notificationInboxThreshold;

  /// No description provided for @notificationInboxThresholdSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose which priorities notify this device.'**
  String get notificationInboxThresholdSheetSubtitle;

  /// No description provided for @notificationInboxThresholdOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get notificationInboxThresholdOff;

  /// No description provided for @notificationInboxThresholdUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent only'**
  String get notificationInboxThresholdUrgent;

  /// No description provided for @notificationInboxThresholdHigh.
  ///
  /// In en, this message translates to:
  /// **'High and urgent'**
  String get notificationInboxThresholdHigh;

  /// No description provided for @notificationInboxThresholdNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal and above'**
  String get notificationInboxThresholdNormal;

  /// No description provided for @notificationInboxThresholdAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notificationInboxThresholdAll;

  /// Subtitle on the threshold option the app starts with.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get notificationInboxThresholdDefault;

  /// Toggle for notifications an agent sends because the user asked to hear about something.
  ///
  /// In en, this message translates to:
  /// **'Alerts you asked for'**
  String get notificationAgentRequested;

  /// No description provided for @notificationAgentRequestedDescription.
  ///
  /// In en, this message translates to:
  /// **'When an agent finds something you asked to hear about'**
  String get notificationAgentRequestedDescription;

  /// No description provided for @notificationAgentUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent alerts'**
  String get notificationAgentUrgent;

  /// No description provided for @notificationAgentUrgentDescription.
  ///
  /// In en, this message translates to:
  /// **'When an agent sees something critical that can\'t wait'**
  String get notificationAgentUrgentDescription;

  /// Notice at the top of notification settings when the OS blocks Sesori's notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Sesori'**
  String get notificationPermissionOffTitle;

  /// No description provided for @notificationPermissionOffDescription.
  ///
  /// In en, this message translates to:
  /// **'If you\'d like alerts on this phone, you can turn them on in Settings.'**
  String get notificationPermissionOffDescription;

  /// Button that opens the OS notification settings for Sesori.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get notificationPermissionOpenSettings;

  /// Heading for sessions whose updated or archive timestamp is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unknown date'**
  String get sessionListUnknownDate;

  /// No description provided for @sessionDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get sessionDetailTitle;

  /// No description provided for @sessionDetailLoadingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loading session'**
  String get sessionDetailLoadingSemantics;

  /// No description provided for @sessionDetailEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get sessionDetailEmpty;

  /// No description provided for @sessionDetailErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load messages'**
  String get sessionDetailErrorTitle;

  /// Label on a transcript message injected by session automation rather than authored by the user or agent.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get sessionDetailAutomation;

  /// Label on a transcript message Sesori itself wrote into the session, such as the outcome of a request the agent made.
  ///
  /// In en, this message translates to:
  /// **'Sesori Automation'**
  String get sessionDetailSesoriAutomation;

  /// Label of the folded transcript line for a run of messages between Sesori and its agents that an agent started by messaging Sesori. names is the agents' names, already joined, such as 'SEO and Billing'.
  ///
  /// In en, this message translates to:
  /// **'{names} messaged Sesori'**
  String sesoriTalkToSesori(String names);

  /// Label of the folded transcript line for a run of messages between Sesori and its agents that Sesori started by messaging an agent. names is the agents' names, already joined, such as 'SEO and Billing'.
  ///
  /// In en, this message translates to:
  /// **'Sesori messaged {names}'**
  String sesoriTalkFromSesori(String names);

  /// Label of the folded line for messages Sesori started sending to its agents when no agent's name is known yet.
  ///
  /// In en, this message translates to:
  /// **'Sesori messaged an agent'**
  String get sesoriTalkFromSesoriToAgent;

  /// Joins the last two names on the folded agent-message line, such as 'SEO and Billing'.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String sesoriTalkNamesPair(String first, String second);

  /// Joins a name to the rest of the list on the folded agent-message line, such as 'SEO, Dev and Billing'.
  ///
  /// In en, this message translates to:
  /// **'{first}, {rest}'**
  String sesoriTalkNamesList(String first, String rest);

  /// After the folded agent-message line's label and '·': how many messages it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String sesoriTalkMessages(int count);

  /// Title of the sheet showing one message Sesori sent to its agent agentName.
  ///
  /// In en, this message translates to:
  /// **'Sesori → {agentName}'**
  String agentMessageFromSesori(String agentName);

  /// Title of the sheet showing one message Sesori's agent agentName sent to Sesori.
  ///
  /// In en, this message translates to:
  /// **'{agentName} → Sesori'**
  String agentMessageToSesori(String agentName);

  /// Label above the reply in a message's sheet: the next message the other way between Sesori and the agent. name is the agent's name or 'Sesori'.
  ///
  /// In en, this message translates to:
  /// **'Reply from {name}'**
  String agentMessageReplyFrom(String name);

  /// Screen-reader label of the ⋯ menu button in a message's sheet.
  ///
  /// In en, this message translates to:
  /// **'Message actions'**
  String get agentMessageActions;

  /// Tag beside a message in a message's sheet when the app has only the start of what Sesori sent, not the whole message.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get agentMessagePreview;

  /// Item in a message's ⋯ menu that opens the agent's page.
  ///
  /// In en, this message translates to:
  /// **'Open {agentName}'**
  String agentMessageOpenAgent(String agentName);

  /// Speaker name before a message Sesori sent to one of its agents, in an opened talk fold.
  ///
  /// In en, this message translates to:
  /// **'Sesori'**
  String get sesoriTalkSesori;

  /// An opened talk fold's line for a message Sesori is still sending to an agent.
  ///
  /// In en, this message translates to:
  /// **'Sending a message…'**
  String get sesoriTalkSending;

  /// An opened talk fold's line for a message Sesori sent whose text the bridge did not report.
  ///
  /// In en, this message translates to:
  /// **'Sent a message'**
  String get sesoriTalkSent;

  /// An opened talk fold's line for a message Sesori failed to send to an agent.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send a message'**
  String get sesoriTalkNotSent;

  /// Title of the transcript card where Sesori's regular check-in started; Sesori's findings follow it.
  ///
  /// In en, this message translates to:
  /// **'Sesori checked in on its own'**
  String get sesoriNoticeCheckIn;

  /// Title of the transcript card for a duty that fired.
  ///
  /// In en, this message translates to:
  /// **'Duty “{dutyName}” ran'**
  String sesoriNoticeDutyFired(String dutyName);

  /// Body of the card for a duty that fired: the work item it added.
  ///
  /// In en, this message translates to:
  /// **'{subtaskCount, plural, =0{Added “{itemName}” to the work list.} =1{Added “{itemName}” with 1 subtask to the work list.} other{Added “{itemName}” with {subtaskCount} subtasks to the work list.}}'**
  String sesoriNoticeDutyFiredBody(String itemName, int subtaskCount);

  /// Body of the card for a script duty that fired while its earlier work item was still open: its new output went into that item.
  ///
  /// In en, this message translates to:
  /// **'Added new output to “{itemName}”.'**
  String sesoriNoticeDutyOutputAddedBody(String itemName);

  /// Title of the transcript card for a skill an agent learned.
  ///
  /// In en, this message translates to:
  /// **'{agentName} learned a skill'**
  String sesoriNoticeSkillLearned(String agentName);

  /// Body of the card for a skill an agent learned: its name, and that only that agent loads it.
  ///
  /// In en, this message translates to:
  /// **'“{skillName}”. {agentName} only.'**
  String sesoriNoticeSkillLearnedBody(String skillName, String agentName);

  /// Title of the transcript card that tells Sesori what the user answered and did; the body lists it. Tapping opens the questions, or the To-dos when it names no question.
  ///
  /// In en, this message translates to:
  /// **'Your answers went to Sesori'**
  String get sesoriNoticePagesAnswered;

  /// Card in Sesori's chat for a To-do the user sent back to refine; its note, if any, shows below.
  ///
  /// In en, this message translates to:
  /// **'You sent “{title}” back to refine'**
  String sesoriNoticeTodoQuestion(String title);

  /// Title of the card that opens the new conversation after Sesori or an agent moved to another AI tool, such as Codex.
  ///
  /// In en, this message translates to:
  /// **'Moved to {harnessName}'**
  String sesoriNoticeHarnessChanged(String harnessName);

  /// Body of the moved card; tapping the card opens the conversation from before the move, read-only.
  ///
  /// In en, this message translates to:
  /// **'Earlier conversation'**
  String get sesoriNoticeHarnessChangedBody;

  /// Transcript line where Sesori or an agent started a one-off task: another AI tool does one job in a session of its own. The AI tool's name follows; tapping opens the task.
  ///
  /// In en, this message translates to:
  /// **'Started “{name}”'**
  String sesoriOneOffTaskStarted(String name);

  /// Title of the transcript card with a one-off task's answer, naming the task and the AI tool that did it, such as Codex.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is done · {harnessName}'**
  String sesoriOneOffTaskDone(String name, String harnessName);

  /// Title of the transcript card for a one-off task that failed, was stopped or gave no answer; the body says why.
  ///
  /// In en, this message translates to:
  /// **'“{name}” didn\'t finish · {harnessName}'**
  String sesoriOneOffTaskNotFinished(String name, String harnessName);

  /// Title of the transcript card for a duty whose script failed several runs in a row; the body names the duty and shows the last lines of output.
  ///
  /// In en, this message translates to:
  /// **'A duty\'s script keeps failing'**
  String get sesoriNoticeDutyScriptFailing;

  /// Title of the transcript card where Sesori shared a skill with every agent of the profile; the user can undo it.
  ///
  /// In en, this message translates to:
  /// **'Sesori shared a skill with everyone'**
  String get sesoriSkillShared;

  /// Body of the card where Sesori shared a skill with everyone.
  ///
  /// In en, this message translates to:
  /// **'“{skillName}”. It now applies to every agent.'**
  String sesoriSkillSharedBody(String skillName);

  /// Button on the shared-skill card that takes the sharing back.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get sesoriSkillShareUndo;

  /// Replaces the Undo button once the sharing is taken back.
  ///
  /// In en, this message translates to:
  /// **'Undone: it no longer applies to every agent.'**
  String get sesoriSkillShareUndone;

  /// Shown on the shared-skill card when taking the sharing back failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo. Try again.'**
  String get sesoriSkillShareUndoFailed;

  /// Shown on the shared-skill card when Undo finds the sharing was already taken back, such as by an earlier Undo.
  ///
  /// In en, this message translates to:
  /// **'Already undone: it no longer applies to every agent.'**
  String get sesoriSkillShareAlreadyUndone;

  /// Shown on the shared-skill card when Undo finds the skill was deleted.
  ///
  /// In en, this message translates to:
  /// **'This skill no longer exists, so there is nothing to undo.'**
  String get sesoriSkillShareGone;

  /// Divider in Sesori's chat where it moved to another harness, followed by the date.
  ///
  /// In en, this message translates to:
  /// **'Sesori now runs on {harnessName}'**
  String sesoriHarnessSet(String harnessName);

  /// Divider in Sesori's chat where Sesori lost its conversation and started a new one, followed by the date.
  ///
  /// In en, this message translates to:
  /// **'Sesori restarted on {harnessName}'**
  String sesoriRestarted(String harnessName);

  /// No description provided for @sessionDetailRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sessionDetailRetry;

  /// No description provided for @sessionDetailPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Ask anything...'**
  String get sessionDetailPromptHint;

  /// Label centered in the fresh-session composer pill; holding it records a voice message that is transcribed into the field.
  ///
  /// In en, this message translates to:
  /// **'Hold to talk'**
  String get sessionDetailHoldToTalk;

  /// Composer placeholder once the session already has messages.
  ///
  /// In en, this message translates to:
  /// **'Follow up...'**
  String get sessionDetailFollowUpHint;

  /// Label of the voice-first composer's hold-to-record area once the field already holds text; holding it appends more transcribed speech.
  ///
  /// In en, this message translates to:
  /// **'Hold to talk more'**
  String get sessionDetailHoldToTalkMore;

  /// Accessibility label of the keyboard button that switches the composer from hold-to-talk to typing.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get sessionDetailTypeMessage;

  /// Accessibility label of the chevron that expands the composer's advanced-options drawer.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get sessionDetailMoreActions;

  /// Accessibility label of the advanced-options action that opens the gallery picker to attach an image to the next message.
  ///
  /// In en, this message translates to:
  /// **'Attach image'**
  String get sessionDetailAttachImage;

  /// Accessibility label of the mobile advanced-options action that opens a menu to attach a photo from the library or any file from Files, offered when the bridge on another computer saves uploads.
  ///
  /// In en, this message translates to:
  /// **'Attach photos or files'**
  String get sessionDetailAttachPhotosOrFiles;

  /// Menu item under the mobile attach action that opens the photo library picker.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get sessionDetailAttachFromPhotos;

  /// Menu item under the mobile attach action that opens the system file picker for any files, which are sent to the bridge on another computer to save.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get sessionDetailAttachFromFiles;

  /// Accessibility label of the desktop advanced-options action that opens a file picker for any files: images are attached, other files are added to the prompt as their paths when the bridge is local, attached as files when a bridge on another computer saves them, and rejected otherwise.
  ///
  /// In en, this message translates to:
  /// **'Attach files'**
  String get sessionDetailAttachFiles;

  /// Accessibility label of the badge on a staged attachment thumbnail that removes it from the composer.
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get sessionDetailRemoveAttachment;

  /// Fallback accessibility label of a staged image thumbnail when the image has no filename. A staged file always shows its name.
  ///
  /// In en, this message translates to:
  /// **'Attached image'**
  String get sessionDetailAttachedImage;

  /// Byte size shown in a transcript attachment metadata overlay.
  ///
  /// In en, this message translates to:
  /// **'{count} bytes'**
  String sessionDetailAttachmentSizeBytes(int count);

  /// Snackbar shown when picking, dropping or pasting an image or file fails for a reason other than the size limit.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the attachment.'**
  String get sessionDetailAttachmentPickFailed;

  /// Snackbar shown when the picked file is not a recognized image format and cannot be attached.
  ///
  /// In en, this message translates to:
  /// **'That image format isn\'t supported.'**
  String get sessionDetailAttachmentUnsupported;

  /// Snackbar shown when adding another image or file would push the message's combined attachment size past the outbound composer limit.
  ///
  /// In en, this message translates to:
  /// **'Attachments are limited to 50 MB per message.'**
  String get sessionDetailAttachmentBudgetExceeded;

  /// Snackbar shown when sending while both a slash command and image or file attachments are staged; the backend command paths carry only text, so the send is refused instead of silently dropping the attachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments can\'t be sent with slash commands.'**
  String get sessionDetailAttachmentsNotWithCommands;

  /// Notice shown when picked or dropped files could not be added because the active bridge runs on another computer and, being an older version, only images can reach it. The count covers the files not added for this reason; when a drop has several reasons, each reason's notice is shown on its own line.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A file wasn\'t added. Only images can be sent to another computer for now.} other{{count} files weren\'t added. Only images can be sent to another computer for now.}}'**
  String sessionDetailFilesNotTransferable(int count);

  /// Notice shown when picked, dropped or pasted folders could not be added because the active bridge runs on another computer. Shown on its own line alongside the other reasons' notices when a drop has several.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A folder wasn\'t added. Folders can\'t be sent to another computer.} other{{count} folders weren\'t added. Folders can\'t be sent to another computer.}}'**
  String sessionDetailFoldersNotTransferable(int count);

  /// Notice shown when picked, dropped or pasted paths could not be added because they are gone, are not regular files, or failed to read, on a bridge on another computer. Shown on its own line alongside the other reasons' notices when a drop has several.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A file wasn\'t added. It couldn\'t be read.} other{{count} files weren\'t added. They couldn\'t be read.}}'**
  String sessionDetailFilesUnreadable(int count);

  /// Notice shown when picked or dropped images could not be attached because the backend takes no image attachments and the bridge runs on another computer that can't save them as files, so neither their paths nor a file upload can be used. Shown on its own line alongside the other reasons' notices when a drop has several.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{An image wasn\'t added. This agent doesn\'t accept images.} other{{count} images weren\'t added. This agent doesn\'t accept images.}}'**
  String sessionDetailImagesNotAccepted(int count);

  /// Notice shown when picked, dropped or pasted images or files could not be attached because they would push the message past its combined attachment limit and the bridge runs on another computer. Shown on its own line alongside the other reasons' notices when a drop has several.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{An attachment wasn\'t added. Attachments are limited to 50 MB per message.} other{{count} attachments weren\'t added. Attachments are limited to 50 MB per message.}}'**
  String sessionDetailAttachmentsOverBudget(int count);

  /// Notice shown when files are dropped on the composer while it is recording or transcribing voice input.
  ///
  /// In en, this message translates to:
  /// **'Finish recording before adding files'**
  String get sessionDetailFinishRecordingBeforeAddingFiles;

  /// Notice shown on desktop when files are dropped on a pane that has no composer to take them, such as a read-only session.
  ///
  /// In en, this message translates to:
  /// **'Files can\'t be added here'**
  String get desktopDropNoComposer;

  /// Shown over the whole session pane while files are dragged over it on desktop.
  ///
  /// In en, this message translates to:
  /// **'Drop files to add them to your prompt'**
  String get desktopDropFilesHint;

  /// Under a long code block in a chat message that shows only its first lines; opens the whole block in a modal.
  ///
  /// In en, this message translates to:
  /// **'Open all {count} lines'**
  String codeBlockOpenAll(int count);

  /// Body of a queued-message bubble whose submission has image or file attachments but no text, e.g. '1 attachment'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attachment} other{{count} attachments}}'**
  String sessionDetailQueuedAttachmentCount(int count);

  /// Accessibility label of the button that opens the fullscreen message editor.
  ///
  /// In en, this message translates to:
  /// **'Expand editor'**
  String get sessionDetailExpandEditor;

  /// Title of the fullscreen message editor sheet.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get sessionDetailEditorTitle;

  /// No description provided for @sessionDetailCommandArgumentsHint.
  ///
  /// In en, this message translates to:
  /// **'Optional arguments'**
  String get sessionDetailCommandArgumentsHint;

  /// No description provided for @sessionDetailCommandPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Slash commands'**
  String get sessionDetailCommandPickerTitle;

  /// No description provided for @sessionDetailCommandSearch.
  ///
  /// In en, this message translates to:
  /// **'Search commands'**
  String get sessionDetailCommandSearch;

  /// No description provided for @sessionDetailNoCommands.
  ///
  /// In en, this message translates to:
  /// **'No slash commands are available for this project.'**
  String get sessionDetailNoCommands;

  /// No description provided for @sessionDetailSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sessionDetailSend;

  /// No description provided for @sessionDetailAbort.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get sessionDetailAbort;

  /// No description provided for @sessionDetailStopNotAcceptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Session not stopped'**
  String get sessionDetailStopNotAcceptedTitle;

  /// No description provided for @sessionDetailStopNotAcceptedBackgroundMessage.
  ///
  /// In en, this message translates to:
  /// **'Sesori couldn’t verify whether background work finished, so it didn’t stop this session. Restart the harness, then try again.'**
  String get sessionDetailStopNotAcceptedBackgroundMessage;

  /// No description provided for @sessionDetailStopNotAcceptedGenericMessage.
  ///
  /// In en, this message translates to:
  /// **'Sesori couldn’t safely stop this session. Restart the harness, then try again.'**
  String get sessionDetailStopNotAcceptedGenericMessage;

  /// No description provided for @sessionDetailStopNotAcceptedSubAgentMessage.
  ///
  /// In en, this message translates to:
  /// **'Stop the parent session; this harness cannot stop sub-agents individually.'**
  String get sessionDetailStopNotAcceptedSubAgentMessage;

  /// No description provided for @sessionDetailStopNotAcceptedUnconfirmedMessage.
  ///
  /// In en, this message translates to:
  /// **'{harness} is still working on a turn from before Sesori restarted, and it didn’t confirm the stop. Try again, or wait for it to finish.'**
  String sessionDetailStopNotAcceptedUnconfirmedMessage(String harness);

  /// No description provided for @sessionDetailStopScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sub-agents are running'**
  String get sessionDetailStopScopeTitle;

  /// No description provided for @sessionDetailStopScopeMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The main agent and 1 sub-agent are still working.} other{The main agent and {count} sub-agents are still working.}}'**
  String sessionDetailStopScopeMessage(int count);

  /// No description provided for @sessionDetailStopScopeMessageMainIdle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The main agent is done, but 1 sub-agent is still working. Stop it?} other{The main agent is done, but {count} sub-agents are still working. Stop them?}}'**
  String sessionDetailStopScopeMessageMainIdle(int count);

  /// No description provided for @sessionDetailStopSubAgentsOnly.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Stop 1 sub-agent} other{Stop {count} sub-agents}}'**
  String sessionDetailStopSubAgentsOnly(int count);

  /// No description provided for @sessionDetailStopMainAgentOnly.
  ///
  /// In en, this message translates to:
  /// **'Stop main agent only'**
  String get sessionDetailStopMainAgentOnly;

  /// No description provided for @sessionDetailStopAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Stop main agent and 1 sub-agent} other{Stop main agent and {count} sub-agents}}'**
  String sessionDetailStopAll(int count);

  /// No description provided for @sessionDetailThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get sessionDetailThinking;

  /// No description provided for @sessionDetailWorking.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get sessionDetailWorking;

  /// No description provided for @sessionDetailThought.
  ///
  /// In en, this message translates to:
  /// **'Thought'**
  String get sessionDetailThought;

  /// No description provided for @sessionDetailToolUnknown.
  ///
  /// In en, this message translates to:
  /// **'Tool'**
  String get sessionDetailToolUnknown;

  /// No description provided for @sessionDetailToolRanScript.
  ///
  /// In en, this message translates to:
  /// **'Ran a script'**
  String get sessionDetailToolRanScript;

  /// No description provided for @sessionDetailToolRunScript.
  ///
  /// In en, this message translates to:
  /// **'Run a script'**
  String get sessionDetailToolRunScript;

  /// Transcript row for a call to Sesori's message_agent tool, naming the agent it messaged.
  ///
  /// In en, this message translates to:
  /// **'Messaged {agentName}'**
  String sesoriToolMessagedAgent(String agentName);

  /// No description provided for @sesoriToolMessagedAnAgent.
  ///
  /// In en, this message translates to:
  /// **'Messaged an agent'**
  String get sesoriToolMessagedAnAgent;

  /// No description provided for @sesoriToolMessagedSesori.
  ///
  /// In en, this message translates to:
  /// **'Messaged Sesori'**
  String get sesoriToolMessagedSesori;

  /// No description provided for @sesoriToolSentPage.
  ///
  /// In en, this message translates to:
  /// **'Sent a page'**
  String get sesoriToolSentPage;

  /// No description provided for @sesoriToolFiledQuestionPage.
  ///
  /// In en, this message translates to:
  /// **'Filed a question page'**
  String get sesoriToolFiledQuestionPage;

  /// Transcript row for a call to Sesori's file_question_page tool, naming the question page it filed.
  ///
  /// In en, this message translates to:
  /// **'Filed page “{title}”'**
  String sesoriToolFiledNamedQuestionPage(String title);

  /// No description provided for @sesoriToolFiledTodo.
  ///
  /// In en, this message translates to:
  /// **'Filed a To-do'**
  String get sesoriToolFiledTodo;

  /// No description provided for @sesoriToolCreatedDuty.
  ///
  /// In en, this message translates to:
  /// **'Created a duty'**
  String get sesoriToolCreatedDuty;

  /// Transcript row for a call to Sesori's create_duty tool, naming the duty it created.
  ///
  /// In en, this message translates to:
  /// **'Created duty “{name}”'**
  String sesoriToolCreatedNamedDuty(String name);

  /// No description provided for @sesoriToolCreatedAgent.
  ///
  /// In en, this message translates to:
  /// **'Created an agent'**
  String get sesoriToolCreatedAgent;

  /// No description provided for @sesoriToolSetAgentModel.
  ///
  /// In en, this message translates to:
  /// **'Changed an agent\'s model'**
  String get sesoriToolSetAgentModel;

  /// No description provided for @sesoriToolWatchingPr.
  ///
  /// In en, this message translates to:
  /// **'Watching a PR'**
  String get sesoriToolWatchingPr;

  /// Transcript row for a call to Sesori's watch_pr tool, naming the pull request number it watches, such as 'Watching #3160'.
  ///
  /// In en, this message translates to:
  /// **'Watching #{pr}'**
  String sesoriToolWatchingPrNumber(String pr);

  /// No description provided for @sesoriToolRepliedOnPr.
  ///
  /// In en, this message translates to:
  /// **'Replied on a PR'**
  String get sesoriToolRepliedOnPr;

  /// No description provided for @sesoriToolScheduledWakeup.
  ///
  /// In en, this message translates to:
  /// **'Scheduled a wake-up'**
  String get sesoriToolScheduledWakeup;

  /// No description provided for @sesoriToolReadBrief.
  ///
  /// In en, this message translates to:
  /// **'Read its brief'**
  String get sesoriToolReadBrief;

  /// Transcript row for a call to one of Sesori's own tools that has not completed (pending, running, failed or cancelled), beside its status; tool is the tool's name in words, such as 'send page'.
  ///
  /// In en, this message translates to:
  /// **'Sesori › {tool}'**
  String sesoriToolCalling(String tool);

  /// Transcript row for a call to one of Sesori's own tools without a specific label; tool is the tool's name in words, such as 'list work'.
  ///
  /// In en, this message translates to:
  /// **'Used Sesori: {tool}'**
  String sesoriToolUsed(String tool);

  /// No description provided for @filePreviewClose.
  ///
  /// In en, this message translates to:
  /// **'Close preview'**
  String get filePreviewClose;

  /// No description provided for @filePreviewShowSource.
  ///
  /// In en, this message translates to:
  /// **'Show source'**
  String get filePreviewShowSource;

  /// No description provided for @filePreviewShowFormatted.
  ///
  /// In en, this message translates to:
  /// **'Show formatted'**
  String get filePreviewShowFormatted;

  /// No description provided for @filePreviewMissing.
  ///
  /// In en, this message translates to:
  /// **'File not found'**
  String get filePreviewMissing;

  /// No description provided for @filePreviewTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File too large to preview'**
  String get filePreviewTooLarge;

  /// No description provided for @filePreviewUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file can’t be previewed'**
  String get filePreviewUnsupported;

  /// No description provided for @filePreviewDenied.
  ///
  /// In en, this message translates to:
  /// **'The bridge isn’t allowed to read this file'**
  String get filePreviewDenied;

  /// Shown in the file preview when the connected bridge predates file previews.
  ///
  /// In en, this message translates to:
  /// **'Update the bridge to preview files'**
  String get filePreviewBridgeTooOld;

  /// No description provided for @filePreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this file'**
  String get filePreviewFailed;

  /// A file size or free space in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{count} MB'**
  String filePreviewMegabytes(String count);

  /// A file size or free space in gigabytes.
  ///
  /// In en, this message translates to:
  /// **'{count} GB'**
  String filePreviewGigabytes(String count);

  /// Title for a file that is over the preview limit. size is such as 68 MB.
  ///
  /// In en, this message translates to:
  /// **'{name} is {size}'**
  String filePreviewOverLimit(String name, String size);

  /// Below the size of a file that is over the preview limit.
  ///
  /// In en, this message translates to:
  /// **'Files over 20 MB load only when you ask.'**
  String get filePreviewOverLimitBody;

  /// Button that loads a file over the preview limit. size is such as 68 MB.
  ///
  /// In en, this message translates to:
  /// **'Load anyway · {size}'**
  String filePreviewLoadAnyway(String size);

  /// Button that plays a video over the preview limit while it loads. size is such as 68 MB.
  ///
  /// In en, this message translates to:
  /// **'Play · {size}'**
  String filePreviewPlay(String size);

  /// How much of a file is loaded, such as 24 of 68 MB. loaded has no unit.
  ///
  /// In en, this message translates to:
  /// **'{loaded} of {total}'**
  String filePreviewLoaded(String loaded, String total);

  /// Button that stops loading a file.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get filePreviewCancel;

  /// While loading a file waits for the connection to the computer.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. It goes on by itself once it’s back.'**
  String get filePreviewConnectionLost;

  /// Why a file did not load.
  ///
  /// In en, this message translates to:
  /// **'It changed on your computer while it was loading.'**
  String get filePreviewChanged;

  /// Why a file did not load: the app is connected to another computer.
  ///
  /// In en, this message translates to:
  /// **'This file is on another computer.'**
  String get filePreviewOtherComputer;

  /// Button that loads a file again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get filePreviewTryAgain;

  /// Title when a file does not fit on the phone.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space on this phone'**
  String get filePreviewNoSpacePhone;

  /// Title when a file does not fit on the computer the app runs on.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space on this computer'**
  String get filePreviewNoSpaceComputer;

  /// size and free are such as 68 MB.
  ///
  /// In en, this message translates to:
  /// **'{name} needs {size}, and {free} are free. Free up some space, then try again.'**
  String filePreviewNoSpaceBody(String name, String size, String free);

  /// How much of a long text shows, such as First 1 of 31 MB. loaded has no unit.
  ///
  /// In en, this message translates to:
  /// **'First {loaded} of {total}'**
  String filePreviewFirstPart(String loaded, String total);

  /// Button that loads the next part of a long text.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get filePreviewLoadMore;

  /// No description provided for @sessionDetailImageOpen.
  ///
  /// In en, this message translates to:
  /// **'Open image'**
  String get sessionDetailImageOpen;

  /// No description provided for @sessionDetailImageClose.
  ///
  /// In en, this message translates to:
  /// **'Close image'**
  String get sessionDetailImageClose;

  /// No description provided for @sessionDetailImageShare.
  ///
  /// In en, this message translates to:
  /// **'Share image'**
  String get sessionDetailImageShare;

  /// No description provided for @sessionDetailImageCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy image'**
  String get sessionDetailImageCopy;

  /// No description provided for @sessionDetailImageSave.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get sessionDetailImageSave;

  /// No description provided for @sessionDetailImageOpenOriginal.
  ///
  /// In en, this message translates to:
  /// **'Open original'**
  String get sessionDetailImageOpenOriginal;

  /// Message shown over a stored image thumbnail when loading or decoding its full-resolution original fails or is rejected.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the original image.'**
  String get sessionDetailImageOriginalLoadFailed;

  /// Accessible button label that retries loading and decoding the full-resolution stored image.
  ///
  /// In en, this message translates to:
  /// **'Retry original'**
  String get sessionDetailRetryOriginal;

  /// No description provided for @sessionDetailImageSaved.
  ///
  /// In en, this message translates to:
  /// **'Image saved'**
  String get sessionDetailImageSaved;

  /// No description provided for @sessionDetailImageSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save image'**
  String get sessionDetailImageSaveFailed;

  /// No description provided for @sessionDetailImageShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t share image'**
  String get sessionDetailImageShareFailed;

  /// No description provided for @sessionDetailImageCopied.
  ///
  /// In en, this message translates to:
  /// **'Image copied to clipboard'**
  String get sessionDetailImageCopied;

  /// No description provided for @sessionDetailImageCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t copy image'**
  String get sessionDetailImageCopyFailed;

  /// No description provided for @sessionDetailImageSaveAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied while saving this image'**
  String get sessionDetailImageSaveAccessDenied;

  /// No description provided for @sessionDetailToolPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get sessionDetailToolPending;

  /// No description provided for @sessionDetailToolRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get sessionDetailToolRunning;

  /// No description provided for @sessionDetailToolError.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get sessionDetailToolError;

  /// No description provided for @sessionDetailToolCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get sessionDetailToolCancelled;

  /// No description provided for @sessionDetailShell.
  ///
  /// In en, this message translates to:
  /// **'Shell'**
  String get sessionDetailShell;

  /// No description provided for @sessionDetailCommandRan.
  ///
  /// In en, this message translates to:
  /// **'Ran'**
  String get sessionDetailCommandRan;

  /// No description provided for @sessionDetailToolOutputLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading output'**
  String get sessionDetailToolOutputLoading;

  /// No description provided for @sessionDetailToolOutputFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the output.'**
  String get sessionDetailToolOutputFailed;

  /// No description provided for @sessionDetailToolOutputRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sessionDetailToolOutputRetry;

  /// No description provided for @sessionDetailFollowOutput.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get sessionDetailFollowOutput;

  /// The one-line summary of a collapsed group of agent steps in a session transcript: how many finished steps it holds, where every thinking block, tool call and sub-agent counts as one step, e.g. '7 steps'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step} other{{count} steps}}'**
  String transcriptSummarySteps(int count);

  /// A session transcript duration under a minute, such as how long the agent has been working, e.g. '42s'.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String transcriptTurnSeconds(int seconds);

  /// A session transcript duration under an hour, such as how long the agent has been working. The seconds always have two digits, e.g. '1m 02s'.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m {seconds}s'**
  String transcriptTurnMinutes(int minutes, String seconds);

  /// A session transcript duration of an hour or more, such as how long the agent has been working. The minutes and seconds always have two digits, e.g. '1h 05m 12s'.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m {seconds}s'**
  String transcriptTurnHours(int hours, String minutes, String seconds);

  /// First line of the transcript's live row once the agent's turn has ended and only shell commands it left running still work. The elapsed time may follow after ' · ', e.g. '1 command running in the background · 1h 42m'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 command running in the background} other{{count} commands running in the background}}'**
  String transcriptBackgroundCommandsRunning(int count);

  /// Button on the background commands row that stops the commands the agent left running, leaving the session itself alone.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get transcriptBackgroundCommandsStop;

  /// Title of the notice shown when stopping background commands failed or the harness refused; the harness's reason, or sessionBackgroundCommandStopFailedBody, follows as the body.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Could not stop the command} other{Could not stop {count} commands}}'**
  String sessionBackgroundCommandStopFailed(int count);

  /// Body of the stop-failed notice when the stops failed on the way and the harness gave no reason.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It may still be running. Reconnect and try again.} other{They may still be running. Reconnect and try again.}}'**
  String sessionBackgroundCommandStopFailedBody(int count);

  /// First line of the transcript's live row while only sub-agents work and the main agent does nothing itself. The elapsed time may follow after ' · ', e.g. '2 sub-agents running in the background · 3m 05s'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sub-agent running in the background} other{{count} sub-agents running in the background}}'**
  String transcriptSubAgentsRunning(int count);

  /// Muted second line of the transcript's sub-agent row: a prompt sent now reaches the main agent while the sub-agents keep running.
  ///
  /// In en, this message translates to:
  /// **'You can keep chatting meanwhile.'**
  String get transcriptSubAgentsKeepChatting;

  /// Screen reader hint of the prompt pinned at the top of a session transcript while the user reads that prompt's turn. Activating it scrolls the transcript to the prompt.
  ///
  /// In en, this message translates to:
  /// **'Jump to this prompt'**
  String get transcriptStickyPromptJumpHint;

  /// What the prompt pinned at the top of a session transcript shows when the prompt has no text and its first attachment has no file name.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get transcriptStickyPromptAttachment;

  /// Tooltip and screen reader label of the session toolbar button that opens the screen listing the user's own prompts in a session.
  ///
  /// In en, this message translates to:
  /// **'Prompts'**
  String get transcriptPrompts;

  /// Placeholder of the search field that heads the Prompts screen and filters the prompts already loaded.
  ///
  /// In en, this message translates to:
  /// **'Search prompts'**
  String get transcriptPromptsSearchHint;

  /// Last row of the Prompts screen while searching: how many loaded prompts match. Older prompts may not have loaded yet, so it names the loaded range.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No matches in the prompts loaded so far} =1{1 match in the prompts loaded so far} other{{count} matches in the prompts loaded so far}}'**
  String transcriptPromptsMatches(int count);

  /// Button at the top of the Prompts screen that loads the session's earlier messages, adding their prompts to the list.
  ///
  /// In en, this message translates to:
  /// **'Load earlier prompts'**
  String get transcriptPromptsLoadEarlier;

  /// Tooltip and screen reader label of the button that closes the Prompts screen and returns to the transcript.
  ///
  /// In en, this message translates to:
  /// **'Close prompts'**
  String get transcriptPromptsClose;

  /// Last row of the Prompts screen: how many prompts the list holds. Older prompts may not have loaded yet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 prompt loaded} other{{count} prompts loaded}}'**
  String transcriptPromptsLoaded(int count);

  /// Last row of the Prompts screen when it lists every prompt in the session, loaded or not: how many there are.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 prompt} other{{count} prompts}}'**
  String transcriptPromptsCount(int count);

  /// Notice over the Prompts screen when loading the transcript up to a tapped earlier prompt failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this prompt. Check your connection and try again.'**
  String get transcriptPromptsOpenFailed;

  /// Notice over the Prompts screen when a tapped earlier prompt was not found in the loaded transcript, for example because the session's history was rewritten.
  ///
  /// In en, this message translates to:
  /// **'This prompt is no longer in the session'**
  String get transcriptPromptsGone;

  /// One-line marker in a session's transcript while its agent writes the summary Sesori asked for, to merge the session into another one. target is the receiving session's title, or transcriptHandoffAnotherSession.
  ///
  /// In en, this message translates to:
  /// **'Writing a summary for {target}…'**
  String transcriptHandoffWriting(String target);

  /// One-line marker in a session's transcript once it was merged into another session through its summary; an Open action follows it. target is the receiving session's title, or transcriptHandoffAnotherSession.
  ///
  /// In en, this message translates to:
  /// **'Merged into {target}'**
  String transcriptHandoffSent(String target);

  /// One-line marker in a session's transcript when merging it into another session did not complete. target is the receiving session's title, or transcriptHandoffAnotherSession.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge into {target}'**
  String transcriptHandoffNotSent(String target);

  /// Action after transcriptHandoffSent that opens the session this one was merged into.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get transcriptHandoffOpen;

  /// Stands in for a session title in the handoff marker and card when the session had none, as in 'Merged into another session'.
  ///
  /// In en, this message translates to:
  /// **'another session'**
  String get transcriptHandoffAnotherSession;

  /// Title of the modal (a sheet on touch, a dialog under a pointer) that shows the summary a session wrote to be merged into another session, opened from the source's marker or the target's card.
  ///
  /// In en, this message translates to:
  /// **'Handoff summary'**
  String get transcriptHandoffSummaryTitle;

  /// Header of the card that shows a session merged in from another one; tapping it opens that session. source is its title, or transcriptHandoffAnotherSession.
  ///
  /// In en, this message translates to:
  /// **'From {source}'**
  String transcriptHandoffFrom(String source);

  /// Opens the whole summary in a modal (a sheet on touch, a dialog under a pointer) from the card of a session merged in from another one.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get transcriptHandoffShowAll;

  /// Alert when a session linked from a handoff marker or card could not be read, for example because it was deleted or the computer is offline.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that session'**
  String get transcriptHandoffSessionUnavailable;

  /// Notice over the Prompts screen when the session refreshed while a tapped earlier prompt was loading, so the load was dropped.
  ///
  /// In en, this message translates to:
  /// **'The session just refreshed. Tap the prompt again.'**
  String get transcriptPromptsRefreshed;

  /// What screen readers say about a Prompts row while the transcript loads up to its earlier prompt.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get transcriptPromptsLoading;

  /// Last row of the Prompts screen while searching once it lists every prompt of the session: how many prompts match.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No matches} =1{1 match} other{{count} matches}}'**
  String transcriptPromptsAllMatches(int count);

  /// Last row of the Prompts screen while the bridge searches the whole text of every prompt and has not answered yet.
  ///
  /// In en, this message translates to:
  /// **'Searching earlier prompts…'**
  String get transcriptPromptsSearchingEarlier;

  /// Last row of the Prompts screen when the bridge's search of every prompt failed; the matches already shown stay.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t search this chat'**
  String get transcriptPromptsSearchEarlierFailed;

  /// Button under the failed search row of the Prompts screen that asks the bridge to search every prompt again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get transcriptPromptsSearchRetry;

  /// Tooltip of the calendar button on the screen listing the user's own prompts in Sesori's chat, and the title of the sheet it opens to pick a day.
  ///
  /// In en, this message translates to:
  /// **'Go to a date'**
  String get transcriptPromptsGoToDate;

  /// Button of the sheet that picks a day, which moves the list of prompts to that day.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get transcriptPromptsGo;

  /// Shown when the list of the user's own prompts, or the part of it at a picked day, could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your prompts. Check your connection and try again.'**
  String get transcriptPromptsLoadFailed;

  /// Placeholder of the search field over Sesori's chat, which searches everything the user and Sesori wrote.
  ///
  /// In en, this message translates to:
  /// **'Search messages'**
  String get transcriptSearchHint;

  /// Filter chip over the search results of Sesori's chat that shows the messages of both the user and Sesori.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get transcriptSearchAll;

  /// Names the user as the author of a message a search of Sesori's chat found, and the filter chip that shows only those.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get transcriptSearchAuthorYou;

  /// Under the search field of Sesori's chat while the computer still prepares Sesori's replies for searching.
  ///
  /// In en, this message translates to:
  /// **'Only your messages can be searched right now.'**
  String get transcriptSearchRepliesPending;

  /// Day header of the Prompts screen over prompts whose send time is unknown.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get transcriptPromptsNoDate;

  /// Screen reader label of a Prompts screen row for a prompt sent into a turn another prompt opened, such as while that turn ran.
  ///
  /// In en, this message translates to:
  /// **'Follow-up: {prompt}'**
  String transcriptPromptsFollowUp(String prompt);

  /// What the Prompts screen shows when the loaded transcript holds none of the user's prompts.
  ///
  /// In en, this message translates to:
  /// **'No prompts in this session yet'**
  String get transcriptPromptsEmpty;

  /// Text for the floating pill button that appears when the user scrolls up in the message list, allowing them to jump back to the newest messages.
  ///
  /// In en, this message translates to:
  /// **'Jump to latest'**
  String get sessionDetailJumpToLatest;

  /// No description provided for @questionModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get questionModalTitle;

  /// No description provided for @questionModalDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get questionModalDecline;

  /// No description provided for @questionModalDeclineAll.
  ///
  /// In en, this message translates to:
  /// **'Decline all'**
  String get questionModalDeclineAll;

  /// No description provided for @questionModalDeclineQuestion.
  ///
  /// In en, this message translates to:
  /// **'Decline this question'**
  String get questionModalDeclineQuestion;

  /// No description provided for @questionModalDeclineQuestionHint.
  ///
  /// In en, this message translates to:
  /// **'The assistant will see it as unanswered.'**
  String get questionModalDeclineQuestionHint;

  /// No description provided for @questionModalQuestionDeclined.
  ///
  /// In en, this message translates to:
  /// **'Question declined'**
  String get questionModalQuestionDeclined;

  /// No description provided for @questionModalQuestionDeclinedHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an answer to undo.'**
  String get questionModalQuestionDeclinedHint;

  /// No description provided for @questionModalDeclineAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline all questions?'**
  String get questionModalDeclineAllTitle;

  /// No description provided for @questionModalDeclineAllMessage.
  ///
  /// In en, this message translates to:
  /// **'None of your draft answers will be sent. Your coding session will remain active.'**
  String get questionModalDeclineAllMessage;

  /// No description provided for @questionModalKeepAnswering.
  ///
  /// In en, this message translates to:
  /// **'Keep answering'**
  String get questionModalKeepAnswering;

  /// No description provided for @questionModalCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Type your own answer'**
  String get questionModalCustomHint;

  /// No description provided for @questionModalOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get questionModalOther;

  /// No description provided for @questionModalCustomEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type your answer, or choose an option.'**
  String get questionModalCustomEmpty;

  /// No description provided for @questionModalChooseAnswer.
  ///
  /// In en, this message translates to:
  /// **'Choose an answer to submit.'**
  String get questionModalChooseAnswer;

  /// No description provided for @questionModalSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit answers'**
  String get questionModalSubmit;

  /// No description provided for @questionModalNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get questionModalNext;

  /// No description provided for @questionModalResolveAll.
  ///
  /// In en, this message translates to:
  /// **'Answer or decline every question to submit.'**
  String get questionModalResolveAll;

  /// No description provided for @questionModalResolveAllCompact.
  ///
  /// In en, this message translates to:
  /// **'Answer or decline all'**
  String get questionModalResolveAllCompact;

  /// No description provided for @questionModalStatusUnanswered.
  ///
  /// In en, this message translates to:
  /// **'unanswered'**
  String get questionModalStatusUnanswered;

  /// No description provided for @questionModalStatusAnswered.
  ///
  /// In en, this message translates to:
  /// **'answered'**
  String get questionModalStatusAnswered;

  /// No description provided for @questionModalStatusDeclined.
  ///
  /// In en, this message translates to:
  /// **'declined'**
  String get questionModalStatusDeclined;

  /// No description provided for @questionModalStepIndicator.
  ///
  /// In en, this message translates to:
  /// **'Question {current} of {total}'**
  String questionModalStepIndicator(int current, int total);

  /// No description provided for @questionModalStepSemantics.
  ///
  /// In en, this message translates to:
  /// **'Question {current} of {total}, {status}'**
  String questionModalStepSemantics(int current, int total, String status);

  /// No description provided for @questionBannerSingle.
  ///
  /// In en, this message translates to:
  /// **'1 pending question'**
  String get questionBannerSingle;

  /// No description provided for @questionBannerMultiple.
  ///
  /// In en, this message translates to:
  /// **'{count} pending questions'**
  String questionBannerMultiple(int count);

  /// No description provided for @sessionDetailSubtaskUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Background task'**
  String get sessionDetailSubtaskUnnamed;

  /// No description provided for @sessionDetailQueuedMessage.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get sessionDetailQueuedMessage;

  /// No description provided for @sessionDetailQueuedCommand.
  ///
  /// In en, this message translates to:
  /// **'Queued command'**
  String get sessionDetailQueuedCommand;

  /// No description provided for @sessionDetailQueueCancellationFailed.
  ///
  /// In en, this message translates to:
  /// **'Cancellation was not confirmed. The message may already have been sent.'**
  String get sessionDetailQueueCancellationFailed;

  /// No description provided for @sessionDetailQueueRemovalFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove the message. Try again.'**
  String get sessionDetailQueueRemovalFailed;

  /// Alert after tapping Edit on a message that has not reached the agent, when it could not be moved back into the message box. Nothing changed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t take the message back. Try again.'**
  String get sessionDetailTakeBackFailed;

  /// Alert after tapping Edit on a message that has not reached the agent, while the message box holds the edit of a message that was already sent. Nothing changed.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel your other edit first.'**
  String get sessionDetailTakeBackOtherEditOpen;

  /// Alert after tapping Edit on a waiting message that went out just before.
  ///
  /// In en, this message translates to:
  /// **'This message was already sent.'**
  String get sessionDetailTakeBackAlreadySent;

  /// No description provided for @sessionDetailRemovingMessage.
  ///
  /// In en, this message translates to:
  /// **'Removing…'**
  String get sessionDetailRemovingMessage;

  /// No description provided for @sessionDetailSendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get sessionDetailSendingMessage;

  /// Status under a message whose send is still in flight after a short delay; names the harness, e.g. OpenCode.
  ///
  /// In en, this message translates to:
  /// **'Sending to {harnessName}…'**
  String sessionDetailSendingToHarness(String harnessName);

  /// Status under a message whose send failed; Retry and Remove buttons follow it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send'**
  String get sessionDetailSendFailed;

  /// Status under a message Sesori can't tell was sent or not, as the bridge ended meanwhile; Retry and Remove buttons follow it.
  ///
  /// In en, this message translates to:
  /// **'May not have been sent'**
  String get sessionDetailMayNotHaveBeenSent;

  /// Reason under a message sent while a new session was starting, refused because an agent, model or command it uses is no longer available; only Remove follows it.
  ///
  /// In en, this message translates to:
  /// **'An option this message uses is no longer available. Remove it and send it again.'**
  String get sessionDetailSendFailedOptionsChanged;

  /// Reason under a message refused because the harness no longer offers the model it was sent with; Retry sends it with the model and effort picked in the composer below, and Remove follows it.
  ///
  /// In en, this message translates to:
  /// **'The model “{model}” is no longer available. Check the model and effort below, then retry.'**
  String sessionDetailSendFailedModelUnavailable(String model);

  /// Reason under a message refused because its model no longer offers the effort level it was sent with; Retry sends it with the model and effort picked in the composer below, and Remove follows it.
  ///
  /// In en, this message translates to:
  /// **'The effort “{effort}” is no longer available. Check the model and effort below, then retry.'**
  String sessionDetailSendFailedEffortUnavailable(String effort);

  /// Reason under a message refused because the harness no longer offers the agent (mode) it was sent with; Retry sends it with the agent picked in the composer, and Remove follows it.
  ///
  /// In en, this message translates to:
  /// **'The agent “{agent}” is no longer available. Pick another one, then retry.'**
  String sessionDetailSendFailedAgentUnavailable(String agent);

  /// Reason under a slash command refused because the harness no longer offers it; only Remove follows it.
  ///
  /// In en, this message translates to:
  /// **'The command “/{command}” is no longer available. Remove this message and send it another way.'**
  String sessionDetailSendFailedCommandUnavailable(String command);

  /// Reason under a message the harness refused because another app on the computer holds the session open, when the harness is unknown; Retry and Remove follow it.
  ///
  /// In en, this message translates to:
  /// **'This session is open in another app on your computer, so Sesori can’t write to it. Quit that app, then retry.'**
  String get sessionDetailSendFailedSessionOpenElsewhere;

  /// Reason under a message the harness refused because another app of the same harness on the computer holds the session open; Retry and Remove follow it. Names the harness, e.g. Codex, but never a specific app, since not every harness has a desktop app.
  ///
  /// In en, this message translates to:
  /// **'This session is open in another {harnessName} app on your computer, so Sesori can’t write to it. Quit that app, then retry.'**
  String sessionDetailSendFailedSessionOpenInHarness(String harnessName);

  /// No description provided for @sessionDetailPromptOptionsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Prompt options changed. Updated settings and retrying your message.'**
  String get sessionDetailPromptOptionsUpdated;

  /// No description provided for @sessionDetailPromptOptionsRecoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t apply updated prompt options. Your message remains queued.'**
  String get sessionDetailPromptOptionsRecoveryFailed;

  /// No description provided for @sessionDetailAuthenticationRequired.
  ///
  /// In en, this message translates to:
  /// **'Provider login required'**
  String get sessionDetailAuthenticationRequired;

  /// No description provided for @sessionDetailCancelQueued.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sessionDetailCancelQueued;

  /// No description provided for @sessionDetailRemoveQueued.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get sessionDetailRemoveQueued;

  /// Button on a message that has not reached the agent, beside Cancel or Remove: moves it back into the message box.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get sessionDetailEditQueued;

  /// No description provided for @sessionDetailOptionsModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get sessionDetailOptionsModel;

  /// No description provided for @sessionDetailOptionsMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get sessionDetailOptionsMode;

  /// No description provided for @sessionDetailOptionsModelAndMode.
  ///
  /// In en, this message translates to:
  /// **'Model and mode'**
  String get sessionDetailOptionsModelAndMode;

  /// No description provided for @sessionDetailOptionsLocked.
  ///
  /// In en, this message translates to:
  /// **'You can change these once the session has started.'**
  String get sessionDetailOptionsLocked;

  /// No description provided for @sessionDetailPickerVariant.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get sessionDetailPickerVariant;

  /// No description provided for @sessionDetailFastMode.
  ///
  /// In en, this message translates to:
  /// **'Fast mode'**
  String get sessionDetailFastMode;

  /// Label of the chip beside the session's model picker while YOLO mode is on for the session. Keep the product term YOLO.
  ///
  /// In en, this message translates to:
  /// **'YOLO'**
  String get sessionDetailYoloChip;

  /// Session approval menu option, and the tooltip of the composer's approval chip, for a session where every permission request waits for the user.
  ///
  /// In en, this message translates to:
  /// **'Ask for approval'**
  String get sessionApprovalAsk;

  /// Session approval menu option that makes Sesori approve every permission request for this session. Keep the product term YOLO.
  ///
  /// In en, this message translates to:
  /// **'Approve everything (YOLO)'**
  String get sessionApprovalYolo;

  /// Marks the session approval menu option that matches the bridge-wide setting, which sessions follow unless changed.
  ///
  /// In en, this message translates to:
  /// **'{option} (default)'**
  String sessionApprovalDefaultOption(String option);

  /// Error alert when the bridge did not acknowledge a change to the session's approval mode.
  ///
  /// In en, this message translates to:
  /// **'Could not change approval for this session. Try again.'**
  String get sessionApprovalUpdateFailed;

  /// Quiet line above the composer while the session's file edits run without asking, after the user chose Always on an edit. Followed by a dot and the Turn off action.
  ///
  /// In en, this message translates to:
  /// **'Accepting edits'**
  String get sessionEditsAutoAccepted;

  /// Action beside 'Accepting edits' that makes the session's next file edit ask again.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get sessionEditsAutoAcceptedTurnOff;

  /// Error alert when the bridge did not acknowledge turning off auto-accepted edits for the session.
  ///
  /// In en, this message translates to:
  /// **'Could not turn off accepting edits. Try again.'**
  String get sessionStopAcceptingEditsFailed;

  /// Title of the sheet or dialog opened by tapping the YOLO chip on the session page.
  ///
  /// In en, this message translates to:
  /// **'YOLO mode is on'**
  String get sessionDetailYoloTitle;

  /// Button in the YOLO explanation that opens the settings where YOLO mode is turned off.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get sessionDetailYoloOpenSettings;

  /// No description provided for @sessionDetailFastModeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch speed?'**
  String get sessionDetailFastModeConfirmTitle;

  /// No description provided for @sessionDetailFastModeConfirmEnableBody.
  ///
  /// In en, this message translates to:
  /// **'Switching speed drops the prompt cache, so the next message re-reads the whole conversation. Fast mode also uses more of your usage.'**
  String get sessionDetailFastModeConfirmEnableBody;

  /// No description provided for @sessionDetailFastModeConfirmDisableBody.
  ///
  /// In en, this message translates to:
  /// **'Switching speed drops the prompt cache, so the next message re-reads the whole conversation.'**
  String get sessionDetailFastModeConfirmDisableBody;

  /// No description provided for @sessionDetailFastModeConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get sessionDetailFastModeConfirmAction;

  /// No description provided for @sessionDetailFastModeCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sessionDetailFastModeCancel;

  /// No description provided for @sessionDetailFastModeUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Fast mode is unavailable'**
  String get sessionDetailFastModeUnavailableTitle;

  /// No description provided for @sessionDetailFastModeUnavailableExtraUsageDisabled.
  ///
  /// In en, this message translates to:
  /// **'Turn on extra usage for your account to use fast mode.'**
  String get sessionDetailFastModeUnavailableExtraUsageDisabled;

  /// No description provided for @sessionDetailFastModeUnavailableNotOnPlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan doesn\'t include fast mode.'**
  String get sessionDetailFastModeUnavailableNotOnPlan;

  /// No description provided for @sessionDetailFastModeUnavailableDisabledByOrganization.
  ///
  /// In en, this message translates to:
  /// **'Your organization has turned off fast mode.'**
  String get sessionDetailFastModeUnavailableDisabledByOrganization;

  /// No description provided for @sessionDetailFastModeUnavailableUnknown.
  ///
  /// In en, this message translates to:
  /// **'Fast mode can\'t be used with this account right now.'**
  String get sessionDetailFastModeUnavailableUnknown;

  /// Alert message when the orbits picker's fast toggle is tapped while the selected model has no fast mode.
  ///
  /// In en, this message translates to:
  /// **'{model} has no fast mode.'**
  String orbitsPickerFastModeNotOffered(String model);

  /// Label of the fast-mode toggle in the corner of the orbits model and effort picker.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get orbitsPickerFastToggle;

  /// Shown along the ring of a model that has no effort levels in the orbits picker.
  ///
  /// In en, this message translates to:
  /// **'no effort setting'**
  String get orbitsPickerNoEffort;

  /// Shown under the selected model in the composer's model list when the model has no effort levels to pick.
  ///
  /// In en, this message translates to:
  /// **'No effort setting'**
  String get modelPickerNoEffort;

  /// Screen-reader label of one level in the effort strip under the selected model in the composer's model list, such as 'High effort'.
  ///
  /// In en, this message translates to:
  /// **'{level} effort'**
  String modelPickerLevel(String level);

  /// Pill in the orbits picker that opens the full model list. The count is always two or more.
  ///
  /// In en, this message translates to:
  /// **'All {count} models'**
  String orbitsPickerAllModels(int count);

  /// Screen-reader label of one level dot in the orbits picker. The level is the effort id the harness reports, such as high or xhigh.
  ///
  /// In en, this message translates to:
  /// **'{model}, {level} effort'**
  String orbitsPickerLevel(String model, String level);

  /// Screen-reader label of the OFF level dot in the orbits picker, where the model runs with thinking off.
  ///
  /// In en, this message translates to:
  /// **'{model}, effort off'**
  String orbitsPickerLevelOff(String model);

  /// No description provided for @sessionDetailModelSearch.
  ///
  /// In en, this message translates to:
  /// **'Search models...'**
  String get sessionDetailModelSearch;

  /// No description provided for @subAgentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sub-agents'**
  String get subAgentsTitle;

  /// Tooltip and screen-reader label of the sub-agents pill in the composer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sub-agent} other{{count} sub-agents}}, {running} working'**
  String subAgentsSummary(int count, int running);

  /// No description provided for @backgroundTaskStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get backgroundTaskStatusIdle;

  /// No description provided for @backgroundTaskStatusBusy.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get backgroundTaskStatusBusy;

  /// No description provided for @backgroundTaskStatusRetry.
  ///
  /// In en, this message translates to:
  /// **'Retrying'**
  String get backgroundTaskStatusRetry;

  /// Heading above the pinned sessions at the top of the session list, and the spoken label of the pin mark after a pinned session's title.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get sessionListPinned;

  /// No description provided for @sessionListDeleteConfirmCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sessionListDeleteConfirmCancel;

  /// Small label above the phone sign-in headline; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Sesori'**
  String get loginLabel;

  /// First line of the phone sign-in's two-tone headline, in full colour.
  ///
  /// In en, this message translates to:
  /// **'Your computer\'s AI,'**
  String get loginHeadlineLead;

  /// Second line of the phone sign-in's two-tone headline, in a softer colour.
  ///
  /// In en, this message translates to:
  /// **'in your pocket.'**
  String get loginHeadlineTail;

  /// Phone sign-in text under the headline: says plainly that Sesori needs the user's computer and an AI tool, and that connecting it comes next.
  ///
  /// In en, this message translates to:
  /// **'Sesori runs AI agents on your Mac, Linux or Windows computer, using Claude Code, Codex or another AI tool you have. You\'ll connect it next.'**
  String get loginBody;

  /// No description provided for @loginAgreementText.
  ///
  /// In en, this message translates to:
  /// **'By signing in, you accept our [Terms of Use](https://sesori.com/terms) and [Privacy Policy](https://sesori.com/privacy).'**
  String get loginAgreementText;

  /// No description provided for @loginWithGithub.
  ///
  /// In en, this message translates to:
  /// **'Sign in with GitHub'**
  String get loginWithGithub;

  /// No description provided for @appleIdTokenMissing.
  ///
  /// In en, this message translates to:
  /// **'Apple Sign-In failed. Please try again.'**
  String get appleIdTokenMissing;

  /// No description provided for @loginWithApple.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple'**
  String get loginWithApple;

  /// No description provided for @loginWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get loginWithGoogle;

  /// No description provided for @signInWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email'**
  String get signInWithEmail;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get emailHint;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get emailInvalid;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get passwordRequired;

  /// Accessibility label for the reveal toggle inside the password field.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get passwordShow;

  /// Accessibility label for the toggle that re-masks the password field.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get passwordHide;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @loginAuthenticationFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed'**
  String get loginAuthenticationFailedTitle;

  /// No description provided for @loginError.
  ///
  /// In en, this message translates to:
  /// **'Please try again.'**
  String get loginError;

  /// No description provided for @loginEmailPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'That email and password don\'t match.'**
  String get loginEmailPasswordMismatch;

  /// No description provided for @loginTooManyTries.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute and try again.'**
  String get loginTooManyTries;

  /// No description provided for @loginServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Sesori. Check your connection and try again.'**
  String get loginServerUnreachable;

  /// No description provided for @loginAuthenticating.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get loginAuthenticating;

  /// No description provided for @loginPolling.
  ///
  /// In en, this message translates to:
  /// **'Confirm the sign-in in your browser to continue.'**
  String get loginPolling;

  /// No description provided for @loginTimeout.
  ///
  /// In en, this message translates to:
  /// **'Authorization timed out. Please try again.'**
  String get loginTimeout;

  /// No description provided for @loginBrowserOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open browser'**
  String get loginBrowserOpenFailed;

  /// Shown when the user declined a browser sign-in on the confirmation page or at the provider.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was declined. The browser page did not confirm this sign-in.'**
  String get loginDeclined;

  /// Link that opens the browser sign-in page again while the sign-in waits.
  ///
  /// In en, this message translates to:
  /// **'Open the page again'**
  String get loginOpenPageAgain;

  /// Link that abandons a browser sign-in that is waiting for the user.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get loginCancel;

  /// Link under the email sign-in form that returns to the provider buttons.
  ///
  /// In en, this message translates to:
  /// **'Other ways to sign in'**
  String get loginOtherWaysToSignIn;

  /// Sesori's one-line pitch, under the name on the phone splash (in capitals) and on the desktop sign-in window's brand panel.
  ///
  /// In en, this message translates to:
  /// **'Your agents, in one conversation'**
  String get sesoriTagline;

  /// No description provided for @desktopLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get desktopLoginTitle;

  /// No description provided for @desktopLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the same account as on your phone.'**
  String get desktopLoginSubtitle;

  /// No description provided for @desktopLoginContinueWithGithub.
  ///
  /// In en, this message translates to:
  /// **'Continue with GitHub'**
  String get desktopLoginContinueWithGithub;

  /// No description provided for @desktopLoginContinueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get desktopLoginContinueWithApple;

  /// No description provided for @desktopLoginContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get desktopLoginContinueWithGoogle;

  /// Marker on the desktop sign-in method this device signed in with last.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get desktopLoginLastUsed;

  /// Subtitle above the desktop email sign-in form.
  ///
  /// In en, this message translates to:
  /// **'For accounts created with an email and password.'**
  String get desktopLoginEmailSubtitle;

  /// No description provided for @desktopLoginWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue in your browser'**
  String get desktopLoginWaitingTitle;

  /// Desktop card shown while a browser sign-in waits. The device is the name the browser page asks the user to confirm.
  ///
  /// In en, this message translates to:
  /// **'We opened {provider} sign-in in your browser. The page will ask you to confirm “{device}”. Come back here when it is done.'**
  String desktopLoginWaitingMessage(String provider, String device);

  /// Countdown on the desktop browser sign-in card, in minutes and seconds.
  ///
  /// In en, this message translates to:
  /// **'The link expires in {time}'**
  String desktopLoginExpiresIn(String time);

  /// No description provided for @desktopLoginOpenAgain.
  ///
  /// In en, this message translates to:
  /// **'Open again'**
  String get desktopLoginOpenAgain;

  /// No description provided for @desktopLoginCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get desktopLoginCopyLink;

  /// No description provided for @desktopLoginLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied to clipboard'**
  String get desktopLoginLinkCopied;

  /// No description provided for @desktopLoginCancelHandoff.
  ///
  /// In en, this message translates to:
  /// **'Cancel and choose another way'**
  String get desktopLoginCancelHandoff;

  /// No description provided for @desktopLoginBrowserFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open your browser'**
  String get desktopLoginBrowserFailedTitle;

  /// No description provided for @desktopLoginBrowserFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Copy the link, open it in any browser on this computer, and finish signing in there. We are still waiting.'**
  String get desktopLoginBrowserFailedMessage;

  /// Button that tries again to open the sign-in page in the browser.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get desktopLoginTryAgain;

  /// No description provided for @desktopLoginExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'The sign-in link expired'**
  String get desktopLoginExpiredTitle;

  /// No description provided for @desktopLoginExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Nothing was confirmed in the browser within 5 minutes. Choose a way to sign in again.'**
  String get desktopLoginExpiredMessage;

  /// No description provided for @desktopLoginDeclinedTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was declined'**
  String get desktopLoginDeclinedTitle;

  /// No description provided for @desktopLoginDeclinedMessage.
  ///
  /// In en, this message translates to:
  /// **'The browser page did not confirm this sign-in. Choose a way to sign in again.'**
  String get desktopLoginDeclinedMessage;

  /// Label shown next to the amber dot for sessions that are waiting for user input (question or permission)
  ///
  /// In en, this message translates to:
  /// **'Awaiting input'**
  String get sessionListAwaitingInput;

  /// No description provided for @voiceRecord.
  ///
  /// In en, this message translates to:
  /// **'Record voice'**
  String get voiceRecord;

  /// No description provided for @voiceCancelTranscription.
  ///
  /// In en, this message translates to:
  /// **'Cancel transcription'**
  String get voiceCancelTranscription;

  /// Tooltip and accessibility label of the X shown while a desktop composer recording runs, and accessibility label of the X shown while a feedback sheet recording runs; activating it discards the recording.
  ///
  /// In en, this message translates to:
  /// **'Cancel recording'**
  String get voiceCancelRecording;

  /// Floating helper above the composer while a hold-to-talk recording is running.
  ///
  /// In en, this message translates to:
  /// **'Release to send · slide up to cancel'**
  String get voiceReleaseToSend;

  /// Floating helper above the composer while the recording hold is on the pencil; releasing there puts the words in the box instead of sending them.
  ///
  /// In en, this message translates to:
  /// **'Release to edit'**
  String get voiceReleaseToEdit;

  /// Accessibility label of the pencil shown in the accordion's place while recording; releasing or tapping on it puts the words in the box instead of sending them.
  ///
  /// In en, this message translates to:
  /// **'Put the words in the box'**
  String get voicePutWordsInBox;

  /// Placeholder in the desktop composer while a click-started recording is running.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get voiceListening;

  /// Tooltip and accessibility label of the pencil shown while a desktop recording runs; clicking it puts the words in the box instead of sending them.
  ///
  /// In en, this message translates to:
  /// **'Edit before sending'**
  String get voiceEditBeforeSending;

  /// Floating helper above the composer once the recording hold has slid far enough out of the pill; releasing there discards the recording.
  ///
  /// In en, this message translates to:
  /// **'Release to cancel'**
  String get voiceReleaseToCancel;

  /// No description provided for @voiceTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing...'**
  String get voiceTranscribing;

  /// Composer label while a live dictation's last words arrive after the user finished speaking.
  ///
  /// In en, this message translates to:
  /// **'Finishing...'**
  String get voiceFinishing;

  /// Notice when a dictation's connection failed, so its words wait in the prompt field unsent because some may be missing.
  ///
  /// In en, this message translates to:
  /// **'Dictation was cut off. Check your words before sending.'**
  String get voiceDictationCutOff;

  /// Notice after a dictation while trying a new speech model: the advanced model wrote it.
  ///
  /// In en, this message translates to:
  /// **'Google\'s new model'**
  String get voiceEngineAdvancedModel;

  /// Notice after a dictation while trying a new speech model: the usual recognizer wrote it because the new model is still missing.
  ///
  /// In en, this message translates to:
  /// **'Today\'s recognizer: the model isn\'t downloaded yet'**
  String get voiceEngineNotDownloaded;

  /// Notice after a dictation while trying a new speech model: the usual recognizer wrote it because the new model only downloads on an unmetered network.
  ///
  /// In en, this message translates to:
  /// **'Today\'s recognizer: the model needs an unmetered network to download'**
  String get voiceEngineNeedsUnmeteredNetwork;

  /// Notice after a dictation while trying a new speech model: the usual recognizer wrote it because this phone or its language has no such model.
  ///
  /// In en, this message translates to:
  /// **'Today\'s recognizer: the model isn\'t available on this phone'**
  String get voiceEngineNotOnThisPhone;

  /// Notice after a dictation while trying a new speech model: the usual recognizer wrote it because the new model stopped.
  ///
  /// In en, this message translates to:
  /// **'Today\'s recognizer: the model failed'**
  String get voiceEngineFailed;

  /// Notice when the server ended a live dictation at a time or quota limit; its words wait in the prompt field unsent.
  ///
  /// In en, this message translates to:
  /// **'Dictation limit reached'**
  String get voiceDictationLimitReached;

  /// Card above the desktop composer after a dictation could not be transcribed, beside Discard and Retry
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t transcribe. Your recording is saved.'**
  String get voiceSavedNotice;

  /// Persistent composer status shown after a retryable async transcription failure.
  ///
  /// In en, this message translates to:
  /// **'Recording saved'**
  String get voiceRecordingSaved;

  /// No description provided for @voiceRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get voiceRetry;

  /// No description provided for @voiceDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get voiceDiscard;

  /// No description provided for @voiceErrorPermission.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required for voice input'**
  String get voiceErrorPermission;

  /// No description provided for @voiceErrorRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording failed. Please try again.'**
  String get voiceErrorRecording;

  /// No description provided for @voiceErrorTranscription.
  ///
  /// In en, this message translates to:
  /// **'Transcription failed. Record again or type instead.'**
  String get voiceErrorTranscription;

  /// No description provided for @voiceErrorSavedRecordingMissing.
  ///
  /// In en, this message translates to:
  /// **'The saved recording is no longer available. Record again or type instead.'**
  String get voiceErrorSavedRecordingMissing;

  /// No description provided for @voiceErrorNotAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use voice input'**
  String get voiceErrorNotAuthenticated;

  /// No description provided for @voiceErrorTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many recordings in a short time. Wait a minute, then try again.'**
  String get voiceErrorTooMany;

  /// Label of a field's microphone button while it records; it ends the recording and writes out the words.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get voiceStopRecording;

  /// Notice when the user sends an answer while they still record into one of its fields, or its words are still being written out.
  ///
  /// In en, this message translates to:
  /// **'Finish recording first.'**
  String get voiceFinishFirst;

  /// Notice when the user sends an answer while a recording for one of its fields could not be written out and waits with its Retry and Discard buttons.
  ///
  /// In en, this message translates to:
  /// **'Retry or discard your recording first.'**
  String get voiceRetryFirst;

  /// Notice when a question page was answered elsewhere while the user spoke into one of its fields.
  ///
  /// In en, this message translates to:
  /// **'This is already closed. What you said wasn\'t added.'**
  String get voiceTooLateTitle;

  /// Notice when a question page is still open, but was changed since the user spoke into one of its fields.
  ///
  /// In en, this message translates to:
  /// **'This page has changed. What you said wasn\'t added.'**
  String get voicePageChangedTitle;

  /// Notice when a To-do is still open, but was changed since the user spoke into its note.
  ///
  /// In en, this message translates to:
  /// **'This To-do has changed. What you said wasn\'t added.'**
  String get voiceTodoChangedTitle;

  /// Notice when the user switched to another computer before the words they spoke into a question page or To-do of the first one were written out.
  ///
  /// In en, this message translates to:
  /// **'This is on another computer now. What you said wasn\'t added.'**
  String get voiceElsewhereTitle;

  /// Button that copies the spoken words the question page can no longer take.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get voiceTooLateCopy;

  /// Notice after a microphone button that records while held was let go too soon to hold any speech.
  ///
  /// In en, this message translates to:
  /// **'Hold the button while you speak.'**
  String get voiceHoldToSpeak;

  /// No description provided for @voiceRecordingLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Recording limit reached (15 minutes)'**
  String get voiceRecordingLimitReached;

  /// No description provided for @questionReplyFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send answer. Please try again.'**
  String get questionReplyFailed;

  /// No description provided for @questionRejectFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to reject question. Please try again.'**
  String get questionRejectFailed;

  /// No description provided for @permissionReplyFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send permission response. Please try again.'**
  String get permissionReplyFailed;

  /// Notice after an answer to a permission request that the agent had stopped waiting for.
  ///
  /// In en, this message translates to:
  /// **'Too late: nobody answered in time, so this step wasn\'t run'**
  String get permissionReplyTooLate;

  /// Notice after an answer to a permission request that had already ended, when the agent does not say whether someone refused it elsewhere or nobody answered.
  ///
  /// In en, this message translates to:
  /// **'Too late: refused or not answered in time, so this step wasn\'t run'**
  String get permissionReplyTooLateOrRefused;

  /// No description provided for @needsYouAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get needsYouAnswer;

  /// No description provided for @needsYouReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get needsYouReview;

  /// No description provided for @permissionBannerSingle.
  ///
  /// In en, this message translates to:
  /// **'1 pending permission request'**
  String get permissionBannerSingle;

  /// No description provided for @permissionBannerMultiple.
  ///
  /// In en, this message translates to:
  /// **'{count} pending permission requests'**
  String permissionBannerMultiple(int count);

  /// No description provided for @renameSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get renameSave;

  /// No description provided for @sessionDetailArchivedNotice.
  ///
  /// In en, this message translates to:
  /// **'This session is archived and read-only.'**
  String get sessionDetailArchivedNotice;

  /// No description provided for @sessionDetailCannotContinueTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t continue this session'**
  String get sessionDetailCannotContinueTitle;

  /// No description provided for @sessionDetailHarnessFallbackName.
  ///
  /// In en, this message translates to:
  /// **'This harness'**
  String get sessionDetailHarnessFallbackName;

  /// No description provided for @sessionDetailHarnessDisabledReason.
  ///
  /// In en, this message translates to:
  /// **'{harnessName} is disabled.'**
  String sessionDetailHarnessDisabledReason(String harnessName);

  /// No description provided for @sessionDetailHarnessAuthenticationReason.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {harnessName} to continue.'**
  String sessionDetailHarnessAuthenticationReason(String harnessName);

  /// No description provided for @sessionDetailHarnessInstallingReason.
  ///
  /// In en, this message translates to:
  /// **'{harnessName} is installing…'**
  String sessionDetailHarnessInstallingReason(String harnessName);

  /// No description provided for @sessionDetailHarnessRuntimeMissingReason.
  ///
  /// In en, this message translates to:
  /// **'{harnessName} is not installed or cannot be used.'**
  String sessionDetailHarnessRuntimeMissingReason(String harnessName);

  /// No description provided for @sessionDetailHarnessUnavailableReason.
  ///
  /// In en, this message translates to:
  /// **'{harnessName} is unavailable.'**
  String sessionDetailHarnessUnavailableReason(String harnessName);

  /// No description provided for @sessionDetailHarnessStoppingReason.
  ///
  /// In en, this message translates to:
  /// **'{harnessName} is stopping.'**
  String sessionDetailHarnessStoppingReason(String harnessName);

  /// No description provided for @sessionDetailHarnessNotInspectedReason.
  ///
  /// In en, this message translates to:
  /// **'Checking {harnessName}…'**
  String sessionDetailHarnessNotInspectedReason(String harnessName);

  /// No description provided for @sessionDetailHarnessUnknownReason.
  ///
  /// In en, this message translates to:
  /// **'{harnessName} reported an unknown status.'**
  String sessionDetailHarnessUnknownReason(String harnessName);

  /// No description provided for @sessionDetailHarnessMissingReason.
  ///
  /// In en, this message translates to:
  /// **'This session’s harness is not available on the connected bridge.'**
  String get sessionDetailHarnessMissingReason;

  /// No description provided for @sessionDetailHarnessCheckFailedReason.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check whether this session’s harness is available.'**
  String get sessionDetailHarnessCheckFailedReason;

  /// No description provided for @sessionDetailContentLoadFailedReason.
  ///
  /// In en, this message translates to:
  /// **'The harness is available, but chat content or options could not be loaded. Reopen the chat to try again.'**
  String get sessionDetailContentLoadFailedReason;

  /// No description provided for @sessionDetailHarnessCheckingReason.
  ///
  /// In en, this message translates to:
  /// **'Checking whether this session’s harness is available…'**
  String get sessionDetailHarnessCheckingReason;

  /// No description provided for @sessionDetailHarnessHistoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Chat history for this session still needs the harness. Enable it to load the transcript.'**
  String get sessionDetailHarnessHistoryUnavailable;

  /// No description provided for @sessionDetailHarnessRefreshWarning.
  ///
  /// In en, this message translates to:
  /// **'Harness status could not be refreshed. The last known status is shown.'**
  String get sessionDetailHarnessRefreshWarning;

  /// No description provided for @sessionDetailOpenHarnessSettings.
  ///
  /// In en, this message translates to:
  /// **'Open harness settings'**
  String get sessionDetailOpenHarnessSettings;

  /// No description provided for @diffPermissionRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow this action?'**
  String get diffPermissionRequestTitle;

  /// Quiet action in the permission dialog that opens the Always approve confirmation
  ///
  /// In en, this message translates to:
  /// **'Always approve…'**
  String get diffPermissionAlwaysAllowEllipsis;

  /// Returns from the Always approve confirmation to the permission dialog
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get diffPermissionAlwaysBack;

  /// Title of the desktop home when this computer's bridge is not running
  ///
  /// In en, this message translates to:
  /// **'Bridge stopped'**
  String get desktopBridgeStoppedTitle;

  /// Small button in the desktop settings' update row
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get desktopUpdatesCheckNow;

  /// Title of the Always approve confirmation step
  ///
  /// In en, this message translates to:
  /// **'Always approve this kind of request?'**
  String get diffPermissionAlwaysTitle;

  /// Explains what confirming Always approve does
  ///
  /// In en, this message translates to:
  /// **'Future matching requests will run without asking.'**
  String get diffPermissionAlwaysConsequence;

  /// Under a desktop permission request's actions. Scope varies by harness, so it must not name one.
  ///
  /// In en, this message translates to:
  /// **'What counts as matching depends on the harness. You can change it in the harness\'s own settings.'**
  String get diffPermissionAlwaysHint;

  /// Under a desktop permission request's actions, when the harness asking is known. {harness} is its display name.
  ///
  /// In en, this message translates to:
  /// **'What counts as matching depends on {harness}. You can change it in {harness}\'s settings.'**
  String diffPermissionAlwaysHintNamed(String harness);

  /// Like diffPermissionAlwaysHintNamed, for a harness where how long Always approve lasts depends on the request.
  ///
  /// In en, this message translates to:
  /// **'What counts as matching depends on {harness}.'**
  String diffPermissionAlwaysHintMatching(String harness);

  /// Like diffPermissionAlwaysHintNamed, for a harness whose Always approve lasts only for this chat.
  ///
  /// In en, this message translates to:
  /// **'What counts as matching depends on {harness}. It lasts for this chat.'**
  String diffPermissionAlwaysHintThisChat(String harness);

  /// No description provided for @diffPermissionReject.
  ///
  /// In en, this message translates to:
  /// **'Don’t allow'**
  String get diffPermissionReject;

  /// No description provided for @diffPermissionOnce.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get diffPermissionOnce;

  /// No description provided for @diffPermissionAlwaysAllow.
  ///
  /// In en, this message translates to:
  /// **'Always approve'**
  String get diffPermissionAlwaysAllow;

  /// No description provided for @newSessionLoadingMessage1.
  ///
  /// In en, this message translates to:
  /// **'Getting everything ready…'**
  String get newSessionLoadingMessage1;

  /// No description provided for @newSessionLoadingMessage2.
  ///
  /// In en, this message translates to:
  /// **'Connecting the pieces…'**
  String get newSessionLoadingMessage2;

  /// No description provided for @newSessionLoadingMessage3.
  ///
  /// In en, this message translates to:
  /// **'Almost ready…'**
  String get newSessionLoadingMessage3;

  /// No description provided for @newSessionCreationDuplicateWarning.
  ///
  /// In en, this message translates to:
  /// **'Sesori couldn\'t confirm whether a session was created. It may still appear in the session list, and sending again may create a duplicate.'**
  String get newSessionCreationDuplicateWarning;

  /// Alert title when creating new sessions fails after the user left their composers; their launching rows are gone from the lists. projects lists the projects' names.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Couldn\'t create your new session in {projects}} other{Couldn\'t create {count} new sessions in {projects}}}'**
  String newSessionFailedAfterLeaving(int count, String projects);

  /// Alert title when creating new sessions fails after the user left their composers and a project's name is unknown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Couldn\'t create your new session} other{Couldn\'t create {count} new sessions}}'**
  String newSessionFailedAfterLeavingUnnamed(int count);

  /// No description provided for @commandSourceCommand.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get commandSourceCommand;

  /// No description provided for @commandSourceMcp.
  ///
  /// In en, this message translates to:
  /// **'MCP'**
  String get commandSourceMcp;

  /// No description provided for @commandSourceSkill.
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get commandSourceSkill;

  /// No description provided for @commandSourceCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get commandSourceCustom;

  /// Body of the transcript card for a command, skill or MCP prompt the user ran; name is the command's name without the slash.
  ///
  /// In en, this message translates to:
  /// **'You ran /{name}'**
  String invocationCardRan(String name);

  /// Screen reader label for the transcript card of a command, skill or MCP prompt the user ran.
  ///
  /// In en, this message translates to:
  /// **'{source, select, command{You ran command {name}} skill{You ran skill {name}} mcp{You ran MCP prompt {name}} other{You ran {name}}}'**
  String invocationCardSemantics(String source, String name);

  /// No description provided for @timestampJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get timestampJustNow;

  /// No description provided for @timestampMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m ago'**
  String timestampMinutesAgo(int minutes);

  /// No description provided for @timestampHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours}h ago'**
  String timestampHoursAgo(int hours);

  /// No description provided for @timestampDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days}d ago'**
  String timestampDaysAgo(int days);

  /// Shortest form of 'just now', for the few characters a session row's trailing slot can hold.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get timestampCompactNow;

  /// Shortest form of '{minutes}m ago', for the few characters a session row's trailing slot can hold.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String timestampCompactMinutes(int minutes);

  /// Shortest form of '{hours}h ago', for the few characters a session row's trailing slot can hold.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String timestampCompactHours(int hours);

  /// Shortest form of '{days}d ago', for the few characters a session row's trailing slot can hold.
  ///
  /// In en, this message translates to:
  /// **'{days}d'**
  String timestampCompactDays(int days);

  /// No description provided for @sessionDetailModelFallback.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get sessionDetailModelFallback;

  /// No description provided for @sessionDetailAgentFallback.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get sessionDetailAgentFallback;

  /// No description provided for @sessionDetailRetryLabel.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sessionDetailRetryLabel;

  /// Quiet transcript row marking where the coding agent summarized its earlier conversation to free context space.
  ///
  /// In en, this message translates to:
  /// **'Context compacted'**
  String get sessionDetailContextCompacted;

  /// Title of the modal showing the summary the coding agent carried forward when it compacted its context.
  ///
  /// In en, this message translates to:
  /// **'Compaction summary'**
  String get sessionDetailCompactionSummaryTitle;

  /// Live transcript row while the coding agent summarizes its earlier conversation to free context space. An elapsed time may follow, e.g. 'Compacting context · 1m 42s'.
  ///
  /// In en, this message translates to:
  /// **'Compacting context'**
  String get sessionDetailCompactingContext;

  /// Quiet transcript note when the coding agent could not summarize its earlier conversation. A known reason may follow, e.g. 'Compaction failed · already compacted'.
  ///
  /// In en, this message translates to:
  /// **'Compaction failed'**
  String get sessionDetailCompactionFailed;

  /// Reason after 'Compaction failed' when the conversation is still too short to summarize, e.g. 'Compaction failed · nothing to compact yet'. Lowercase because it follows a separator.
  ///
  /// In en, this message translates to:
  /// **'nothing to compact yet'**
  String get sessionDetailCompactionNothingToCompact;

  /// Reason after 'Compaction failed' when nothing has happened since the last compaction, e.g. 'Compaction failed · already compacted'. Lowercase because it follows a separator.
  ///
  /// In en, this message translates to:
  /// **'already compacted'**
  String get sessionDetailCompactionAlreadyCompacted;

  /// Quiet line that ends an agent turn the user stopped with the Stop button. Not an error.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get sessionDetailTurnStopped;

  /// Reason after 'Stopped' on the quiet line that ends an agent turn because the user did not allow a step the agent asked permission for, e.g. 'Stopped · You didn't allow this step'. Not an error.
  ///
  /// In en, this message translates to:
  /// **'You didn\'t allow this step'**
  String get sessionDetailTurnPermissionRefused;

  /// Quiet line in a chat: a tool of the agent asked the user to fill in a form, and Sesori declined it without showing it. Its reason follows after ' · '.
  ///
  /// In en, this message translates to:
  /// **'Sesori declined a form'**
  String get sessionDetailFormDeclined;

  /// Reason after 'Sesori declined a form': it asked for a key or password. server is the name of the MCP server that asked, e.g. 'Team Notes'.
  ///
  /// In en, this message translates to:
  /// **'{server} asked for something secret'**
  String sessionDetailFormDeclinedSecret(String server);

  /// Reason after 'Sesori declined a form': it asked for a key or password, and it isn't known which tool asked.
  ///
  /// In en, this message translates to:
  /// **'A tool asked for something secret'**
  String get sessionDetailFormDeclinedSecretUnnamed;

  /// Reason after 'Sesori declined a form': 'It' is Sesori, which can't show this kind of form. server is the name of the MCP server that asked, e.g. 'Team Notes'.
  ///
  /// In en, this message translates to:
  /// **'It can\'t show what {server} asked for'**
  String sessionDetailFormDeclinedUnsupported(String server);

  /// Reason after 'Sesori declined a form': 'It' is Sesori, which can't show this kind of form, and it isn't known which tool asked.
  ///
  /// In en, this message translates to:
  /// **'It can\'t show what a tool asked for'**
  String get sessionDetailFormDeclinedUnsupportedUnnamed;

  /// Quiet line that ends an agent turn cut off because the Sesori bridge stopped (crashed or was restarted) during it. Not an error. Its reason follows after ' · ', e.g. 'Interrupted · Sesori's bridge stopped during this turn'.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get sessionDetailTurnInterrupted;

  /// Reason after 'Interrupted' on the line that ends a turn the Sesori bridge stopped during, e.g. 'Interrupted · Sesori's bridge stopped during this turn'.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s bridge stopped during this turn'**
  String get sessionDetailTurnInterruptedReason;

  /// Button under the 'Interrupted' line of a turn the Sesori bridge cut off, and under the error of a turn that failed. Sends the agent a prompt asking it to continue where it left off.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get sessionDetailContinueInterruptedTurn;

  /// Alert shown when the user taps Continue under an interrupted turn while a message edit is open.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel your edit first.'**
  String get sessionDetailContinueEditOpen;

  /// Alert shown when the user taps Continue under an interrupted turn just as the session started working.
  ///
  /// In en, this message translates to:
  /// **'The agent is already working.'**
  String get sessionDetailContinueSessionWorking;

  /// Alert shown when the user taps Continue under an interrupted turn while a message is already being sent, such as after a second tap on Continue.
  ///
  /// In en, this message translates to:
  /// **'Your message is already on its way.'**
  String get sessionDetailContinuePromptPending;

  /// Alert shown when the user taps Continue under an interrupted turn that a later turn has already followed.
  ///
  /// In en, this message translates to:
  /// **'This answer was already continued.'**
  String get sessionDetailContinueAlreadyContinued;

  /// Quiet transcript note when the user or the coding agent stopped a compaction, or when its end was never reported, e.g. 'Compaction stopped · the turn ended first'.
  ///
  /// In en, this message translates to:
  /// **'Compaction stopped'**
  String get sessionDetailCompactionStopped;

  /// Reason after 'Compaction stopped' when the agent's turn ended, or the agent exited, before the compaction finished: 'Compaction stopped · the turn ended first'. Lowercase because it follows a separator.
  ///
  /// In en, this message translates to:
  /// **'the turn ended first'**
  String get sessionDetailCompactionTurnEnded;

  /// Detail after 'Context compacted' saying how much context space the compaction freed, e.g. 'Context compacted · freed 142k tokens'. Starts lowercase because it follows a separator.
  ///
  /// In en, this message translates to:
  /// **'freed {tokens} tokens'**
  String sessionDetailCompactionFreedTokens(String tokens);

  /// Detail after 'Context compacted' when the coding agent compacted on its own rather than on the user's request, e.g. 'Context compacted · auto'. Lowercase because it follows a separator.
  ///
  /// In en, this message translates to:
  /// **'auto'**
  String get sessionDetailCompactionAuto;

  /// First item of the right-click or long-press menu opened on a web link in agent-written text; copies the link's full address.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get chatLinkCopyLink;

  /// First item of the right-click or long-press menu opened on a file link in agent-written text; copies the file's path.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get chatLinkCopyPath;

  /// Item of the right-click menu opened on a file link in agent-written text, after Copy path; selects the file in the Mac's Finder without opening it.
  ///
  /// In en, this message translates to:
  /// **'Reveal in Finder'**
  String get chatLinkRevealMacOS;

  /// Item of the right-click menu opened on a file link in agent-written text, after Copy path; selects the file in Windows' File Explorer without opening it.
  ///
  /// In en, this message translates to:
  /// **'Show in File Explorer'**
  String get chatLinkRevealWindows;

  /// Item of the right-click menu opened on a file link in agent-written text, after Copy path; selects the file in the Linux desktop's file manager without opening it.
  ///
  /// In en, this message translates to:
  /// **'Show in file manager'**
  String get chatLinkRevealLinux;

  /// Alert after Reveal in Finder, or its Windows or Linux counterpart, did not work on a file that exists.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t show this file'**
  String get chatLinkRevealFailed;

  /// No description provided for @sessionDetailCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get sessionDetailCopy;

  /// Item of a transcript message's long-press or right-click menu, in place of Copy, while some of the message's text is selected: it copies only that selection.
  ///
  /// In en, this message translates to:
  /// **'Copy selected text'**
  String get sessionDetailCopySelectedText;

  /// Item of a transcript message's long-press or right-click menu that closes the menu and selects the message's text, with handles to narrow the selection.
  ///
  /// In en, this message translates to:
  /// **'Select text'**
  String get sessionDetailSelectText;

  /// Item of a user message's long-press or right-click menu that puts the message back into the composer to change and resend it.
  ///
  /// In en, this message translates to:
  /// **'Edit and resend'**
  String get sessionDetailEditAndResend;

  /// Label of the composer's send button while it holds an edit of an earlier message.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get sessionDetailEditResend;

  /// Title of the banner over the composer while it holds an edit of an earlier message.
  ///
  /// In en, this message translates to:
  /// **'Editing your message'**
  String get sessionDetailEditBannerTitle;

  /// Title of the edit banner while the session stops so the edit can be resent.
  ///
  /// In en, this message translates to:
  /// **'Stopping the session…'**
  String get sessionDetailEditBannerStopping;

  /// Title of the edit banner while the edit awaits the computer.
  ///
  /// In en, this message translates to:
  /// **'Resending…'**
  String get sessionDetailEditBannerSending;

  /// Explains under the edit banner's title that resending removes the edited message and the later conversation, but does not undo changes to files.
  ///
  /// In en, this message translates to:
  /// **'Resend replaces it and everything after it. Files stay as they are.'**
  String get sessionDetailEditBannerBody;

  /// Button of the edit banner that ends the edit without sending it and gives the composer back what it held.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sessionDetailEditCancel;

  /// Button that closes the explanation of why a message cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get sessionDetailEditUnavailableOk;

  /// Title of the explanation shown when Edit and resend is tapped on a message sent while the agent was working.
  ///
  /// In en, this message translates to:
  /// **'This message can\'t be edited'**
  String get sessionDetailEditMidTurnTitle;

  /// Explains why a message sent mid-turn cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'It was sent while the agent was working, so it joined that turn. Edit the message that started the turn instead.'**
  String get sessionDetailEditMidTurnBody;

  /// Quiet line above the oldest message of a session forked from another one; tapping it goes back to that session.
  ///
  /// In en, this message translates to:
  /// **'Forked from {title}'**
  String transcriptForkedFrom(String title);

  /// Quiet line above the oldest message of a session forked from a session that had no title.
  ///
  /// In en, this message translates to:
  /// **'Forked from an untitled session'**
  String get transcriptForkedFromUntitled;

  /// Title of the explanation shown when Edit and resend is tapped on a command, skill or MCP prompt.
  ///
  /// In en, this message translates to:
  /// **'Commands can\'t be edited'**
  String get sessionDetailEditCommandTitle;

  /// Explains why a command, skill or MCP prompt turn cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'An edit resends text and attachments only, so it can\'t run a command, skill or MCP prompt again. Run it again from the composer instead.'**
  String get sessionDetailEditCommandBody;

  /// Title of the dialog shown when an edit is resent while the session runs a turn.
  ///
  /// In en, this message translates to:
  /// **'The agent is still working'**
  String get sessionDetailEditBusyTitle;

  /// Body of the dialog shown when an edit is resent while the session runs a turn.
  ///
  /// In en, this message translates to:
  /// **'Resending replaces this conversation from the edited message on, so the session has to stop first.'**
  String get sessionDetailEditBusyBody;

  /// Button that stops the running turn and then resends the edit.
  ///
  /// In en, this message translates to:
  /// **'Stop and resend'**
  String get sessionDetailEditStopAndResend;

  /// Title of the alert shown when the computer refused an edit; nothing changed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t edit this message'**
  String get sessionDetailEditRefused;

  /// Alert body for a refused edit when the agent gave no reason.
  ///
  /// In en, this message translates to:
  /// **'The session didn\'t accept the edit. Nothing changed.'**
  String get sessionDetailEditRefusedBody;

  /// Note shown when the user taps or types in the composer, or taps Continue under an interrupted turn, while an edited message is stopping the session or being sent.
  ///
  /// In en, this message translates to:
  /// **'Your edit is on its way. You can type again in a moment.'**
  String get sessionDetailEditSendingLock;

  /// Alert shown when an edit named a model or agent the session no longer offers; the options were refreshed.
  ///
  /// In en, this message translates to:
  /// **'The available models or agents changed. Check your selection and resend.'**
  String get sessionDetailEditOptionsChanged;

  /// Alert shown when Stop and resend could not stop the session.
  ///
  /// In en, this message translates to:
  /// **'The session didn\'t stop, so the edit wasn\'t sent.'**
  String get sessionDetailEditStopFailed;

  /// Alert shown when the computer's answer to an edit never arrived, so it may or may not have gone through.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm the edit. Resend to try again; it won\'t apply twice.'**
  String get sessionDetailEditFailed;

  /// Line counting attachments that are gone and have to be added again: in the edit banner, those the computer could no longer provide; over the message box, those of waiting messages moved into it; on a waiting or failed message, those lost when the app closed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attachment couldn\'t be brought back} other{{count} attachments couldn\'t be brought back}}'**
  String sessionDetailEditBannerLeftOut(int count);

  /// Confirmation shown after Copy in a transcript message's menu copied the message, or the text selected in it.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get sessionDetailMessageCopied;

  /// Headline line of the onboarding 'Why is this needed?' sheet, explaining that the user's AI agents run on their own computer. The AI model itself may be a cloud service; do not translate this as the model running locally.
  ///
  /// In en, this message translates to:
  /// **'Your AI agents run on your computer.'**
  String get projectsOnboardingWhyLede;

  /// Supporting line under the 'Why is this needed?' headline, explaining the Bridge's role.
  ///
  /// In en, this message translates to:
  /// **'The Bridge securely connects them to Sesori on your phone. It comes with Sesori Desktop, or you can install it from the terminal.'**
  String get projectsOnboardingWhyBody;

  /// Title of the 'secure access' reassurance row in the 'Why is this needed?' sheet.
  ///
  /// In en, this message translates to:
  /// **'Secure access'**
  String get projectsOnboardingWhySecureTitle;

  /// Subtitle of the 'secure access' reassurance row.
  ///
  /// In en, this message translates to:
  /// **'Your chats are end-to-end encrypted.'**
  String get projectsOnboardingWhySecureSubtitle;

  /// Title of the 'connect from anywhere' reassurance row in the 'Why is this needed?' sheet.
  ///
  /// In en, this message translates to:
  /// **'Connect from anywhere'**
  String get projectsOnboardingWhyAnywhereTitle;

  /// Subtitle of the 'connect from anywhere' reassurance row.
  ///
  /// In en, this message translates to:
  /// **'No shared Wi-Fi required.'**
  String get projectsOnboardingWhyAnywhereSubtitle;

  /// Title of the 'get notified' reassurance row in the 'Why is this needed?' sheet.
  ///
  /// In en, this message translates to:
  /// **'Get notified'**
  String get projectsOnboardingWhyNotifiedTitle;

  /// Subtitle of the 'get notified' reassurance row.
  ///
  /// In en, this message translates to:
  /// **'Know when an agent needs you.'**
  String get projectsOnboardingWhyNotifiedSubtitle;

  /// Section header above the FAQ list in the 'Why is this needed?' sheet.
  ///
  /// In en, this message translates to:
  /// **'FAQs'**
  String get projectsOnboardingWhyFaqHeader;

  /// FAQ question about why the phone cannot reach the computer without the Bridge.
  ///
  /// In en, this message translates to:
  /// **'Why can\'t the app connect directly?'**
  String get projectsOnboardingWhyFaqDirectQuestion;

  /// Answer to the 'connect directly' FAQ question: Sesori and its agents run on the user's computer, and the Bridge links the phone to them.
  ///
  /// In en, this message translates to:
  /// **'Sesori and its agents run on your computer, not our servers. The Bridge is the secure link that lets your phone reach them from anywhere.'**
  String get projectsOnboardingWhyFaqDirectAnswer;

  /// FAQ question about whether the user's computer must stay on for their agents to keep working.
  ///
  /// In en, this message translates to:
  /// **'Does my computer stay on?'**
  String get projectsOnboardingWhyFaqPcOnQuestion;

  /// Answer to the 'does my computer stay on' FAQ question.
  ///
  /// In en, this message translates to:
  /// **'Your computer needs to be on and running Sesori for your agents to keep working. You can start or stop it whenever you like.'**
  String get projectsOnboardingWhyFaqPcOnAnswer;

  /// FAQ question about whether Sesori's servers can read the user's chats.
  ///
  /// In en, this message translates to:
  /// **'Can Sesori\'s servers read my chats?'**
  String get projectsOnboardingWhyFaqReadQuestion;

  /// Answer to the 'can Sesori's servers read my chats' FAQ question. Keep the distinctions: the relay cannot read chats, notification previews pass through Sesori's push service and Apple or Google, and the AI providers the user chooses process what agents send them. The last sentence is locked 2.0 privacy wording: don't reword it.
  ///
  /// In en, this message translates to:
  /// **'Your chats between phone and computer are end-to-end encrypted: the relay only passes along sealed data it can\'t read. Notifications show a short preview, which passes through our push service and Apple or Google. The AI providers you choose process what your agents send them.'**
  String get projectsOnboardingWhyFaqReadAnswer;

  /// FAQ question about whether Sesori collects or stores the user's session histories.
  ///
  /// In en, this message translates to:
  /// **'Does Sesori keep my session histories?'**
  String get projectsOnboardingWhyFaqHistoryQuestion;

  /// Answer to the session-history FAQ question. The first two sentences are locked 2.0 privacy wording: don't reword them. Never imply that nothing leaves the user's computer.
  ///
  /// In en, this message translates to:
  /// **'Sesori doesn\'t collect or store your session histories. The AI providers you choose process what your agents send them. Our privacy policy lists who processes what.'**
  String get projectsOnboardingWhyFaqHistoryAnswer;

  /// No description provided for @harnessManagementRefreshSetupDescription.
  ///
  /// In en, this message translates to:
  /// **'Recheck installation, sign-in and runtime status.'**
  String get harnessManagementRefreshSetupDescription;

  /// No description provided for @harnessManagementRestartDescription.
  ///
  /// In en, this message translates to:
  /// **'Restart {name}. Active sessions need your confirmation.'**
  String harnessManagementRestartDescription(String name);

  /// No description provided for @harnessManagementIdleTimeoutDescription.
  ///
  /// In en, this message translates to:
  /// **'Stop this harness after the selected time without an active session.'**
  String get harnessManagementIdleTimeoutDescription;

  /// No description provided for @harnessesNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get harnessesNeedsAttention;

  /// No description provided for @harnessesNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get harnessesNotInstalled;

  /// No description provided for @harnessesStatusSetupSection.
  ///
  /// In en, this message translates to:
  /// **'Status & setup'**
  String get harnessesStatusSetupSection;

  /// No description provided for @harnessesActionsSection.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get harnessesActionsSection;

  /// No description provided for @harnessesAutomationSection.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get harnessesAutomationSection;

  /// No description provided for @harnessesStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get harnessesStatusLabel;

  /// No description provided for @harnessesVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get harnessesVersionLabel;

  /// Under the version on a harness's page when the user's own copy is older than the version Sesori knows.
  ///
  /// In en, this message translates to:
  /// **'{version} is available.\nUpdate it the way you installed it.'**
  String harnessesNewerVersion(String version);

  /// No description provided for @harnessesInstallingStatus.
  ///
  /// In en, this message translates to:
  /// **'Installing'**
  String get harnessesInstallingStatus;

  /// No description provided for @harnessesInstallTitle.
  ///
  /// In en, this message translates to:
  /// **'Install {name}'**
  String harnessesInstallTitle(String name);

  /// No description provided for @harnessesInstallingTitle.
  ///
  /// In en, this message translates to:
  /// **'Installing {name}'**
  String harnessesInstallingTitle(String name);

  /// No description provided for @harnessesInstallDescription.
  ///
  /// In en, this message translates to:
  /// **'Install this harness on your connected computer to use it in Sesori.'**
  String get harnessesInstallDescription;

  /// No description provided for @harnessesRestartInstallation.
  ///
  /// In en, this message translates to:
  /// **'Restart installation'**
  String get harnessesRestartInstallation;

  /// No description provided for @harnessesInstallationFailed.
  ///
  /// In en, this message translates to:
  /// **'Installation failed'**
  String get harnessesInstallationFailed;

  /// No description provided for @harnessesInstallationFailedDescription.
  ///
  /// In en, this message translates to:
  /// **'Start the installation again when you’re ready.'**
  String get harnessesInstallationFailedDescription;

  /// No description provided for @harnessesEnabledLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} enabled'**
  String harnessesEnabledLabel(String name);

  /// No description provided for @harnessesUpdatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Updating {name}'**
  String harnessesUpdatingLabel(String name);

  /// No description provided for @harnessesForceRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart {name}?'**
  String harnessesForceRestartTitle(String name);

  /// No description provided for @harnessesForceRestartDescription.
  ///
  /// In en, this message translates to:
  /// **'{name} may be active in a session. Force restarting can interrupt active work.'**
  String harnessesForceRestartDescription(String name);

  /// No description provided for @harnessesForceRestartAction.
  ///
  /// In en, this message translates to:
  /// **'Force restart'**
  String get harnessesForceRestartAction;

  /// No description provided for @harnessesStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to use'**
  String get harnessesStatusReady;

  /// No description provided for @harnessesStatusWorking.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get harnessesStatusWorking;

  /// Date heading shared by regular and archived session lists.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get archivedSessionsToday;

  /// Date heading shared by regular and archived session lists.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get archivedSessionsYesterday;

  /// Date heading shared by regular and archived session lists.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get archivedSessionsThisWeek;

  /// Date heading shared by regular and archived session lists.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get archivedSessionsLastWeek;

  /// Date heading shared by regular and archived session lists.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get archivedSessionsThisMonth;

  /// No description provided for @sessionAutoContinuationMenu.
  ///
  /// In en, this message translates to:
  /// **'Auto continuation'**
  String get sessionAutoContinuationMenu;

  /// No description provided for @sessionAutoContinuationAfterQuotaResets.
  ///
  /// In en, this message translates to:
  /// **'After quota resets'**
  String get sessionAutoContinuationAfterQuotaResets;

  /// No description provided for @sessionAutoContinuationEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable auto continuation'**
  String get sessionAutoContinuationEnable;

  /// No description provided for @sessionAutoContinuationDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get sessionAutoContinuationDisable;

  /// No description provided for @sessionAutoContinuationOn.
  ///
  /// In en, this message translates to:
  /// **'Auto continuation on'**
  String get sessionAutoContinuationOn;

  /// Label of the quiet chip beside the session's model picker while auto continuation is enabled and nothing is due. Tapping it offers Disable.
  ///
  /// In en, this message translates to:
  /// **'Auto-continue'**
  String get sessionAutoContinuationChip;

  /// No description provided for @sessionAutoContinuationQuotaReached.
  ///
  /// In en, this message translates to:
  /// **'Quota reached'**
  String get sessionAutoContinuationQuotaReached;

  /// No description provided for @sessionAutoContinuationOlderBridge.
  ///
  /// In en, this message translates to:
  /// **'Update your bridge to use auto continuation.'**
  String get sessionAutoContinuationOlderBridge;

  /// No description provided for @sessionAutoContinuationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Auto continuation is unavailable for this harness or provider.'**
  String get sessionAutoContinuationUnavailable;

  /// No description provided for @sessionAutoContinuationOffer.
  ///
  /// In en, this message translates to:
  /// **'Continue at {time} and two minutes after each later quota reset. Keep your bridge running.'**
  String sessionAutoContinuationOffer(String time);

  /// No description provided for @sessionAutoContinuationScheduled.
  ///
  /// In en, this message translates to:
  /// **'Continues at {time}. Keep your bridge running.'**
  String sessionAutoContinuationScheduled(String time);

  /// Quota card in Sesori's chat while the computer's auto-continue switch is off. Provisional copy.
  ///
  /// In en, this message translates to:
  /// **'Resets at {time}. Turn on Continue after usage limits reset in Settings › Check-ins to continue by itself.'**
  String sessionAutoContinuationOffInSettings(String time);

  /// No description provided for @sessionAutoContinuationResetUnknown.
  ///
  /// In en, this message translates to:
  /// **'Reset time unavailable. Auto continuation cannot be scheduled.'**
  String get sessionAutoContinuationResetUnknown;

  /// No description provided for @sessionAutoContinuationPausedWork.
  ///
  /// In en, this message translates to:
  /// **'Paused while this session has active or queued work. Checks resume automatically.'**
  String get sessionAutoContinuationPausedWork;

  /// No description provided for @sessionAutoContinuationPausedInput.
  ///
  /// In en, this message translates to:
  /// **'Paused until you answer the pending question or permission request.'**
  String get sessionAutoContinuationPausedInput;

  /// No description provided for @sessionAutoContinuationPausedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Paused while the harness is unavailable. Checks resume automatically.'**
  String get sessionAutoContinuationPausedUnavailable;

  /// No description provided for @sessionAutoContinuationPausedUnknown.
  ///
  /// In en, this message translates to:
  /// **'Paused because the session could not be checked. Checks resume automatically.'**
  String get sessionAutoContinuationPausedUnknown;

  /// No description provided for @sessionAutoContinuationUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The last attempt could not be confirmed. It will not be sent again automatically.'**
  String get sessionAutoContinuationUnconfirmed;

  /// No description provided for @sessionAutoContinuationSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Continuation sent at {time}. Enabled for future quota resets.'**
  String sessionAutoContinuationSubmitted(String time);

  /// No description provided for @sessionAutoContinuationFailed.
  ///
  /// In en, this message translates to:
  /// **'The continuation could not be sent. This attempt will not be retried automatically.'**
  String get sessionAutoContinuationFailed;

  /// No description provided for @sessionAutoContinuationStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status unavailable. A scheduled time cannot be confirmed.'**
  String get sessionAutoContinuationStatusUnknown;

  /// No description provided for @sessionAutoContinuationUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm the change. Reconnect and check auto continuation before trying again.'**
  String get sessionAutoContinuationUpdateFailed;

  /// Label of the clock chip beside the session's model picker while agents have set wake-ups for the session: when the next one fires. The time is local, with the date only when it is not today. Tapping it lists the wake-ups.
  ///
  /// In en, this message translates to:
  /// **'Wakes {time}'**
  String sessionWakeUpChip(String time);

  /// Heading of the menu listing the wake-ups agents set for the session.
  ///
  /// In en, this message translates to:
  /// **'Wake-ups'**
  String get sessionWakeUpsTitle;

  /// Button on one wake-up in the session's wake-up menu; it stops the wake-up, repeating ones included.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sessionWakeUpCancel;

  /// Screen-reader wording for the repeat mark on a wake-up that fires again until it is cancelled.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get sessionWakeUpRepeats;

  /// Screen-reader wording for the terminal mark on a wake-up that runs a shell command when it fires.
  ///
  /// In en, this message translates to:
  /// **'Runs a command'**
  String get sessionWakeUpRunsCommand;

  /// No description provided for @sessionWakeUpCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel the wake-up. It may still run. Reconnect and try again.'**
  String get sessionWakeUpCancelFailed;

  /// No description provided for @sessionPullRequestWatchStopFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not stop watching the pull request. Reconnect and try again.'**
  String get sessionPullRequestWatchStopFailed;

  /// Status of a watched pull request that is ready with auto-merge off, so the user merges it; also the heading of those pull requests. The only status that needs the user.
  ///
  /// In en, this message translates to:
  /// **'To merge'**
  String get pullRequestWatchStageToMerge;

  /// Status of a watched pull request with failing CI, a merge conflict or unanswered review comments, which the agent handles; also the heading of those pull requests.
  ///
  /// In en, this message translates to:
  /// **'Agent on it'**
  String get pullRequestWatchStageAgentOnIt;

  /// Status of a watched pull request waiting on CI or review.
  ///
  /// In en, this message translates to:
  /// **'Waiting for checks or review'**
  String get pullRequestWatchStageWaiting;

  /// Status of a watched pull request waiting on CI or review, with auto-merge on.
  ///
  /// In en, this message translates to:
  /// **'Waiting for checks or review, then merges automatically'**
  String get pullRequestWatchStageWaitingThenMerges;

  /// Status of a watched pull request that is ready, which auto-merge will merge; also the heading of those pull requests.
  ///
  /// In en, this message translates to:
  /// **'Merges automatically'**
  String get pullRequestWatchStageMergesAutomatically;

  /// Status of a watched pull request that has merged; also the heading of those pull requests, which outside a session holds only those merged today.
  ///
  /// In en, this message translates to:
  /// **'Merged'**
  String get pullRequestWatchStageMerged;

  /// Why the agent is on a watched pull request: a check failed. Starts the list of reasons after Agent on it.
  ///
  /// In en, this message translates to:
  /// **'CI failing'**
  String get pullRequestWatchNeedCiFailing;

  /// Why the agent is on a watched pull request: it conflicts with its base. Starts the list of reasons after Agent on it.
  ///
  /// In en, this message translates to:
  /// **'Merge conflict'**
  String get pullRequestWatchNeedConflict;

  /// Why the agent is on a watched pull request: review feedback has no Sesori reply yet. Starts the list of reasons after Agent on it.
  ///
  /// In en, this message translates to:
  /// **'Review comments the agent hasn\'t answered'**
  String get pullRequestWatchNeedNewReviewComments;

  /// The CI failing reason after another one in the list of reasons after Agent on it.
  ///
  /// In en, this message translates to:
  /// **'CI failing'**
  String get pullRequestWatchNeedCiFailingInList;

  /// The merge conflict reason after another one in the list of reasons after Agent on it.
  ///
  /// In en, this message translates to:
  /// **'merge conflict'**
  String get pullRequestWatchNeedConflictInList;

  /// The unanswered review comments reason after another one in the list of reasons after Agent on it.
  ///
  /// In en, this message translates to:
  /// **'review comments the agent hasn\'t answered'**
  String get pullRequestWatchNeedNewReviewCommentsInList;

  /// Switch in a watched pull request's detail card: when on, the bridge merges it once it is ready.
  ///
  /// In en, this message translates to:
  /// **'Auto-merge'**
  String get pullRequestWatchAutoMergeSwitch;

  /// Subtitle under the Auto-merge switch in a watched pull request's detail card.
  ///
  /// In en, this message translates to:
  /// **'Merge once checks and reviews pass'**
  String get pullRequestWatchAutoMergeDescription;

  /// Row in a watched pull request's detail card that opens the pull request in the browser.
  ///
  /// In en, this message translates to:
  /// **'Open on GitHub'**
  String get pullRequestWatchOpenOnGitHub;

  /// Explains the CI failing reason in a watched pull request's detail card.
  ///
  /// In en, this message translates to:
  /// **'A check failed on the latest push.'**
  String get pullRequestWatchNeedCiFailingDetail;

  /// Explains the merge conflict reason in a watched pull request's detail card.
  ///
  /// In en, this message translates to:
  /// **'The branch conflicts with its base. The agent resolves it on its next turn.'**
  String get pullRequestWatchNeedConflictDetail;

  /// Explains the unanswered review comments reason in a watched pull request's detail card.
  ///
  /// In en, this message translates to:
  /// **'Comments without a Sesori reply yet. The agent answers them on its next turn.'**
  String get pullRequestWatchNeedNewReviewCommentsDetail;

  /// No description provided for @pullRequestWatchAutoMergeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change auto-merge. Reconnect and try again.'**
  String get pullRequestWatchAutoMergeFailed;

  /// Alert title after turning Auto-merge on for a ready pull request: the merge failed, so the switch went back off.
  ///
  /// In en, this message translates to:
  /// **'Could not merge the pull request'**
  String get pullRequestWatchMergeFailed;

  /// Alert message when GitHub refused the merge without saying why.
  ///
  /// In en, this message translates to:
  /// **'GitHub did not merge it. Auto-merge stays off.'**
  String get pullRequestWatchMergeRefused;

  /// Alert message when the pull request got new commits since it was marked ready, so it was not merged.
  ///
  /// In en, this message translates to:
  /// **'New commits arrived since it was marked ready. Auto-merge stays off.'**
  String get pullRequestWatchMergeHeadMoved;

  /// Alert message when GitHub gave no clear answer about the merge.
  ///
  /// In en, this message translates to:
  /// **'GitHub did not confirm the merge. Check the pull request on GitHub.'**
  String get pullRequestWatchMergeUnconfirmed;

  /// Alert message when the computer gave a reason for the failed merge that this app version does not know.
  ///
  /// In en, this message translates to:
  /// **'Auto-merge stays off. Check the pull request on GitHub.'**
  String get pullRequestWatchMergeOtherReason;

  /// Destructive row in a watched pull request's detail card: the agent stops watching it.
  ///
  /// In en, this message translates to:
  /// **'Stop watching'**
  String get pullRequestWatchStop;

  /// No description provided for @sessionAutoContinuationAlreadySubmitted.
  ///
  /// In en, this message translates to:
  /// **'Auto continuation disabled. The previous continuation was already sent; future automatic sends are disabled.'**
  String get sessionAutoContinuationAlreadySubmitted;

  /// Action beside any notice that the connected bridge is too old for a feature. Opens the sheet with the update steps.
  ///
  /// In en, this message translates to:
  /// **'How to update'**
  String get bridgeUpdateHowTo;

  /// No description provided for @bridgeUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori Bridge'**
  String get bridgeUpdateTitle;

  /// No description provided for @bridgeUpdateIntro.
  ///
  /// In en, this message translates to:
  /// **'On the computer running the bridge:'**
  String get bridgeUpdateIntro;

  /// No description provided for @bridgeUpdateStepUpdate.
  ///
  /// In en, this message translates to:
  /// **'1. Update the bridge'**
  String get bridgeUpdateStepUpdate;

  /// Ctrl+C is the literal key combination that stops the bridge in its terminal; keep it as is.
  ///
  /// In en, this message translates to:
  /// **'2. Restart it. In its terminal, press Ctrl+C, then run:'**
  String get bridgeUpdateStepRestart;

  /// No description provided for @bridgeUpdateRestartService.
  ///
  /// In en, this message translates to:
  /// **'Running it as a service (launchd, systemd)? Restart the service instead.'**
  String get bridgeUpdateRestartService;

  /// Introduces the installer commands. Bridges older than the update command need a reinstall instead.
  ///
  /// In en, this message translates to:
  /// **'If step 1 fails or the command isn\'t found, reinstall:'**
  String get bridgeUpdateReinstallIntro;

  /// No description provided for @bridgeUpdateMethodMacLinux.
  ///
  /// In en, this message translates to:
  /// **'macOS / Linux'**
  String get bridgeUpdateMethodMacLinux;

  /// No description provided for @bridgeUpdateMethodWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows (PowerShell)'**
  String get bridgeUpdateMethodWindows;

  /// Literal tool name 'npm'; do not translate.
  ///
  /// In en, this message translates to:
  /// **'npm'**
  String get bridgeUpdateMethodNpm;

  /// Literal tool name 'bun'; do not translate.
  ///
  /// In en, this message translates to:
  /// **'bun'**
  String get bridgeUpdateMethodBun;

  /// No description provided for @bridgeUpdateReinstallRestart.
  ///
  /// In en, this message translates to:
  /// **'Then start the bridge again.'**
  String get bridgeUpdateReinstallRestart;

  /// No description provided for @bridgeUpdateCopyCommand.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get bridgeUpdateCopyCommand;

  /// Title of the update sheet when the connected bridge runs inside the Sesori Desktop app, which updates the bridge together with itself.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori Desktop'**
  String get bridgeUpdateDesktopTitle;

  /// No description provided for @bridgeUpdateDesktopIntro.
  ///
  /// In en, this message translates to:
  /// **'This bridge runs inside Sesori Desktop, which updates itself.'**
  String get bridgeUpdateDesktopIntro;

  /// 'Restart to update' and 'Settings' are the desktop app's own labels; keep them matching.
  ///
  /// In en, this message translates to:
  /// **'On that computer, choose Restart to update in Sesori\'s tray menu or Settings.'**
  String get bridgeUpdateDesktopRestart;

  /// 'Check for updates' is the desktop app's own Settings label. DEB and RPM are Linux package formats; keep them as is.
  ///
  /// In en, this message translates to:
  /// **'Not there yet? Choose Check for updates in Settings. Linux DEB and RPM installs get new versions through the system\'s software updates.'**
  String get bridgeUpdateDesktopCheck;

  /// No description provided for @mcpTitle.
  ///
  /// In en, this message translates to:
  /// **'MCP servers and connectors'**
  String get mcpTitle;

  /// No description provided for @mcpMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'MCP'**
  String get mcpMenuLabel;

  /// No description provided for @mcpRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get mcpRefresh;

  /// No description provided for @mcpReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Server and tool information'**
  String get mcpReadOnly;

  /// No description provided for @mcpRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing…'**
  String get mcpRefreshing;

  /// No description provided for @mcpRefreshUnrecognized.
  ///
  /// In en, this message translates to:
  /// **'A newer app is needed to refresh. Showing the last inventory.'**
  String get mcpRefreshUnrecognized;

  /// No description provided for @mcpRefreshNotFound.
  ///
  /// In en, this message translates to:
  /// **'Inventory could not be found. Showing the last inventory.'**
  String get mcpRefreshNotFound;

  /// No description provided for @mcpOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline. Showing the last inventory.'**
  String get mcpOffline;

  /// No description provided for @mcpRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh. Showing the last inventory.'**
  String get mcpRefreshFailed;

  /// No description provided for @mcpLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading inventory…'**
  String get mcpLoading;

  /// No description provided for @mcpWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the bridge connection.'**
  String get mcpWaiting;

  /// No description provided for @mcpNotFound.
  ///
  /// In en, this message translates to:
  /// **'Inventory could not be found. Check that the session still exists and your bridge is up to date.'**
  String get mcpNotFound;

  /// No description provided for @mcpReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read inventory. Try refreshing.'**
  String get mcpReadFailed;

  /// No description provided for @mcpUnknownResponse.
  ///
  /// In en, this message translates to:
  /// **'Some inventory information requires a newer app.'**
  String get mcpUnknownResponse;

  /// No description provided for @mcpUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Inventory is unavailable.'**
  String get mcpUnavailable;

  /// No description provided for @mcpUnsupportedHarness.
  ///
  /// In en, this message translates to:
  /// **'This integration does not expose MCP inventory yet.'**
  String get mcpUnsupportedHarness;

  /// No description provided for @mcpUnsupportedScope.
  ///
  /// In en, this message translates to:
  /// **'This integration does not expose inventory here. Open MCP from a running session to inspect its servers.'**
  String get mcpUnsupportedScope;

  /// No description provided for @mcpLiveSessionRequired.
  ///
  /// In en, this message translates to:
  /// **'Open a running session to inspect its MCP servers. Reading inventory will not start a session.'**
  String get mcpLiveSessionRequired;

  /// Shown in place of the MCP inventory when the harness is enabled but not running. 'Refresh' is the button beside this message.
  ///
  /// In en, this message translates to:
  /// **'This integration isn\'t running. Start a session with it, then refresh.'**
  String get mcpPluginInactive;

  /// Shown after an MCP sign-in, server control or connector setup could not run because the harness is enabled but not running.
  ///
  /// In en, this message translates to:
  /// **'This integration isn\'t running. Start a session with it, then try again.'**
  String get mcpPluginInactiveAction;

  /// No description provided for @mcpServers.
  ///
  /// In en, this message translates to:
  /// **'Configured servers'**
  String get mcpServers;

  /// No description provided for @mcpConnectors.
  ///
  /// In en, this message translates to:
  /// **'Offered connectors'**
  String get mcpConnectors;

  /// No description provided for @mcpUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get mcpUnknown;

  /// No description provided for @mcpOfferAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get mcpOfferAvailable;

  /// No description provided for @mcpSetupRequired.
  ///
  /// In en, this message translates to:
  /// **'Setup required'**
  String get mcpSetupRequired;

  /// No description provided for @mcpOpenSetup.
  ///
  /// In en, this message translates to:
  /// **'Open setup'**
  String get mcpOpenSetup;

  /// No description provided for @mcpSetupInHarness.
  ///
  /// In en, this message translates to:
  /// **'Set up this connector with your coding tool.'**
  String get mcpSetupInHarness;

  /// No description provided for @mcpSetupOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening setup in your browser…'**
  String get mcpSetupOpening;

  /// No description provided for @mcpSetupOpened.
  ///
  /// In en, this message translates to:
  /// **'Finish in your browser, then refresh.'**
  String get mcpSetupOpened;

  /// No description provided for @mcpSetupOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open setup. Try again.'**
  String get mcpSetupOpenFailed;

  /// No description provided for @mcpInventoryReady.
  ///
  /// In en, this message translates to:
  /// **'Inspect servers and connectors.'**
  String get mcpInventoryReady;

  /// No description provided for @mcpOfferNotFound.
  ///
  /// In en, this message translates to:
  /// **'This connector is no longer in the inventory.'**
  String get mcpOfferNotFound;

  /// No description provided for @mcpEmptyCatalog.
  ///
  /// In en, this message translates to:
  /// **'No entries were returned.'**
  String get mcpEmptyCatalog;

  /// No description provided for @mcpCatalogNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This integration does not support this catalog.'**
  String get mcpCatalogNotSupported;

  /// No description provided for @mcpCatalogUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This catalog is currently unavailable.'**
  String get mcpCatalogUnavailable;

  /// No description provided for @mcpServerDetails.
  ///
  /// In en, this message translates to:
  /// **'Server details'**
  String get mcpServerDetails;

  /// No description provided for @mcpServerNotFound.
  ///
  /// In en, this message translates to:
  /// **'This server is no longer in the inventory.'**
  String get mcpServerNotFound;

  /// No description provided for @mcpConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get mcpConnection;

  /// No description provided for @mcpAuthorization.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get mcpAuthorization;

  /// No description provided for @mcpAuthNotRequired.
  ///
  /// In en, this message translates to:
  /// **'Not required'**
  String get mcpAuthNotRequired;

  /// No description provided for @mcpAuthRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign-in required'**
  String get mcpAuthRequired;

  /// No description provided for @mcpAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'Authenticated'**
  String get mcpAuthenticated;

  /// No description provided for @mcpOrigin.
  ///
  /// In en, this message translates to:
  /// **'Endpoint origin'**
  String get mcpOrigin;

  /// No description provided for @mcpConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Configuration source'**
  String get mcpConfiguration;

  /// No description provided for @mcpHarnessScope.
  ///
  /// In en, this message translates to:
  /// **'Harness'**
  String get mcpHarnessScope;

  /// No description provided for @mcpProjectScope.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get mcpProjectScope;

  /// No description provided for @mcpSessionScope.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get mcpSessionScope;

  /// No description provided for @mcpTools.
  ///
  /// In en, this message translates to:
  /// **'Discovered tools'**
  String get mcpTools;

  /// No description provided for @mcpNoTools.
  ///
  /// In en, this message translates to:
  /// **'Discovery succeeded with no tools.'**
  String get mcpNoTools;

  /// No description provided for @mcpToolsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Tool discovery information is unavailable.'**
  String get mcpToolsUnavailable;

  /// No description provided for @mcpToolsFailed.
  ///
  /// In en, this message translates to:
  /// **'Tool discovery failed.'**
  String get mcpToolsFailed;

  /// No description provided for @mcpConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get mcpConnectionFailed;

  /// No description provided for @mcpPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get mcpPending;

  /// No description provided for @mcpConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get mcpConnecting;

  /// No description provided for @mcpConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get mcpConnected;

  /// No description provided for @mcpDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get mcpDisabled;

  /// No description provided for @mcpConfigurationAccess.
  ///
  /// In en, this message translates to:
  /// **'Configuration access'**
  String get mcpConfigurationAccess;

  /// No description provided for @mcpUserManaged.
  ///
  /// In en, this message translates to:
  /// **'User managed'**
  String get mcpUserManaged;

  /// No description provided for @mcpReadOnlyConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get mcpReadOnlyConfiguration;

  /// No description provided for @mcpManageConnection.
  ///
  /// In en, this message translates to:
  /// **'Manage connection'**
  String get mcpManageConnection;

  /// No description provided for @mcpNativeRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'MCP request'**
  String get mcpNativeRequestTitle;

  /// No description provided for @mcpFormReady.
  ///
  /// In en, this message translates to:
  /// **'Review the fields, then send your answers. Closing leaves this request pending.'**
  String get mcpFormReady;

  /// No description provided for @mcpFormReplySent.
  ///
  /// In en, this message translates to:
  /// **'The coding agent accepted your response.'**
  String get mcpFormReplySent;

  /// No description provided for @mcpFormReplyFailed.
  ///
  /// In en, this message translates to:
  /// **'Your response could not be confirmed. Your answers are kept here; you can try again.'**
  String get mcpFormReplyFailed;

  /// No description provided for @mcpFormInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the highlighted fields. Your other answers are kept.'**
  String get mcpFormInvalid;

  /// No description provided for @mcpFormRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get mcpFormRequired;

  /// No description provided for @mcpFormOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get mcpFormOptional;

  /// No description provided for @mcpFormClearAnswer.
  ///
  /// In en, this message translates to:
  /// **'Clear answer'**
  String get mcpFormClearAnswer;

  /// No description provided for @mcpFormAnswerHint.
  ///
  /// In en, this message translates to:
  /// **'Enter an answer'**
  String get mcpFormAnswerHint;

  /// No description provided for @mcpFormYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get mcpFormYes;

  /// No description provided for @mcpFormNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get mcpFormNo;

  /// No description provided for @mcpFormWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Whole number'**
  String get mcpFormWholeNumber;

  /// No description provided for @mcpFormMinimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum: {value}'**
  String mcpFormMinimum(num value);

  /// No description provided for @mcpFormMaximum.
  ///
  /// In en, this message translates to:
  /// **'Maximum: {value}'**
  String mcpFormMaximum(num value);

  /// No description provided for @mcpFormMinCharacters.
  ///
  /// In en, this message translates to:
  /// **'Minimum characters: {count}'**
  String mcpFormMinCharacters(int count);

  /// No description provided for @mcpFormMaxCharacters.
  ///
  /// In en, this message translates to:
  /// **'Maximum characters: {count}'**
  String mcpFormMaxCharacters(int count);

  /// No description provided for @mcpFormMinChoices.
  ///
  /// In en, this message translates to:
  /// **'Choose at least {count}'**
  String mcpFormMinChoices(int count);

  /// No description provided for @mcpFormMaxChoices.
  ///
  /// In en, this message translates to:
  /// **'Choose at most {count}'**
  String mcpFormMaxChoices(int count);

  /// No description provided for @mcpFormIssueRequired.
  ///
  /// In en, this message translates to:
  /// **'An answer is required.'**
  String get mcpFormIssueRequired;

  /// No description provided for @mcpFormIssueType.
  ///
  /// In en, this message translates to:
  /// **'Enter a value of the requested type.'**
  String get mcpFormIssueType;

  /// No description provided for @mcpFormIssueChoice.
  ///
  /// In en, this message translates to:
  /// **'Choose one of the offered options.'**
  String get mcpFormIssueChoice;

  /// No description provided for @mcpFormIssueRange.
  ///
  /// In en, this message translates to:
  /// **'This value is outside the allowed range.'**
  String get mcpFormIssueRange;

  /// No description provided for @mcpFormIssueLength.
  ///
  /// In en, this message translates to:
  /// **'Check the answer length or number of choices.'**
  String get mcpFormIssueLength;

  /// No description provided for @mcpFormIssueFormat.
  ///
  /// In en, this message translates to:
  /// **'Use the requested format.'**
  String get mcpFormIssueFormat;

  /// No description provided for @mcpFormIssueUnknown.
  ///
  /// In en, this message translates to:
  /// **'The coding agent could not validate this answer.'**
  String get mcpFormIssueUnknown;

  /// No description provided for @mcpNativeRequestClientUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This client cannot complete this MCP request. You can cancel it here.'**
  String get mcpNativeRequestClientUnsupported;

  /// No description provided for @mcpCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get mcpCancelRequest;

  /// No description provided for @mcpExternalLoading.
  ///
  /// In en, this message translates to:
  /// **'Reading the pending MCP request…'**
  String get mcpExternalLoading;

  /// No description provided for @mcpExternalDisconnected.
  ///
  /// In en, this message translates to:
  /// **'The connection changed. Close this request and reopen it after reconnecting.'**
  String get mcpExternalDisconnected;

  /// No description provided for @mcpExternalReady.
  ///
  /// In en, this message translates to:
  /// **'Open the browser if needed, then choose how to respond.'**
  String get mcpExternalReady;

  /// No description provided for @mcpExternalBrowserOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the browser…'**
  String get mcpExternalBrowserOpening;

  /// No description provided for @mcpExternalBrowserOpened.
  ///
  /// In en, this message translates to:
  /// **'Browser opened. This does not confirm authorization. Return here to respond.'**
  String get mcpExternalBrowserOpened;

  /// No description provided for @mcpExternalBrowserFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser could not open. You can try again.'**
  String get mcpExternalBrowserFailed;

  /// No description provided for @mcpExternalSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Sending your response to the coding agent…'**
  String get mcpExternalSubmitting;

  /// No description provided for @mcpExternalReplySent.
  ///
  /// In en, this message translates to:
  /// **'The coding agent accepted your response. Authorization may still be in progress.'**
  String get mcpExternalReplySent;

  /// No description provided for @mcpExternalSettled.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer pending.'**
  String get mcpExternalSettled;

  /// No description provided for @mcpExternalReplyFailed.
  ///
  /// In en, this message translates to:
  /// **'The response could not be confirmed. The request may have settled in the coding agent.'**
  String get mcpExternalReplyFailed;

  /// No description provided for @mcpExternalDestinationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This request cannot be opened or accepted.'**
  String get mcpExternalDestinationUnavailable;

  /// No description provided for @mcpExternalReplyExplanation.
  ///
  /// In en, this message translates to:
  /// **'Continue sends acceptance to the coding agent. Decline refuses the request. Cancel stops this request. Closing this window leaves it pending.'**
  String get mcpExternalReplyExplanation;

  /// No description provided for @mcpExternalContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue in coding agent'**
  String get mcpExternalContinue;

  /// No description provided for @mcpExternalAcceptConsent.
  ///
  /// In en, this message translates to:
  /// **'Accept connection request'**
  String get mcpExternalAcceptConsent;

  /// No description provided for @mcpExternalDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline request'**
  String get mcpExternalDecline;

  /// No description provided for @pendingRequestBannerSingle.
  ///
  /// In en, this message translates to:
  /// **'1 pending request'**
  String get pendingRequestBannerSingle;

  /// No description provided for @pendingRequestBannerMultiple.
  ///
  /// In en, this message translates to:
  /// **'{count} pending requests'**
  String pendingRequestBannerMultiple(int count);

  /// No description provided for @mcpReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get mcpReconnect;

  /// No description provided for @mcpEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get mcpEnable;

  /// No description provided for @mcpDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get mcpDisable;

  /// No description provided for @mcpSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get mcpSignIn;

  /// No description provided for @mcpForgetCredentials.
  ///
  /// In en, this message translates to:
  /// **'Forget credentials'**
  String get mcpForgetCredentials;

  /// No description provided for @mcpOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open browser'**
  String get mcpOpenBrowser;

  /// No description provided for @mcpCancelSignIn.
  ///
  /// In en, this message translates to:
  /// **'Cancel sign-in'**
  String get mcpCancelSignIn;

  /// Why Open browser in Manage connection can't act: no sign-in of this server waits for the browser.
  ///
  /// In en, this message translates to:
  /// **'No sign-in is waiting for the browser. Tap Sign in first.'**
  String get mcpOpenBrowserNoChallenge;

  /// Why a Manage connection button can't act: a request to the computer is still on its way.
  ///
  /// In en, this message translates to:
  /// **'Wait for the current request to finish.'**
  String get mcpRequestInProgress;

  /// Why Cancel sign-in in Manage connection can't act.
  ///
  /// In en, this message translates to:
  /// **'No sign-in of this server is running.'**
  String get mcpCancelNothingRunning;

  /// Why Cancel sign-in in Manage connection can't act: a cancellation is on its way.
  ///
  /// In en, this message translates to:
  /// **'The sign-in is already being cancelled.'**
  String get mcpCancelInProgress;

  /// No description provided for @mcpCheckSignIn.
  ///
  /// In en, this message translates to:
  /// **'Check sign-in'**
  String get mcpCheckSignIn;

  /// No description provided for @mcpActionReady.
  ///
  /// In en, this message translates to:
  /// **'Choose a supported action.'**
  String get mcpActionReady;

  /// No description provided for @mcpActionPending.
  ///
  /// In en, this message translates to:
  /// **'Applying native action…'**
  String get mcpActionPending;

  /// No description provided for @mcpActionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Native action completed. Check the inventory for connection state.'**
  String get mcpActionCompleted;

  /// No description provided for @mcpActionFailed.
  ///
  /// In en, this message translates to:
  /// **'The native action failed. Refresh the inventory before trying again.'**
  String get mcpActionFailed;

  /// No description provided for @mcpActionUncertain.
  ///
  /// In en, this message translates to:
  /// **'The action could not be confirmed. Refreshing inventory before you try again.'**
  String get mcpActionUncertain;

  /// No description provided for @mcpActionNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This server does not support this action.'**
  String get mcpActionNotSupported;

  /// No description provided for @mcpActionNotImplemented.
  ///
  /// In en, this message translates to:
  /// **'This integration does not yet support this action.'**
  String get mcpActionNotImplemented;

  /// No description provided for @mcpNativeConfigurationRequired.
  ///
  /// In en, this message translates to:
  /// **'Finish native configuration or project trust on the bridge host.'**
  String get mcpNativeConfigurationRequired;

  /// No description provided for @mcpCapabilityUnknown.
  ///
  /// In en, this message translates to:
  /// **'This bridge does not report action availability. Update the bridge to manage authentication.'**
  String get mcpCapabilityUnknown;

  /// No description provided for @mcpEffectHarness.
  ///
  /// In en, this message translates to:
  /// **'Affects sessions using this harness profile.'**
  String get mcpEffectHarness;

  /// No description provided for @mcpEffectProject.
  ///
  /// In en, this message translates to:
  /// **'Affects sessions in this project.'**
  String get mcpEffectProject;

  /// No description provided for @mcpEffectSession.
  ///
  /// In en, this message translates to:
  /// **'Affects this live session.'**
  String get mcpEffectSession;

  /// No description provided for @mcpForgetMessage.
  ///
  /// In en, this message translates to:
  /// **'Clear the native saved credentials. Server configuration stays in place; a current connection may remain active.'**
  String get mcpForgetMessage;

  /// No description provided for @mcpAuthStarting.
  ///
  /// In en, this message translates to:
  /// **'Preparing native sign-in…'**
  String get mcpAuthStarting;

  /// No description provided for @mcpAuthIdle.
  ///
  /// In en, this message translates to:
  /// **'No sign-in is in progress for this server.'**
  String get mcpAuthIdle;

  /// No description provided for @mcpAuthChallengeReady.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is ready. Open the browser to continue.'**
  String get mcpAuthChallengeReady;

  /// No description provided for @mcpAuthSettling.
  ///
  /// In en, this message translates to:
  /// **'Waiting for native sign-in to settle…'**
  String get mcpAuthSettling;

  /// No description provided for @mcpAuthCompleted.
  ///
  /// In en, this message translates to:
  /// **'Native sign-in completed. Refresh or reconnect to inspect available tools.'**
  String get mcpAuthCompleted;

  /// No description provided for @mcpAuthCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in cancelled.'**
  String get mcpAuthCancelled;

  /// No description provided for @mcpAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'Native sign-in failed. Check the bridge logs and try again.'**
  String get mcpAuthFailed;

  /// No description provided for @mcpAuthDeclined.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was declined.'**
  String get mcpAuthDeclined;

  /// No description provided for @mcpAuthExpired.
  ///
  /// In en, this message translates to:
  /// **'Sign-in expired. Start again when ready.'**
  String get mcpAuthExpired;

  /// No description provided for @mcpAuthUncertain.
  ///
  /// In en, this message translates to:
  /// **'The request response was lost. Native state is reported above.'**
  String get mcpAuthUncertain;

  /// No description provided for @mcpAuthOtherServer.
  ///
  /// In en, this message translates to:
  /// **'Another server has an active sign-in.'**
  String get mcpAuthOtherServer;

  /// No description provided for @mcpAuthIdentityUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bridge identity is unavailable. Refresh the bridge connection.'**
  String get mcpAuthIdentityUnavailable;

  /// No description provided for @mcpAuthReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in could not be refreshed. Check again to recover native state.'**
  String get mcpAuthReadFailed;

  /// No description provided for @mcpAuthBrowserBusy.
  ///
  /// In en, this message translates to:
  /// **'Another sign-in is using the browser. Your challenge is retained; open the browser when it is free.'**
  String get mcpAuthBrowserBusy;

  /// No description provided for @mcpAuthBrowserFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser could not continue. Your challenge is retained; open the browser to try again.'**
  String get mcpAuthBrowserFailed;

  /// No description provided for @mcpAuthUpgradeBridge.
  ///
  /// In en, this message translates to:
  /// **'Update the bridge to manage MCP sign-in.'**
  String get mcpAuthUpgradeBridge;

  /// No description provided for @mcpAuthBusy.
  ///
  /// In en, this message translates to:
  /// **'The bridge is already signing in or clearing credentials.'**
  String get mcpAuthBusy;

  /// No description provided for @mcpAuthNativeSettlement.
  ///
  /// In en, this message translates to:
  /// **'This native sign-in cannot be cancelled remotely. Wait for native settlement.'**
  String get mcpAuthNativeSettlement;

  /// No description provided for @mcpAuthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This sign-in action is unavailable. Check native state before trying again.'**
  String get mcpAuthUnavailable;

  /// No description provided for @mcpAuthBrowserOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the sign-in browser…'**
  String get mcpAuthBrowserOpening;

  /// No description provided for @mcpAuthBrowserWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the browser return and native confirmation…'**
  String get mcpAuthBrowserWaiting;

  /// No description provided for @mcpCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get mcpCancel;

  /// Summary of a task that runs daily; time is a localized time of day.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String scheduledTaskDaily(String time);

  /// Summary of a task that runs Monday to Friday.
  ///
  /// In en, this message translates to:
  /// **'Weekdays at {time}'**
  String scheduledTaskWeekdays(String time);

  /// Summary of a task that runs on chosen days; days is a list of short weekday names.
  ///
  /// In en, this message translates to:
  /// **'{days} at {time}'**
  String scheduledTaskWeekly(String days, String time);

  /// Summary of a task that runs every few hours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Every hour} other{Every {hours} hours}}'**
  String scheduledTaskEveryHours(int hours);

  /// Summary of a task whose schedule this app does not know, and the task page's note that it can only be edited on a newer app.
  ///
  /// In en, this message translates to:
  /// **'Edit on a newer app'**
  String get scheduledTaskNewerApp;

  /// A task time: its day (Today, Tomorrow or a date) and time of day.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String scheduledTaskDayAndTime(String day, String time);

  /// A task time in a zone other than this device's, naming the zone's city.
  ///
  /// In en, this message translates to:
  /// **'{time} ({zone})'**
  String scheduledTaskInZone(String time, String zone);

  /// Label of the composer's side-question button, and the hint of the side chat's question field. A side question is answered from what the session knows, without interrupting it.
  ///
  /// In en, this message translates to:
  /// **'Ask a side question'**
  String get sideQuestionAsk;

  /// Shown when the side-question button is tapped on a session whose bridge is too old for side questions.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on this computer to ask side questions.'**
  String get sideQuestionBridgeUpdateRequired;

  /// Shown when the side-question button is tapped, or a side question is refused, because the session's harness can't answer side questions.
  ///
  /// In en, this message translates to:
  /// **'{harness} can\'t answer side questions in Sesori yet.'**
  String sideQuestionHarnessUnsupported(String harness);

  /// Title of the side-chat sheet while it shows a new side chat.
  ///
  /// In en, this message translates to:
  /// **'Side question'**
  String get sideChatTitle;

  /// Title of the side-chat sheet's list of the session's earlier side chats, and the label of the header button that opens it (followed by their count).
  ///
  /// In en, this message translates to:
  /// **'Earlier side chats'**
  String get sideChatEarlier;

  /// Label of the side-chat sheet's header button that starts a new side chat.
  ///
  /// In en, this message translates to:
  /// **'New side chat'**
  String get sideChatNew;

  /// Shown when the user taps Send, New, Earlier or Merge in the side chat while a side question is still being answered.
  ///
  /// In en, this message translates to:
  /// **'Wait for the answer to arrive first.'**
  String get sideChatWaitForAnswer;

  /// Label of the side-chat sheet's header button that sends a summary of the shown side chat into the session's main chat.
  ///
  /// In en, this message translates to:
  /// **'Merge into chat'**
  String get sideChatMerge;

  /// Short confirmation after the side chat was merged into the session's main chat; the side chat closes.
  ///
  /// In en, this message translates to:
  /// **'Side chat merged into the main chat'**
  String get sideChatMerged;

  /// Shown when Merge into chat is tapped on a session whose bridge is too old to merge side chats.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on this computer to merge side chats.'**
  String get sideChatMergeBridgeUpdateRequired;

  /// Shown when merging the side chat into the session's main chat failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge this side chat. Try again.'**
  String get sideChatMergeFailed;

  /// Bold label of the folded line in a session's transcript where a side chat was merged into it. Tapping the line shows the summary that was sent.
  ///
  /// In en, this message translates to:
  /// **'Side chat merged'**
  String get sessionDetailSideChatMerged;

  /// After 'Side chat merged ·' on the folded transcript line: how many question-and-answer exchanges the merged side chat held.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 exchange} other{{count} exchanges}}'**
  String sessionDetailSideChatMergedExchanges(int count);

  /// Under an earlier side chat's first question in the list of earlier side chats: how many questions it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question} other{{count} questions}}'**
  String sideChatQuestionCount(int count);

  /// Quiet caption at the top of a side chat explaining what side questions do.
  ///
  /// In en, this message translates to:
  /// **'Answers from what this session already knows. No tools, and nothing is added to the chat.'**
  String get sideChatFootnote;

  /// Shown in place of the side chat's question field when the session is archived.
  ///
  /// In en, this message translates to:
  /// **'This session is archived. Its side chats are read-only.'**
  String get sideChatArchived;

  /// Shown in the side-chat sheet when the session's side chats could not be loaded, above a Retry button.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the side chats.'**
  String get sideChatLoadFailed;

  /// Button that tries a failed side-chat load or a side question again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sideChatRetry;

  /// Tooltip of the copy button under a side question's answer.
  ///
  /// In en, this message translates to:
  /// **'Copy answer'**
  String get sideChatCopyAnswer;

  /// Shown in place of an answer when the installed harness is too old to answer side questions.
  ///
  /// In en, this message translates to:
  /// **'Update {harness} on this computer to ask side questions.'**
  String sideChatRefusedHarnessUpdateRequired(String harness);

  /// Shown in place of an answer when the session has no turn yet to answer from.
  ///
  /// In en, this message translates to:
  /// **'Send this session a message first. Side questions answer from what it already knows.'**
  String get sideChatRefusedNoTurnYet;

  /// Shown in place of an answer when the side chat's history is too long for the harness.
  ///
  /// In en, this message translates to:
  /// **'This side chat is too long to continue. Start a new one.'**
  String get sideChatRefusedTooLong;

  /// Shown in place of an answer when the model gave no usable answer.
  ///
  /// In en, this message translates to:
  /// **'No answer came back.'**
  String get sideChatRefusedNoAnswer;

  /// Shown in place of an answer, above a Retry button, when the harness sent back the reply of the turn it was running instead of answering the side question.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t answer while {harness} was busy. Ask again.'**
  String sideChatRefusedRepeatedRunningReply(String harness);

  /// Shown in place of an answer when the bridge refused for a reason this app doesn't know.
  ///
  /// In en, this message translates to:
  /// **'This side question couldn\'t be answered.'**
  String get sideChatRefusedUnknown;

  /// Shown in place of an answer when the side question could not be sent to the bridge.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your computer to ask.'**
  String get sideChatAskFailed;

  /// Label above the session composer while typing /btw switched it to ask a side question instead of sending a message.
  ///
  /// In en, this message translates to:
  /// **'Side question'**
  String get sideQuestionComposerLabel;

  /// Screen-reader label of the ✕ on the composer's Side question label, which returns the composer to sending a message and keeps the text.
  ///
  /// In en, this message translates to:
  /// **'Back to a message'**
  String get sideQuestionComposerLeave;

  /// Placeholder of the session composer while it asks a side question.
  ///
  /// In en, this message translates to:
  /// **'Ask a side question…'**
  String get sideQuestionComposerHint;

  /// Description of the /btw row at the top of the composer's command picker, which switches the composer to ask a side question.
  ///
  /// In en, this message translates to:
  /// **'Ask a side question'**
  String get sideQuestionCommandDescription;

  /// Tag on the /btw row of the command picker, saying the command comes from Sesori rather than the coding agent.
  ///
  /// In en, this message translates to:
  /// **'Sesori'**
  String get sideQuestionCommandSource;

  /// Link on an archived session's notice that opens its side chats read-only, with how many there are.
  ///
  /// In en, this message translates to:
  /// **'Side chats ({count})'**
  String sessionDetailArchivedSideChats(int count);

  /// No description provided for @questionPageClose.
  ///
  /// In en, this message translates to:
  /// **'Close page'**
  String get questionPageClose;

  /// No description provided for @questionPageActions.
  ///
  /// In en, this message translates to:
  /// **'Page actions'**
  String get questionPageActions;

  /// Menu item on a question page that closes it without answering and tells whoever asked (an agent or Sesori) so.
  ///
  /// In en, this message translates to:
  /// **'Reject page'**
  String get questionPageReject;

  /// Title of the confirmation shown when the user taps Reject page on a question page where they have already picked or written something. Rejecting tells whoever asked that the page was turned down and discards those picks.
  ///
  /// In en, this message translates to:
  /// **'Reject without sending your answers?'**
  String get questionPageRejectConfirmTitle;

  /// Destructive button of the reject confirmation on a question page. It closes the page without answering and tells whoever asked so.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get questionPageRejectConfirmAction;

  /// Title of the sheet shown when the user taps Reject page on one of Sesori's question pages and has not picked or written anything yet. The sheet has an optional note for Sesori.
  ///
  /// In en, this message translates to:
  /// **'Reject this page?'**
  String get questionPageRejectTitle;

  /// Label of the optional note field in the sheet that rejects one of Sesori's question pages. 'Sesori' is the product name.
  ///
  /// In en, this message translates to:
  /// **'Note for Sesori (optional)'**
  String get questionPageRejectNoteLabel;

  /// Hint inside the optional note field of the sheet that rejects one of Sesori's question pages.
  ///
  /// In en, this message translates to:
  /// **'Why not, or what to do instead'**
  String get questionPageRejectNoteHint;

  /// Error under the note field of the reject sheet when the note is longer than the bridge accepts.
  ///
  /// In en, this message translates to:
  /// **'Keep the note to {max} characters or fewer ({length} now)'**
  String questionPageRejectNoteTooLong(int max, int length);

  /// Title of the sheet that shows in full why Sesori took a question page back. 'Sesori' is the product name.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn by Sesori'**
  String get questionPageWithdrawnTitle;

  /// Closes the sheet that shows a settled question page's full rejection note or withdrawal reason.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get questionPageOutcomeClose;

  /// How a question page settled when Sesori took it back before the user answered. 'Sesori' is the product name; the placeholder is Sesori's short reason.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn by Sesori · {reason}'**
  String questionPageWithdrawn(String reason);

  /// Button of the reject confirmation on a question page that keeps the page open with everything the user entered.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get questionPageRejectConfirmCancel;

  /// Second header line of an agent's question page, naming the session that sent it, such as 'From Claude Code · Fix the login'.
  ///
  /// In en, this message translates to:
  /// **'From {source}'**
  String questionPageSource(String source);

  /// Pill beside Submit in the bottom bar of an agent's question page, counting the questions still unanswered, required or optional.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String questionPageLeft(int count);

  /// Screen-reader label of the check mark that replaces the questions-left pill once every question on a page is answered.
  ///
  /// In en, this message translates to:
  /// **'All answered'**
  String get questionPageAllAnswered;

  /// Title of the confirmation shown when the user taps Submit on a question page where every required question is answered but some optional ones aren't.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Submit with 1 unanswered question?} other{Submit with {count} unanswered questions?}}'**
  String questionPageSubmitGapsTitle(int count);

  /// Line under the partial-submit confirmation's title, explaining what the agent gets for the unanswered questions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The agent sees it as skipped and may ask again.} other{The agent sees them as skipped and may ask again.}}'**
  String questionPageSubmitGapsBody(int count);

  /// Button of the partial-submit confirmation that closes it and scrolls the page to the first unanswered question.
  ///
  /// In en, this message translates to:
  /// **'Go to first'**
  String get questionPageSubmitGapsGoToFirst;

  /// Button of the partial-submit confirmation that sends the answers with the optional questions left unanswered.
  ///
  /// In en, this message translates to:
  /// **'Submit anyway'**
  String get questionPageSubmitGapsConfirm;

  /// No description provided for @questionPageSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get questionPageSubmit;

  /// Submit button of a question page that has no questions, only information.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get questionPageDone;

  /// No description provided for @questionPageAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get questionPageAnswered;

  /// On an answered question page Sesori still acts on, after "With Sesori": how many answers the user sent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{You sent no answers} =1{You sent 1 answer} other{You sent {count} answers}}'**
  String questionPageAnswersSent(int count);

  /// No description provided for @questionPageAnsweredElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Answered on another device'**
  String get questionPageAnsweredElsewhere;

  /// How a question page reads when the bridge refused a submit or reject because the page had already been answered, rejected or withdrawn elsewhere, before the app learns which.
  ///
  /// In en, this message translates to:
  /// **'Closed on another device'**
  String get questionPageClosedElsewhere;

  /// No description provided for @questionPageRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get questionPageRejected;

  /// No description provided for @questionPageMissing.
  ///
  /// In en, this message translates to:
  /// **'This page is no longer available.'**
  String get questionPageMissing;

  /// No description provided for @questionPageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This page needs an updated Sesori app.'**
  String get questionPageUnsupported;

  /// No description provided for @questionPageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this page.'**
  String get questionPageLoadFailed;

  /// No description provided for @questionPageRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get questionPageRetry;

  /// No description provided for @questionPageRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get questionPageRequired;

  /// Label on the option the agent recommends. It is never picked for the user.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get questionPageRecommended;

  /// No description provided for @questionPageNeedsAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer this question to submit.'**
  String get questionPageNeedsAnswer;

  /// Under a question Submit was refused for because it has only a note and the page needs one of its options picked.
  ///
  /// In en, this message translates to:
  /// **'Pick an option to submit. Your note is kept.'**
  String get questionPageNeedsPick;

  /// No description provided for @questionPageAnswerRefused.
  ///
  /// In en, this message translates to:
  /// **'This answer wasn\'t accepted. Check it and submit again.'**
  String get questionPageAnswerRefused;

  /// Bottom bar of a question page after Submit found questions to fix.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question needs your attention} other{{count} questions need your attention}}'**
  String questionPageInvalid(int count);

  /// No description provided for @questionPageUnsupportedQuestion.
  ///
  /// In en, this message translates to:
  /// **'This question needs an updated Sesori app. You can submit without it.'**
  String get questionPageUnsupportedQuestion;

  /// No description provided for @questionPageSecretEphemeralTag.
  ///
  /// In en, this message translates to:
  /// **'Deleted after a day'**
  String get questionPageSecretEphemeralTag;

  /// No description provided for @questionPageSecretPersistentTag.
  ///
  /// In en, this message translates to:
  /// **'Kept until you remove it'**
  String get questionPageSecretPersistentTag;

  /// No description provided for @questionPageSecretKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the key'**
  String get questionPageSecretKeyHint;

  /// No description provided for @questionPageSecretUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get questionPageSecretUsername;

  /// No description provided for @questionPageSecretUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'Username or email'**
  String get questionPageSecretUsernameHint;

  /// No description provided for @questionPageSecretPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get questionPageSecretPassword;

  /// No description provided for @questionPageSecretShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get questionPageSecretShow;

  /// No description provided for @questionPageSecretHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get questionPageSecretHide;

  /// No description provided for @questionPageSecretClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get questionPageSecretClear;

  /// No description provided for @questionPageSecretEphemeralHelper.
  ///
  /// In en, this message translates to:
  /// **'Goes only to your computer and is kept in its memory for a day at most. Never saved or shown in the chat.'**
  String get questionPageSecretEphemeralHelper;

  /// No description provided for @questionPageSecretPersistentHelper.
  ///
  /// In en, this message translates to:
  /// **'Goes only to your computer and is stored encrypted there. Never shown in the chat.'**
  String get questionPageSecretPersistentHelper;

  /// No description provided for @questionPageSecretHelper.
  ///
  /// In en, this message translates to:
  /// **'Goes only to your computer. Never shown in the chat.'**
  String get questionPageSecretHelper;

  /// How a Linux computer keeps a secret until the user removes it. Shown alone under such secrets, and after a sentence about where a secret goes.
  ///
  /// In en, this message translates to:
  /// **'Kept in a file only your account can read. Not encrypted.'**
  String get secretStorageLinux;

  /// No description provided for @questionPageSecretProvided.
  ///
  /// In en, this message translates to:
  /// **'Secret provided'**
  String get questionPageSecretProvided;

  /// No description provided for @questionPageSecretProvidedEphemeral.
  ///
  /// In en, this message translates to:
  /// **'Kept for a day at most, or less once the agent is done with it.'**
  String get questionPageSecretProvidedEphemeral;

  /// No description provided for @questionPageSecretProvidedPersistent.
  ///
  /// In en, this message translates to:
  /// **'Stored on your computer until you remove it in Settings › Secrets.'**
  String get questionPageSecretProvidedPersistent;

  /// No description provided for @questionPageAnswerHint.
  ///
  /// In en, this message translates to:
  /// **'Type your answer'**
  String get questionPageAnswerHint;

  /// No description provided for @questionPageNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get questionPageNoAnswer;

  /// No description provided for @questionPageNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note (optional)'**
  String get questionPageNoteHint;

  /// No description provided for @questionPageClosingNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Anything else?'**
  String get questionPageClosingNoteTitle;

  /// No description provided for @questionPageClosingNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Anything the agent should know (optional)'**
  String get questionPageClosingNoteHint;

  /// No description provided for @questionPageSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send your answers. Try again.'**
  String get questionPageSubmitFailed;

  /// No description provided for @questionPageRejectFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reject the page. Try again.'**
  String get questionPageRejectFailed;

  /// Shown when sending a question page's answers failed and the page also changed meanwhile; the page now shows the new version with the answers kept.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send, and the page was updated. Check your answers.'**
  String get questionPageSubmitFailedChanged;

  /// Shown when rejecting a question page failed and the page also changed meanwhile; the page now shows the new version.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reject, and the page was updated. Check it first.'**
  String get questionPageRejectFailedChanged;

  /// No description provided for @questionPageUnknownResult.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the reply. Update the app and try again.'**
  String get questionPageUnknownResult;

  /// Shown in the question page's bottom bar when the computer's secret store refused a persistent secret answer; nothing was sent and the answers stay. The store is checked when Sesori starts on the computer, so a restart is the fix.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the secret. Restart Sesori on your computer.'**
  String get questionPageSecretNotKept;

  /// Shown when a persistent secret answer is longer than the computer's secret store keeps; a username and password count together. The limit is in bytes plus a separator for logins, so no number is shown.
  ///
  /// In en, this message translates to:
  /// **'Too long to save on this computer.'**
  String get questionPageSecretTooLong;

  /// No description provided for @questionPageChanged.
  ///
  /// In en, this message translates to:
  /// **'This page was updated. Your answers are kept; check them.'**
  String get questionPageChanged;

  /// Item of a question page's menu that ends the page with the answers it has, leaving the others unanswered.
  ///
  /// In en, this message translates to:
  /// **'Submit and skip the rest'**
  String get questionPageSubmitSkipRest;

  /// Main button of a question page with only some questions answered: sends those, and the page comes back with the rest.
  ///
  /// In en, this message translates to:
  /// **'Send {count} of {total} answers'**
  String questionPageSendAnswers(int count, int total);

  /// Shown in the question page's bottom bar when the user taps Submit with nothing answered; the page scrolls to its first question.
  ///
  /// In en, this message translates to:
  /// **'Answer a question first, or use Refine to write to Sesori.'**
  String get questionPageNothingAnswered;

  /// Title of the sheet that asks Sesori to change a whole question page. 'Refine' is also its button.
  ///
  /// In en, this message translates to:
  /// **'Refine this page'**
  String get questionPageRefineTitle;

  /// Label of the message field in the sheet that asks Sesori to change a question page.
  ///
  /// In en, this message translates to:
  /// **'What should Sesori know or change?'**
  String get questionPageRefineLabel;

  /// Under the message field of the refine sheet: how many answers the user has given on the page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Sesori changes the page and gives it back.} =1{Sesori changes the page and gives it back. Your answer stays as it is and isn\'t sent yet.} other{Sesori changes the page and gives it back. Your {count} answers stay as they are and aren\'t sent yet.}}'**
  String questionPageRefineHelper(int count);

  /// Under the refine sheet's message field when the page holds a secret the user typed, which is never stored.
  ///
  /// In en, this message translates to:
  /// **'Secrets you typed aren\'t kept. Enter them again when the page is back.'**
  String get questionPageRefineSecrets;

  /// Under the empty message field of the refine sheet when the user taps Refine.
  ///
  /// In en, this message translates to:
  /// **'Write what Sesori should know or change'**
  String get questionPageRefineNeedsNote;

  /// Shown in the question page's bottom bar when a refine request could not be sent; the message is kept in the sheet.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send your message. Try again.'**
  String get questionPageRefineFailed;

  /// Shown when a refine request failed and the page also changed meanwhile.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send your message, and the page was updated. Check it first.'**
  String get questionPageRefineFailedChanged;

  /// Shown when the user sends something about a question page that is already back with Sesori, such as from another device.
  ///
  /// In en, this message translates to:
  /// **'Sesori is already working on this page. Nothing was sent.'**
  String get questionPageAlreadyWithSesori;

  /// Shown when a question page refused a refine request or a partial answer because it only takes one decision.
  ///
  /// In en, this message translates to:
  /// **'This page only takes a decision. Pick one and submit.'**
  String get questionPageDecisionOnly;

  /// Shown when Sesori changed questions of a page while it was open; those questions carry the Updated tag.
  ///
  /// In en, this message translates to:
  /// **'This page was updated. Check the questions marked Updated.'**
  String get questionPageChangedMarked;

  /// Heading over the line that says what changed on a question page that came back. Sesori or the agent the page is for changed it; the app doesn't know which.
  ///
  /// In en, this message translates to:
  /// **'This page was updated'**
  String get questionPageUpdatedHeading;

  /// On a question page that came back: how many answers the user sent before. A Show button beside it unfolds them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 answer sent} other{{count} answers sent}}'**
  String questionPageSentEarlier(int count);

  /// No description provided for @questionPageImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get questionPageImageUnavailable;

  /// Header of Sesori's home. 'Sesori' is the product name; the placeholder is the open profile's name.
  ///
  /// In en, this message translates to:
  /// **'Sesori · {profile}'**
  String sesoriHomeTitle(String profile);

  /// Screen reader hint of the header title, which opens the profile sheet.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get sesoriProfilesSwitchHint;

  /// Screen reader hint of the header title when another profile has questions or To-dos waiting.
  ///
  /// In en, this message translates to:
  /// **'Switch profile. Another profile has something waiting'**
  String get sesoriProfilesOthersWaiting;

  /// No description provided for @sesoriProfilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get sesoriProfilesTitle;

  /// Marks the profile shown now in the profile sheet.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get sesoriProfileOpen;

  /// Subtitle of a profile row in the profile sheet: the profile's agents besides Sesori, and its skills.
  ///
  /// In en, this message translates to:
  /// **'{agents, plural, =0{Sesori alone} =1{Sesori + 1 agent} other{Sesori + {agents} agents}} · {skills, plural, =1{1 skill} other{{skills} skills}}'**
  String sesoriProfileMembers(int agents, int skills);

  /// Screen reader label of a profile row whose badge shows how many questions and To-dos wait in it.
  ///
  /// In en, this message translates to:
  /// **'{profile}, {count} waiting'**
  String sesoriProfileWaiting(String profile, int count);

  /// No description provided for @sesoriNewProfile.
  ///
  /// In en, this message translates to:
  /// **'New profile'**
  String get sesoriNewProfile;

  /// No description provided for @sesoriNewProfileRowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A fresh Sesori with no agents, skills or duties'**
  String get sesoriNewProfileRowSubtitle;

  /// No description provided for @sesoriProfilesFooter.
  ///
  /// In en, this message translates to:
  /// **'Every profile keeps running in the background. The badge counts its questions and To-dos.'**
  String get sesoriProfilesFooter;

  /// No description provided for @sesoriNewProfileIntro.
  ///
  /// In en, this message translates to:
  /// **'It gets its own Sesori, agents, skills, duties, questions and To-dos. Nothing from your other profiles is shared, so their chats stay clean.'**
  String get sesoriNewProfileIntro;

  /// No description provided for @sesoriNewProfileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sesoriNewProfileNameLabel;

  /// No description provided for @sesoriNewProfileNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Game idea'**
  String get sesoriNewProfileNameHint;

  /// No description provided for @sesoriNewProfileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name the profile first.'**
  String get sesoriNewProfileNameRequired;

  /// No description provided for @sesoriNewProfileHarnesses.
  ///
  /// In en, this message translates to:
  /// **'Sesori here thinks with'**
  String get sesoriNewProfileHarnesses;

  /// No description provided for @sesoriNewProfileFooter.
  ///
  /// In en, this message translates to:
  /// **'Sign-ins are shared by every profile. Everything else is separate.'**
  String get sesoriNewProfileFooter;

  /// Shown when another harness is tapped while Sesori is still starting on one.
  ///
  /// In en, this message translates to:
  /// **'Sesori is starting on {harness}. Wait for it to finish first.'**
  String sesoriHarnessBusy(String harness);

  /// No description provided for @sesoriTabChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get sesoriTabChat;

  /// Tab of Sesori's home, and of the desktop panel beside its chat, with the question pages and To-dos that wait on the user.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get sesoriTabInbox;

  /// Tab of Sesori's home with the profile's watched pull requests; shown only once it has any. Kept short for the tab bar.
  ///
  /// In en, this message translates to:
  /// **'PRs'**
  String get sesoriTabPullRequests;

  /// Screen reader label of a Sesori tab whose badge shows how many items wait for the user.
  ///
  /// In en, this message translates to:
  /// **'{tab}, {count} waiting'**
  String sesoriTabWaiting(String tab, int count);

  /// Screen reader label of the title of an Inbox item that changed since the user last opened it.
  ///
  /// In en, this message translates to:
  /// **'{title}, updated'**
  String sesoriInboxUpdatedTitle(String title);

  /// Screen reader label of an unread Inbox item's title.
  ///
  /// In en, this message translates to:
  /// **'{title}, unread'**
  String sesoriInboxUnreadTitle(String title);

  /// Screen reader label of the Inbox tab whose badge shows how many waiting items the user has not read.
  ///
  /// In en, this message translates to:
  /// **'{tab}, {count} unread'**
  String sesoriTabUnread(String tab, int count);

  /// Screen reader label of the three-dot button in the phone's Sesori home header. Its menu holds Agents, Calendar and Settings.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get sesoriHomeMore;

  /// Screen reader label of the three-dot button in the phone's Sesori home header while the connected computer's Sesori Desktop has an update ready.
  ///
  /// In en, this message translates to:
  /// **'More, a Sesori Desktop update is ready'**
  String get sesoriHomeMoreUpdateReady;

  /// No description provided for @sesoriAgents.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get sesoriAgents;

  /// No description provided for @sesoriCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get sesoriCalendar;

  /// Agents page when its first load fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the agents.'**
  String get sesoriAgentsLoadFailed;

  /// Note under the agents list.
  ///
  /// In en, this message translates to:
  /// **'Sesori creates, retires and assigns agents. Ask it in the chat.'**
  String get sesoriAgentsFooter;

  /// Role shown on Sesori's own row in the agents list.
  ///
  /// In en, this message translates to:
  /// **'Orchestrator'**
  String get sesoriOrchestrator;

  /// Title of Sesori's own work list, on its row in the agents list and atop its read-only page. Not the user's To-dos.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s work list'**
  String get sesoriWorkListTitle;

  /// Subtitle of the row in the agents list that opens Sesori's own work list.
  ///
  /// In en, this message translates to:
  /// **'What Sesori is doing and what\'s next'**
  String get sesoriWorkListRowSubtitle;

  /// Sesori's work list page with no items.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s list is empty.'**
  String get sesoriWorkListEmpty;

  /// Note under Sesori's read-only work list, telling it apart from the user's To-dos.
  ///
  /// In en, this message translates to:
  /// **'Only Sesori changes this list. Your own To-dos are in the Inbox.'**
  String get sesoriWorkListFooter;

  /// Sesori's work list page when its first load fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load Sesori\'s work list.'**
  String get sesoriWorkListLoadFailed;

  /// Alert when a pull to refresh of Sesori's work list fails while the last list keeps showing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh Sesori\'s work list'**
  String get sesoriWorkListRefreshFailed;

  /// Sesori's work list page while the profile has no Sesori because its chat restarts.
  ///
  /// In en, this message translates to:
  /// **'Sesori is restarting.'**
  String get sesoriWorkListRestarting;

  /// Body under sesoriWorkListRestarting.
  ///
  /// In en, this message translates to:
  /// **'Its work list shows once it\'s back.'**
  String get sesoriWorkListRestartingBody;

  /// State of an agent, or of Sesori, that is not working.
  ///
  /// In en, this message translates to:
  /// **'idle'**
  String get sesoriAgentIdle;

  /// State of an agent, or of Sesori, that can't work because its login's AI usage allowance is used up. Stands in the place of 'idle'.
  ///
  /// In en, this message translates to:
  /// **'no allowance left'**
  String get sesoriAgentUsedUp;

  /// As sesoriAgentUsedUp, when only one AI model's allowance is used up.
  ///
  /// In en, this message translates to:
  /// **'no allowance left for {model}'**
  String sesoriAgentUsedUpForModel(String model);

  /// When a used-up allowance comes back, after sesoriAgentUsedUp: a time such as 18:30, with the day when that is not today.
  ///
  /// In en, this message translates to:
  /// **'resets {when}'**
  String sesoriAgentResets(String when);

  /// State of an agent whose last turn ended in an error. Stands in the place of 'idle'.
  ///
  /// In en, this message translates to:
  /// **'in an error'**
  String get sesoriAgentFailed;

  /// State of an agent, or of Sesori, in the middle of a turn.
  ///
  /// In en, this message translates to:
  /// **'working'**
  String get sesoriAgentWorking;

  /// State of an agent, or of Sesori, that waits on the user: a permission request, a page it sent, or an approval it asked for.
  ///
  /// In en, this message translates to:
  /// **'waiting for you'**
  String get sesoriAgentAwaitingInput;

  /// How many sub-tasks a working agent runs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sub-task} other{{count} sub-tasks}}'**
  String sesoriAgentSubTasks(int count);

  /// State of an agent Sesori retired: it takes no more work, and its history stays readable.
  ///
  /// In en, this message translates to:
  /// **'retired'**
  String get sesoriAgentRetired;

  /// Heading of the Agents list's section for the agents Sesori retired.
  ///
  /// In en, this message translates to:
  /// **'Retired'**
  String get sesoriAgentsRetired;

  /// State of a paused agent with the reason the bridge gave, when this app does not know who paused it.
  ///
  /// In en, this message translates to:
  /// **'paused · {reason}'**
  String sesoriAgentPaused(String reason);

  /// State of an agent the user paused from the app; only the user can resume it.
  ///
  /// In en, this message translates to:
  /// **'paused by you'**
  String get sesoriAgentPausedByYou;

  /// State of an agent Sesori paused, with the reason Sesori gave.
  ///
  /// In en, this message translates to:
  /// **'paused by Sesori · {reason}'**
  String sesoriAgentPausedBySesori(String reason);

  /// State of an agent that paused itself, with its own reason.
  ///
  /// In en, this message translates to:
  /// **'paused by itself · {reason}'**
  String sesoriAgentPausedByItself(String reason);

  /// Screen-reader label of the agent page's Stop button, shown while the agent runs a turn. It stops the turn and its sub-agents; the agent is not paused.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get sesoriAgentStop;

  /// Screen-reader label of the agent page's Pause button. It stops the agent's turn; the agent then takes no messages and starts no turn until the user resumes it.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get sesoriAgentPause;

  /// Screen-reader label of the agent page's Resume button on a paused agent, whoever paused it.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get sesoriAgentResume;

  /// Stands for the model in the agent page's AI chip, like `Codex · Harness default`, when the agent has no model stored yet.
  ///
  /// In en, this message translates to:
  /// **'Harness default'**
  String get sesoriAgentModelDefault;

  /// No description provided for @sesoriAgentModelLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the models. Reconnect and try again.'**
  String get sesoriAgentModelLoadFailed;

  /// No description provided for @sesoriAgentModelSetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the model. Reconnect and try again.'**
  String get sesoriAgentModelSetFailed;

  /// Alert when the user taps a harness in the AI sheet that cannot run now.
  ///
  /// In en, this message translates to:
  /// **'{harness} cannot start now. Check it in Settings > Harnesses.'**
  String sesoriAgentHarnessUnavailable(String harness);

  /// Alert after an agent moved to another harness.
  ///
  /// In en, this message translates to:
  /// **'{name} moved to {harness}'**
  String sesoriAgentMoved(String name, String harness);

  /// Title of the AI sheet, which picks the harness, model, effort and account an agent or Sesori runs on. name is the agent's name, or Sesori.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s AI'**
  String sesoriAiTitle(String name);

  /// AI sheet footer while another harness than the current one is picked. Every move hands the earlier conversation over; a summary comes only from some tools, so the note promises none. name is the agent's name, or Sesori.
  ///
  /// In en, this message translates to:
  /// **'{name} continues in a new conversation on {harness}, with this one handed over.'**
  String sesoriAiSwitchNote(String name, String harness);

  /// Added to sesoriAiSwitchNote while the agent or Sesori is running a turn.
  ///
  /// In en, this message translates to:
  /// **'Its running turn stops.'**
  String get sesoriAiSwitchTurnStops;

  /// Shown under the AI sheet's accounts on the current harness while the agent or Sesori is running a turn, which an account change stops.
  ///
  /// In en, this message translates to:
  /// **'Picking another account stops its running turn first.'**
  String get sesoriAiAccountTurnStops;

  /// AI sheet button that moves the agent or Sesori to the picked harness, model, effort and account.
  ///
  /// In en, this message translates to:
  /// **'Switch to {harness}'**
  String sesoriAiSwitch(String harness);

  /// Toast answering a tap in the AI sheet while a harness switch still awaits the computer.
  ///
  /// In en, this message translates to:
  /// **'Still switching. Wait for it to finish.'**
  String get sesoriAiSwitchBusy;

  /// Title of the error toast when a harness switch failed; its message says why.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch to {harness}'**
  String sesoriAiSwitchFailed(String harness);

  /// Why a harness switch failed: the computer refused it for now.
  ///
  /// In en, this message translates to:
  /// **'Its running turn didn\'t stop, or another switch is in progress. Try again in a moment.'**
  String get sesoriAiSwitchRefused;

  /// Why a harness switch failed: the harness cannot start it, or does not offer the picked model or effort.
  ///
  /// In en, this message translates to:
  /// **'{harness} can\'t run it now. Check it in Settings > Harnesses.'**
  String sesoriAiSwitchUnavailable(String harness);

  /// Toast answering a tap on the AI sheet's switch button while the picked harness's models still load.
  ///
  /// In en, this message translates to:
  /// **'Loading {harness} models…'**
  String sesoriAiSwitchLoading(String harness);

  /// Alert when the user taps a retired agent's AI chip, which shows what it ran on but changes nothing.
  ///
  /// In en, this message translates to:
  /// **'This agent is retired'**
  String get sesoriAiAgentRetired;

  /// Alert when the user taps an agent's AI chip while the computer's Sesori cannot change its model.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on your computer to change this'**
  String get sesoriAiOlderBridge;

  /// Toast answering a tap on another harness in the AI sheet when the computer's Sesori cannot switch it.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on this computer to switch harnesses.'**
  String get sesoriAiSwitchOlderBridge;

  /// No description provided for @sesoriAgentStopFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not stop the agent. Reconnect and try again.'**
  String get sesoriAgentStopFailed;

  /// No description provided for @sesoriAgentPauseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not pause the agent. Reconnect and try again.'**
  String get sesoriAgentPauseFailed;

  /// No description provided for @sesoriAgentResumeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resume the agent. Reconnect and try again.'**
  String get sesoriAgentResumeFailed;

  /// Alert after Pause or Resume on a bridge too old to pause an agent from the app.
  ///
  /// In en, this message translates to:
  /// **'Update your bridge to pause and resume agents.'**
  String get sesoriAgentPauseOlderBridge;

  /// State of Sesori while its chat restarts.
  ///
  /// In en, this message translates to:
  /// **'restarting'**
  String get sesoriAgentRestarting;

  /// When an agent's next scheduled duty fires, on its row.
  ///
  /// In en, this message translates to:
  /// **'next: {when}'**
  String sesoriAgentNextFire(String when);

  /// Agent page tab: the agent's work list and recurring duties.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get sesoriAgentTabWork;

  /// Agent page tab: the agent's instructions and skills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get sesoriAgentTabSkills;

  /// Agent page when its first load fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this agent.'**
  String get sesoriAgentLoadFailed;

  /// Agent page for an agent the profile no longer has.
  ///
  /// In en, this message translates to:
  /// **'This agent is gone.'**
  String get sesoriAgentMissing;

  /// Body under sesoriAgentMissing.
  ///
  /// In en, this message translates to:
  /// **'It moved to another profile, or its profile closed.'**
  String get sesoriAgentMissingBody;

  /// Heading over an agent's open work items.
  ///
  /// In en, this message translates to:
  /// **'Open · {count}'**
  String sesoriWorkOpen(int count);

  /// Heading over the agent's duties, recurring and one-off, that add work to its list.
  ///
  /// In en, this message translates to:
  /// **'Duties'**
  String get sesoriWorkRecurring;

  /// Heading that folds or unfolds an agent's completed work items.
  ///
  /// In en, this message translates to:
  /// **'Done · {count}'**
  String sesoriWorkDone(int count);

  /// Unfolds an agent's completed work items.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get sesoriWorkShowDone;

  /// Folds an agent's completed work items away.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get sesoriWorkHideDone;

  /// Unfolds the answered questions or closed To-dos below the waiting ones.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get sesoriInboxShowSettled;

  /// Folds the answered questions or closed To-dos away.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get sesoriInboxHideSettled;

  /// Work tab with no items and no duties.
  ///
  /// In en, this message translates to:
  /// **'No work yet.'**
  String get sesoriWorkEmpty;

  /// Heading on an agent's Work tab over the git worktrees it made with create_worktree. Shown only while it has some.
  ///
  /// In en, this message translates to:
  /// **'Worktrees'**
  String get sesoriWorktrees;

  /// Button on one of an agent's worktrees. It removes the worktree only when it is safe to, under the same rule as the hourly cleanup, and never forces it.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get sesoriWorktreeRemove;

  /// Status of a worktree whose pull request merged at its last commit, with nothing uncommitted and its agent done; the hourly cleanup removes it.
  ///
  /// In en, this message translates to:
  /// **'Merged, safe to remove'**
  String get sesoriWorktreeRemovable;

  /// Status of a worktree whose folder was deleted outside Sesori; Sesori only stops tracking it.
  ///
  /// In en, this message translates to:
  /// **'Its folder is gone'**
  String get sesoriWorktreeFolderGone;

  /// Status of a worktree the cleanup keeps, with why.
  ///
  /// In en, this message translates to:
  /// **'Kept: {reason}'**
  String sesoriWorktreeKept(String reason);

  /// No description provided for @sesoriWorktreeReasonOutsideRoot.
  ///
  /// In en, this message translates to:
  /// **'outside Sesori\'s worktrees folder'**
  String get sesoriWorktreeReasonOutsideRoot;

  /// No description provided for @sesoriWorktreeReasonOtherAgentInside.
  ///
  /// In en, this message translates to:
  /// **'in use by another agent'**
  String get sesoriWorktreeReasonOtherAgentInside;

  /// No description provided for @sesoriWorktreeReasonAgentPaused.
  ///
  /// In en, this message translates to:
  /// **'agent paused'**
  String get sesoriWorktreeReasonAgentPaused;

  /// No description provided for @sesoriWorktreeReasonAgentRunning.
  ///
  /// In en, this message translates to:
  /// **'agent working'**
  String get sesoriWorktreeReasonAgentRunning;

  /// No description provided for @sesoriWorktreeReasonAgentHasOpenWork.
  ///
  /// In en, this message translates to:
  /// **'agent has open work'**
  String get sesoriWorktreeReasonAgentHasOpenWork;

  /// No description provided for @sesoriWorktreeReasonUncommittedChanges.
  ///
  /// In en, this message translates to:
  /// **'has local changes'**
  String get sesoriWorktreeReasonUncommittedChanges;

  /// No description provided for @sesoriWorktreeReasonOwnEnvFiles.
  ///
  /// In en, this message translates to:
  /// **'has its own .env file'**
  String get sesoriWorktreeReasonOwnEnvFiles;

  /// No description provided for @sesoriWorktreeReasonCommitsOnNoBranch.
  ///
  /// In en, this message translates to:
  /// **'has commits on no branch'**
  String get sesoriWorktreeReasonCommitsOnNoBranch;

  /// No description provided for @sesoriWorktreeReasonNoPullRequest.
  ///
  /// In en, this message translates to:
  /// **'no PR for its branch'**
  String get sesoriWorktreeReasonNoPullRequest;

  /// No description provided for @sesoriWorktreeReasonPullRequestOpen.
  ///
  /// In en, this message translates to:
  /// **'PR not merged'**
  String get sesoriWorktreeReasonPullRequestOpen;

  /// No description provided for @sesoriWorktreeReasonPullRequestClosed.
  ///
  /// In en, this message translates to:
  /// **'PR closed without merging'**
  String get sesoriWorktreeReasonPullRequestClosed;

  /// No description provided for @sesoriWorktreeReasonCommitsAfterMerge.
  ///
  /// In en, this message translates to:
  /// **'commits after the PR merged'**
  String get sesoriWorktreeReasonCommitsAfterMerge;

  /// No description provided for @sesoriWorktreeReasonPullRequestUnchecked.
  ///
  /// In en, this message translates to:
  /// **'could not check its PR'**
  String get sesoriWorktreeReasonPullRequestUnchecked;

  /// No description provided for @sesoriWorktreeReasonRemovalFailed.
  ///
  /// In en, this message translates to:
  /// **'git could not remove it'**
  String get sesoriWorktreeReasonRemovalFailed;

  /// Why a worktree is kept, when a newer bridge gave a reason this app does not know.
  ///
  /// In en, this message translates to:
  /// **'update Sesori to see why'**
  String get sesoriWorktreeReasonUnknown;

  /// No description provided for @sesoriWorktreeRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed the worktree. Its branch stays.'**
  String get sesoriWorktreeRemoved;

  /// No description provided for @sesoriWorktreeForgotten.
  ///
  /// In en, this message translates to:
  /// **'Its folder was already gone, so Sesori stopped tracking it.'**
  String get sesoriWorktreeForgotten;

  /// Title of the alert after Remove on a worktree that was not safe to remove; its message says why.
  ///
  /// In en, this message translates to:
  /// **'Kept the worktree'**
  String get sesoriWorktreeKeptTitle;

  /// No description provided for @sesoriWorktreeRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the worktree. Reconnect and try again.'**
  String get sesoriWorktreeRemoveFailed;

  /// Progress of a work item's steps.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String sesoriWorkSubtasksDone(int done, int total);

  /// Heading over an agent's work items that wait on something.
  ///
  /// In en, this message translates to:
  /// **'Blocked · {count}'**
  String sesoriWorkBlocked(int count);

  /// Label over what a blocked work item waits on.
  ///
  /// In en, this message translates to:
  /// **'Waiting on'**
  String get sesoriWorkWaitingOn;

  /// A blocked work item waits on a pull request.
  ///
  /// In en, this message translates to:
  /// **'PR #{number}'**
  String sesoriWorkLinkPullRequest(String number);

  /// A blocked work item waits on another work item, of the named agent or of Sesori.
  ///
  /// In en, this message translates to:
  /// **'“{item}” ({agent})'**
  String sesoriWorkLinkItem(String item, String agent);

  /// A blocked work item waits on another work item whose owner is no longer known.
  ///
  /// In en, this message translates to:
  /// **'“{item}”'**
  String sesoriWorkLinkItemUnowned(String item);

  /// A blocked work item waits on one of the user's To-dos.
  ///
  /// In en, this message translates to:
  /// **'To-do “{title}”'**
  String sesoriWorkLinkTodo(String title);

  /// A blocked work item waits on the user's answers to a question page.
  ///
  /// In en, this message translates to:
  /// **'Question “{title}”'**
  String sesoriWorkLinkQuestion(String title);

  /// A blocked work item waits until a time.
  ///
  /// In en, this message translates to:
  /// **'Until {when}'**
  String sesoriWorkLinkTime(String when);

  /// A blocked work item waits on a kind of thing this app version doesn't know.
  ///
  /// In en, this message translates to:
  /// **'Something a newer app shows'**
  String get sesoriWorkLinkUnknown;

  /// What a blocked work item waited on was rejected by the user, so the item still waits.
  ///
  /// In en, this message translates to:
  /// **'{link} · rejected'**
  String sesoriWorkLinkRejected(String link);

  /// The user said they can't do the To-do a blocked work item waited on, so the item still waits.
  ///
  /// In en, this message translates to:
  /// **'{link} · can\'t do'**
  String sesoriWorkLinkCantDo(String link);

  /// A blocked work item waits until Sesori lifts the block.
  ///
  /// In en, this message translates to:
  /// **'Sesori decides'**
  String get sesoriWorkSesoriDecides;

  /// Spoken by a screen reader before a work item's step or wait that has ended.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sesoriWorkLineDone;

  /// Spoken by a screen reader before a work item's step that is still to do.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get sesoriWorkLineNotDone;

  /// Spoken by a screen reader before something a blocked work item still waits on.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get sesoriWorkLineWaiting;

  /// Cadence of a duty that runs a script and wakes its agent only when the script says so.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{Checks every minute} other{Checks every {minutes} min}}'**
  String sesoriDutyChecksEvery(int minutes);

  /// When a recurring duty fires next.
  ///
  /// In en, this message translates to:
  /// **'next {when}'**
  String sesoriDutyNext(String when);

  /// A recurring duty that is turned off.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get sesoriDutyOff;

  /// Heading over an agent's instructions on its Skills tab.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get sesoriSkillsInstructions;

  /// Expands an agent's instructions or a skill's text in place, when only its first lines show.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get sesoriShowAll;

  /// Collapses an agent's expanded instructions or skill text back to its first lines.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get sesoriShowLess;

  /// Heading over an agent's own skills.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s own'**
  String sesoriSkillsOwn(String name);

  /// Heading over the skills every agent of the profile loads.
  ///
  /// In en, this message translates to:
  /// **'From everyone'**
  String get sesoriSkillsShared;

  /// Skills tab with no instructions and no skills.
  ///
  /// In en, this message translates to:
  /// **'{name} has no skills yet.'**
  String sesoriSkillsEmpty(String name);

  /// When the agent wrote one of its own skills.
  ///
  /// In en, this message translates to:
  /// **'learned {date}'**
  String sesoriSkillLearned(String date);

  /// An own skill that other agents load too.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{shared with 1 other agent} other{shared with {count} other agents}}'**
  String sesoriSkillSharedWith(int count);

  /// Calendar chip that shows the duties of Sesori and every agent.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get sesoriCalendarAll;

  /// Calendar heading for today.
  ///
  /// In en, this message translates to:
  /// **'Today · {day}'**
  String sesoriCalendarToday(String day);

  /// Calendar heading for tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow · {day}'**
  String sesoriCalendarTomorrow(String day);

  /// Calendar with no fires.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned for the next two weeks.'**
  String get sesoriCalendarEmpty;

  /// Calendar heading over duties that run a script on a short interval instead of at set times.
  ///
  /// In en, this message translates to:
  /// **'Checks'**
  String get sesoriCalendarChecks;

  /// Calendar heading over duties that are turned off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sesoriCalendarOff;

  /// Note under the calendar.
  ///
  /// In en, this message translates to:
  /// **'Agents create, move and tag these. Ask Sesori in the chat to change them.'**
  String get sesoriCalendarFooter;

  /// Calendar when its first load fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the calendar.'**
  String get sesoriCalendarLoadFailed;

  /// Title of the Pull requests tab on Sesori's home, which lists the pull requests Sesori and its agents watch, and the heading of an agent's pull requests on its Work tab.
  ///
  /// In en, this message translates to:
  /// **'Pull requests'**
  String get sesoriPullRequests;

  /// Pull requests page when its first load fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the pull requests.'**
  String get sesoriPullRequestsLoadFailed;

  /// Alert when a pull to refresh of the pull requests fails while the last list keeps showing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh the pull requests'**
  String get sesoriPullRequestsRefreshFailed;

  /// Alert when a pull to refresh of an agent's page fails while the last page keeps showing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh this agent'**
  String get sesoriAgentRefreshFailed;

  /// Alert when the AI chip is tapped and what the agent runs on (harness, model, account) cannot be read from the computer.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this agent\'s AI settings. Try again.'**
  String get sesoriAiLoadFailed;

  /// Alert when a pull to refresh of the agents list fails while the last list keeps showing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh the agents'**
  String get sesoriAgentsRefreshFailed;

  /// Alert when a pull to refresh of the calendar fails while the last calendar keeps showing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh the calendar'**
  String get sesoriCalendarRefreshFailed;

  /// Why a pull to refresh on Sesori's pages failed, under its alert title.
  ///
  /// In en, this message translates to:
  /// **'Your computer didn\'t answer. Showing what loaded last.'**
  String get sesoriRefreshFailedReason;

  /// Pull requests page once every watch has ended.
  ///
  /// In en, this message translates to:
  /// **'No watched pull requests.'**
  String get sesoriPullRequestsEmpty;

  /// Heading of pull requests that are ready and that the user merges.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get sesoriPullRequestsNeedsYou;

  /// Heading of open pull requests waiting on checks or review, or that an agent is fixing.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get sesoriPullRequestsInReview;

  /// Heading of pull requests that are ready and merge on their own.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get sesoriPullRequestsReady;

  /// Heading that folds or unfolds merged pull requests.
  ///
  /// In en, this message translates to:
  /// **'Merged · {count}'**
  String sesoriPullRequestsMerged(int count);

  /// Note under the pull requests page.
  ///
  /// In en, this message translates to:
  /// **'Agents watch these and fix what comes up. Open one to turn on auto-merge or stop watching it.'**
  String get sesoriPullRequestsFooter;

  /// Auto-merge and Stop watching row subtitle, and the alert a tap on either shows, on a pull request card opened from an agent's Work tab while the pull request list loads.
  ///
  /// In en, this message translates to:
  /// **'Pull requests are still loading, so this one can\'t change yet.'**
  String get sesoriPullRequestListLoading;

  /// Auto-merge and Stop watching row subtitle, and the alert a tap on either shows, on a pull request card opened from an agent's Work tab when the pull request list failed to load.
  ///
  /// In en, this message translates to:
  /// **'Pull requests couldn\'t load, so this one can\'t change here. Reconnect and try again.'**
  String get sesoriPullRequestListLoadFailed;

  /// Screen reader hint of a pull request row on the PRs tab or an agent's Work tab, which opens its detail card.
  ///
  /// In en, this message translates to:
  /// **'Opens its details'**
  String get sesoriPullRequestDetailsHint;

  /// Shown in a pull request's detail card, and as an alert, once its watch has ended, so auto-merge can no longer change.
  ///
  /// In en, this message translates to:
  /// **'This pull request is no longer watched.'**
  String get sesoriPullRequestNoLongerWatched;

  /// Short cadence of a duty that fires once.
  ///
  /// In en, this message translates to:
  /// **'once'**
  String get sesoriCadenceOnce;

  /// Short cadence of a daily duty.
  ///
  /// In en, this message translates to:
  /// **'daily'**
  String get sesoriCadenceDaily;

  /// Short cadence of a duty that fires on weekdays.
  ///
  /// In en, this message translates to:
  /// **'weekdays'**
  String get sesoriCadenceWeekdays;

  /// Short cadence of a weekly duty.
  ///
  /// In en, this message translates to:
  /// **'weekly'**
  String get sesoriCadenceWeekly;

  /// Short cadence of a duty that fires every few hours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{hourly} other{every {hours} h}}'**
  String sesoriCadenceEveryHours(int hours);

  /// Inbox filter: the Questions, To-dos, approvals and bug reports that wait for the user. How many follows it.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get sesoriInboxFilterOpen;

  /// Inbox filter: what the user put away until later. How many follows it.
  ///
  /// In en, this message translates to:
  /// **'Snoozed'**
  String get sesoriInboxFilterSnoozed;

  /// Inbox filter: the settled Questions and To-dos.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sesoriInboxFilterDone;

  /// Button in the Inbox, and the title of the choices it opens: which kind, agent and priority of items the lists show.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get sesoriInboxItemFilter;

  /// Heading over the kinds of Inbox items to show.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get sesoriInboxItemFilterKind;

  /// Heading over the agents whose Inbox items to show.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get sesoriInboxItemFilterAgent;

  /// Heading over the priorities of Inbox items to show.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get sesoriInboxItemFilterPriority;

  /// Choice that shows Inbox items of every kind, or of every priority.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get sesoriInboxItemFilterAll;

  /// Choice that shows the Inbox items of Sesori and every agent.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get sesoriInboxItemFilterEveryone;

  /// Choice that shows only Questions in the Inbox.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get sesoriInboxItemFilterQuestions;

  /// Choice that shows only To-dos in the Inbox.
  ///
  /// In en, this message translates to:
  /// **'To-dos'**
  String get sesoriInboxItemFilterTodos;

  /// Choice that shows only the approvals agents wait for in the Inbox.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get sesoriInboxItemFilterApprovals;

  /// Choice that shows only agents' bug reports for Sesori in the Inbox.
  ///
  /// In en, this message translates to:
  /// **'Bug reports'**
  String get sesoriInboxItemFilterBugReports;

  /// Takes back every choice of kind, agent and priority in the Inbox.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get sesoriInboxItemFilterClear;

  /// Closes the Inbox's filter choices and shows the items they leave.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 item} other{Show {count} items}}'**
  String sesoriInboxItemFilterShowCount(int count);

  /// As the button with a count, while Done has older items not loaded yet.
  ///
  /// In en, this message translates to:
  /// **'Show items'**
  String get sesoriInboxItemFilterShow;

  /// Screen reader label of a kind, agent or priority the Inbox is filtered by; a tap removes it.
  ///
  /// In en, this message translates to:
  /// **'Remove filter: {name}'**
  String sesoriInboxItemFilterRemove(String name);

  /// The Inbox is empty because of the filter; names the chosen priority and kind.
  ///
  /// In en, this message translates to:
  /// **'No {priority, select, urgent{urgent } high{high-priority } normal{normal-priority } whenever{whenever-priority } other{}}{type, select, question{questions} todo{to-dos} approval{approvals} bugReport{bug reports} other{items}}'**
  String sesoriInboxItemFilterNone(String priority, String type);

  /// As without an agent, with the chosen one, such as: No bug reports from Orders.
  ///
  /// In en, this message translates to:
  /// **'No {priority, select, urgent{urgent } high{high-priority } normal{normal-priority } whenever{whenever-priority } other{}}{type, select, question{questions} todo{to-dos} approval{approvals} bugReport{bug reports} other{items}} from {agent}'**
  String sesoriInboxItemFilterNoneFrom(String priority, String type, String agent);

  /// Under the empty Inbox filter Open: how many items the choices leave out.
  ///
  /// In en, this message translates to:
  /// **'Your filter hides {count, plural, =1{1 open item} other{{count} open items}}.'**
  String sesoriInboxItemFilterHidesOpen(int count);

  /// Under the empty Inbox filter Snoozed: how many items the choices leave out.
  ///
  /// In en, this message translates to:
  /// **'Your filter hides {count, plural, =1{1 snoozed item} other{{count} snoozed items}}.'**
  String sesoriInboxItemFilterHidesSnoozed(int count);

  /// Under the empty Inbox filter Done: how many items the choices leave out.
  ///
  /// In en, this message translates to:
  /// **'Your filter hides {count, plural, =1{1 done item} other{{count} done items}}.'**
  String sesoriInboxItemFilterHidesDone(int count);

  /// Under the empty Inbox filter With Sesori: how many items the choices leave out.
  ///
  /// In en, this message translates to:
  /// **'Your filter hides {count, plural, =1{1 item} other{{count} items}} with Sesori.'**
  String sesoriInboxItemFilterHidesWithSesori(int count);

  /// Button in the empty Inbox that takes back every choice of kind, agent and priority.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get sesoriInboxItemFilterClearAll;

  /// No description provided for @sesoriInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing waits for you.'**
  String get sesoriInboxEmpty;

  /// No description provided for @sesoriInboxWithSesoriEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is with Sesori.'**
  String get sesoriInboxWithSesoriEmpty;

  /// No description provided for @sesoriInboxSnoozedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is snoozed.'**
  String get sesoriInboxSnoozedEmpty;

  /// No description provided for @sesoriInboxDoneEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is done yet.'**
  String get sesoriInboxDoneEmpty;

  /// Summary of a waiting question page in the Inbox: the choices of its one question, joined with slashes.
  ///
  /// In en, this message translates to:
  /// **'Answer: {choices}'**
  String sesoriQuestionChoices(String choices);

  /// No description provided for @sesoriInboxLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load them from your computer.'**
  String get sesoriInboxLoadFailed;

  /// No description provided for @sesoriInboxSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your computer. Try again.'**
  String get sesoriInboxSendFailed;

  /// No description provided for @sesoriPriorityUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get sesoriPriorityUrgent;

  /// No description provided for @sesoriPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get sesoriPriorityHigh;

  /// No description provided for @sesoriPriorityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get sesoriPriorityNormal;

  /// No description provided for @sesoriPriorityWhenever.
  ///
  /// In en, this message translates to:
  /// **'Whenever'**
  String get sesoriPriorityWhenever;

  /// Who asks a question: an agent's name, or Sesori's own.
  ///
  /// In en, this message translates to:
  /// **'from {agent}'**
  String sesoriQuestionFrom(String agent);

  /// No description provided for @sesoriQuestionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question} other{{count} questions}}'**
  String sesoriQuestionCount(int count);

  /// Tag on a settled question page the user answered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get sesoriQuestionsAnswered;

  /// The Show older button after loading older settled items failed; tapping it tries again.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load older ones. Try again'**
  String get sesoriShowOlderFailed;

  /// Summary of an answered question page with several answers or none.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No answers} =1{1 answer} other{{count} answers}}'**
  String sesoriAnswerCount(int count);

  /// Which agent waits on a To-do.
  ///
  /// In en, this message translates to:
  /// **'for {agent}'**
  String sesoriTodoFor(String agent);

  /// Tag on a notification To-do naming the agent that sent the notification; it does not have to act on it.
  ///
  /// In en, this message translates to:
  /// **'from {agent}'**
  String sesoriTodoFrom(String agent);

  /// Button on a To-do asking the user to sign in to an MCP server; opens the sign-in sheet for that server. The To-do closes by itself once the sign-in succeeds.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {server}'**
  String sesoriTodoMcpSignIn(String server);

  /// Line under an MCP sign-in To-do's Sign in button.
  ///
  /// In en, this message translates to:
  /// **'Opens {server} in a browser. This To-do closes by itself once you\'re signed in.'**
  String sesoriTodoMcpSignInHelp(String server);

  /// Button on an MCP sign-in To-do, in place of Done while the sign-in is pending: closes the To-do's sheet and leaves the To-do open for later. It sends nothing.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get sesoriTodoNotNow;

  /// Title of the sheet that signs the user in to an MCP server from its To-do.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {server}'**
  String mcpSignInTitle(String server);

  /// Under the server's name at the top of the sign-in sheet: the agent the sign-in is for.
  ///
  /// In en, this message translates to:
  /// **'for {agent}'**
  String mcpSignInForAgent(String agent);

  /// Line at the top of the sign-in sheet saying who uses the account once signed in.
  ///
  /// In en, this message translates to:
  /// **'{agent} will use your {server} account.'**
  String mcpSignInPurpose(String agent, String server);

  /// First step of the sign-in sheet while it is under way.
  ///
  /// In en, this message translates to:
  /// **'Getting your computer ready…'**
  String get mcpSignInStepPreparing;

  /// Under the first step of the sign-in sheet while it is under way.
  ///
  /// In en, this message translates to:
  /// **'Starting {agent}\'s session'**
  String mcpSignInStepPreparingDetail(String agent);

  /// First step of the sign-in sheet once done.
  ///
  /// In en, this message translates to:
  /// **'Computer ready'**
  String get mcpSignInStepReady;

  /// Second step of the sign-in sheet: the provider's page waits for the user's approval.
  ///
  /// In en, this message translates to:
  /// **'Approve access in your browser'**
  String get mcpSignInStepApprove;

  /// Under the second step while it is under way: explains why the provider's page names the coding tool instead of Sesori.
  ///
  /// In en, this message translates to:
  /// **'The page may say “{harness}”: that\'s the tool {agent} runs on.'**
  String mcpSignInStepApproveDetail(String harness, String agent);

  /// Under the second step while the browser opens.
  ///
  /// In en, this message translates to:
  /// **'Opening the sign-in page…'**
  String get mcpSignInBrowserOpening;

  /// Under the second step when another sign-in page holds the browser.
  ///
  /// In en, this message translates to:
  /// **'Another sign-in page is open. Close it, then open this one again.'**
  String get mcpSignInBrowserBlocked;

  /// Under the second step when the browser failed to open.
  ///
  /// In en, this message translates to:
  /// **'The sign-in page didn\'t open. Open it again.'**
  String get mcpSignInBrowserFailed;

  /// Under the second step when the open sign-in page can no longer return to the app; the button below opens it again.
  ///
  /// In en, this message translates to:
  /// **'The sign-in page lost its connection to Sesori. Close it, then open it again below.'**
  String get mcpSignInBrowserLost;

  /// Third step of the sign-in sheet: the computer completes the sign-in.
  ///
  /// In en, this message translates to:
  /// **'Finish on your computer'**
  String get mcpSignInStepFinish;

  /// Button that opens the sign-in page of an MCP server, once the user saw where it is.
  ///
  /// In en, this message translates to:
  /// **'Open the sign-in page'**
  String get mcpSignInOpen;

  /// Label above the host of the sign-in page, for example auth.example.com, when it is not the MCP server's own.
  ///
  /// In en, this message translates to:
  /// **'Sign-in at'**
  String get mcpSignInAt;

  /// Shown before the sign-in page opens, below that page's host, when it is not the MCP server's own. serverHost is the MCP server's, for example mcp.example.com.
  ///
  /// In en, this message translates to:
  /// **'{serverHost} then gets access to your account there.'**
  String mcpSignInElsewhere(String serverHost);

  /// Button on the sign-in sheet that opens the provider's sign-in page again.
  ///
  /// In en, this message translates to:
  /// **'Open the sign-in page again'**
  String get mcpSignInOpenAgain;

  /// Button on the sign-in sheet that stops the sign-in and closes the sheet.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get mcpSignInCancel;

  /// Alert when the user taps Cancel on a sign-in the coding tool can only end on its own.
  ///
  /// In en, this message translates to:
  /// **'{harness} can\'t stop this sign-in from here'**
  String mcpSignInCannotCancel(String harness);

  /// Message of the alert when a sign-in can't be cancelled from the app.
  ///
  /// In en, this message translates to:
  /// **'It ends by itself if you don\'t approve it. You can close this and leave it.'**
  String get mcpSignInCannotCancelDetail;

  /// Title of the sign-in sheet once the sign-in succeeded.
  ///
  /// In en, this message translates to:
  /// **'{server} is connected'**
  String mcpSignInConnected(String server);

  /// Under the success title.
  ///
  /// In en, this message translates to:
  /// **'{agent} can use your {server} account now. We marked the To-do done and told {agent}.'**
  String mcpSignInConnectedDetail(String agent, String server);

  /// Button that closes the sign-in sheet and its To-do once the sign-in succeeded.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mcpSignInDone;

  /// Title of the sign-in sheet when the sign-in ended without signing in.
  ///
  /// In en, this message translates to:
  /// **'Sign-in wasn\'t finished'**
  String get mcpSignInStopped;

  /// Why the sign-in was not finished: the user closed the provider's page.
  ///
  /// In en, this message translates to:
  /// **'You closed the {server} page before approving. Nothing changed.'**
  String mcpSignInCancelledDetail(String server);

  /// Why the sign-in was not finished: the user declined on the provider's page.
  ///
  /// In en, this message translates to:
  /// **'You declined access on the {server} page. Nothing changed.'**
  String mcpSignInDeclinedDetail(String server);

  /// Why the sign-in was not finished: the provider's page expired.
  ///
  /// In en, this message translates to:
  /// **'The {server} page expired before you approved. Nothing changed.'**
  String mcpSignInExpiredDetail(String server);

  /// Button that starts the sign-in again after it stopped or failed.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get mcpSignInTryAgain;

  /// Button that closes the sign-in sheet after it stopped or failed, leaving the To-do open.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get mcpSignInNotNow;

  /// Title of the sign-in sheet when the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect {server}'**
  String mcpSignInFailed(String server);

  /// Why the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'{agent}\'s session didn\'t start on your computer.'**
  String mcpSignInProblemSessionNotStarted(String agent);

  /// Why the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'Another sign-in is running on your computer. Finish or cancel it, then try again.'**
  String get mcpSignInProblemOtherSignIn;

  /// Why the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'{agent}\'s session has no server called {server}.'**
  String mcpSignInProblemServerNotFound(String agent, String server);

  /// Why the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'{harness} can\'t sign in to {server} from the app.'**
  String mcpSignInProblemNotSupported(String harness, String server);

  /// Why the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on your computer to sign in from the app.'**
  String get mcpSignInProblemBridgeTooOld;

  /// Why the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'Your computer isn\'t connected. Check that it\'s on and Sesori is running.'**
  String get mcpSignInProblemOffline;

  /// Why the sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'Your computer couldn\'t finish the sign-in. It may be offline, or {server} refused the request.'**
  String mcpSignInProblemFailedOnComputer(String server);

  /// Why the sign-in failed, when the app can't tell.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while signing in.'**
  String get mcpSignInProblemUnknown;

  /// Label over the technical details of a failed sign-in, which Ask Sesori for help sends.
  ///
  /// In en, this message translates to:
  /// **'Details for Sesori'**
  String get mcpSignInDetailsLabel;

  /// Button on a failed sign-in that sends the details to Sesori as a refine request on the To-do and closes the sheet.
  ///
  /// In en, this message translates to:
  /// **'Ask Sesori for help'**
  String get mcpSignInAskSesori;

  /// The refine message Ask Sesori for help sends.
  ///
  /// In en, this message translates to:
  /// **'Signing in to {server} failed: {details}. Can you help?'**
  String mcpSignInHelpNote(String server, String details);

  /// Line under a notification To-do's text saying why an agent or Sesori notified the user's phone; for a notification the user asked for, what they asked to be told about.
  ///
  /// In en, this message translates to:
  /// **'Why: {reason}'**
  String sesoriTodoNotificationReason(String reason);

  /// Button on a notification To-do that closes it and opens the chat of the agent that sent the notification, or Sesori's chat when Sesori sent it. It does not dismiss the To-do. Also the button on an agent's page that opens the agent's chat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get sesoriTodoOpenChat;

  /// Button that closes a notification To-do once the user has read it. The sender is not told.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get sesoriTodoDismiss;

  /// Button that closes a To-do as done, sending the note field's text if any.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sesoriTodoDone;

  /// Button that closes a To-do the user won't do, sending the note field's text if any.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get sesoriTodoReject;

  /// Button that sends an open To-do back to Sesori to change or clarify, with the note field's text if any. The To-do stays open.
  ///
  /// In en, this message translates to:
  /// **'Refine'**
  String get sesoriTodoRefine;

  /// Label of the field on an open To-do whose text goes with Done, Reject or Refine.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get sesoriTodoNoteLabel;

  /// Placeholder of a To-do's optional note field.
  ///
  /// In en, this message translates to:
  /// **'Anything Sesori should know, or what should change'**
  String get sesoriTodoNoteHint;

  /// Small line under a To-do's note field, explaining the buttons below it.
  ///
  /// In en, this message translates to:
  /// **'Each button sends your note. Refine sends the To-do back to Sesori to change it.'**
  String get sesoriTodoNoteHelp;

  /// Button on an agent's bug report for Sesori; opens the issue report editor pre-filled with the agent's draft, where the user edits it and confirms what is sent to the Sesori team.
  ///
  /// In en, this message translates to:
  /// **'Send report to Sesori'**
  String get sesoriIssueReportSend;

  /// Button on an agent's bug report for Sesori that closes it without sending anything to the Sesori team, passing the note field's text to the agent if any.
  ///
  /// In en, this message translates to:
  /// **'Don\'t send'**
  String get sesoriIssueReportDontSend;

  /// Small line under the note field of an agent's bug report for Sesori, explaining its two buttons.
  ///
  /// In en, this message translates to:
  /// **'Nothing reaches Sesori until you review and confirm the report. Don\'t send closes it and passes your note to the agent.'**
  String get sesoriTodoIssueReportHelp;

  /// Chip on an issue report an agent filed about Sesori itself, telling it apart from the user's To-dos, and the title of its sheet.
  ///
  /// In en, this message translates to:
  /// **'Agent bug report for Sesori'**
  String get sesoriIssueReportTag;

  /// Tag on an agent's bug report for Sesori naming the agent that filed it.
  ///
  /// In en, this message translates to:
  /// **'Filed by {agent}'**
  String sesoriIssueReportFiledBy(String agent);

  /// Tag on a bug report for Sesori that Sesori, the orchestrator, filed itself rather than one of its agents.
  ///
  /// In en, this message translates to:
  /// **'Filed by Sesori'**
  String get sesoriIssueReportFiledBySesori;

  /// How a closed agent bug report for Sesori ended: the user sent it to the Sesori team.
  ///
  /// In en, this message translates to:
  /// **'Sent to Sesori'**
  String get sesoriIssueReportOutcomeSent;

  /// How a closed agent bug report for Sesori ended: the user chose not to send it.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get sesoriIssueReportOutcomeNotSent;

  /// Title of the sheet that shows one To-do.
  ///
  /// In en, this message translates to:
  /// **'To-do'**
  String get sesoriTodoTitle;

  /// No description provided for @sesoriTodoAlreadyClosed.
  ///
  /// In en, this message translates to:
  /// **'This To-do is already closed.'**
  String get sesoriTodoAlreadyClosed;

  /// On an opened Question or To-do the user answered or closed: Sesori still acts on it.
  ///
  /// In en, this message translates to:
  /// **'With Sesori'**
  String get sesoriInboxWithSesori;

  /// Beside how the user answered or closed an item Sesori still acts on, when they left no note.
  ///
  /// In en, this message translates to:
  /// **'Sesori is working on it'**
  String get sesoriInboxWithSesoriWorking;

  /// Heading over the line Sesori left on what it did about the user's answer or closed To-do.
  ///
  /// In en, this message translates to:
  /// **'What Sesori did'**
  String get sesoriInboxResultHeading;

  /// Menu action on a read Inbox item: shows it unread again, on every device.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get sesoriInboxMarkUnread;

  /// Menu section heading over the times an Inbox item can be snoozed until; it comes back unread at the top, without a notification.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get sesoriInboxRemindMe;

  /// No description provided for @sesoriInboxRemindInAnHour.
  ///
  /// In en, this message translates to:
  /// **'In 1 hour'**
  String get sesoriInboxRemindInAnHour;

  /// No description provided for @sesoriInboxRemindTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get sesoriInboxRemindTomorrow;

  /// No description provided for @sesoriInboxRemindNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get sesoriInboxRemindNextWeek;

  /// A snoozed Inbox item comes back later today at this time.
  ///
  /// In en, this message translates to:
  /// **'Back at {time}'**
  String sesoriInboxBackToday(String time);

  /// A snoozed Inbox item comes back tomorrow at this time.
  ///
  /// In en, this message translates to:
  /// **'Back tomorrow {time}'**
  String sesoriInboxBackTomorrow(String time);

  /// A snoozed Inbox item comes back on this day (a weekday name or a date) at this time.
  ///
  /// In en, this message translates to:
  /// **'Back {day} {time}'**
  String sesoriInboxBackOn(String day, String time);

  /// Marking an Inbox item unread or snoozing it failed; the item is shown as before.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your computer. Try again.'**
  String get sesoriInboxItemChangeFailed;

  /// The user changed an Inbox item again while their last change to it was still being saved.
  ///
  /// In en, this message translates to:
  /// **'Still saving your last change to this. Try again in a moment.'**
  String get sesoriInboxItemChangeBusy;

  /// The user tapped the notification of a question page or To-do that Sesori has by now; it opens under this.
  ///
  /// In en, this message translates to:
  /// **'Sesori is already working on this.'**
  String get sesoriInboxItemWithSesori;

  /// The user tapped the notification of a question page that was answered meanwhile; it opens read-only under this.
  ///
  /// In en, this message translates to:
  /// **'This page is already answered.'**
  String get sesoriPageAlreadyAnswered;

  /// The user tapped the notification of a question page that was rejected or withdrawn meanwhile; it opens read-only under this.
  ///
  /// In en, this message translates to:
  /// **'This page is already closed.'**
  String get sesoriPageAlreadyClosed;

  /// The user picked a menu action on an Inbox item that was answered or closed meanwhile, such as on another device.
  ///
  /// In en, this message translates to:
  /// **'This is no longer waiting in your Inbox.'**
  String get sesoriInboxItemGone;

  /// Heading over the approvals pinned on top of the Inbox.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your approval'**
  String get sesoriApprovalsHeading;

  /// Tag on an approval To-do, and the title of its sheet.
  ///
  /// In en, this message translates to:
  /// **'Approval'**
  String get sesoriApprovalTag;

  /// No description provided for @sesoriApprovalApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get sesoriApprovalApprove;

  /// Answer to an agent's request to use a saved secret: this command only.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get sesoriApprovalAllowOnce;

  /// Answer to an agent's request to use a saved secret: opens the choice of how long.
  ///
  /// In en, this message translates to:
  /// **'Allow for a time'**
  String get sesoriApprovalAllowForATime;

  /// Answer to an agent's request to use a saved secret: without asking for this long.
  ///
  /// In en, this message translates to:
  /// **'Allow for {time}'**
  String sesoriApprovalAllowFor(String time);

  /// No description provided for @sesoriSecretTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow for how long?'**
  String get sesoriSecretTimeTitle;

  /// No description provided for @sesoriSecretTimeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 minute} other{{count} minutes}}'**
  String sesoriSecretTimeMinutes(int count);

  /// No description provided for @sesoriSecretTimeHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 hour} other{{count} hours}}'**
  String sesoriSecretTimeHours(int count);

  /// No description provided for @sesoriSecretTimeDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String sesoriSecretTimeDays(int count);

  /// No description provided for @sesoriSecretTimeAnotherEnd.
  ///
  /// In en, this message translates to:
  /// **'Another end'**
  String get sesoriSecretTimeAnotherEnd;

  /// No description provided for @sesoriSecretTimePickEnd.
  ///
  /// In en, this message translates to:
  /// **'Pick a day and time'**
  String get sesoriSecretTimePickEnd;

  /// No description provided for @sesoriSecretTimeAllowUntilThen.
  ///
  /// In en, this message translates to:
  /// **'Allow until then'**
  String get sesoriSecretTimeAllowUntilThen;

  /// Under a time a secret can be allowed for: when it ends.
  ///
  /// In en, this message translates to:
  /// **'Until {time} today'**
  String sesoriSecretTimeUntilToday(String time);

  /// No description provided for @sesoriSecretTimeUntilTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Until tomorrow {time}'**
  String sesoriSecretTimeUntilTomorrow(String time);

  /// No description provided for @sesoriSecretTimeUntilDay.
  ///
  /// In en, this message translates to:
  /// **'Until {day}, {time}'**
  String sesoriSecretTimeUntilDay(String day, String time);

  /// No description provided for @sesoriApprovalDeny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get sesoriApprovalDeny;

  /// No description provided for @sesoriApprovalAlwaysAllow.
  ///
  /// In en, this message translates to:
  /// **'Always allow'**
  String get sesoriApprovalAlwaysAllow;

  /// Instead of actions on an approval this app version does not know.
  ///
  /// In en, this message translates to:
  /// **'Update the Sesori app to answer this.'**
  String get sesoriApprovalUnsupported;

  /// No description provided for @sesoriApprovalAlreadyAnswered.
  ///
  /// In en, this message translates to:
  /// **'This approval is already answered.'**
  String get sesoriApprovalAlreadyAnswered;

  /// Approval detail fact label: why the agent asks, in its own words.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get sesoriApprovalReason;

  /// No description provided for @sesoriApprovalSecret.
  ///
  /// In en, this message translates to:
  /// **'Secret'**
  String get sesoriApprovalSecret;

  /// No description provided for @sesoriApprovalFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get sesoriApprovalFolder;

  /// No description provided for @sesoriApprovalCommand.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get sesoriApprovalCommand;

  /// No description provided for @sesoriApprovalRunsAsYou.
  ///
  /// In en, this message translates to:
  /// **'Runs on your computer as you, outside the agent\'s own permission checks. Anything in the output that looks like the secret is hidden before the agent sees it.'**
  String get sesoriApprovalRunsAsYou;

  /// Approval detail, from a computer that can't allow a time: what Allow once and Always allow do. Always allow covers every later run with the secret, whoever asks.
  ///
  /// In en, this message translates to:
  /// **'It runs once. Always allow lets later runs with this secret go ahead without asking, until you stop it in Settings › Secrets.'**
  String get sesoriApprovalRunsOnce;

  /// No description provided for @sesoriApprovalCoversTime.
  ///
  /// In en, this message translates to:
  /// **'For {time}, every command from {agent} with this secret runs without asking, also those waiting now.'**
  String sesoriApprovalCoversTime(String time, String agent);

  /// No description provided for @sesoriApprovalFromSesori.
  ///
  /// In en, this message translates to:
  /// **'Sesori'**
  String get sesoriApprovalFromSesori;

  /// No description provided for @sesoriApprovalStopInSettings.
  ///
  /// In en, this message translates to:
  /// **'You can stop it in Settings › Secrets.'**
  String get sesoriApprovalStopInSettings;

  /// Right above the answers of a request to use a saved secret, when the agent named no time: what they cover.
  ///
  /// In en, this message translates to:
  /// **'It runs once. Allow for a time or Always allow lets waiting and later runs with this secret go ahead without asking, until the time is up or you stop it in Settings › Secrets.'**
  String get sesoriApprovalRunsOnceOrTime;

  /// Approval detail: what approving a command whose output is saved as a new secret means.
  ///
  /// In en, this message translates to:
  /// **'Runs once on your computer as you, outside the agent\'s own permission checks. What it prints is saved as this secret; the agent gets only the secret\'s id, title and length, never its value.'**
  String get sesoriApprovalSecretSaveRunsAsYou;

  /// Approval detail fact label: what the approved command is for.
  ///
  /// In en, this message translates to:
  /// **'Used for'**
  String get sesoriApprovalUsedFor;

  /// Approval detail 'Used for' value for a PR monitor reply token command.
  ///
  /// In en, this message translates to:
  /// **'Posting PR replies with the token\'s account'**
  String get sesoriApprovalReplyTokenUse;

  /// Approval detail: what running a reply token command means.
  ///
  /// In en, this message translates to:
  /// **'Runs on your computer as you, outside the agent\'s own permission checks. The token it prints is used for the reply and never shown in the chat.'**
  String get sesoriApprovalReplyTokenRunsAsYou;

  /// Approval detail: when a reply token command runs once approved.
  ///
  /// In en, this message translates to:
  /// **'Sesori runs it each time it posts a PR reply, until you change it.'**
  String get sesoriApprovalReplyTokenEachReply;

  /// No description provided for @sesoriApprovalOutcomeApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get sesoriApprovalOutcomeApproved;

  /// No description provided for @sesoriApprovalOutcomeDenied.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get sesoriApprovalOutcomeDenied;

  /// Tag on the Inbox row of Sesori's request to set up an MCP server.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get sesoriSetupTag;

  /// Who may use the requested MCP server, in the middle of the row's line.
  ///
  /// In en, this message translates to:
  /// **'for {agents}'**
  String sesoriSetupFor(String agents);

  /// As sesoriSetupFor, when every agent may use it.
  ///
  /// In en, this message translates to:
  /// **'for all agents'**
  String get sesoriSetupForAll;

  /// End of the row's line when the user has to enter a key.
  ///
  /// In en, this message translates to:
  /// **'needs a key'**
  String get sesoriSetupNeedsKey;

  /// Why Sesori asks for the server, in its own words.
  ///
  /// In en, this message translates to:
  /// **'Sesori: “{why}”'**
  String sesoriSetupWhy(String why);

  /// Label over the address the server has now.
  ///
  /// In en, this message translates to:
  /// **'Old web address'**
  String get sesoriSetupOldAddress;

  /// Label over the address Sesori asks to change the server to.
  ///
  /// In en, this message translates to:
  /// **'New web address'**
  String get sesoriSetupNewAddress;

  /// Label over Sesori's line on what the server is for.
  ///
  /// In en, this message translates to:
  /// **'What it\'s for'**
  String get sesoriSetupPurpose;

  /// Label over how the server's tools may be used.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get sesoriSetupTools;

  /// How the tools of the requested server may be used.
  ///
  /// In en, this message translates to:
  /// **'All its tools run without asking'**
  String get sesoriSetupToolsRun;

  /// Label of the field for the requested server's key.
  ///
  /// In en, this message translates to:
  /// **'{server} key'**
  String sesoriSetupKey(String server);

  /// Above the key field when the server had a key at its old address.
  ///
  /// In en, this message translates to:
  /// **'Enter the key again for the new address.'**
  String get sesoriSetupKeyAgain;

  /// Under the key field.
  ///
  /// In en, this message translates to:
  /// **'The key is kept safely on your computer. Agents never see it.'**
  String get sesoriSetupKeyPrivacy;

  /// Under the key field for a Linux computer, followed by secretStorageLinux, or alone for a computer whose system is unknown.
  ///
  /// In en, this message translates to:
  /// **'The key goes only to your computer.'**
  String get sesoriSetupKeyOnComputer;

  /// On a setup request, after Allow, when the new MCP server refused without a sign-in.
  ///
  /// In en, this message translates to:
  /// **'{server} wants you to sign in first. Nothing was added yet.'**
  String sesoriSetupSignInFirst(String server);

  /// On a request to change an MCP server, after Allow, when the server refused without a sign-in.
  ///
  /// In en, this message translates to:
  /// **'{server} wants you to sign in first. Nothing was changed yet.'**
  String sesoriSetupSignInFirstChange(String server);

  /// Above the buttons of a setup request for a server with a sign-in in the browser.
  ///
  /// In en, this message translates to:
  /// **'Next, {server} opens in your browser. Your sign‑in is kept safely on your computer. Agents never see it.'**
  String sesoriSetupBrowserNext(String server);

  /// As sesoriSetupBrowserNext, for a Linux computer, followed by secretStorageLinux, or alone for a computer whose system is unknown.
  ///
  /// In en, this message translates to:
  /// **'Next, {server} opens in your browser. Your sign‑in stays on your computer.'**
  String sesoriSetupBrowserNextOnComputer(String server);

  /// Label of the note sent with either answer.
  ///
  /// In en, this message translates to:
  /// **'Note to Sesori (optional)'**
  String get sesoriSetupNote;

  /// Button that has the computer try and add the server.
  ///
  /// In en, this message translates to:
  /// **'Allow and add'**
  String get sesoriSetupAllow;

  /// Button that allows a setup request by signing in to the server in the browser.
  ///
  /// In en, this message translates to:
  /// **'Allow and sign in'**
  String get sesoriSetupAllowSignIn;

  /// Button that has the computer try the new address and change the server to it.
  ///
  /// In en, this message translates to:
  /// **'Allow and change'**
  String get sesoriSetupAllowChange;

  /// Button that turns the request down.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get sesoriSetupDecline;

  /// Shown when a server requested without a key wants one.
  ///
  /// In en, this message translates to:
  /// **'{server} asks for a key, but this request is for a server without one. Nothing was added. Decline it and tell Sesori that a key is needed.'**
  String sesoriSetupKeyNeeded(String server);

  /// As sesoriSetupKeyNeeded, for an address change.
  ///
  /// In en, this message translates to:
  /// **'{server} asks for a key, but this request is for a server without one. Nothing was changed. Decline it and tell Sesori that a key is needed.'**
  String sesoriSetupKeyNeededChange(String server);

  /// The server of a setup request offers no sign-in in the browser that Sesori can use.
  ///
  /// In en, this message translates to:
  /// **'Sesori can\'t sign in to {server} in the browser. Nothing was added. Decline, and tell Sesori in the note if {server} gives out keys.'**
  String sesoriSetupBrowserUnavailable(String server);

  /// As sesoriSetupBrowserUnavailable, for a request to change the server's address.
  ///
  /// In en, this message translates to:
  /// **'Sesori can\'t sign in to {server} in the browser. Nothing was changed. Decline, and tell Sesori in the note if {server} gives out keys.'**
  String sesoriSetupBrowserUnavailableChange(String server);

  /// Shown when the requested address redirects.
  ///
  /// In en, this message translates to:
  /// **'This address leads to a different one. Nothing was added. Decline it and ask Sesori for the final address.'**
  String get sesoriSetupRedirect;

  /// As sesoriSetupRedirect, for an address change.
  ///
  /// In en, this message translates to:
  /// **'This address leads to a different one. Nothing was changed. Decline it and ask Sesori for the final address.'**
  String get sesoriSetupRedirectChange;

  /// A failed try of a new address: the sentence on why, then this.
  ///
  /// In en, this message translates to:
  /// **'{problem} The old address stays.'**
  String sesoriSetupOldAddressStays(String problem);

  /// Shown when the computer's answer to Allow never arrived.
  ///
  /// In en, this message translates to:
  /// **'The connection to your computer was lost. The server may have been added. If it was, this request closes by itself once you\'re connected again.'**
  String get sesoriSetupUnconfirmed;

  /// As sesoriSetupUnconfirmed, for an address change.
  ///
  /// In en, this message translates to:
  /// **'The connection to your computer was lost. The address may have been changed. If it was, this request closes by itself once you\'re connected again.'**
  String get sesoriSetupUnconfirmedChange;

  /// Tag of a setup request the user allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get sesoriSetupOutcomeAllowed;

  /// Tag of a setup request the user declined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get sesoriSetupOutcomeDeclined;

  /// A secret that is a single key or token.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get sesoriSecretFormKey;

  /// A secret that is a username and password.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get sesoriSecretFormLogin;

  /// Under a To-do's note longer than the app sends (4,000 characters, the computer's limit).
  ///
  /// In en, this message translates to:
  /// **'Keep it to 4,000 characters or fewer.'**
  String get sesoriTodoTextTooLong;

  /// Beside Retry under a To-do's disabled actions when the To-do lists failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your To-dos, so this one can\'t be changed yet.'**
  String get sesoriTodoLoadFailed;

  /// Under a To-do left open while its profile changed or Sesori removed it; its actions are hidden.
  ///
  /// In en, this message translates to:
  /// **'This To-do is no longer in this profile\'s To-dos.'**
  String get sesoriTodoGone;

  /// Under a To-do's disabled actions while the To-do lists load.
  ///
  /// In en, this message translates to:
  /// **'Your To-dos are loading. Try again in a moment.'**
  String get sesoriTodoReloading;

  /// Alert after tapping a web, mail or store link that the device failed to open, for example without a browser.
  ///
  /// In en, this message translates to:
  /// **'Could not open the link'**
  String get externalLinkOpenFailed;

  /// Alert after tapping a link whose address the app doesn't open, such as a local file or an unknown scheme.
  ///
  /// In en, this message translates to:
  /// **'This link can\'t be opened'**
  String get sesoriLinkCantOpen;

  /// Under the can't-open alert after tapping a file link with a relative path on a question page Sesori filed, which has no folder to find the file in.
  ///
  /// In en, this message translates to:
  /// **'A file link here needs the file\'s full path.'**
  String get questionPageFileLinkNeedsFullPath;

  /// Alert after tapping a card in Sesori's chat whose To-do the loaded To-dos lists no longer hold, such as one closed long ago.
  ///
  /// In en, this message translates to:
  /// **'This To-do is no longer in your lists'**
  String get sesoriChatTodoGone;

  /// Under a To-do opened from a card in Sesori's chat about its outcome, while the To-dos lists still show it open; its actions are hidden.
  ///
  /// In en, this message translates to:
  /// **'This To-do is closed.'**
  String get sesoriTodoKnownClosed;

  /// Tag on a question page in the With Sesori list that the user answered in part.
  ///
  /// In en, this message translates to:
  /// **'Part answered'**
  String get sesoriQuestionsPartAnswered;

  /// Tag on an open To-do the user sent back to Sesori to refine, until Sesori updates it.
  ///
  /// In en, this message translates to:
  /// **'Refining'**
  String get sesoriTodoRefiningTag;

  /// On a To-do the user sent back to refine without a note.
  ///
  /// In en, this message translates to:
  /// **'You asked Sesori to refine this'**
  String get sesoriTodoRefineSent;

  /// On a To-do the user sent back to refine, with their note.
  ///
  /// In en, this message translates to:
  /// **'Refine · {note}'**
  String sesoriTodoRefineSentNote(String note);

  /// Tag on an unread Inbox row whose snooze ended.
  ///
  /// In en, this message translates to:
  /// **'Back from snooze'**
  String get sesoriInboxReturnedTag;

  /// Tag on an Inbox row Sesori changed since the user last read it.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get sesoriTodoUpdatedTag;

  /// Under the user's refine request, when the To-do was changed without a reply line. Sesori or the agent it is for changed it; the app doesn't know which.
  ///
  /// In en, this message translates to:
  /// **'This To-do was updated.'**
  String get sesoriTodoAnsweredNoReply;

  /// No description provided for @sesoriTodoOutcomeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sesoriTodoOutcomeDone;

  /// A To-do the user rejected without a note.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get sesoriTodoOutcomeRejected;

  /// Said when something in Sesori's chat that needs the computer is tapped before the computer has answered.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your computer…'**
  String get sesoriConnecting;

  /// Screen-reader label for the shimmering rows that stand in for Sesori's chat until it loads.
  ///
  /// In en, this message translates to:
  /// **'Loading Sesori\'s chat'**
  String get sesoriChatPlaceholderSemantics;

  /// Said when the composer is tapped while Sesori's chat is still loading.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s chat is still loading.'**
  String get sesoriChatLoadingNote;

  /// Said when something in Sesori's chat that needs the computer is tapped while the computer is offline.
  ///
  /// In en, this message translates to:
  /// **'Your computer is offline. This works again once it\'s back.'**
  String get sesoriComputerOfflineNote;

  /// Under the offline computer's name in Sesori's chat.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s chat picks up here once it\'s back.'**
  String get sesoriComputerOfflineBody;

  /// Opens the steps to start the offline computer's bridge, from Sesori's chat.
  ///
  /// In en, this message translates to:
  /// **'How to start it'**
  String get sesoriComputerOfflineHowToStart;

  /// No description provided for @sesoriUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on this computer'**
  String get sesoriUpdateTitle;

  /// No description provided for @sesoriUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'This computer runs Sesori {version}. Sesori\'s chat needs version 2.0 or newer.'**
  String sesoriUpdateBody(String version);

  /// No description provided for @sesoriLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load Sesori from your computer.'**
  String get sesoriLoadFailed;

  /// No description provided for @sesoriRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get sesoriRetry;

  /// No description provided for @sesoriRestartingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sesori is restarting…'**
  String get sesoriRestartingTitle;

  /// No description provided for @sesoriRestartingBody.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s chat comes back when the bridge on your computer starts again.'**
  String get sesoriRestartingBody;

  /// No description provided for @sesoriFirstRunReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get sesoriFirstRunReady;

  /// No description provided for @sesoriFirstRunNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get sesoriFirstRunNotSetUp;

  /// No description provided for @sesoriFirstRunChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get sesoriFirstRunChecking;

  /// No description provided for @sesoriFirstRunInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing, try again when it finishes'**
  String get sesoriFirstRunInstalling;

  /// No description provided for @sesoriFirstRunNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get sesoriFirstRunNotInstalled;

  /// No description provided for @sesoriFirstRunOutdated.
  ///
  /// In en, this message translates to:
  /// **'Needs an update'**
  String get sesoriFirstRunOutdated;

  /// No description provided for @sesoriFirstRunNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'Needs sign-in'**
  String get sesoriFirstRunNeedsSignIn;

  /// No description provided for @sesoriFirstRunUnusable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t run on this computer'**
  String get sesoriFirstRunUnusable;

  /// No description provided for @sesoriFirstRunStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to start'**
  String get sesoriFirstRunStartFailed;

  /// No description provided for @sesoriFirstRunRestarting.
  ///
  /// In en, this message translates to:
  /// **'Restarting, try again shortly'**
  String get sesoriFirstRunRestarting;

  /// No description provided for @sesoriFirstRunTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Turned off'**
  String get sesoriFirstRunTurnedOff;

  /// Action beside a harness that needs sign-in; starts signing in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get sesoriFirstRunSignIn;

  /// Link beside a harness that is not set up; opens the harness settings that explain how to set it up.
  ///
  /// In en, this message translates to:
  /// **'How'**
  String get sesoriFirstRunHow;

  /// No description provided for @sesoriFirstRunUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get sesoriFirstRunUse;

  /// No description provided for @sesoriFirstRunFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start Sesori on {harness}. Try again or pick another.'**
  String sesoriFirstRunFailed(String harness);

  /// No description provided for @sesoriFirstRunNone.
  ///
  /// In en, this message translates to:
  /// **'No AI on this computer can run Sesori yet.'**
  String get sesoriFirstRunNone;

  /// No description provided for @sesoriFirstRunSetUpAi.
  ///
  /// In en, this message translates to:
  /// **'Set up an AI'**
  String get sesoriFirstRunSetUpAi;

  /// Privacy note under the AI list on Sesori's first run. Locked 2.0 privacy wording: don't reword it, and never imply that nothing leaves the user's computer.
  ///
  /// In en, this message translates to:
  /// **'Sesori doesn\'t collect or store your session histories. The AI providers you choose process what your agents send them.'**
  String get sesoriFirstRunPrivacy;

  /// Headline of Sesori's first run, under its presence ring.
  ///
  /// In en, this message translates to:
  /// **'Hi, I\'m Sesori.'**
  String get sesoriFirstRunGreeting;

  /// Stands in for the computer's name in the first-run lines while the computer has none yet.
  ///
  /// In en, this message translates to:
  /// **'your computer'**
  String get sesoriFirstRunYourComputer;

  /// First-run line when no AI tool on the computer is ready. The computer is its name.
  ///
  /// In en, this message translates to:
  /// **'{computer} is connected. To work there, I need an AI tool on it.'**
  String sesoriFirstRunNothingFound(String computer);

  /// First-run line when no AI tool is ready and the computer has no name to show yet.
  ///
  /// In en, this message translates to:
  /// **'Your computer is connected. To work there, I need an AI tool on it.'**
  String get sesoriFirstRunNothingFoundUnnamed;

  /// No description provided for @sesoriFirstRunCheckingTools.
  ///
  /// In en, this message translates to:
  /// **'Checking which AI tools {computer} has…'**
  String sesoriFirstRunCheckingTools(String computer);

  /// No description provided for @sesoriFirstRunCheckingToolsNote.
  ///
  /// In en, this message translates to:
  /// **'This can take a moment.'**
  String get sesoriFirstRunCheckingToolsNote;

  /// No description provided for @sesoriFirstRunNothingOffer.
  ///
  /// In en, this message translates to:
  /// **'Pick one to set up. You can add others later.'**
  String get sesoriFirstRunNothingOffer;

  /// No description provided for @sesoriFirstRunSignedOutFound.
  ///
  /// In en, this message translates to:
  /// **'{harness} is on {computer}, but it isn\'t signed in.'**
  String sesoriFirstRunSignedOutFound(String harness, String computer);

  /// No description provided for @sesoriFirstRunSignedOutOffer.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use it, or pick another tool.'**
  String get sesoriFirstRunSignedOutOffer;

  /// No description provided for @sesoriFirstRunOneReadyFound.
  ///
  /// In en, this message translates to:
  /// **'{harness} is ready on {computer}.'**
  String sesoriFirstRunOneReadyFound(String harness, String computer);

  /// No description provided for @sesoriFirstRunOneReadyOffer.
  ///
  /// In en, this message translates to:
  /// **'I\'ll use it for your work. You can add more tools anytime.'**
  String get sesoriFirstRunOneReadyOffer;

  /// First-run line when two or more AI tools are ready.
  ///
  /// In en, this message translates to:
  /// **'{count} AI tools are ready on {computer}.'**
  String sesoriFirstRunSeveralReadyFound(int count, String computer);

  /// No description provided for @sesoriFirstRunSeveralReadyOffer.
  ///
  /// In en, this message translates to:
  /// **'Which one should I use first? You can switch anytime.'**
  String get sesoriFirstRunSeveralReadyOffer;

  /// First-run line while Sesori starts on the picked AI tool.
  ///
  /// In en, this message translates to:
  /// **'Getting {harness} ready on {computer}…'**
  String sesoriFirstRunGettingReady(String harness, String computer);

  /// No description provided for @sesoriFirstRunGettingReadyNote.
  ///
  /// In en, this message translates to:
  /// **'This can take a minute the first time.'**
  String get sesoriFirstRunGettingReadyNote;

  /// Small caps label on the first-run card suggesting Claude Code or Codex.
  ///
  /// In en, this message translates to:
  /// **'Best experience'**
  String get sesoriFirstRunBestLabel;

  /// No description provided for @sesoriFirstRunBestTitle.
  ///
  /// In en, this message translates to:
  /// **'Claude Code or Codex'**
  String get sesoriFirstRunBestTitle;

  /// No description provided for @sesoriFirstRunBestBody.
  ///
  /// In en, this message translates to:
  /// **'Uses your Claude or ChatGPT plan.'**
  String get sesoriFirstRunBestBody;

  /// Action on a first-run card or row; sets the AI tool up, starting with its install.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get sesoriFirstRunSetUp;

  /// Action beside an AI tool that is not installed; installs it.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get sesoriFirstRunInstall;

  /// Small caps label on the first-run card for a tool that is installed but signed out.
  ///
  /// In en, this message translates to:
  /// **'Found'**
  String get sesoriFirstRunFoundLabel;

  /// No description provided for @sesoriFirstRunSignedOutBody.
  ///
  /// In en, this message translates to:
  /// **'Installed. Sign in to start.'**
  String get sesoriFirstRunSignedOutBody;

  /// Line on the first-run OpenCode card. Checked against opencode.ai on 2026-12-17: OpenCode ships free models that work signed out.
  ///
  /// In en, this message translates to:
  /// **'Free models, no account needed.'**
  String get sesoriFirstRunOpenCodeBody;

  /// No description provided for @sesoriFirstRunFreeLabel.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get sesoriFirstRunFreeLabel;

  /// Unfolds the other answers to Sesori's one-tap question in its chat's opening.
  ///
  /// In en, this message translates to:
  /// **'Other ideas'**
  String get sesoriOpeningCardOtherIdeas;

  /// Under Sesori's one-tap question when the user's answer could not be sent.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t reach Sesori. Tap your answer again.'**
  String get sesoriOpeningCardSendFailed;

  /// Under Sesori's one-tap question when Sesori changed it while it showed.
  ///
  /// In en, this message translates to:
  /// **'Sesori updated this question. Tap your answer.'**
  String get sesoriOpeningCardChanged;

  /// Under Sesori's one-tap question when it could not be opened on the computer.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this question. Tap an answer to try again.'**
  String get sesoriOpeningCardLoadFailed;

  /// Opens the list of the other AI tools Sesori can run on.
  ///
  /// In en, this message translates to:
  /// **'Other options'**
  String get sesoriFirstRunOtherOptions;

  /// No description provided for @sesoriFirstRunMoreTools.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more AI tool} other{{count} more AI tools}}'**
  String sesoriFirstRunMoreTools(int count);

  /// No description provided for @sesoriFirstRunOtherTitle.
  ///
  /// In en, this message translates to:
  /// **'Other AI tools'**
  String get sesoriFirstRunOtherTitle;

  /// No description provided for @sesoriFirstRunOtherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sesori sets up any of these on {computer}.'**
  String sesoriFirstRunOtherSubtitle(String computer);

  /// No description provided for @sesoriFirstRunInstalledNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'Installed · needs sign-in'**
  String get sesoriFirstRunInstalledNeedsSignIn;

  /// OpenCode's status in the other-tools list; status is its setup state, such as Not installed.
  ///
  /// In en, this message translates to:
  /// **'Free models · {status}'**
  String sesoriFirstRunFreeModelsStatus(String status);

  /// No description provided for @sesoriFirstRunBestTag.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get sesoriFirstRunBestTag;

  /// Line under the first-run cards when no AI tool is ready yet.
  ///
  /// In en, this message translates to:
  /// **'Anything you pick installs on {computer} from here.'**
  String sesoriFirstRunInstallsHere(String computer);

  /// No description provided for @sesoriFirstRunUseHarness.
  ///
  /// In en, this message translates to:
  /// **'Use {harness}'**
  String sesoriFirstRunUseHarness(String harness);

  /// No description provided for @sesoriFirstSetupChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Claude Code or Codex?'**
  String get sesoriFirstSetupChooseTitle;

  /// No description provided for @sesoriFirstSetupChooseBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the one you already have a plan for.'**
  String get sesoriFirstSetupChooseBody;

  /// Under a tool in the first setup's pick. The maker is Anthropic or OpenAI, the plan Claude or ChatGPT.
  ///
  /// In en, this message translates to:
  /// **'From {maker}. Uses your {plan} plan.'**
  String sesoriFirstSetupToolBody(String maker, String plan);

  /// No description provided for @sesoriFirstSetupInstall.
  ///
  /// In en, this message translates to:
  /// **'Install {harness}'**
  String sesoriFirstSetupInstall(String harness);

  /// No description provided for @sesoriFirstSetupSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up {harness}'**
  String sesoriFirstSetupSetUp(String harness);

  /// No description provided for @sesoriFirstSetupRunsInstaller.
  ///
  /// In en, this message translates to:
  /// **'Runs {maker}\'s official installer on {computer}. {maker}\'s terms apply.'**
  String sesoriFirstSetupRunsInstaller(String maker, String computer);

  /// No description provided for @sesoriFirstSetupInstallsRelease.
  ///
  /// In en, this message translates to:
  /// **'Installs {maker}\'s official release on {computer}. {maker}\'s terms apply.'**
  String sesoriFirstSetupInstallsRelease(String maker, String computer);

  /// No description provided for @sesoriFirstSetupBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get sesoriFirstSetupBack;

  /// No description provided for @sesoriFirstSetupCheckingTitle.
  ///
  /// In en, this message translates to:
  /// **'I\'m checking {harness} on {computer}.'**
  String sesoriFirstSetupCheckingTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupInstallingTitle.
  ///
  /// In en, this message translates to:
  /// **'I\'m installing {harness} on {computer}.'**
  String sesoriFirstSetupInstallingTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupSignInNext.
  ///
  /// In en, this message translates to:
  /// **'You\'ll sign in next.'**
  String get sesoriFirstSetupSignInNext;

  /// No description provided for @sesoriFirstSetupStartNext.
  ///
  /// In en, this message translates to:
  /// **'I\'ll get started once it\'s there.'**
  String get sesoriFirstSetupStartNext;

  /// No description provided for @sesoriFirstSetupInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing… usually a minute or two'**
  String get sesoriFirstSetupInstalling;

  /// No description provided for @sesoriFirstSetupLeaveWithInstaller.
  ///
  /// In en, this message translates to:
  /// **'With {maker}\'s official installer. You can leave this page, it keeps going.'**
  String sesoriFirstSetupLeaveWithInstaller(String maker);

  /// No description provided for @sesoriFirstSetupLeaveWithRelease.
  ///
  /// In en, this message translates to:
  /// **'{maker}\'s official release. You can leave this page, it keeps going.'**
  String sesoriFirstSetupLeaveWithRelease(String maker);

  /// No description provided for @sesoriFirstSetupLeave.
  ///
  /// In en, this message translates to:
  /// **'You can leave this page, it keeps going.'**
  String get sesoriFirstSetupLeave;

  /// No description provided for @sesoriFirstSetupInstalledTitle.
  ///
  /// In en, this message translates to:
  /// **'{harness} is installed on {computer}.'**
  String sesoriFirstSetupInstalledTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupSignInLeft.
  ///
  /// In en, this message translates to:
  /// **'One step left: sign in.'**
  String get sesoriFirstSetupSignInLeft;

  /// No description provided for @sesoriFirstSetupSignInNote.
  ///
  /// In en, this message translates to:
  /// **'Opens {maker}\'s own sign-in page. Sesori never sees your password.'**
  String sesoriFirstSetupSignInNote(String maker);

  /// No description provided for @sesoriFirstSetupSignInCancelled.
  ///
  /// In en, this message translates to:
  /// **'The sign-in was cancelled, so nothing changed. Sign in whenever you\'re ready.'**
  String get sesoriFirstSetupSignInCancelled;

  /// No description provided for @sesoriFirstSetupSigningInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in on {maker}\'s page.'**
  String sesoriFirstSetupSigningInTitle(String maker);

  /// No description provided for @sesoriFirstSetupCarryOn.
  ///
  /// In en, this message translates to:
  /// **'I\'ll carry on by myself once you\'re done.'**
  String get sesoriFirstSetupCarryOn;

  /// Under the sign-in headline: the maker's page shows a code after the user approves.
  ///
  /// In en, this message translates to:
  /// **'Then paste the code it shows you here.'**
  String get sesoriFirstSetupPasteCode;

  /// No description provided for @sesoriFirstSetupPasteButton.
  ///
  /// In en, this message translates to:
  /// **'Paste code'**
  String get sesoriFirstSetupPasteButton;

  /// No description provided for @sesoriFirstSetupPasteEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to paste. Copy the code on the sign-in page first.'**
  String get sesoriFirstSetupPasteEmpty;

  /// No description provided for @sesoriFirstSetupSubmitCode.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get sesoriFirstSetupSubmitCode;

  /// No description provided for @sesoriFirstSetupCodeRefused.
  ///
  /// In en, this message translates to:
  /// **'That code was wrong or has expired. Open the page again for a new one.'**
  String get sesoriFirstSetupCodeRefused;

  /// No description provided for @sesoriFirstSetupSignInEnded.
  ///
  /// In en, this message translates to:
  /// **'This sign-in has ended. Open the page again to start over.'**
  String get sesoriFirstSetupSignInEnded;

  /// No description provided for @sesoriFirstSetupSignInInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The sign-in was interrupted. Sign in again whenever you\'re ready.'**
  String get sesoriFirstSetupSignInInterrupted;

  /// No description provided for @sesoriFirstSetupWaitingForSignIn.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your sign-in…'**
  String get sesoriFirstSetupWaitingForSignIn;

  /// No description provided for @sesoriFirstSetupOpenPageAgain.
  ///
  /// In en, this message translates to:
  /// **'Open the page again'**
  String get sesoriFirstSetupOpenPageAgain;

  /// No description provided for @sesoriFirstSetupDeviceCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter this code on {maker}\'s page.'**
  String sesoriFirstSetupDeviceCodeTitle(String maker);

  /// No description provided for @sesoriFirstSetupCopyCodeAndOpen.
  ///
  /// In en, this message translates to:
  /// **'Copy code and open the page'**
  String get sesoriFirstSetupCopyCodeAndOpen;

  /// No description provided for @sesoriFirstSetupCancelSignIn.
  ///
  /// In en, this message translates to:
  /// **'Cancel sign-in'**
  String get sesoriFirstSetupCancelSignIn;

  /// No description provided for @sesoriFirstSetupReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'{harness} is ready on {computer}.'**
  String sesoriFirstSetupReadyTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupGettingStarted.
  ///
  /// In en, this message translates to:
  /// **'Getting started…'**
  String get sesoriFirstSetupGettingStarted;

  /// No description provided for @sesoriFirstSetupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'{harness} didn\'t install on {computer}.'**
  String sesoriFirstSetupFailedTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Try again, or install it yourself.'**
  String get sesoriFirstSetupFailedBody;

  /// No description provided for @sesoriFirstSetupFailedBodyRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again, or pick another tool.'**
  String get sesoriFirstSetupFailedBodyRetry;

  /// Status in the card of a failed install, under a headline that says it did not install.
  ///
  /// In en, this message translates to:
  /// **'Check {computer}\'s internet connection.'**
  String sesoriFirstSetupStopped(String computer);

  /// Status in the card of a failed install the computer did not start, under a headline that says it did not install.
  ///
  /// In en, this message translates to:
  /// **'The request didn\'t go through. Give it a moment.'**
  String get sesoriFirstSetupRefused;

  /// Headline when the computer can't install the tool itself, above a command to run.
  ///
  /// In en, this message translates to:
  /// **'Install {harness} on {computer}.'**
  String sesoriFirstSetupByHandTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupByHandBody.
  ///
  /// In en, this message translates to:
  /// **'It takes one command.'**
  String get sesoriFirstSetupByHandBody;

  /// Headline when the installed tool is too old, above a command that updates it.
  ///
  /// In en, this message translates to:
  /// **'Update {harness} on {computer}.'**
  String sesoriFirstSetupUpdateTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupOrRunCommand.
  ///
  /// In en, this message translates to:
  /// **'Or run this in a terminal on {computer}:'**
  String sesoriFirstSetupOrRunCommand(String computer);

  /// No description provided for @sesoriFirstSetupRunCommand.
  ///
  /// In en, this message translates to:
  /// **'Run this in a terminal on {computer}:'**
  String sesoriFirstSetupRunCommand(String computer);

  /// No description provided for @sesoriFirstSetupTwoCommands.
  ///
  /// In en, this message translates to:
  /// **'The first is for macOS and Linux, the second for Windows.'**
  String get sesoriFirstSetupTwoCommands;

  /// No description provided for @sesoriFirstSetupNoticing.
  ///
  /// In en, this message translates to:
  /// **'I\'ll notice when it\'s there and go on to the sign-in.'**
  String get sesoriFirstSetupNoticing;

  /// No description provided for @sesoriFirstSetupNoticingUpdate.
  ///
  /// In en, this message translates to:
  /// **'I\'ll notice when it\'s updated and carry on.'**
  String get sesoriFirstSetupNoticingUpdate;

  /// No description provided for @sesoriFirstSetupCopyCommand.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get sesoriFirstSetupCopyCommand;

  /// No description provided for @sesoriFirstSetupCommandCopied.
  ///
  /// In en, this message translates to:
  /// **'Command copied'**
  String get sesoriFirstSetupCommandCopied;

  /// No description provided for @sesoriFirstSetupCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t copy. Select the text instead.'**
  String get sesoriFirstSetupCopyFailed;

  /// No description provided for @sesoriFirstSetupPickAnother.
  ///
  /// In en, this message translates to:
  /// **'Pick another tool'**
  String get sesoriFirstSetupPickAnother;

  /// No description provided for @sesoriFirstSetupBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'{harness} can\'t start on {computer} yet.'**
  String sesoriFirstSetupBlockedTitle(String harness, String computer);

  /// No description provided for @sesoriFirstSetupBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Its settings say what to do.'**
  String get sesoriFirstSetupBlockedBody;

  /// No description provided for @sesoriFirstSetupTurnedOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn it on, and I\'ll carry on from there.'**
  String get sesoriFirstSetupTurnedOffBody;

  /// No description provided for @sesoriFirstSetupTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on {harness}'**
  String sesoriFirstSetupTurnOn(String harness);

  /// Above what the computer says keeps a tool from starting.
  ///
  /// In en, this message translates to:
  /// **'Fix this on {computer}, then try again.'**
  String sesoriFirstSetupHintBody(String computer);

  /// No description provided for @sesoriFirstSetupStillBlocked.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t help. It still can\'t start.'**
  String get sesoriFirstSetupStillBlocked;

  /// No description provided for @sesoriFirstSetupOpenToolSettings.
  ///
  /// In en, this message translates to:
  /// **'Open its settings'**
  String get sesoriFirstSetupOpenToolSettings;

  /// Name of the first Sesori profile, created by the first run.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get sesoriDefaultProfileName;

  /// Title of the Settings section for the open Sesori profile. The profile is its name.
  ///
  /// In en, this message translates to:
  /// **'Sesori · {profile}'**
  String settingsSesoriSection(String profile);

  /// Settings row opening the sheet that picks the harness, model, effort and account the open Sesori profile runs on; its value reads them, such as Claude Code · Opus 5.5 · High.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s AI'**
  String get settingsSesoriAi;

  /// Alert when the user taps the Sesori's AI settings row and what Sesori runs on (harness, model, account) cannot be read from the computer.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load Sesori\'s AI settings. Try again.'**
  String get settingsSesoriAiLoadFailed;

  /// Shown on Settings › Check-ins or Skills while no Sesori profile is open.
  ///
  /// In en, this message translates to:
  /// **'Open a Sesori profile to change its settings.'**
  String get settingsSesoriNoProfile;

  /// Button on a Sesori settings row that failed to load; loads it again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get settingsSesoriRetry;

  /// Title of the Settings page for how often Sesori checks in by itself, and of the Settings row that opens it.
  ///
  /// In en, this message translates to:
  /// **'Check-ins'**
  String get settingsCheckInsTitle;

  /// Value of the Settings › Check-ins row when the daily limit is zero, so Sesori never checks in by itself.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsCheckInsOff;

  /// Value of the Settings › Check-ins row. The interval is a duration such as '2 hours'.
  ///
  /// In en, this message translates to:
  /// **'Every {interval}'**
  String settingsCheckInsEverySummary(String interval);

  /// A check-in interval shorter than an hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String settingsCheckInsMinutes(int minutes);

  /// A check-in interval of whole hours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String settingsCheckInsHours(int hours);

  /// Section title on Settings › Check-ins above how often and when Sesori checks in.
  ///
  /// In en, this message translates to:
  /// **'Sesori checks in by itself'**
  String get settingsCheckInsSesoriSection;

  /// Row title on Settings › Check-ins; its value is how long Sesori waits between check-ins.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get settingsCheckInsEvery;

  /// Accessibility label of the minus button on the Every row, which shortens the time between check-ins.
  ///
  /// In en, this message translates to:
  /// **'Check in more often'**
  String get settingsCheckInsMoreOften;

  /// Accessibility label of the plus button on the Every row, which lengthens the time between check-ins.
  ///
  /// In en, this message translates to:
  /// **'Check in less often'**
  String get settingsCheckInsLessOften;

  /// Switch row on Settings › Check-ins: when on, check-ins run only between the From and Until times below it.
  ///
  /// In en, this message translates to:
  /// **'Only between'**
  String get settingsCheckInsOnlyBetween;

  /// Time row on Settings › Check-ins: the time of day check-ins may start.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get settingsCheckInsFrom;

  /// Time row on Settings › Check-ins: the time of day check-ins stop.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get settingsCheckInsUntil;

  /// Row title on Settings › Check-ins; its value is how many check-ins and agent wake-ups may run in a day.
  ///
  /// In en, this message translates to:
  /// **'Daily limit'**
  String get settingsCheckInsDailyLimit;

  /// Switch row on Settings › Check-ins: when on, Sesori and its agents send Continue by themselves once a model's usage limit resets. Provisional copy.
  ///
  /// In en, this message translates to:
  /// **'Continue after usage limits reset'**
  String get settingsCheckInsContinueAfterLimit;

  /// Value of the Daily limit row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Off} =1{1 a day} other{{count} a day}}'**
  String settingsCheckInsPerDay(int count);

  /// Accessibility label of the minus button on the Daily limit row.
  ///
  /// In en, this message translates to:
  /// **'Lower the daily limit'**
  String get settingsCheckInsLowerLimit;

  /// Accessibility label of the plus button on the Daily limit row.
  ///
  /// In en, this message translates to:
  /// **'Raise the daily limit'**
  String get settingsCheckInsRaiseLimit;

  /// Line under the check-in rows when a change could not be saved and the rows went back to the saved settings.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Your last saved settings are back.'**
  String get settingsCheckInsSaveFailed;

  /// Line under the check-in rows while From and Until are the same time, which is not saved.
  ///
  /// In en, this message translates to:
  /// **'Pick a start and an end that differ.'**
  String get settingsCheckInsEmptyWindow;

  /// Row on Settings › Check-ins when the settings could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load check-ins'**
  String get settingsCheckInsLoadFailed;

  /// Section title on Settings › Check-ins listing the profile's agents and whether they run.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get settingsCheckInsAgents;

  /// Subtitle of an agent on Settings › Check-ins that is not paused.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get settingsCheckInsAgentRunning;

  /// Subtitle of an agent on Settings › Check-ins that paused itself. The reason is the agent's own words.
  ///
  /// In en, this message translates to:
  /// **'Paused by itself · {reason}'**
  String settingsCheckInsAgentPaused(String reason);

  /// Subtitle of an agent on Settings › Check-ins that the user paused from the app.
  ///
  /// In en, this message translates to:
  /// **'Paused by you'**
  String get settingsCheckInsAgentPausedByYou;

  /// Subtitle of an agent on Settings › Check-ins that Sesori paused, with Sesori's reason.
  ///
  /// In en, this message translates to:
  /// **'Paused by Sesori · {reason}'**
  String settingsCheckInsAgentPausedBySesori(String reason);

  /// Subtitle of a paused agent on Settings › Check-ins when this app does not know who paused it.
  ///
  /// In en, this message translates to:
  /// **'Paused · {reason}'**
  String settingsCheckInsAgentPausedOther(String reason);

  /// Row on Settings › Check-ins when the profile has no agents.
  ///
  /// In en, this message translates to:
  /// **'No agents yet'**
  String get settingsCheckInsNoAgents;

  /// Row on Settings › Check-ins or Skills when the profile's agents and skills could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load agents'**
  String get settingsCheckInsAgentsLoadFailed;

  /// Note at the bottom of Settings › Check-ins.
  ///
  /// In en, this message translates to:
  /// **'Agents set their own rhythm within your limits and can pause themselves when stuck.'**
  String get settingsCheckInsFooter;

  /// Title of the Settings page listing what Sesori and its agents learned, and of the Settings row that opens it.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get settingsSkillsTitle;

  /// Settings page and row for the MCP servers the user adds in Sesori for all agents.
  ///
  /// In en, this message translates to:
  /// **'MCP servers'**
  String get settingsMcpServersTitle;

  /// Subtitle of the MCP servers row, and the alert on a tap, while the computer's Sesori is too old for it.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on your computer to use this'**
  String get settingsMcpServersOlderBridge;

  /// First line of Settings › MCP servers.
  ///
  /// In en, this message translates to:
  /// **'Tools your agents can use in other services. Add a server once and sign in once, for all your agents.'**
  String get settingsMcpServersIntro;

  /// Button that opens the sheet for a new MCP server, and the sheet's button that adds it.
  ///
  /// In en, this message translates to:
  /// **'Add server'**
  String get settingsMcpServersAdd;

  /// Heading over the list of added MCP servers.
  ///
  /// In en, this message translates to:
  /// **'Added in Sesori'**
  String get settingsMcpServersSection;

  /// Note under the list of added MCP servers.
  ///
  /// In en, this message translates to:
  /// **'Servers you set up in Claude Code, Codex or OpenCode itself stay there, and only that tool uses them.'**
  String get settingsMcpServersFooter;

  /// Row shown when the list could not be loaded, next to Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the MCP servers'**
  String get settingsMcpServersLoadFailed;

  /// Who can use an added MCP server.
  ///
  /// In en, this message translates to:
  /// **'All agents'**
  String get settingsMcpServersAllAgents;

  /// Who can use an added MCP server: only chosen agents.
  ///
  /// In en, this message translates to:
  /// **'Some agents'**
  String get settingsMcpServersSomeAgents;

  /// Who can use an added MCP server: nobody, because the chosen agents are all gone.
  ///
  /// In en, this message translates to:
  /// **'No agents'**
  String get settingsMcpServersNoAgents;

  /// How many tools an added MCP server offers, after who can use it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tool} other{{count} tools}}'**
  String settingsMcpServersToolCount(int count);

  /// Under an added MCP server whose key the server refused.
  ///
  /// In en, this message translates to:
  /// **'The server refused your key. To use a new one, remove the server and add it again.'**
  String get settingsMcpServersKeyRefused;

  /// Under an added MCP server that worked without a sign-in and now asks for one.
  ///
  /// In en, this message translates to:
  /// **'The server no longer answers without a key. Remove it and add it again with one.'**
  String get settingsMcpServersSignInAsked;

  /// Under an added MCP server that worked without a sign-in and now asks for one, beside a Sign in button.
  ///
  /// In en, this message translates to:
  /// **'The server now wants you to sign in'**
  String get settingsMcpServersSignInWanted;

  /// Under an added MCP server whose sign-in ended.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get settingsMcpServersSignInAgain;

  /// Under an added MCP server in a state this app does not know.
  ///
  /// In en, this message translates to:
  /// **'Update the app to see its state'**
  String get settingsMcpServersStatusUnknown;

  /// Accessibility label of the ⋯ button on an added MCP server's row.
  ///
  /// In en, this message translates to:
  /// **'Actions for {server}'**
  String settingsMcpServersActions(String server);

  /// Item of an added MCP server's ⋯ menu.
  ///
  /// In en, this message translates to:
  /// **'Remove server'**
  String get settingsMcpServersRemove;

  /// Title of the confirmation before an added MCP server is removed.
  ///
  /// In en, this message translates to:
  /// **'Remove “{server}”?'**
  String settingsMcpServersRemoveTitle(String server);

  /// Confirmation before removing an added MCP server that has a key.
  ///
  /// In en, this message translates to:
  /// **'Agents can\'t use it anymore, and your computer deletes its key. To add it again, you\'ll need the key.'**
  String get settingsMcpServersRemoveMessageKey;

  /// Confirmation before removing an added MCP server without a key.
  ///
  /// In en, this message translates to:
  /// **'Agents can\'t use it anymore.'**
  String get settingsMcpServersRemoveMessage;

  /// Question before removing an MCP server the user signed in to in the browser.
  ///
  /// In en, this message translates to:
  /// **'Agents can\'t use it anymore, and your computer deletes your sign-in.'**
  String get settingsMcpServersRemoveMessageBrowser;

  /// Alert when removing an added MCP server was not confirmed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your computer. Try again.'**
  String get settingsMcpServersRemoveFailed;

  /// Title of the sheet that adds an MCP server.
  ///
  /// In en, this message translates to:
  /// **'Add an MCP server'**
  String get settingsMcpServersAddTitle;

  /// Label of the field for an MCP server's address.
  ///
  /// In en, this message translates to:
  /// **'Web address'**
  String get settingsMcpServersAddress;

  /// Label of the field for an MCP server's name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsMcpServersName;

  /// Heading over how Sesori signs in to an MCP server.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get settingsMcpServersSignIn;

  /// Quiet button under the address of a new MCP server that opens the field for a key.
  ///
  /// In en, this message translates to:
  /// **'Use a key instead'**
  String get settingsMcpServersUseKey;

  /// Quiet button in place of “Use a key instead” that closes the field for a key.
  ///
  /// In en, this message translates to:
  /// **'Try without a key'**
  String get settingsMcpServersNoKey;

  /// Label of the field for an MCP server's key.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get settingsMcpServersKey;

  /// Heading over which agents can use an MCP server.
  ///
  /// In en, this message translates to:
  /// **'Who can use it'**
  String get settingsMcpServersAccess;

  /// Note on the sheet that adds an MCP server without a key; the user may have to sign in in the browser.
  ///
  /// In en, this message translates to:
  /// **'Agents send this server what they need for their work. If you sign in, your sign‑in is kept safely on your computer. Agents never see it.'**
  String get settingsMcpServersPrivacyBrowser;

  /// As settingsMcpServersPrivacyBrowser, for a Linux computer, followed by secretStorageLinux, or alone for a computer whose system is unknown.
  ///
  /// In en, this message translates to:
  /// **'Agents send this server what they need for their work. If you sign in, your sign‑in stays on your computer.'**
  String get settingsMcpServersPrivacyBrowserOnComputer;

  /// Note above the button that adds an MCP server with a key.
  ///
  /// In en, this message translates to:
  /// **'Agents send this server what they need for their work.'**
  String get settingsMcpServersPrivacyKey;

  /// Button that tries the new MCP server and goes on to its sign-in when it needs one.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get settingsMcpServersContinue;

  /// On the sheet that signs in again to an MCP server.
  ///
  /// In en, this message translates to:
  /// **'{server} ended the sign-in. Agents can\'t use it until you sign in again.'**
  String settingsMcpServersSignInEnded(String server);

  /// On the sheet that signs in to an MCP server that worked without a sign-in until now.
  ///
  /// In en, this message translates to:
  /// **'{server} now wants you to sign in. Agents can\'t use it until you do.'**
  String settingsMcpServersSignInStarted(String server);

  /// Shown while the computer tries a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'Trying the server. This can take up to a minute.'**
  String get settingsMcpServersTrying;

  /// Stops trying a new MCP server; the fields stay.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsMcpServersCancel;

  /// Error under the name of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'Enter a name with at most 60 characters.'**
  String get settingsMcpServersNameMissing;

  /// Error under the name of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'You already have a server with this name. Choose another.'**
  String get settingsMcpServersNameTaken;

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'Enter the full address, starting with https://. An address with http:// only works for a server on your computer.'**
  String get settingsMcpServersAddressInvalid;

  /// Error under an empty key of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'Enter the key.'**
  String get settingsMcpServersKeyMissing;

  /// Error under the key of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This key has characters that can\'t be sent. Copy it again.'**
  String get settingsMcpServersKeyInvalid;

  /// Error under the key of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This key is too long to save on your computer.'**
  String get settingsMcpServersKeyTooLong;

  /// Error under the key of a new MCP server on a computer whose secret store did not open.
  ///
  /// In en, this message translates to:
  /// **'Your computer has no safe place to keep a key right now, so it can only add servers without a sign-in. Restart Sesori there and try again.'**
  String get settingsMcpServersNoSecretStore;

  /// Error under the key of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'{server} didn\'t accept this key. Nothing was added. Check it and try again.'**
  String settingsMcpServersKeyNotAccepted(String server);

  /// Under the key field of a new MCP server that can only be used with a key.
  ///
  /// In en, this message translates to:
  /// **'{server} needs a key. If it doesn\'t offer one, Sesori can\'t use it yet.'**
  String settingsMcpServersKeyNeeded(String server);

  /// Error under the key field of a new MCP server that was tried without a key.
  ///
  /// In en, this message translates to:
  /// **'{server} refused access. Nothing was added. It may need a key.'**
  String settingsMcpServersAccessRefused(String server);

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'Your computer couldn\'t reach this address. Check it and try again.'**
  String get settingsMcpServersUnreachable;

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This server took too long to answer. Nothing was added. Try again.'**
  String get settingsMcpServersTimedOut;

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This address leads to another one. Enter the final address.'**
  String get settingsMcpServersRedirect;

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This address didn\'t answer like an MCP server. Check it and try again.'**
  String get settingsMcpServersNotAServer;

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This server reported an error. Nothing was added. Try again later.'**
  String get settingsMcpServersServerError;

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This server sends more than Sesori can take, so it can\'t be added.'**
  String get settingsMcpServersTooLarge;

  /// Error under the address of a new MCP server.
  ///
  /// In en, this message translates to:
  /// **'This server only sends compressed answers, which Sesori can\'t read. It can\'t be added.'**
  String get settingsMcpServersCompressed;

  /// Shown when the computer stopped trying a new MCP server by itself.
  ///
  /// In en, this message translates to:
  /// **'Sesori stopped before the server was added. Try again.'**
  String get settingsMcpServersStopped;

  /// Shown when a new MCP server was not added for a reason this app does not know.
  ///
  /// In en, this message translates to:
  /// **'The server wasn\'t added. Try again.'**
  String get settingsMcpServersNotAdded;

  /// The sign-in address is not https or not public.
  ///
  /// In en, this message translates to:
  /// **'{server} wants you to sign in at an address that isn\'t safe. Nothing was saved.'**
  String settingsMcpServersSignInAddressRefused(String server);

  /// The user refused access on the sign-in page.
  ///
  /// In en, this message translates to:
  /// **'You didn\'t allow access to {server}. Nothing was saved.'**
  String settingsMcpServersSignInDeclined(String server);

  /// The sign-in took too long or was used already.
  ///
  /// In en, this message translates to:
  /// **'This sign-in is no longer valid. Start again.'**
  String get settingsMcpServersSignInExpired;

  /// The browser returned with an address that is not this sign-in's.
  ///
  /// In en, this message translates to:
  /// **'The browser came back from another sign-in. Try again.'**
  String get settingsMcpServersSignInReturnRefused;

  /// The sign-in in the browser failed.
  ///
  /// In en, this message translates to:
  /// **'Signing in to {server} didn\'t work. Nothing was saved. Try again.'**
  String settingsMcpServersSignInFailed(String server);

  /// The computer's secret store takes no value this long.
  ///
  /// In en, this message translates to:
  /// **'Your computer can\'t save the sign-in to {server}: it\'s too long.'**
  String settingsMcpServersSignInTooLong(String server);

  /// The server changed during the sign-in.
  ///
  /// In en, this message translates to:
  /// **'This server was changed or removed while you signed in. Nothing was saved.'**
  String get settingsMcpServersSignInServerChanged;

  /// The computer's answer to signing in again was lost.
  ///
  /// In en, this message translates to:
  /// **'The connection to your computer was lost. You may be signed in already. Check the list before you try again.'**
  String get settingsMcpServersSignInUnconfirmed;

  /// Shown when the computer's answer to adding an MCP server never arrived.
  ///
  /// In en, this message translates to:
  /// **'The connection to your computer was lost. The server may have been added. Check the list before you try again.'**
  String get settingsMcpServersUnconfirmed;

  /// Settings page and row listing the secrets the computer keeps for agents.
  ///
  /// In en, this message translates to:
  /// **'Secrets'**
  String get settingsSecretsTitle;

  /// No description provided for @settingsSecretsIntro.
  ///
  /// In en, this message translates to:
  /// **'Keys and logins your agents asked for on this computer. Values are never shown here or sent to your phone again.'**
  String get settingsSecretsIntro;

  /// Settings › Secrets section of secrets the computer keeps in memory for a day at most.
  ///
  /// In en, this message translates to:
  /// **'Deleted after a day'**
  String get settingsSecretsEphemeralSection;

  /// No description provided for @settingsSecretsPersistentSection.
  ///
  /// In en, this message translates to:
  /// **'Kept until you remove them'**
  String get settingsSecretsPersistentSection;

  /// No description provided for @settingsSecretsDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Secret'**
  String get settingsSecretsDetailsTitle;

  /// Tag on a secret's row when every command using it asks the user first.
  ///
  /// In en, this message translates to:
  /// **'Asks each time'**
  String get settingsSecretsAsksEachTimeTag;

  /// Tag on a secret's row while commands may use it for a time: a time of day today, else a date.
  ///
  /// In en, this message translates to:
  /// **'Until {when}'**
  String settingsSecretsUntilTag(String when);

  /// No description provided for @settingsSecretsPermissionSection.
  ///
  /// In en, this message translates to:
  /// **'When an agent wants to use it'**
  String get settingsSecretsPermissionSection;

  /// No description provided for @settingsSecretsPermissionForTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Without asking, until the time is up'**
  String get settingsSecretsPermissionForTimeHint;

  /// On the chosen Allow for a time row: a tap picks another end.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get settingsSecretsPermissionChange;

  /// 'until' is a whole phrase such as 'Until 5 Jan, 18:40'.
  ///
  /// In en, this message translates to:
  /// **'{until}, {days}d{hours, plural, =0{} other{ {hours}h}} left'**
  String settingsSecretsTimeLeftDays(String until, int days, int hours);

  /// No description provided for @settingsSecretsTimeLeftHours.
  ///
  /// In en, this message translates to:
  /// **'{until}, {hours}h{minutes, plural, =0{} other{ {minutes}m}} left'**
  String settingsSecretsTimeLeftHours(String until, int hours, int minutes);

  /// No description provided for @settingsSecretsTimeLeftMinutes.
  ///
  /// In en, this message translates to:
  /// **'{until}, {minutes}m left'**
  String settingsSecretsTimeLeftMinutes(String until, int minutes);

  /// No description provided for @settingsSecretsTimeEnded.
  ///
  /// In en, this message translates to:
  /// **'The allowed time ended at {time}'**
  String settingsSecretsTimeEnded(String time);

  /// No description provided for @settingsSecretsTimeEndedHint.
  ///
  /// In en, this message translates to:
  /// **'Commands ask you again. One that was already running was not stopped.'**
  String get settingsSecretsTimeEndedHint;

  /// Above the times to pick from. 'agents' names everyone who may use the secret.
  ///
  /// In en, this message translates to:
  /// **'{agents} can use it without asking until then, also for commands waiting now.'**
  String settingsSecretsTimeCovers(String agents);

  /// Joins the names of agents; 'first' is one or more, comma-separated.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String settingsSecretsAgents(String first, String last);

  /// No description provided for @settingsSecretsFactUsableBy.
  ///
  /// In en, this message translates to:
  /// **'Can be used by'**
  String get settingsSecretsFactUsableBy;

  /// No description provided for @settingsSecretsFactAskedBy.
  ///
  /// In en, this message translates to:
  /// **'Asked by'**
  String get settingsSecretsFactAskedBy;

  /// No description provided for @settingsSecretsFactType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get settingsSecretsFactType;

  /// No description provided for @settingsSecretsFactLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get settingsSecretsFactLastUsed;

  /// No description provided for @settingsSecretsFactNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get settingsSecretsFactNeverUsed;

  /// No description provided for @settingsSecretsFactDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get settingsSecretsFactDeleted;

  /// No description provided for @settingsSecretsFactDeletedByUser.
  ///
  /// In en, this message translates to:
  /// **'When you remove it'**
  String get settingsSecretsFactDeletedByUser;

  /// 'time' is a length such as '14 hours 30 minutes'.
  ///
  /// In en, this message translates to:
  /// **'In {time}'**
  String settingsSecretsFactDeletedIn(String time);

  /// Choice that lets commands use a secret without asking the user for approval.
  ///
  /// In en, this message translates to:
  /// **'Always allow'**
  String get settingsSecretsPermissionAlwaysAllow;

  /// One-line explanation under the Always allow choice.
  ///
  /// In en, this message translates to:
  /// **'Commands use it without asking you'**
  String get settingsSecretsPermissionAlwaysAllowHint;

  /// Choice that makes every command using a secret ask the user for approval first.
  ///
  /// In en, this message translates to:
  /// **'Ask each time'**
  String get settingsSecretsPermissionAskEachTime;

  /// One-line explanation under the Ask each time choice.
  ///
  /// In en, this message translates to:
  /// **'You approve each command first'**
  String get settingsSecretsPermissionAskEachTimeHint;

  /// Tag on a secret's row when commands may use it without asking the user.
  ///
  /// In en, this message translates to:
  /// **'Always allowed'**
  String get settingsSecretsAlwaysAllowedTag;

  /// No description provided for @settingsSecretsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit name and note'**
  String get settingsSecretsEdit;

  /// No description provided for @settingsSecretsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit secret'**
  String get settingsSecretsEditTitle;

  /// No description provided for @settingsSecretsNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsSecretsNameLabel;

  /// No description provided for @settingsSecretsNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get settingsSecretsNoteLabel;

  /// No description provided for @settingsSecretsNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What it is for'**
  String get settingsSecretsNoteHint;

  /// Error under a secret's name or note.
  ///
  /// In en, this message translates to:
  /// **'Too long. Use at most {max} characters.'**
  String settingsSecretsTooLong(int max);

  /// No description provided for @settingsSecretsLabelRefused.
  ///
  /// In en, this message translates to:
  /// **'Your computer doesn\'t accept this name or note. Change it and try again.'**
  String get settingsSecretsLabelRefused;

  /// No description provided for @settingsSecretsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsSecretsRemove;

  /// No description provided for @settingsSecretsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove “{title}”?'**
  String settingsSecretsRemoveTitle(String title);

  /// No description provided for @settingsSecretsRemoveMessageKey.
  ///
  /// In en, this message translates to:
  /// **'Your computer deletes it now. {agent} has to ask you again the next time it needs this key.'**
  String settingsSecretsRemoveMessageKey(String agent);

  /// No description provided for @settingsSecretsRemoveMessageLogin.
  ///
  /// In en, this message translates to:
  /// **'Your computer deletes it now. {agent} has to ask you again the next time it needs this login.'**
  String settingsSecretsRemoveMessageLogin(String agent);

  /// No description provided for @settingsSecretsRemoveMessageNoAgent.
  ///
  /// In en, this message translates to:
  /// **'Your computer deletes it now. The agent has to ask you again the next time it needs it.'**
  String get settingsSecretsRemoveMessageNoAgent;

  /// No description provided for @settingsSecretsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No secrets yet'**
  String get settingsSecretsEmptyTitle;

  /// No description provided for @settingsSecretsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When an agent asks you for a key or a login, it shows up here. You can remove it at any time.'**
  String get settingsSecretsEmptyBody;

  /// No description provided for @settingsSecretsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the secrets'**
  String get settingsSecretsLoadFailed;

  /// No description provided for @settingsSecretsNeedBridgeUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on your computer to manage secrets.'**
  String get settingsSecretsNeedBridgeUpdate;

  /// No description provided for @settingsSecretsChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your computer. Try again.'**
  String get settingsSecretsChangeFailed;

  /// Section title on Settings › Skills for skills every agent and Sesori load.
  ///
  /// In en, this message translates to:
  /// **'Everyone · Sesori and all agents'**
  String get settingsSkillsEveryone;

  /// Section title on Settings › Skills for skills only Sesori loads.
  ///
  /// In en, this message translates to:
  /// **'Sesori only'**
  String get settingsSkillsSesoriOnly;

  /// Section title on Settings › Skills for the skills each agent loads.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get settingsSkillsAgents;

  /// Subtitle of a skill Sesori wrote. The day is a date such as '2 Dec' or 'Today'.
  ///
  /// In en, this message translates to:
  /// **'Learned by Sesori · {day}'**
  String settingsSkillsLearnedBySesori(String day);

  /// Subtitle of a skill an agent wrote. The agent is its name; the day is a date such as '2 Dec' or 'Today'.
  ///
  /// In en, this message translates to:
  /// **'Learned by {agent} · {day}'**
  String settingsSkillsLearnedByAgent(String agent, String day);

  /// Subtitle of a skill written by an agent the profile no longer has. The day is a date such as '2 Dec' or 'Today'.
  ///
  /// In en, this message translates to:
  /// **'Learned by a removed agent · {day}'**
  String settingsSkillsLearnedByRemovedAgent(String day);

  /// Title of an agent's row on Settings › Skills.
  ///
  /// In en, this message translates to:
  /// **'{agent} · {count, plural, =1{1 skill} other{{count} skills}}'**
  String settingsSkillsAgentCount(String agent, int count);

  /// Subtitle of an agent's row on Settings › Skills: its newest skill and the day it was learned.
  ///
  /// In en, this message translates to:
  /// **'Newest: {skill} · {day}'**
  String settingsSkillsAgentNewest(String skill, String day);

  /// Shown on Settings › Skills while the profile has no skills.
  ///
  /// In en, this message translates to:
  /// **'What Sesori and its agents learn shows here.'**
  String get settingsSkillsEmpty;

  /// Settings Support row that opens the issue report editor
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get settingsSupportReportIssue;

  /// Title of the issue report editor page
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get issueReportPageTitle;

  /// Label of the issue report's title field
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get issueReportTitleLabel;

  /// Placeholder of the issue report's title field
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get issueReportTitleHint;

  /// Error under an empty issue report title when the user taps Send
  ///
  /// In en, this message translates to:
  /// **'Add a title.'**
  String get issueReportTitleRequired;

  /// Label of the issue report's description field
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get issueReportDescriptionLabel;

  /// Placeholder of the issue report's description field
  ///
  /// In en, this message translates to:
  /// **'What happened, and what did you expect?'**
  String get issueReportDescriptionHint;

  /// Error under an empty issue report description when the user taps Send
  ///
  /// In en, this message translates to:
  /// **'Describe what happened.'**
  String get issueReportDescriptionRequired;

  /// Error under an issue report field that is longer than the server accepts
  ///
  /// In en, this message translates to:
  /// **'Keep this under {max} characters.'**
  String issueReportTooLong(int max);

  /// Heading of the issue report's attachments; each has a tick and a preview
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get issueReportAttachments;

  /// Issue report attachment holding the app, OS, bridge and harness versions
  ///
  /// In en, this message translates to:
  /// **'Versions'**
  String get issueReportVersions;

  /// Preview of the versions attachment while they are read
  ///
  /// In en, this message translates to:
  /// **'Reading versions…'**
  String get issueReportVersionsLoading;

  /// Label of the app version in the versions attachment
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get issueReportVersionApp;

  /// Label of the operating system in the versions attachment
  ///
  /// In en, this message translates to:
  /// **'OS'**
  String get issueReportVersionOs;

  /// Label of the bridge version in the versions attachment
  ///
  /// In en, this message translates to:
  /// **'Bridge'**
  String get issueReportVersionBridge;

  /// Label of the agent's harness and its version in the versions attachment
  ///
  /// In en, this message translates to:
  /// **'Harness'**
  String get issueReportVersionHarness;

  /// Issue report attachment holding the error output the agent quoted
  ///
  /// In en, this message translates to:
  /// **'Error excerpt'**
  String get issueReportExcerpt;

  /// Tick box allowing the Sesori team to email the user about the report
  ///
  /// In en, this message translates to:
  /// **'You may email me about this report'**
  String get issueReportContact;

  /// Label of the optional address field under the ticked email permission, shown only when the account has no address
  ///
  /// In en, this message translates to:
  /// **'Your email address'**
  String get issueReportContactEmailLabel;

  /// Line under the address field saying why it is there
  ///
  /// In en, this message translates to:
  /// **'Your account has no email address, so we can only answer if you add one here.'**
  String get issueReportContactEmailHelp;

  /// Note above the issue report's Send button
  ///
  /// In en, this message translates to:
  /// **'Your report goes to the Sesori team with your account.'**
  String get issueReportAccountNote;

  /// Button that sends the issue report, on the editor and on its confirmation
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get issueReportSend;

  /// Title of the confirmation showing the exact issue report payload
  ///
  /// In en, this message translates to:
  /// **'Send this report?'**
  String get issueReportConfirmTitle;

  /// Intro of the issue report confirmation
  ///
  /// In en, this message translates to:
  /// **'This is exactly what the Sesori team gets. Known paths, names and secrets are replaced with placeholders.'**
  String get issueReportConfirmIntro;

  /// Label of the device platform on the issue report confirmation
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get issueReportConfirmPlatform;

  /// Label of the contact permission on the issue report confirmation
  ///
  /// In en, this message translates to:
  /// **'Email contact'**
  String get issueReportConfirmContact;

  /// Contact permission value on the issue report confirmation when ticked
  ///
  /// In en, this message translates to:
  /// **'You may email me'**
  String get issueReportConfirmContactAllowed;

  /// Contact permission value on the issue report confirmation when ticked, naming the address the user typed
  ///
  /// In en, this message translates to:
  /// **'You may email me at {email}'**
  String issueReportConfirmContactAllowedAt(String email);

  /// Contact permission value on the issue report confirmation when ticked, but the account has no address and the user left the field empty
  ///
  /// In en, this message translates to:
  /// **'No email address given'**
  String get issueReportConfirmContactNoEmail;

  /// Contact permission value on the issue report confirmation when unticked
  ///
  /// In en, this message translates to:
  /// **'Don\'t email me'**
  String get issueReportConfirmContactDenied;

  /// Button that closes the issue report confirmation without sending
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get issueReportConfirmBack;

  /// Shown when the server refuses an issue report for the hourly limit
  ///
  /// In en, this message translates to:
  /// **'You\'ve sent several reports in the last hour. Try again later.'**
  String get issueReportFailedRateLimited;

  /// Shown when the server refuses an issue report's content
  ///
  /// In en, this message translates to:
  /// **'The report wasn\'t accepted. Shorten its fields and try again.'**
  String get issueReportFailedRejected;

  /// Shown when an issue report could not reach the server (no connection or a timeout). The draft is kept.
  ///
  /// In en, this message translates to:
  /// **'The report wasn\'t sent. Check your connection and try again.'**
  String get issueReportFailedUnavailable;

  /// Shown under the issue report editor when the server answered the send with an error other than a rate limit or a refused report, such as a 404 or a 5xx. The draft is kept.
  ///
  /// In en, this message translates to:
  /// **'The report wasn\'t sent because of a problem on our side. Try again later.'**
  String get issueReportFailedServerError;

  /// Heading shown after an issue report was sent
  ///
  /// In en, this message translates to:
  /// **'Report sent'**
  String get issueReportSentTitle;

  /// Text shown after an issue report was sent
  ///
  /// In en, this message translates to:
  /// **'Thank you. The Sesori team reads every report.'**
  String get issueReportSentBody;

  /// Button that closes the editor after an issue report was sent
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get issueReportDone;

  /// One harness in the weekly allowance line, e.g. 'Claude Code 62%'. The percent is what is left.
  ///
  /// In en, this message translates to:
  /// **'{harness} {percent}%'**
  String weeklyAllowanceEntry(String harness, int percent);

  /// Line under Sesori's header with the weekly plan allowance left per harness. The placeholder joins entries like 'Claude Code 62% · Codex 80%'.
  ///
  /// In en, this message translates to:
  /// **'{entries} left this week'**
  String weeklyAllowanceLine(String entries);

  /// Tooltip and screen reader text for one harness's weekly allowance. resetsAt is a weekday and time, e.g. 'Thu 9:00 AM'.
  ///
  /// In en, this message translates to:
  /// **'{harness}: {percent}% of the weekly allowance left, resets {resetsAt}'**
  String weeklyAllowanceDetail(String harness, int percent, String resetsAt);

  /// Tooltip and screen reader text for one harness's weekly allowance when the reset time is unknown.
  ///
  /// In en, this message translates to:
  /// **'{harness}: {percent}% of the weekly allowance left'**
  String weeklyAllowanceDetailNoReset(String harness, int percent);

  /// No description provided for @harnessAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get harnessAccountsTitle;

  /// No description provided for @harnessAccountsComputerLogin.
  ///
  /// In en, this message translates to:
  /// **'This computer\'s login'**
  String get harnessAccountsComputerLogin;

  /// Under 'This computer's login' while the harness is signed in and its email isn't known.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get harnessAccountsSignedIn;

  /// Under 'This computer's login' while the harness needs a sign-in.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get harnessAccountsSignedOut;

  /// Under 'This computer's login' while the setup check can't tell whether the harness is signed in.
  ///
  /// In en, this message translates to:
  /// **'Sign-in status unknown'**
  String get harnessAccountsSignInUnknown;

  /// No description provided for @harnessAccountsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get harnessAccountsAdd;

  /// No description provided for @harnessAccountsSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get harnessAccountsSignInAgain;

  /// No description provided for @harnessAccountsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get harnessAccountsRemove;

  /// Screen reader label of the actions button of an added account or of this computer's login.
  ///
  /// In en, this message translates to:
  /// **'Actions for {label}'**
  String harnessAccountsActions(String label);

  /// No description provided for @harnessAccountsWindowsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Accounts aren\'t available on Windows yet.'**
  String get harnessAccountsWindowsUnavailable;

  /// No description provided for @harnessAccountsNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get harnessAccountsNameLabel;

  /// No description provided for @harnessAccountsNameHintEmail.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the account\'s email'**
  String get harnessAccountsNameHintEmail;

  /// No description provided for @harnessAccountsNameHintNumbered.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to name it Account N'**
  String get harnessAccountsNameHintNumbered;

  /// Button of the add account sheet that starts the new account's sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get harnessAccountsAddSignIn;

  /// No description provided for @harnessAccountsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{label}\"?'**
  String harnessAccountsRemoveTitle(String label);

  /// No description provided for @harnessAccountsRemoveSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sessions use this account.} =1{1 session uses this account. It\'ll use this computer\'s login from its next turn.} other{{count} sessions use this account. They\'ll use this computer\'s login from their next turn.}}'**
  String harnessAccountsRemoveSessions(int count);

  /// Second paragraph of the dialog that removes an added Claude Code account. The names after claude.ai are the menu entries on that website.
  ///
  /// In en, this message translates to:
  /// **'Claude keeps this sign-in active. To end it, open claude.ai › Settings › Account › Where you\'re logged in.'**
  String get harnessAccountsRemoveClaudeSignIn;

  /// No description provided for @harnessAccountsRemoveCountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check how many sessions use this account.'**
  String get harnessAccountsRemoveCountFailed;

  /// Names a session's or agent's harness with the added account it runs on, such as "Codex (Work)". One on the computer's own login shows the harness name alone.
  ///
  /// In en, this message translates to:
  /// **'{harness} ({account})'**
  String harnessAccountName(String harness, String account);

  /// Button on the row of the login whose sign-in is still open, reopening that sign-in. Also the row that reopens it when the app no longer knows which login it signs in, such as after the settings were reopened.
  ///
  /// In en, this message translates to:
  /// **'Finish sign-in'**
  String get harnessAccountsFinishSignIn;

  /// Name of the row that stands in for an account being added without a name, until its sign-in completes.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get harnessAccountsNewAccountTitle;

  /// Item of the '⋯' menu of the login whose sign-in is still open. Cancels that sign-in; a login that was already signed in keeps its old sign-in.
  ///
  /// In en, this message translates to:
  /// **'Cancel sign-in'**
  String get harnessAccountsCancelSignIn;

  /// Item of an added account's '⋯' menu that opens a sheet to change its name.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get harnessAccountsRename;

  /// No description provided for @harnessAccountsRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename account'**
  String get harnessAccountsRenameTitle;

  /// Button of the rename account sheet that saves the new name.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get harnessAccountsRenameSave;

  /// No description provided for @harnessAccountsRenameFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t rename the account. Try again.'**
  String get harnessAccountsRenameFailed;

  /// Toast answering Rename on an account that is being added, which has no name to change until its sign-in completes.
  ///
  /// In en, this message translates to:
  /// **'You can rename it once its sign-in finishes.'**
  String get harnessAccountsRenameAfterSignIn;

  /// Toast answering a tap on Add account, Sign in again or Log in while another sign-in is still open, and on Restart, Check setup, Idle timeout or an account's Remove while this harness's sign-in is.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel the current sign-in first.'**
  String get harnessAccountsFinishSignInFirst;

  /// Toast answering a tap on Add account, Sign in again or Log in while a harness action, such as a restart, is still running.
  ///
  /// In en, this message translates to:
  /// **'Wait for the current action to finish before signing in.'**
  String get harnessSignInWaitsForAction;

  /// Toast answering a tap on Add account, Sign in again or Log in while the harness is installing.
  ///
  /// In en, this message translates to:
  /// **'Wait for the install to finish before signing in.'**
  String get harnessSignInWaitsForInstall;

  /// Toast answering a tap on Add account or Sign in again while the harness's setup is not ready, such as when it is missing or needs its own login.
  ///
  /// In en, this message translates to:
  /// **'Signing in needs the harness set up and ready first.'**
  String get harnessSignInNeedsReadyHarness;

  /// Toast answering a tap on a harness's Restart, Check setup, Idle timeout or an account's Remove while another harness action, such as a restart, is still running.
  ///
  /// In en, this message translates to:
  /// **'Wait for the current action to finish.'**
  String get harnessWaitsForAction;

  /// Toast answering a tap on a harness's Restart, Check setup, Idle timeout or an account's Remove while the harness is installing.
  ///
  /// In en, this message translates to:
  /// **'Wait for the install to finish.'**
  String get harnessWaitsForInstall;

  /// Toast answering a tap on the switch of a harness that is not installed.
  ///
  /// In en, this message translates to:
  /// **'Install this harness before turning it on.'**
  String get harnessSwitchNeedsInstall;

  /// Agent page ⋯ menu entry, the composer's Account entry in Sesori's chat, and the title of the sheet they open, which switches the harness account the agent or Sesori runs on.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get sesoriAgentAccount;

  /// Intro of the account sheet. name is the agent's name, or Sesori.
  ///
  /// In en, this message translates to:
  /// **'Pick the login {name} uses from its next turn. A running turn stops first.'**
  String sesoriAgentAccountIntro(String name);

  /// Toast after an account switch took. account is harnessAccountName or harnessAccountsComputerLogin.
  ///
  /// In en, this message translates to:
  /// **'Uses {account} from its next turn'**
  String sesoriAgentAccountSet(String account);

  /// Toast answering an account pick while the previous switch still awaits the computer.
  ///
  /// In en, this message translates to:
  /// **'The account is still switching. Wait for it to finish.'**
  String get sesoriAgentAccountBusy;

  /// Title of the error toast when an account switch failed; its message says why.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch the account'**
  String get sesoriAgentAccountSwitchFailed;

  /// Why an account switch failed: the computer knows no such agent or account.
  ///
  /// In en, this message translates to:
  /// **'The agent or the account is no longer there. Refresh and try again.'**
  String get sesoriAgentAccountNotFound;

  /// Why an account switch failed: the running turn did not stop.
  ///
  /// In en, this message translates to:
  /// **'Its running turn didn\'t stop. Wait for the turn to finish, then try again.'**
  String get sesoriAgentAccountTurnNotStopped;

  /// Why an account switch failed: the agent is already moving to another harness or account.
  ///
  /// In en, this message translates to:
  /// **'Another switch or move is in progress. Try again when it ends.'**
  String get sesoriAgentAccountMoveInProgress;

  /// Why an account switch failed: the harness kept the agent's process.
  ///
  /// In en, this message translates to:
  /// **'Its harness is still holding its process. Try again in a moment.'**
  String get sesoriAgentAccountProcessKept;

  /// Why an account switch failed: the computer refused for a reason this app does not know.
  ///
  /// In en, this message translates to:
  /// **'The computer refused the switch for now. Try again in a moment.'**
  String get sesoriAgentAccountRefused;

  /// Why an account switch failed: the computer could not be asked.
  ///
  /// In en, this message translates to:
  /// **'Reconnect and try again.'**
  String get sesoriAgentAccountFailed;

  /// Title of the sheet the phone shows once, before the system asks to allow notifications.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications?'**
  String get sesoriNotificationAskTitle;

  /// The one line under sesoriNotificationAskTitle, in Sesori's own voice: why notifications help.
  ///
  /// In en, this message translates to:
  /// **'So I can tell you when I have a question or need your OK.'**
  String get sesoriNotificationAskBody;

  /// The only button of the notifications sheet; the system's permission prompt follows.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get sesoriNotificationAskContinue;

  /// First row of the three-dot menu in the phone's Sesori home header, and the tooltip of the button in Sesori's toolbar on the computer. Opens the search over the messages of Sesori's chat.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get sesoriHomeSearch;

  /// Label of the Sesori home header button that opens the developer-only Omnio voice conversation.
  ///
  /// In en, this message translates to:
  /// **'Talk by voice'**
  String get sesoriVoice;

  /// Settings section with developer-only test switches, shown only to allowlisted accounts.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get settingsSectionDeveloper;

  /// Developer settings switch that shows the voice button on the Sesori home.
  ///
  /// In en, this message translates to:
  /// **'Omnio voice test'**
  String get settingsVoiceOmnioTitle;

  /// Explains the developer Omnio voice test switch.
  ///
  /// In en, this message translates to:
  /// **'Talk to Sesori by voice through Soniox Omnio'**
  String get settingsVoiceOmnioSubtitle;

  /// Title of the developer-only Omnio voice conversation sheet.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get omnioVoiceTitle;

  /// Omnio voice sheet while it reads the chat and connects.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get omnioVoiceConnecting;

  /// Omnio voice sheet once connected, before Omnio says anything.
  ///
  /// In en, this message translates to:
  /// **'Listening. Go ahead and talk.'**
  String get omnioVoiceListening;

  /// Button that ends the Omnio voice conversation.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get omnioVoiceStop;

  /// Button that starts a new Omnio voice conversation after one ended.
  ///
  /// In en, this message translates to:
  /// **'Talk again'**
  String get omnioVoiceTryAgain;

  /// Omnio voice sheet after the user stopped the conversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation ended.'**
  String get omnioVoiceEndedStopped;

  /// Omnio voice sheet after Omnio ended the conversation; reason is Omnio's end reason name, for developers.
  ///
  /// In en, this message translates to:
  /// **'Omnio ended the conversation: {reason}.'**
  String omnioVoiceEndedByOmnio(String reason);

  /// Omnio voice sheet after Omnio sent a fatal error; errorType is Omnio's error type, for developers.
  ///
  /// In en, this message translates to:
  /// **'Omnio reported an error: {errorType}.'**
  String omnioVoiceEndedError(String errorType);

  /// Omnio voice sheet when the server could not create the conversation.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the conversation.'**
  String get omnioVoiceCreateFailed;

  /// Omnio voice sheet when the WebRTC connection could not be set up.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect to Omnio.'**
  String get omnioVoiceConnectFailed;

  /// Omnio voice sheet when the user stopped but Omnio never confirmed, so the app closed the connection.
  ///
  /// In en, this message translates to:
  /// **'Conversation ended. Omnio didn\'t confirm the stop.'**
  String get omnioVoiceStopUnconfirmed;

  /// Omnio voice sheet when the connection closed without Omnio saying why.
  ///
  /// In en, this message translates to:
  /// **'The connection to Omnio dropped.'**
  String get omnioVoiceConnectionLost;

  /// Omnio voice sheet when the call ended because the app went to the background.
  ///
  /// In en, this message translates to:
  /// **'The call ended when Sesori left the screen.'**
  String get omnioVoiceEndedBackgrounded;

  /// Omnio voice sheet when the connection opened but Omnio never became ready.
  ///
  /// In en, this message translates to:
  /// **'Omnio didn\'t get ready in time.'**
  String get omnioVoiceReadyTimeout;

  /// Omnio voice timings row: reading the recent chat from the computer.
  ///
  /// In en, this message translates to:
  /// **'Chat read'**
  String get omnioVoiceMetricPrimer;

  /// Omnio voice timings row: until the server created the conversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation created'**
  String get omnioVoiceMetricCreated;

  /// Omnio voice timings row: until Omnio was ready to talk.
  ///
  /// In en, this message translates to:
  /// **'Omnio ready'**
  String get omnioVoiceMetricReady;

  /// A timing in milliseconds on the Omnio voice sheet.
  ///
  /// In en, this message translates to:
  /// **'{milliseconds} ms'**
  String omnioVoiceMetricMs(int milliseconds);

  /// Omnio voice timings row for a step the conversation never reached.
  ///
  /// In en, this message translates to:
  /// **'Not reached'**
  String get omnioVoiceMetricNotReached;

  /// Omnio voice metrics row: until Omnio started its first reply.
  ///
  /// In en, this message translates to:
  /// **'First reply started'**
  String get omnioVoiceMetricFirstOutput;

  /// Omnio voice metrics row: until the first reply audio played.
  ///
  /// In en, this message translates to:
  /// **'First audio heard'**
  String get omnioVoiceMetricFirstAudio;

  /// Omnio voice metrics row: how long the computer took to write the chat summary.
  ///
  /// In en, this message translates to:
  /// **'Summary written in'**
  String get omnioVoiceMetricSummaryWritten;

  /// Omnio voice metrics row: until the chat summary was sent to Omnio.
  ///
  /// In en, this message translates to:
  /// **'Summary sent'**
  String get omnioVoiceMetricSummaryInContext;

  /// Omnio voice metrics row: whether Omnio refused the chat summary.
  ///
  /// In en, this message translates to:
  /// **'Summary rejected'**
  String get omnioVoiceMetricSummaryRejected;

  /// Omnio voice metrics row: whether Omnio started talking before it had the chat summary.
  ///
  /// In en, this message translates to:
  /// **'Spoke before summary'**
  String get omnioVoiceMetricSpokeBeforeSummary;

  /// Omnio voice metrics row: how often Omnio asked for the chat summary.
  ///
  /// In en, this message translates to:
  /// **'Summary requests'**
  String get omnioVoiceMetricSummaryToolCalls;

  /// Omnio voice metrics value: summary requests, and how many of them timed out.
  ///
  /// In en, this message translates to:
  /// **'{calls} ({timedOut} timed out)'**
  String omnioVoiceMetricSummaryToolCount(int calls, int timedOut);

  /// Omnio voice metrics row: how often Omnio sent a message to the Orchestrator.
  ///
  /// In en, this message translates to:
  /// **'Questions to the Orchestrator'**
  String get omnioVoiceMetricAskCalls;

  /// Omnio voice metrics row: how often the user cut Omnio off.
  ///
  /// In en, this message translates to:
  /// **'Interruptions'**
  String get omnioVoiceMetricInterruptions;

  /// Omnio voice metrics value: yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get omnioVoiceMetricYes;

  /// Omnio voice metrics value: no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get omnioVoiceMetricNo;

  /// Omnio voice metrics row after a failed connect: the connect step that failed.
  ///
  /// In en, this message translates to:
  /// **'Failed step'**
  String get omnioVoiceMetricFailedStep;

  /// Omnio voice failed connect step: switching the audio session to voice chat.
  ///
  /// In en, this message translates to:
  /// **'Audio session'**
  String get omnioVoiceFailedStepAudioSession;

  /// Omnio voice failed connect step: creating the WebRTC peer connection.
  ///
  /// In en, this message translates to:
  /// **'Peer connection'**
  String get omnioVoiceFailedStepPeerConnection;

  /// Omnio voice failed connect step: opening the microphone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get omnioVoiceFailedStepMicrophone;

  /// Omnio voice failed connect step: creating the WebRTC offer.
  ///
  /// In en, this message translates to:
  /// **'Creating the offer'**
  String get omnioVoiceFailedStepOffer;

  /// Omnio voice failed connect step: gathering the network candidates for the WebRTC offer.
  ///
  /// In en, this message translates to:
  /// **'ICE gathering'**
  String get omnioVoiceFailedStepIceGathering;

  /// Omnio voice failed connect step: posting the WebRTC offer to Omnio.
  ///
  /// In en, this message translates to:
  /// **'Sending the offer'**
  String get omnioVoiceFailedStepOfferSend;

  /// Omnio voice failed connect step: applying Omnio's WebRTC answer.
  ///
  /// In en, this message translates to:
  /// **'Applying the answer'**
  String get omnioVoiceFailedStepAnswer;

  /// Omnio voice failed connect step: Omnio refused the WebRTC offer; statusCode is the HTTP status, for developers.
  ///
  /// In en, this message translates to:
  /// **'Offer refused ({statusCode})'**
  String omnioVoiceFailedStepOfferRefused(int statusCode);

  /// Omnio voice metrics row after a failed connect: how far gathering network candidates got.
  ///
  /// In en, this message translates to:
  /// **'ICE gathering'**
  String get omnioVoiceMetricIceGathering;

  /// Omnio voice ICE gathering value: the connect failed before gathering started.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get omnioVoiceIceGatheringNotStarted;

  /// Omnio voice ICE gathering value: gathering completed.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get omnioVoiceIceGatheringComplete;

  /// Omnio voice ICE gathering value: a relay candidate was found, and the offer didn't wait for gathering to complete.
  ///
  /// In en, this message translates to:
  /// **'Relay ready'**
  String get omnioVoiceIceGatheringRelayReady;

  /// Omnio voice ICE gathering value: no relay candidate was found in time.
  ///
  /// In en, this message translates to:
  /// **'Timed out'**
  String get omnioVoiceIceGatheringTimedOut;

  /// Omnio voice metrics row after a failed connect: how many relay network candidates the WebRTC offer had.
  ///
  /// In en, this message translates to:
  /// **'Relay candidates'**
  String get omnioVoiceMetricRelayCandidates;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
