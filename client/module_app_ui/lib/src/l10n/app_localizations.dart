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

  /// Explains the optional broader permission and the agent benefit before opening macOS settings.
  ///
  /// In en, this message translates to:
  /// **'Sesori runs coding agents on your behalf. macOS folder prompts can pause them while you\'re away. Full Disk Access lets Sesori and its agents access protected files without those prompts. This is optional; restart the local bridge after granting access.'**
  String get desktopFileAccessDescription;

  /// No description provided for @desktopFileAccessOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open System Settings'**
  String get desktopFileAccessOpenSettings;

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

  /// Desktop control tooltip with its available platform-specific keyboard shortcut.
  ///
  /// In en, this message translates to:
  /// **'{label} ({shortcut})'**
  String desktopShortcutHint(String label, String shortcut);

  /// Tooltip for switching desktop navigation to the compact project rail.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get desktopSidebarCollapse;

  /// Tooltip for restoring the expanded desktop navigation sidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get desktopSidebarExpand;

  /// Tooltip on the expanded desktop sidebar's edge.
  ///
  /// In en, this message translates to:
  /// **'Drag to resize, click to collapse'**
  String get desktopSidebarResize;

  /// Desktop sidebar row that opens the command palette.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get desktopSearch;

  /// Placeholder of the desktop command palette's search field.
  ///
  /// In en, this message translates to:
  /// **'Search sessions, projects and commands'**
  String get desktopCommandPaletteHint;

  /// Desktop command palette heading over the app-wide commands.
  ///
  /// In en, this message translates to:
  /// **'Commands'**
  String get desktopCommandPaletteCommands;

  /// Desktop command palette command that collapses or expands the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Toggle sidebar'**
  String get desktopToggleSidebar;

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

  /// Session list filter chip showing every active session, with their count.
  ///
  /// In en, this message translates to:
  /// **'All · {count}'**
  String sessionListFilterAll(int count);

  /// Heading of the new session page, above the project selector and the prompt input.
  ///
  /// In en, this message translates to:
  /// **'What should we work on?'**
  String get newSessionHeading;

  /// Heading of the desktop home's first-run step, when no project exists yet
  ///
  /// In en, this message translates to:
  /// **'Add your first project'**
  String get newSessionNoProjectsHeading;

  /// Line under the first-run heading, before the Add project button
  ///
  /// In en, this message translates to:
  /// **'Pick a folder on this computer. Your sessions will start there.'**
  String get newSessionNoProjectsHint;

  /// Title of the phone's project picker sheet, opened from the new session page's project button.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectPickerTitle;

  /// Placeholder of the project picker's search field, which matches project names and paths.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get projectPickerSearchHint;

  /// Button pinned below the new-session project picker's list. Opens the folder browser; the picker then selects the folder it adds as the project.
  ///
  /// In en, this message translates to:
  /// **'Open folder…'**
  String get projectPickerOpenFolder;

  /// Shown as the project picker's list when no project name or path matches the search.
  ///
  /// In en, this message translates to:
  /// **'No projects match'**
  String get projectPickerNoMatches;

  /// Under a project's name in the project picker: how many top-level, non-archived sessions it has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String projectPickerSessionCount(int count);

  /// Project picker section heading above the most recently used projects.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get projectPickerRecent;

  /// Project picker section heading above the remaining projects, sorted by how many sessions they have.
  ///
  /// In en, this message translates to:
  /// **'Most sessions'**
  String get projectPickerMostSessions;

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

  /// Placeholder of the search field above the phone's session list.
  ///
  /// In en, this message translates to:
  /// **'Search sessions'**
  String get sessionListSearchHint;

  /// Shown in the session list when the Running or Unread filter leaves no session.
  ///
  /// In en, this message translates to:
  /// **'No sessions match this filter'**
  String get sessionListFilterEmpty;

  /// Session list filter chip showing only sessions an agent is working in, with their count.
  ///
  /// In en, this message translates to:
  /// **'Running · {count}'**
  String sessionListFilterRunning(int count);

  /// Session list filter chip showing only sessions with unopened activity, with their count.
  ///
  /// In en, this message translates to:
  /// **'Unread · {count}'**
  String sessionListFilterUnread(int count);

  /// Tooltip for explicitly refreshing both desktop sidebar inventories.
  ///
  /// In en, this message translates to:
  /// **'Refresh projects and sessions'**
  String get desktopSidebarRefresh;

  /// Accessible busy label while both desktop sidebar inventories refresh.
  ///
  /// In en, this message translates to:
  /// **'Refreshing projects and sessions'**
  String get desktopSidebarRefreshing;

  /// Confirmation after both desktop sidebar inventories refresh.
  ///
  /// In en, this message translates to:
  /// **'Projects and sessions updated'**
  String get desktopSidebarRefreshSuccess;

  /// Failure notice when either desktop sidebar inventory could not refresh.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh projects and sessions'**
  String get desktopSidebarRefreshFailed;

  /// Sidebar recovery notice when another copy of this computer's own bridge (a second bridge process here, or a machine cloned from this one sharing its bridge id) holds its connection and can be taken over. Other computers never cause it.
  ///
  /// In en, this message translates to:
  /// **'Another copy of this computer\'s bridge is running, here or on a cloned machine.'**
  String get desktopBridgeTakenOver;

  /// Action to reclaim local or relay bridge ownership.
  ///
  /// In en, this message translates to:
  /// **'Take over'**
  String get desktopBridgeTakeOver;

  /// Sidebar notice for supervised bridge authentication recovery.
  ///
  /// In en, this message translates to:
  /// **'Your Sesori account is required before the local bridge can start.'**
  String get desktopBridgeLoginRequired;

  /// Action to recover authentication and start the local bridge.
  ///
  /// In en, this message translates to:
  /// **'Start bridge'**
  String get desktopBridgeStart;

  /// Sidebar notice when automatic bridge crash recovery stops.
  ///
  /// In en, this message translates to:
  /// **'The local bridge stopped after repeated crashes.'**
  String get desktopBridgeCrashGiveUp;

  /// Action to open the local bridge's diagnostic logs.
  ///
  /// In en, this message translates to:
  /// **'Open logs'**
  String get desktopBridgeOpenLogs;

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

  /// Windows and AppImage installs download signed updates and install them on Quit or Restart to update.
  ///
  /// In en, this message translates to:
  /// **'Downloads verified updates in the background. Installs when you quit or restart.'**
  String get desktopUpdatesCheckDescription;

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

  /// No description provided for @projectListTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectListTitle;

  /// No description provided for @projectListLoadingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loading projects'**
  String get projectListLoadingSemantics;

  /// No description provided for @projectListDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Default project'**
  String get projectListDefaultName;

  /// No description provided for @projectListErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load projects'**
  String get projectListErrorTitle;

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

  /// Amber status on a project row whose folder was moved or deleted on the bridge's computer.
  ///
  /// In en, this message translates to:
  /// **'Folder not found'**
  String get projectListFolderNotFound;

  /// Action that removes a project whose folder no longer exists from the project list.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get projectListRemove;

  /// Message under the folders graphic on the connected-but-empty Projects screen.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have any projects created or opened yet.'**
  String get projectsEmptyMessage;

  /// Label of the button on the connected-but-empty Projects screen that opens the Add Project sheet.
  ///
  /// In en, this message translates to:
  /// **'Open new project'**
  String get projectsEmptyAddProject;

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

  /// Caption shown beneath the connection graphic on the connect-your-computer onboarding (and as the home's computer line in the same state) while the app waits for a computer to connect, whether through Sesori Desktop or the terminal bridge.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your computer...'**
  String get projectsOnboardingWaitingForComputer;

  /// Title of the card that leads the connect-your-computer onboarding, recommending the Sesori Desktop app.
  ///
  /// In en, this message translates to:
  /// **'Get Sesori Desktop'**
  String get projectsOnboardingDesktopTitle;

  /// One-line explanation under the Get Sesori Desktop title: which systems it supports, and that signing in to the desktop app connects the phone.
  ///
  /// In en, this message translates to:
  /// **'It runs on macOS, Windows and Linux. Sign in there and this phone connects.'**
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

  /// Status under the machine name on the desktop's bridge-offline home.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get projectsBridgeOfflineDisconnected;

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

  /// Accessibility label of the computer button in the phone home's top bar before the app knows which computer it is paired with; the button is unavailable then.
  ///
  /// In en, this message translates to:
  /// **'Computer'**
  String get homeComputerButtonUnnamed;

  /// Title of the page that lists every computer on the account, opened from 'Manage computers…'.
  ///
  /// In en, this message translates to:
  /// **'Computers'**
  String get computersTitle;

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

  /// Subtitle of the restart-to-update row: the downloaded update's version waits for a restart.
  ///
  /// In en, this message translates to:
  /// **'Sesori Desktop {version} is ready'**
  String settingsDesktopRestartReady(String version);

  /// Subtitle of the restart-to-update row while a restart waits until no session has run for 15 minutes.
  ///
  /// In en, this message translates to:
  /// **'Restarts after 15 quiet minutes'**
  String get settingsDesktopRestartScheduled;

  /// Subtitle of the restart-to-update row after the computer accepted a restart now.
  ///
  /// In en, this message translates to:
  /// **'Restarting Sesori Desktop…'**
  String get settingsDesktopRestartRestarting;

  /// Small button on the restart-to-update row that withdraws a restart waiting for the computer to be idle.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsDesktopRestartCancel;

  /// Title of the sheet that confirms restarting the connected computer's Sesori Desktop into its update.
  ///
  /// In en, this message translates to:
  /// **'Restart Sesori Desktop?'**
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

  /// How many running sessions a restart now would interrupt on the connected computer; updates live.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sessions are running.} =1{Restarting now interrupts 1 running session.} other{Restarting now interrupts {count} running sessions.}}'**
  String settingsDesktopRestartSheetRunning(int count);

  /// Explains the Restart when idle button in the restart sheet.
  ///
  /// In en, this message translates to:
  /// **'Restart when idle waits until no session has run for 15 minutes.'**
  String get settingsDesktopRestartSheetIdleRule;

  /// Restart sheet button that restarts the connected computer's Sesori Desktop at once.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get settingsDesktopRestartNow;

  /// Restart sheet button that restarts Sesori Desktop once no session has run for 15 minutes.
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
  /// **'Close'**
  String get settingsDesktopRestartSheetClose;

  /// Error toast when a restart request didn't reach the connected computer's Sesori Desktop.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Sesori Desktop. Try again.'**
  String get settingsDesktopRestartFailed;

  /// Error toast when withdrawing a scheduled restart failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t cancel the scheduled restart. Try again.'**
  String get settingsDesktopRestartCancelFailed;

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

  /// Title of the Settings page that lists the connected computer's projects, and of the Settings row and desktop tab that open it.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get settingsProjectsTitle;

  /// One line above the Settings › Projects rows while no bridge is connected; the rows below it are dimmed.
  ///
  /// In en, this message translates to:
  /// **'Connect to a bridge to manage projects.'**
  String get settingsProjectsOffline;

  /// First row of Settings › Projects, above the projects it lists. Opens the folder browser, which adds the folder as a project.
  ///
  /// In en, this message translates to:
  /// **'Open another folder…'**
  String get settingsProjectsOpenFolder;

  /// Accessibility label of the '⋯' button on a row of Settings › Projects, which opens that project's actions. The name is the project's name.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String settingsProjectActions(String name);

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
  /// **'Sesori approves every permission request for you, so the agent never stops to ask.'**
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

  /// No description provided for @settingsPluginWarmupTitle.
  ///
  /// In en, this message translates to:
  /// **'Warm harness on session open'**
  String get settingsPluginWarmupTitle;

  /// No description provided for @settingsPluginWarmupDescription.
  ///
  /// In en, this message translates to:
  /// **'Starts the session\'s harness when you open it to reduce delays on your first action.'**
  String get settingsPluginWarmupDescription;

  /// No description provided for @settingsPluginWarmupUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Update the connected bridge to configure this setting.'**
  String get settingsPluginWarmupUnsupported;

  /// No description provided for @settingsPluginWarmupLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the bridge setting. Check your connection and try again.'**
  String get settingsPluginWarmupLoadFailed;

  /// No description provided for @settingsPluginWarmupUncertain.
  ///
  /// In en, this message translates to:
  /// **'The update status is unknown. Refresh before trying again.'**
  String get settingsPluginWarmupUncertain;

  /// No description provided for @settingsPluginWarmupUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the bridge setting. Check your connection and try again.'**
  String get settingsPluginWarmupUpdateFailed;

  /// No description provided for @settingsPluginWarmupRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry harness warm-up setting'**
  String get settingsPluginWarmupRetry;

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

  /// Heading of the settings section with the switches for the tools Sesori gives agents on the connected computer.
  ///
  /// In en, this message translates to:
  /// **'Agent tools'**
  String get settingsAgentToolsSection;

  /// Master switch row in the Agent tools section; while it is off, agents get none of the tools listed below it.
  ///
  /// In en, this message translates to:
  /// **'Sesori tools'**
  String get settingsAgentToolsTitle;

  /// No description provided for @settingsAgentToolsDescription.
  ///
  /// In en, this message translates to:
  /// **'Lets agents on this computer use the tools below.'**
  String get settingsAgentToolsDescription;

  /// Quiet line under the Agent tools switches: running harness processes keep the tools they started with.
  ///
  /// In en, this message translates to:
  /// **'Changes apply to sessions started or resumed afterwards.'**
  String get settingsAgentToolsFootnote;

  /// Answer to a tap on a dimmed tool group switch while the Sesori tools master switch is off.
  ///
  /// In en, this message translates to:
  /// **'Turn on Sesori tools to use {group}.'**
  String settingsAgentToolsOff(String group);

  /// No description provided for @settingsAgentToolsUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the change. Check your connection and try again.'**
  String get settingsAgentToolsUpdateFailed;

  /// No description provided for @settingsAgentToolsUncertain.
  ///
  /// In en, this message translates to:
  /// **'The update status is unknown. Refresh before trying again.'**
  String get settingsAgentToolsUncertain;

  /// No description provided for @settingsAgentToolsRetry.
  ///
  /// In en, this message translates to:
  /// **'Refresh agent tool settings'**
  String get settingsAgentToolsRetry;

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

  /// No description provided for @harnessAuthenticationViewProgress.
  ///
  /// In en, this message translates to:
  /// **'View sign-in'**
  String get harnessAuthenticationViewProgress;

  /// No description provided for @harnessAuthenticationDescription.
  ///
  /// In en, this message translates to:
  /// **'Authorize this harness from your phone.'**
  String get harnessAuthenticationDescription;

  /// No description provided for @harnessAuthenticationSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to harness'**
  String get harnessAuthenticationSheetTitle;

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
  /// **'Only continue if you started this login. Verify the provider\'s website address before signing in. Sesori will return automatically when authorization finishes.'**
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

  /// No description provided for @harnessAuthenticationWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for authorization on the bridge…'**
  String get harnessAuthenticationWaiting;

  /// No description provided for @harnessAuthenticationOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open secure website'**
  String get harnessAuthenticationOpenBrowser;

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

  /// No description provided for @harnessAuthenticationRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get harnessAuthenticationRequestFailed;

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

  /// No description provided for @harnessesSetupReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get harnessesSetupReady;

  /// No description provided for @harnessesSetupRuntimeMissing.
  ///
  /// In en, this message translates to:
  /// **'Runtime missing'**
  String get harnessesSetupRuntimeMissing;

  /// No description provided for @harnessesSetupAuthenticationRequired.
  ///
  /// In en, this message translates to:
  /// **'Authentication required'**
  String get harnessesSetupAuthenticationRequired;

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

  /// No description provided for @harnessesStatusDormant.
  ///
  /// In en, this message translates to:
  /// **'Not running'**
  String get harnessesStatusDormant;

  /// No description provided for @harnessesStatusStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get harnessesStatusStarting;

  /// No description provided for @harnessesStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get harnessesStatusActive;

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

  /// No description provided for @harnessesWorkIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get harnessesWorkIdle;

  /// No description provided for @harnessesWorkBusy.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get harnessesWorkBusy;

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
  /// **'Share basic feature usage, never your code or messages.'**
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

  /// Button that re-fetches a legal document after the load failed
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get legalDocumentRetry;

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

  /// No description provided for @notificationCategorySessionMessage.
  ///
  /// In en, this message translates to:
  /// **'Session messages'**
  String get notificationCategorySessionMessage;

  /// No description provided for @notificationCategorySessionMessageDescription.
  ///
  /// In en, this message translates to:
  /// **'New assistant messages from running sessions'**
  String get notificationCategorySessionMessageDescription;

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
  /// **'System updates'**
  String get notificationCategorySystemUpdate;

  /// No description provided for @sessionListTitle.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sessionListTitle;

  /// No description provided for @sessionListLoadingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loading sessions'**
  String get sessionListLoadingSemantics;

  /// Accessibility label of the loader row at the end of a session list while older sessions follow.
  ///
  /// In en, this message translates to:
  /// **'Loading more sessions'**
  String get sessionListLoadingMoreSemantics;

  /// Headline on the sessions list when a project has no active sessions yet, inviting the user to begin.
  ///
  /// In en, this message translates to:
  /// **'Start your first session'**
  String get sessionListEmptyTitle;

  /// No description provided for @sessionListUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled session'**
  String get sessionListUntitled;

  /// Heading for sessions whose updated or archive timestamp is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unknown date'**
  String get sessionListUnknownDate;

  /// No description provided for @sessionListRefreshSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sessions updated'**
  String get sessionListRefreshSuccess;

  /// No description provided for @sessionListRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh sessions'**
  String get sessionListRefreshFailed;

  /// No description provided for @sessionListRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sessionListRetry;

  /// Label of the primary action that starts a new session: the sessions list button and the desktop sidebar button.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get sessionListNewSession;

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

  /// Label of the folded transcript line for a run of messages between Sesori and its agents. names is the agents' names, already joined, such as 'SEO and Billing'.
  ///
  /// In en, this message translates to:
  /// **'Sesori talked with {names}'**
  String sesoriTalkWith(String names);

  /// Label of the folded line for messages between Sesori and its agents when no agent's name is known.
  ///
  /// In en, this message translates to:
  /// **'Sesori talked with an agent'**
  String get sesoriTalkWithAgent;

  /// Joins the last two agent names in 'Sesori talked with …', such as 'SEO and Billing'.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String sesoriTalkNamesPair(String first, String second);

  /// Joins an agent name to the rest of the list in 'Sesori talked with …', such as 'SEO, Dev and Billing'.
  ///
  /// In en, this message translates to:
  /// **'{first}, {rest}'**
  String sesoriTalkNamesList(String first, String rest);

  /// After 'Sesori talked with …·' on the folded line: how many messages it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String sesoriTalkMessages(int count);

  /// Link at the end of an opened fold where Sesori talked with several agents: opens that agent's page on its Messages tab.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s messages'**
  String sesoriTalkOpenAgent(String name);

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

  /// Title of the transcript card where the scheduled tasks the computer ran before Sesori were handed to Sesori.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sesori took over 1 duty from before it was set up} other{Sesori took over {count} duties from before it was set up}}'**
  String sesoriNoticeReassignDuties(int count);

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

  /// Title of the transcript card that tells Sesori what the user answered and did; the body lists it. Tapping opens the questions.
  ///
  /// In en, this message translates to:
  /// **'Your answers went to Sesori'**
  String get sesoriNoticePagesAnswered;

  /// Card in Sesori's chat for a question the user asked about a To-do.
  ///
  /// In en, this message translates to:
  /// **'You asked about “{title}”'**
  String sesoriNoticeTodoQuestion(String title);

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

  /// Action that refreshes harness availability after authentication may have been restored elsewhere.
  ///
  /// In en, this message translates to:
  /// **'Recheck'**
  String get sessionDetailRecheck;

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
  /// **'Couldn\'t search earlier prompts'**
  String get transcriptPromptsSearchEarlierFailed;

  /// Button under the failed search row of the Prompts screen that asks the bridge to search every prompt again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get transcriptPromptsSearchRetry;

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

  /// No description provided for @sessionDetailUnavailableCommand.
  ///
  /// In en, this message translates to:
  /// **'Command unavailable'**
  String get sessionDetailUnavailableCommand;

  /// No description provided for @sessionDetailQueueCancellationFailed.
  ///
  /// In en, this message translates to:
  /// **'Cancellation was not confirmed. The message may already have been sent.'**
  String get sessionDetailQueueCancellationFailed;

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

  /// Reason under a message sent while a new session was starting, refused because an agent, model or command it uses is no longer available; only Remove follows it.
  ///
  /// In en, this message translates to:
  /// **'An option this message uses is no longer available. Remove it and send it again.'**
  String get sessionDetailSendFailedOptionsChanged;

  /// Reason under a message the harness refused because it can't run the session's model; Retry sends it with the model picked in the composer.
  ///
  /// In en, this message translates to:
  /// **'This model isn’t available on this harness. Pick another model, then retry.'**
  String get sessionDetailSendFailedModelUnavailable;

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

  /// No description provided for @sessionDetailCommandUnavailable.
  ///
  /// In en, this message translates to:
  /// **'That command is no longer available. Remove it from the queue to continue.'**
  String get sessionDetailCommandUnavailable;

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

  /// No description provided for @sessionDetailPickerAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get sessionDetailPickerAgent;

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

  /// No description provided for @sessionListEmptyArchived.
  ///
  /// In en, this message translates to:
  /// **'No archived sessions'**
  String get sessionListEmptyArchived;

  /// No description provided for @sessionListArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get sessionListArchive;

  /// Session menu entry on a recurring task's run that opens the task page listing all its runs.
  ///
  /// In en, this message translates to:
  /// **'Past runs'**
  String get sessionListPastRuns;

  /// No description provided for @sessionListMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get sessionListMarkRead;

  /// No description provided for @sessionListMarkUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get sessionListMarkUnread;

  /// No description provided for @sessionListDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get sessionListDelete;

  /// No description provided for @sessionListArchived.
  ///
  /// In en, this message translates to:
  /// **'Session archived'**
  String get sessionListArchived;

  /// Action on the desktop 'Session archived' alert that cancels the archive before it is sent.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get sessionListArchiveUndo;

  /// Title of the desktop alert shown before archiving a session that is still running.
  ///
  /// In en, this message translates to:
  /// **'Archive a running session?'**
  String get sessionListArchiveRunningTitle;

  /// Body of the alert shown before archiving a running session. Archiving first asks the session's turn and its sub-agents to stop, the way the Stop button does, then archives even if some work keeps running.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is still running. Archiving stops it and makes it permanently read-only.'**
  String sessionListArchiveRunningMessage(String title);

  /// Title of the question shown before archiving a pinned session, on the phone as a sheet and on desktop as a dialog. Also used when the pinned session is running.
  ///
  /// In en, this message translates to:
  /// **'Archive a pinned session?'**
  String get sessionListArchivePinnedTitle;

  /// Body of the question shown before archiving a pinned session.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is pinned. Archiving removes it from your lists for good and drops the pin.'**
  String sessionListArchivePinnedMessage(String title);

  /// Second paragraph of the archive question for a pinned session that is also running, so one question covers both.
  ///
  /// In en, this message translates to:
  /// **'It is still running, and archiving stops it.'**
  String get sessionListArchivePinnedRunningNotice;

  /// Heading above the pinned sessions at the top of the session list, and the spoken label of the pin mark after a pinned session's title.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get sessionListPinned;

  /// Session menu action that pins the session to the top of the session list.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get sessionListPin;

  /// Session menu action that removes a session from the pinned sessions.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get sessionListUnpin;

  /// Alert shown after tapping Pin when the computer's Sesori Bridge is too old to pin sessions.
  ///
  /// In en, this message translates to:
  /// **'Update this computer to pin sessions'**
  String get sessionListPinUnsupported;

  /// Error alert when the computer could not pin a session.
  ///
  /// In en, this message translates to:
  /// **'Failed to pin session'**
  String get sessionListPinFailed;

  /// Error alert when the computer could not unpin a session.
  ///
  /// In en, this message translates to:
  /// **'Failed to unpin session'**
  String get sessionListUnpinFailed;

  /// Error alert when the computer refused a dragged pinned session's new place, after the rows slid back.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the pinned order'**
  String get sessionListPinMoveFailed;

  /// Text button at the end of the Pinned heading on a phone that shows drag handles for reordering the pinned sessions.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get sessionListPinnedEdit;

  /// Text button at the end of the Pinned heading that ends reordering the pinned sessions and hides the drag handles.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sessionListPinnedEditDone;

  /// Session menu entry that opens the sheet for merging this session into another session. Kept short so it fits the phone's menu.
  ///
  /// In en, this message translates to:
  /// **'Merge into…'**
  String get sessionListSendToSession;

  /// Title of the sheet that merges a session into another session.
  ///
  /// In en, this message translates to:
  /// **'Merge into another session'**
  String get sendSessionTitle;

  /// Label of the merge sheet's row that shows the session to merge into.
  ///
  /// In en, this message translates to:
  /// **'Into'**
  String get sendSessionTo;

  /// Shown in the merge sheet's Into row before a session is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a session'**
  String get sendSessionChooseTarget;

  /// Switch in the merge sheet: whether the merged session is archived once the merge succeeds.
  ///
  /// In en, this message translates to:
  /// **'Archive this session after merging'**
  String get sendSessionArchiveAfter;

  /// Button that merges the session into the chosen one.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get sendSessionSend;

  /// Title of the sheet that picks the session to merge into.
  ///
  /// In en, this message translates to:
  /// **'Choose a session'**
  String get sessionPickerTitle;

  /// Hint in the session picker's search field.
  ///
  /// In en, this message translates to:
  /// **'Search sessions'**
  String get sessionPickerSearchHint;

  /// Shown as the session picker's list when no session matches the search.
  ///
  /// In en, this message translates to:
  /// **'No sessions match'**
  String get sessionPickerNoMatches;

  /// Under a session in the session picker: it is working now, and a merge joins the running turn.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get sessionPickerRunning;

  /// Under a session in the session picker: it is working now, and its harness stops the running turn to take a merge.
  ///
  /// In en, this message translates to:
  /// **'Running: merging stops its current turn'**
  String get sessionPickerRunningStopsTurn;

  /// Alert when the user tries to merge a session that is still working. {source} is the session's title.
  ///
  /// In en, this message translates to:
  /// **'“{source}” is still working. Merge it when it finishes.'**
  String sendSessionSourceBusy(String source);

  /// Action on the still-working alert that stops the session.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get sendSessionStop;

  /// Error alert when stopping the session from the still-working alert failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t stop “{source}”'**
  String sendSessionStopFailed(String source);

  /// Alert while a merge runs. {source} is the merged session's title, {target} the receiving session's.
  ///
  /// In en, this message translates to:
  /// **'Merging into “{target}”. “{source}” is writing a summary first.'**
  String sendSessionSending(String source, String target);

  /// Alert when a merge succeeded. {target} is the receiving session's title.
  ///
  /// In en, this message translates to:
  /// **'Merged into “{target}”'**
  String sendSessionSent(String target);

  /// Alert when a merge succeeded and the merged session was archived, as the merge sheet's switch asked. {target} is the receiving session's title, {source} the merged session's.
  ///
  /// In en, this message translates to:
  /// **'Merged into “{target}”. Archived “{source}”.'**
  String sendSessionSentArchived(String target, String source);

  /// Action on the merged alert that opens the receiving session.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get sendSessionOpen;

  /// Alert when the computer's Sesori Bridge is too old to merge sessions.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on this computer to merge sessions.'**
  String get sendSessionUnsupported;

  /// Alert when the computer's answer to a merge was lost, so the app cannot tell whether it arrived.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm the merge. Check “{target}”.'**
  String sendSessionUnconfirmed(String target);

  /// Error alert when a merge failed for a reason with no more specific copy.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge “{source}”'**
  String sendSessionFailed(String source);

  /// Error alert when the bridge refused a merge into the same session.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: a session can\'t be merged into itself.'**
  String get sendSessionFailedSameSession;

  /// Error alert when the merged session was archived.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}” is archived.'**
  String sendSessionFailedSourceArchived(String source);

  /// Error alert when the receiving session was archived.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{target}” is archived.'**
  String sendSessionFailedTargetArchived(String target);

  /// Error alert when the merged session belongs to a sub-agent, which cannot be merged.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}” is a sub-agent\'s session.'**
  String sendSessionFailedSourceNotRoot(String source);

  /// Error alert when the merged session started working before the bridge could merge it.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}” is still working.'**
  String sendSessionFailedSourceBusy(String source);

  /// Error alert when the merged session has a pending question or permission.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}” is waiting for your answer.'**
  String sendSessionFailedSourceAwaitingInput(String source);

  /// Error alert when the merged session's harness could not be reached or refused the summary request.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}” didn\'t respond.'**
  String sendSessionFailedSourceUnavailable(String source);

  /// Error alert when the merged session's harness no longer offers the model, agent or variant that session last used, so it refused the summary request.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}” uses a model or setting that\'s no longer available. Send it a message with another model, then try again.'**
  String sendSessionFailedSourceOptionsUnavailable(String source);

  /// Error alert when the merged session has no conversation yet.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}” has nothing to merge yet.'**
  String sendSessionFailedSourceEmpty(String source);

  /// Error alert when the summary turn was stopped before it finished.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: the summary was stopped.'**
  String get sendSessionFailedSummaryStopped;

  /// Error alert when the summary turn ended with an error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: the summary failed.'**
  String get sendSessionFailedSummaryFailed;

  /// Error alert when the summary turn did not finish in time.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: the summary took too long.'**
  String get sendSessionFailedSummaryTimedOut;

  /// Error alert when the summary turn finished without any text.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: the summary came back empty.'**
  String get sendSessionFailedSummaryMissing;

  /// Error alert when the bridge could not read the merged session's conversation.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{source}”\'s conversation couldn\'t be read.'**
  String sendSessionFailedTranscriptUnavailable(String source);

  /// Error alert when the receiving session's harness refused the prompt without a reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{target}” didn\'t accept it.'**
  String sendSessionFailedTargetRefused(String target);

  /// Error alert when the receiving session's harness refused the prompt. {reason} is the harness's own reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: {reason}'**
  String sendSessionFailedTargetRefusedReason(String reason);

  /// Error alert when the receiving session's harness no longer offers the model, agent or variant that session last used, so it refused the prompt.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t merge: “{target}” uses a model or setting that\'s no longer available. Send it a message with another model, then try again.'**
  String sendSessionFailedTargetOptionsUnavailable(String target);

  /// Extra line of the delete question when the session being deleted is pinned.
  ///
  /// In en, this message translates to:
  /// **'It is pinned.'**
  String get sessionListDeletePinnedNotice;

  /// Title of the desktop alert shown when the bridge refuses to delete a session's worktree while archiving.
  ///
  /// In en, this message translates to:
  /// **'The worktree can’t be deleted safely'**
  String get sessionListArchiveRefusedTitle;

  /// Destructive button on both cleanup refusal modals that retries the archive or delete with force, so the worktree and the work in it are removed.
  ///
  /// In en, this message translates to:
  /// **'Delete anyway'**
  String get sessionListCleanupDeleteAnyway;

  /// Informational line shown after an archive or delete that could not remove a shared worktree. Not a question: nothing was lost and there is nothing to decide.
  ///
  /// In en, this message translates to:
  /// **'Another session is still using the worktree, so it was left in place.'**
  String get sessionListCleanupWorktreeKept;

  /// Title of the desktop delete alert, naming the session.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String sessionListDeleteNamedTitle(String title);

  /// Line in the delete confirmation, on both shells, stating that a session with a dedicated worktree loses it. Deletion never offers a choice about this.
  ///
  /// In en, this message translates to:
  /// **'Its worktree will be deleted too. The branch is kept.'**
  String get sessionListDeleteWorktreeNotice;

  /// Line in the delete confirmation, on both shells, stating that a session started without a project loses the folder it worked in, with the files the agent wrote there, except while a fork of the session still works in that folder, which the computer then keeps. Deletion never offers a choice about this.
  ///
  /// In en, this message translates to:
  /// **'Its folder and every file in it will be deleted too, unless a fork of it still uses the folder.'**
  String get sessionListDeleteFolderNotice;

  /// No description provided for @sessionListDeleted.
  ///
  /// In en, this message translates to:
  /// **'Session deleted'**
  String get sessionListDeleted;

  /// No description provided for @sessionListDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete session?'**
  String get sessionListDeleteConfirmTitle;

  /// No description provided for @sessionListDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This will permanently remove the session and all its messages. This cannot be undone.'**
  String get sessionListDeleteConfirmMessage;

  /// No description provided for @sessionListDeleteConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get sessionListDeleteConfirmAction;

  /// No description provided for @sessionListDeleteConfirmCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sessionListDeleteConfirmCancel;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sesori'**
  String get loginSubtitle;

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
  /// **'Authentication failed'**
  String get loginAuthenticationFailedTitle;

  /// No description provided for @loginError.
  ///
  /// In en, this message translates to:
  /// **'Sign in failed. Please try again.'**
  String get loginError;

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

  /// One-line pitch on the desktop sign-in window's brand panel.
  ///
  /// In en, this message translates to:
  /// **'Watch and steer your coding sessions from your desk or your phone.'**
  String get desktopLoginTagline;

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

  /// Screen-reader label for a session an agent is actively working in; the visual signal is the twinkling sparkle
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get sessionListRunning;

  /// Leads the meta line of a launching row, before the harness name: the bridge is still creating this new session.
  ///
  /// In en, this message translates to:
  /// **'Creating…'**
  String get sessionListCreating;

  /// Alert shown when the user taps a launching row, a new session the bridge has not created yet.
  ///
  /// In en, this message translates to:
  /// **'This session is still being created. You can open it once it\'s ready.'**
  String get sessionListLaunchingAlert;

  /// Shown on a session row, in place of its last-activity time, while the bridge has scheduled an automatic continuation after a quota reset. The time is local, with the date only when it is not today.
  ///
  /// In en, this message translates to:
  /// **'Resumes {time}'**
  String sessionListResumes(String time);

  /// Screen-reader and tooltip wording for a session row whose automatic continuation is scheduled; the time includes the date.
  ///
  /// In en, this message translates to:
  /// **'Resumes at {time}'**
  String sessionListResumesAtDescription(String time);

  /// Screen-reader label for a session with unopened agent activity; the visual signal is the resting sparkle
  ///
  /// In en, this message translates to:
  /// **'New activity'**
  String get sessionListNewActivity;

  /// Label shown next to the red dot for sessions that are active but in a retry/error state
  ///
  /// In en, this message translates to:
  /// **'Running (retrying)'**
  String get sessionListRunningRetrying;

  /// Label shown next to the amber dot for sessions that are waiting for user input (question or permission)
  ///
  /// In en, this message translates to:
  /// **'Awaiting input'**
  String get sessionListAwaitingInput;

  /// Words on a session row's meta line, and the row's status for a screen reader, while this app merges the session into another one and the session writes its summary. target is the receiving session's title.
  ///
  /// In en, this message translates to:
  /// **'Merging into “{target}”…'**
  String sessionListSending(String target);

  /// Amber word leading a session row's meta line while the session waits for the user's answer or permission
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get sessionListWaiting;

  /// Grey word leading a session row's meta line when the Sesori bridge stopped during the session's last turn, until the user opens the session or sends something
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get sessionListInterrupted;

  /// Screen-reader label for the session-list mark on a session a recurring scheduled task started
  ///
  /// In en, this message translates to:
  /// **'Run of recurring task {name}'**
  String sessionListRecurringTaskRun(String name);

  /// Screen-reader label for the session-list mark on a session a scheduled task of a kind this app does not know started
  ///
  /// In en, this message translates to:
  /// **'Run of scheduled task {name}'**
  String sessionListScheduledTaskRun(String name);

  /// Session-row mark, after a repeat glyph and the name of the repeating wake-up or scheduled task that will wake the session again, and a middle dot: when it next runs. The time is local, with the date only when it is not today.
  ///
  /// In en, this message translates to:
  /// **'next {time}'**
  String sessionListArmedNext(String time);

  /// Session-row mark, after a clock glyph and the name of the one-time wake-up or scheduled task that will wake the session again, and a middle dot: when it runs. The time is local, with the date only when it is not today.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String sessionListArmedAt(String time);

  /// Screen-reader wording for the session-row mark of a session Sesori will wake again; the time includes the date.
  ///
  /// In en, this message translates to:
  /// **'Wakes again for {name} at {time}'**
  String sessionListArmedDescription(String name, String time);

  /// Quiet session-row mark, after a grey repeat glyph, on a session a scheduled task started that nothing will wake again. It names no task: the task's name usually repeats the session's title.
  ///
  /// In en, this message translates to:
  /// **'Scheduled run'**
  String get sessionListScheduledRun;

  /// Screen-reader label for the session-list mark on a session a one-time scheduled task started
  ///
  /// In en, this message translates to:
  /// **'Run of one-time task {name}'**
  String sessionListOnceTaskRun(String name);

  /// Label showing the number of active background tasks for a session
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 background task} other{{count} background tasks}}'**
  String sessionListBackgroundTasks(int count);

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

  /// No description provided for @voiceRecordingLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Recording limit reached (15 minutes)'**
  String get voiceRecordingLimitReached;

  /// No description provided for @addProject.
  ///
  /// In en, this message translates to:
  /// **'Add project'**
  String get addProject;

  /// Primary action of the add-project sheet: registers the folder the browser is currently showing as a Sesori project.
  ///
  /// In en, this message translates to:
  /// **'Add {folder}'**
  String addFolderAsProject(String folder);

  /// Secondary action of the add-project sheet: makes a new folder inside the one being browsed.
  ///
  /// In en, this message translates to:
  /// **'Create new folder'**
  String get createNewFolder;

  /// No description provided for @newFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolderTitle;

  /// No description provided for @newFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get newFolderHint;

  /// No description provided for @newFolderCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get newFolderCreate;

  /// No description provided for @newFolderExists.
  ///
  /// In en, this message translates to:
  /// **'A file or folder with that name already exists here'**
  String get newFolderExists;

  /// No description provided for @newFolderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the folder'**
  String get newFolderFailed;

  /// No description provided for @newFolderUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori Bridge on your computer to create folders from here.'**
  String get newFolderUnsupported;

  /// Add-project browser: the folder being browsed has no subfolders to list.
  ///
  /// In en, this message translates to:
  /// **'No folders here'**
  String get folderBrowserNoFolders;

  /// Second line under folderBrowserNoFolders. The browser lists folders only, so the folder may still hold files.
  ///
  /// In en, this message translates to:
  /// **'Only folders are listed, so any files in it stay hidden.'**
  String get folderBrowserNoFoldersDetail;

  /// Breadcrumb segment and shortcut button in the add-project browser that stand for the host user's home folder.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get folderPickerHome;

  /// Shortcut button that jumps to the host filesystem root in the add-project browser. Shown on hosts without drive letters.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get folderPickerRoot;

  /// Accessibility label for the up-arrow button at the start of the add-project browser's breadcrumb, which opens the parent of the folder being browsed.
  ///
  /// In en, this message translates to:
  /// **'Parent folder'**
  String get folderBrowserParentFolder;

  /// No description provided for @fetchDirectoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load directory contents'**
  String get fetchDirectoryFailed;

  /// No description provided for @fetchDirectoryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get fetchDirectoryRetry;

  /// Tag on a folder row in the add-project browser marking it as a git repository. Not necessarily hosted on GitHub — the bridge only reports that a repository is present.
  ///
  /// In en, this message translates to:
  /// **'Git'**
  String get gitRepoBadge;

  /// No description provided for @projectHidden.
  ///
  /// In en, this message translates to:
  /// **'Project hidden'**
  String get projectHidden;

  /// No description provided for @projectHideFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to hide project'**
  String get projectHideFailed;

  /// No description provided for @hideProject.
  ///
  /// In en, this message translates to:
  /// **'Hide project'**
  String get hideProject;

  /// Label on the swipe-revealed hide button of a project row. Kept short — the button is a compact pill.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @projectDiscovered.
  ///
  /// In en, this message translates to:
  /// **'Project discovered'**
  String get projectDiscovered;

  /// No description provided for @addProjectEnableGitTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Git tracking?'**
  String get addProjectEnableGitTitle;

  /// No description provided for @addProjectEnableGitBody.
  ///
  /// In en, this message translates to:
  /// **'Sesori will commit all non-ignored files to enable history and parallel sessions with dedicated worktrees.'**
  String get addProjectEnableGitBody;

  /// No description provided for @addProjectContinueWithoutGit.
  ///
  /// In en, this message translates to:
  /// **'Continue without Git'**
  String get addProjectContinueWithoutGit;

  /// No description provided for @addProjectEnableGit.
  ///
  /// In en, this message translates to:
  /// **'Enable Git'**
  String get addProjectEnableGit;

  /// No description provided for @addProjectGitSetupIncompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Project opened, Git setup incomplete'**
  String get addProjectGitSetupIncompleteTitle;

  /// No description provided for @addProjectGitSetupIncompleteBody.
  ///
  /// In en, this message translates to:
  /// **'The folder is open and ready for sessions, but Sesori could not finish Git setup. Git files may have been created. Dedicated worktrees stay unavailable until the repository has an initial commit.'**
  String get addProjectGitSetupIncompleteBody;

  /// No description provided for @addProjectGitSetupIncompleteAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'I understand'**
  String get addProjectGitSetupIncompleteAcknowledge;

  /// No description provided for @projectDiscoverFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to discover project'**
  String get projectDiscoverFailed;

  /// No description provided for @fetchDirectoryPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'The bridge can\'t access this folder. On macOS, grant Full Disk Access to the process running the bridge (the Sesori app/helper or Terminal) in System Settings → Privacy & Security → Full Disk Access, then retry.'**
  String get fetchDirectoryPermissionDenied;

  /// No description provided for @addProjectPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'The bridge can\'t access that folder. Grant the process running the bridge (the Sesori app/helper or Terminal) Full Disk Access on your Mac, then try again.'**
  String get addProjectPermissionDenied;

  /// No description provided for @filesystemAccessDegradedTitle.
  ///
  /// In en, this message translates to:
  /// **'Limited folder access'**
  String get filesystemAccessDegradedTitle;

  /// No description provided for @filesystemAccessDegradedBody.
  ///
  /// In en, this message translates to:
  /// **'The bridge can\'t read some folders. On macOS, grant Full Disk Access to the process running the bridge (the Sesori app/helper or Terminal) in System Settings → Privacy & Security.'**
  String get filesystemAccessDegradedBody;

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

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename session'**
  String get renameSessionTitle;

  /// No description provided for @renameProjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename project'**
  String get renameProjectTitle;

  /// No description provided for @renameSessionHint.
  ///
  /// In en, this message translates to:
  /// **'Session title'**
  String get renameSessionHint;

  /// No description provided for @renameProjectHint.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get renameProjectHint;

  /// No description provided for @renameSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get renameSave;

  /// No description provided for @renameSessionFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename session'**
  String get renameSessionFailed;

  /// No description provided for @renameProjectFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename project'**
  String get renameProjectFailed;

  /// No description provided for @newSessionDedicatedWorkspace.
  ///
  /// In en, this message translates to:
  /// **'New worktree'**
  String get newSessionDedicatedWorkspace;

  /// The worktree chip when the session will work in the project's own checkout instead.
  ///
  /// In en, this message translates to:
  /// **'Current checkout'**
  String get newSessionCurrentCheckout;

  /// No description provided for @newSessionPluginChooserLabel.
  ///
  /// In en, this message translates to:
  /// **'Coding tool'**
  String get newSessionPluginChooserLabel;

  /// No description provided for @newSessionPluginDegraded.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get newSessionPluginDegraded;

  /// No description provided for @newSessionPluginUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get newSessionPluginUnavailable;

  /// No description provided for @newSessionPluginFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get newSessionPluginFailed;

  /// A failed harness's row in the new-session harness menu, followed by the reason its plugin gave.
  ///
  /// In en, this message translates to:
  /// **'Failed · {reason}'**
  String newSessionPluginFailedWithReason(String reason);

  /// No description provided for @newSessionHarnessSettings.
  ///
  /// In en, this message translates to:
  /// **'Harness settings'**
  String get newSessionHarnessSettings;

  /// No description provided for @newSessionNoHarnessTitle.
  ///
  /// In en, this message translates to:
  /// **'No coding harness installed'**
  String get newSessionNoHarnessTitle;

  /// No description provided for @newSessionNoHarnessDescription.
  ///
  /// In en, this message translates to:
  /// **'The connected bridge has no coding harness it can run. Install one from Harness settings.'**
  String get newSessionNoHarnessDescription;

  /// No description provided for @newSessionOptionsLoadingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loading session options'**
  String get newSessionOptionsLoadingSemantics;

  /// No description provided for @newSessionOptionsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry loading models'**
  String get newSessionOptionsRetry;

  /// No description provided for @newSessionOptionsLoad.
  ///
  /// In en, this message translates to:
  /// **'Load models'**
  String get newSessionOptionsLoad;

  /// Warning title shown when the selected coding harness has no authenticated provider/model available for this project.
  ///
  /// In en, this message translates to:
  /// **'{plugin} login required'**
  String newSessionAuthenticationRequiredTitle(String plugin);

  /// No description provided for @newSessionProjectUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t verify whether this project supports worktrees. Try again before creating the session.'**
  String get newSessionProjectUnavailable;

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
  /// **'{harnessName} has not been checked yet.'**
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

  /// No description provided for @sessionListArchiveConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get sessionListArchiveConfirmAction;

  /// No description provided for @sessionListForceDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Force delete?'**
  String get sessionListForceDeleteTitle;

  /// No description provided for @sessionListForceMessage.
  ///
  /// In en, this message translates to:
  /// **'The following issues were found:'**
  String get sessionListForceMessage;

  /// No description provided for @sessionListCleanupIssueUnstagedChanges.
  ///
  /// In en, this message translates to:
  /// **'Worktree has unstaged changes'**
  String get sessionListCleanupIssueUnstagedChanges;

  /// No description provided for @sessionListCleanupIssueSharedWorktree.
  ///
  /// In en, this message translates to:
  /// **'Another active session uses this worktree'**
  String get sessionListCleanupIssueSharedWorktree;

  /// No description provided for @sessionListCleanupIssueCommitsOnNoBranch.
  ///
  /// In en, this message translates to:
  /// **'Commits on no branch would be lost'**
  String get sessionListCleanupIssueCommitsOnNoBranch;

  /// No description provided for @sessionListCleanupIssueBranchMismatch.
  ///
  /// In en, this message translates to:
  /// **'Worktree is on branch \'{actual}\' instead of expected \'{expected}\''**
  String sessionListCleanupIssueBranchMismatch(String actual, String expected);

  /// No description provided for @sessionListDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete session'**
  String get sessionListDeleteFailed;

  /// No description provided for @sessionListArchiveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to archive session'**
  String get sessionListArchiveFailed;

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

  /// Sidebar line while the bridge is offline, in place of the session list
  ///
  /// In en, this message translates to:
  /// **'Sessions will return when the bridge is back.'**
  String get desktopSidebarOfflineHint;

  /// Heads the desktop sidebar's empty list, beside Refresh, when no project has been added.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get desktopSidebarNoProjects;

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
  /// **'What counts as matching depends on the harness, and Sesori can\'t show its exact rule. You can change it in the harness\'s own settings.'**
  String get diffPermissionAlwaysHint;

  /// Under a desktop permission request's actions, when the harness asking is known. {harness} is its display name.
  ///
  /// In en, this message translates to:
  /// **'What counts as matching depends on {harness}, and Sesori can\'t show its exact rule. You can change it in {harness}\'s settings.'**
  String diffPermissionAlwaysHintNamed(String harness);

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

  /// No description provided for @newSessionLaunchingInBackground.
  ///
  /// In en, this message translates to:
  /// **'Your new session will appear in the list once it\'s launched'**
  String get newSessionLaunchingInBackground;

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

  /// Reason after 'Compaction failed' when the user or the coding agent stopped the compaction, e.g. 'Compaction failed · stopped'. Lowercase because it follows a separator.
  ///
  /// In en, this message translates to:
  /// **'stopped'**
  String get sessionDetailCompactionCancelled;

  /// Quiet line that ends an agent turn the user stopped with the Stop button. Not an error.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get sessionDetailTurnStopped;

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

  /// Button under the 'Interrupted' line of a turn the Sesori bridge cut off. Sends the agent a prompt asking it to continue where it left off.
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
  /// **'This turn already continued.'**
  String get sessionDetailContinueAlreadyContinued;

  /// Reason after 'Compaction failed' when the agent's turn ended, or the agent exited, before the compaction finished, e.g. 'Compaction failed · the turn ended first'. Lowercase because it follows a separator.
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

  /// Explains why a message sent mid-turn cannot be edited, in a session that can fork, where the explanation also offers Fork from here.
  ///
  /// In en, this message translates to:
  /// **'It was sent while the agent was working, so it joined that turn. Edit the message that started the turn instead, or fork from here to send it again in a new session.'**
  String get sessionDetailEditMidTurnForkBody;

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

  /// Line of the edit banner counting the edited message's attachments the computer could no longer provide.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attachment couldn\'t be brought back} other{{count} attachments couldn\'t be brought back}}'**
  String sessionDetailEditBannerLeftOut(int count);

  /// Transcript message menu entry that starts a new session holding the conversation up to this message. On the user's own message the fork starts just before it, with the message waiting in the new session's composer.
  ///
  /// In en, this message translates to:
  /// **'Fork from here'**
  String get sessionDetailForkFromHere;

  /// Session menu entry that starts a new session holding this session's conversation through its latest finished reply.
  ///
  /// In en, this message translates to:
  /// **'Fork'**
  String get sessionListFork;

  /// Alert shown while the computer makes a fork, when it takes longer than a moment.
  ///
  /// In en, this message translates to:
  /// **'Forking…'**
  String get sessionForkForking;

  /// Alert shown when Fork in the session menu found no finished reply to keep.
  ///
  /// In en, this message translates to:
  /// **'Nothing to fork yet'**
  String get sessionForkNothingToFork;

  /// Line under the Nothing to fork yet alert.
  ///
  /// In en, this message translates to:
  /// **'The session hasn\'t finished a reply yet.'**
  String get sessionForkNothingToForkBody;

  /// Alert title shown when the computer refused a fork. Its line is the computer's reason, or the generic line.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t fork this session'**
  String get sessionForkRefused;

  /// Line of the refused-fork alert when the computer gave no reason.
  ///
  /// In en, this message translates to:
  /// **'The session didn\'t accept the fork. Nothing changed.'**
  String get sessionForkRefusedBody;

  /// Alert shown when the computer's answer to a fork never arrived, so the fork may exist.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm the fork. Check your session list before trying again.'**
  String get sessionForkFailed;

  /// Title of the prompt shown when an archived session's worktree was removed and nothing kept where it stood, before forking it.
  ///
  /// In en, this message translates to:
  /// **'This session\'s worktree is gone'**
  String get sessionForkWorktreeMissingTitle;

  /// Body of the prompt shown before forking an archived session whose worktree is gone.
  ///
  /// In en, this message translates to:
  /// **'Its earlier work can\'t be restored. The fork can start in a new worktree from where this session began.'**
  String get sessionForkWorktreeMissingBody;

  /// Button of the missing-worktree prompt that forks the session into a new worktree from where it began.
  ///
  /// In en, this message translates to:
  /// **'Create new worktree'**
  String get sessionForkWorktreeMissingCreate;

  /// Button of the missing-worktree prompt that leaves the session unforked.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sessionForkCancel;

  /// Confirmation shown after Copy in a transcript message's menu copied the message, or the text selected in it.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get sessionDetailMessageCopied;

  /// Label of the phone and tablet sidebar footer button that hides the sidebar beside the open page.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get sessionSidebarCollapse;

  /// Label of the toolbar button that brings the collapsed phone and tablet sidebar back.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get sessionSidebarExpand;

  /// Headline line of the onboarding 'Why is this needed?' sheet, explaining that the AI model runs on the developer's own machine.
  ///
  /// In en, this message translates to:
  /// **'Your LLM of choice runs on your computer.'**
  String get projectsOnboardingWhyLede;

  /// Supporting line under the 'Why is this needed?' headline, explaining the Bridge's role.
  ///
  /// In en, this message translates to:
  /// **'The Bridge securely connects it to Sesori on your phone. It comes with Sesori Desktop, or you can install it from the terminal.'**
  String get projectsOnboardingWhyBody;

  /// Title of the 'secure access' reassurance row in the 'Why is this needed?' sheet.
  ///
  /// In en, this message translates to:
  /// **'Secure access'**
  String get projectsOnboardingWhySecureTitle;

  /// Subtitle of the 'secure access' reassurance row.
  ///
  /// In en, this message translates to:
  /// **'Your sessions are end-to-end encrypted.'**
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
  /// **'Know when a session needs you.'**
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

  /// DRAFT copy pending final wording. Answer to the 'connect directly' FAQ question.
  ///
  /// In en, this message translates to:
  /// **'Your AI assistant runs on your computer, not our servers. The Bridge is the secure link that lets your phone reach it from anywhere.'**
  String get projectsOnboardingWhyFaqDirectAnswer;

  /// FAQ question about whether the developer's computer must stay powered on.
  ///
  /// In en, this message translates to:
  /// **'Does my PC stay on?'**
  String get projectsOnboardingWhyFaqPcOnQuestion;

  /// DRAFT copy pending final wording. Answer to the 'does my PC stay on' FAQ question.
  ///
  /// In en, this message translates to:
  /// **'Your computer needs to be on and running Sesori for live sessions. You can start or stop it whenever you like.'**
  String get projectsOnboardingWhyFaqPcOnAnswer;

  /// FAQ question about whether Sesori can read the developer's session data.
  ///
  /// In en, this message translates to:
  /// **'Can Sesori read my sessions?'**
  String get projectsOnboardingWhyFaqReadQuestion;

  /// DRAFT copy pending final wording. Answer to the 'can Sesori read my sessions' FAQ question.
  ///
  /// In en, this message translates to:
  /// **'No. Everything between your phone and computer is end-to-end encrypted — the relay only passes along sealed data it can\'t read.'**
  String get projectsOnboardingWhyFaqReadAnswer;

  /// Ordinary title of the row above a list while a catalog scan is in flight, including the number of terminal harnesses.
  ///
  /// In en, this message translates to:
  /// **'Scanning · {finished} of {total} finished'**
  String catalogScanRunningTitle(int finished, int total);

  /// Supporting line before one pending harness reports catalog progress.
  ///
  /// In en, this message translates to:
  /// **'Preparing {harness} scan…'**
  String catalogScanPreparingOneDetail(String harness);

  /// Supporting line while a fresh management snapshot authoritatively reports the named harness as starting.
  ///
  /// In en, this message translates to:
  /// **'Starting {harness}…'**
  String catalogScanStartingDetail(String harness);

  /// Supporting line while the named harness is enumerating but has not found a session yet.
  ///
  /// In en, this message translates to:
  /// **'Reading {harness} sessions…'**
  String catalogScanReadingDetail(String harness);

  /// Supporting line while the named harness enumerates sessions.
  ///
  /// In en, this message translates to:
  /// **'{harness} — {sessions, plural, =1{1 session found} other{{sessions} sessions found}}'**
  String catalogScanReadingCountDetail(String harness, int sessions);

  /// Supporting line while the named harness commits its catalog snapshot.
  ///
  /// In en, this message translates to:
  /// **'Saving {harness} scan results…'**
  String catalogScanSavingDetail(String harness);

  /// Title after one harness has remained authoritatively in startup for three seconds, including the number of terminal harnesses.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {harness} · {finished} of {total} finished'**
  String catalogScanWaitingTitle(String harness, int finished, int total);

  /// Wrapped explanation after one harness has remained authoritatively in startup for three seconds.
  ///
  /// In en, this message translates to:
  /// **'{harness} must finish starting before scanning can continue. You can keep browsing.'**
  String catalogScanWaitingDetail(String harness);

  /// Title of the scan row once every harness finished scanning successfully.
  ///
  /// In en, this message translates to:
  /// **'Scan complete'**
  String get catalogScanCompleteTitle;

  /// Whole result line of a finished scan that turned up neither a new session nor a new project. A standalone sentence, unlike the count clauses, which are noun phrases meant to be joined.
  ///
  /// In en, this message translates to:
  /// **'No new sessions'**
  String get catalogScanNothingNew;

  /// Sessions clause of a finished scan's result, counting only sessions the scan had not imported before. Never rendered for a count of zero; that clause is dropped so the line reads as a noun phrase either way.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new session} other{{count} new sessions}}'**
  String catalogScanNewSessionCount(int count);

  /// Projects clause of a finished scan's result, counting only projects the scan had not imported before.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new project} other{{count} new projects}}'**
  String catalogScanNewProjectCount(int count);

  /// Sessions clause used when a harness did not report what was new, so the row can only name the totals it published.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String catalogScanSessionCount(int count);

  /// Projects clause used when a harness did not report what was new, so the row can only name the totals it published.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 project} other{{count} projects}}'**
  String catalogScanProjectCount(int count);

  /// Joins the sessions and projects clauses of a finished scan's result into one line.
  ///
  /// In en, this message translates to:
  /// **'{sessions} in {projects}'**
  String catalogScanCountsJoined(String sessions, String projects);

  /// Title of the scan row when some harnesses scanned successfully and others did not.
  ///
  /// In en, this message translates to:
  /// **'Scanning finished'**
  String get catalogScanPartlyFailedTitle;

  /// Supporting line on a partly failed scan row. Both harnesses counts are at least one, so the total is always plural.
  ///
  /// In en, this message translates to:
  /// **'{failed} of {total} harnesses could not be scanned'**
  String catalogScanPartlyFailedDetail(int failed, int total);

  /// Title of the scan row when no harness could be scanned.
  ///
  /// In en, this message translates to:
  /// **'Scan failed'**
  String get catalogScanFailedTitle;

  /// Supporting line on a failed scan row. The bridge's own error text is never shown here, so the row points at the log that has it.
  ///
  /// In en, this message translates to:
  /// **'Check bridge logs'**
  String get catalogScanFailedDetail;

  /// Alert title when a refresh's import failed for one or more harnesses. harnesses lists the failed harnesses' names.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Couldn\'t import from {harnesses}} other{Couldn\'t import from {count} harnesses: {harnesses}}}'**
  String catalogScanImportFailedAlert(int count, String harnesses);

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

  /// No description provided for @harnessesActivityLabel.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get harnessesActivityLabel;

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

  /// No description provided for @harnessesStartInstallation.
  ///
  /// In en, this message translates to:
  /// **'Start installation'**
  String get harnessesStartInstallation;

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

  /// No description provided for @harnessesStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get harnessesStatusIdle;

  /// No description provided for @harnessesStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get harnessesStatusRunning;

  /// Title of the Archived page, and of the rows that open it: the phone's Settings row, the desktop sidebar's row and its command palette entry.
  ///
  /// In en, this message translates to:
  /// **'Archived sessions'**
  String get archivedSessionsTitle;

  /// No description provided for @archivedSessionsClose.
  ///
  /// In en, this message translates to:
  /// **'Close archived sessions'**
  String get archivedSessionsClose;

  /// Retry row of a session list across projects, when its sessions failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load sessions'**
  String get allSessionsFailed;

  /// The home's title and the desktop sidebar's project filter while the list shows every project's sessions, and the button pinned below the project filter's list that clears the filter; checked while it already does.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get projectPickerAllProjects;

  /// Name of the project that holds sessions started without a project folder: the button pinned below the project pickers' lists, the new-session project chip, and the home's title while filtered to it.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get projectPickerNoProject;

  /// The new-session project pill while no project is chosen yet.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get projectPickerChooseProject;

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

  /// Spoken label and tooltip of the session header's pull-request button, shown while the session watches pull requests. Tapping it lists them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pull request} other{{count} pull requests}}'**
  String sessionPullRequestWatchesButton(int count);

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

  /// Title of the list of pull requests that agents on this computer watch, and of its home button and desktop sidebar row.
  ///
  /// In en, this message translates to:
  /// **'Pull requests'**
  String get pullRequestWatchesTitle;

  /// Screen-reader label of the home pull-request button while some watched pull requests wait for the user to merge them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Pull requests, 1 to merge} other{Pull requests, {count} to merge}}'**
  String pullRequestWatchesButtonToMerge(int count);

  /// Spoken and tooltip status of the desktop sidebar's Pull requests row while some watched pull requests wait for the user to merge them.
  ///
  /// In en, this message translates to:
  /// **'{count} to merge'**
  String pullRequestWatchesToMergeStatus(int count);

  /// Accessibility label of the desktop Pull requests page's close button.
  ///
  /// In en, this message translates to:
  /// **'Close Pull requests'**
  String get pullRequestWatchesClose;

  /// No description provided for @pullRequestWatchesGroupWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get pullRequestWatchesGroupWaiting;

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

  /// Quiet mark on a watched pull request the agent is on, which the bridge merges once it is ready.
  ///
  /// In en, this message translates to:
  /// **'Auto-merge'**
  String get pullRequestWatchAutoMergeMark;

  /// Quiet mark on a merged pull request that the bridge's auto-merge merged, not someone by hand.
  ///
  /// In en, this message translates to:
  /// **'Auto-merged'**
  String get pullRequestWatchAutoMergedMark;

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

  /// Row in a watched pull request's detail card that opens the session watching it; the session title is under it.
  ///
  /// In en, this message translates to:
  /// **'Go to session'**
  String get pullRequestWatchGoToSession;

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

  /// No description provided for @pullRequestWatchesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pull requests are watched on this computer. Ask an agent to watch one.'**
  String get pullRequestWatchesEmpty;

  /// No description provided for @pullRequestWatchesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the pull requests.'**
  String get pullRequestWatchesLoadFailed;

  /// No description provided for @pullRequestWatchesRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get pullRequestWatchesRetry;

  /// No description provided for @pullRequestWatchesUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Update Sesori on this computer to see its pull requests.'**
  String get pullRequestWatchesUnsupported;

  /// Screen-reader wording for the session-row mark of a session whose agent watches pull requests: the most urgent one, its status, and how many more.
  ///
  /// In en, this message translates to:
  /// **'{others, plural, =0{Watching pull request {number}, {status}} =1{Watching pull request {number}, {status}, and 1 more} other{Watching pull request {number}, {status}, and {others} more}}'**
  String sessionListWatchingPullRequests(int others, String number, String status);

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

  /// Title of the Scheduled page, which lists the computer's scheduled tasks.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduledTasksTitle;

  /// Accessibility label of the desktop Scheduled page's close button.
  ///
  /// In en, this message translates to:
  /// **'Close Scheduled'**
  String get scheduledTasksClose;

  /// Scheduled page heading over the tasks that run on repeat.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get scheduledTasksRecurringHeading;

  /// Scheduled page heading over the tasks that run one time.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get scheduledTasksOnceHeading;

  /// Scheduled page text when the computer has no tasks.
  ///
  /// In en, this message translates to:
  /// **'No scheduled tasks on this computer yet.'**
  String get scheduledTasksEmpty;

  /// Scheduled page and task page row when the tasks failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load scheduled tasks'**
  String get scheduledTasksLoadFailed;

  /// Button that reloads the scheduled tasks after a failure.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get scheduledTasksRetry;

  /// Scheduled page row when the computer's bridge predates scheduled tasks; a tap opens the update steps.
  ///
  /// In en, this message translates to:
  /// **'Update this computer to schedule tasks'**
  String get scheduledTasksBridgeOutdated;

  /// Alert after a task's on/off switch went back because the computer did not take the change.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t change “{name}”. Try again.'**
  String scheduledTasksToggleFailed(String name);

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

  /// Subtitle or next-run value of a paused task.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get scheduledTaskPaused;

  /// Day of a task time that falls today in the task's zone.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get scheduledTaskToday;

  /// Day of a task time that falls tomorrow in the task's zone.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get scheduledTaskTomorrow;

  /// Day of a task time that fell yesterday in the task's zone.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get scheduledTaskYesterday;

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

  /// Task page row label for the task's schedule.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get scheduledTaskWhen;

  /// Task page row label for when the task runs next.
  ///
  /// In en, this message translates to:
  /// **'Next run'**
  String get scheduledTaskNextRun;

  /// Task page row label above the shell command each run runs before its prompt; the command itself is shown below.
  ///
  /// In en, this message translates to:
  /// **'Runs first'**
  String get scheduledTaskCommand;

  /// Task page next-run value when nothing is left to run.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get scheduledTaskNoNextRun;

  /// Task page action that starts a run now without moving the schedule.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get scheduledTaskRunNow;

  /// Alert after Run now started a run.
  ///
  /// In en, this message translates to:
  /// **'Run started'**
  String get scheduledTaskRunStarted;

  /// Alert after Run now was tapped again while the computer is still starting the run from the previous tap.
  ///
  /// In en, this message translates to:
  /// **'Already starting the run…'**
  String get scheduledTaskRunNowPending;

  /// Alert after Run now failed for an unexpected reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start the run. Try again.'**
  String get scheduledTaskRunNowFailed;

  /// Alert after Run now was refused because the previous run has not finished.
  ///
  /// In en, this message translates to:
  /// **'The previous run is still going. Try again once it finishes.'**
  String get scheduledTaskPreviousRunActive;

  /// Alert after Run now was refused because the computer's bridge does not support this task's settings.
  ///
  /// In en, this message translates to:
  /// **'This computer can’t run this task yet.'**
  String get scheduledTaskRunNowUnsupported;

  /// Task page action that stops the task from running on its schedule.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get scheduledTaskPause;

  /// Task page action that puts a paused task back on its schedule.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get scheduledTaskResume;

  /// Alert after pausing a task failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t pause the task. Try again.'**
  String get scheduledTaskPauseFailed;

  /// Alert after resuming a task failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t resume the task. Try again.'**
  String get scheduledTaskResumeFailed;

  /// Task page action that renames the task.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get scheduledTaskRename;

  /// Title of the sheet that renames a task.
  ///
  /// In en, this message translates to:
  /// **'Rename task'**
  String get scheduledTaskRenameTitle;

  /// Hint of the rename sheet's field.
  ///
  /// In en, this message translates to:
  /// **'Task name'**
  String get scheduledTaskRenameHint;

  /// Alert after renaming a task failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t rename the task'**
  String get scheduledTaskRenameFailed;

  /// Task page action that deletes the task.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get scheduledTaskDelete;

  /// Title of the confirmation before deleting a task.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String scheduledTaskDeleteTitle(String name);

  /// Body of the confirmation before deleting a task.
  ///
  /// In en, this message translates to:
  /// **'It won’t run again. Sessions it already started stay.'**
  String get scheduledTaskDeleteMessage;

  /// Button that keeps the task.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get scheduledTaskDeleteCancel;

  /// Destructive button that deletes the task.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get scheduledTaskDeleteConfirm;

  /// Alert after deleting a task failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete the task. Try again.'**
  String get scheduledTaskDeleteFailed;

  /// Task page note on a task with parts from a newer app, which can still be run, paused and deleted.
  ///
  /// In en, this message translates to:
  /// **'This task uses settings this app doesn’t know. Edit it on a newer app.'**
  String get scheduledTaskReadOnly;

  /// Task page text after the task was deleted or, for a one-off task, ran.
  ///
  /// In en, this message translates to:
  /// **'This task is no longer scheduled.'**
  String get scheduledTaskGone;

  /// Task page heading over the run history.
  ///
  /// In en, this message translates to:
  /// **'Runs'**
  String get scheduledTaskRunsHeading;

  /// Task page text when the task has never run.
  ///
  /// In en, this message translates to:
  /// **'No runs yet'**
  String get scheduledTaskNoRuns;

  /// Run history outcome: the run started.
  ///
  /// In en, this message translates to:
  /// **'Ran'**
  String get scheduledTaskRunRan;

  /// Run history outcome: the run started after its time, such as when the computer was off.
  ///
  /// In en, this message translates to:
  /// **'Ran late'**
  String get scheduledTaskRunRanLate;

  /// Run history outcome: the run did not start because the previous one had not finished.
  ///
  /// In en, this message translates to:
  /// **'Skipped: the previous run was still going'**
  String get scheduledTaskRunSkipped;

  /// Run history outcome: the computer was off or asleep and the task waited for its next time.
  ///
  /// In en, this message translates to:
  /// **'Missed: the computer was off'**
  String get scheduledTaskRunMissed;

  /// Run history outcome, and Run now's alert, when the run could not start.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start: {reason}'**
  String scheduledTaskRunFailed(String reason);

  /// Run history outcome from a newer computer.
  ///
  /// In en, this message translates to:
  /// **'Updated app needed to show this run'**
  String get scheduledTaskRunUnknown;

  /// Reason a run could not start: its project no longer exists.
  ///
  /// In en, this message translates to:
  /// **'the project is gone'**
  String get scheduledTaskFailureProjectMissing;

  /// Reason a run could not start: its harness is not available on the computer.
  ///
  /// In en, this message translates to:
  /// **'the harness isn’t available'**
  String get scheduledTaskFailureHarnessUnavailable;

  /// Reason a run could not start: its model is no longer offered. A run never swaps in another model.
  ///
  /// In en, this message translates to:
  /// **'its model isn’t offered anymore'**
  String get scheduledTaskFailureModelUnavailable;

  /// Reason a run could not start: starting the session failed.
  ///
  /// In en, this message translates to:
  /// **'the session didn’t start'**
  String get scheduledTaskFailureStartFailed;

  /// Reason a run could not start, from a newer computer.
  ///
  /// In en, this message translates to:
  /// **'an unknown reason'**
  String get scheduledTaskFailureUnknown;

  /// Title of the sheet a failed run row opens on the task page.
  ///
  /// In en, this message translates to:
  /// **'Why this run couldn’t start'**
  String get scheduledTaskRunFailureTitle;

  /// Failed run details: the task's project or its folder was missing. For a run that recorded no project folder.
  ///
  /// In en, this message translates to:
  /// **'This task’s project folder wasn’t found on the computer.'**
  String get scheduledTaskRunFailureProject;

  /// Failed run details: the task's harness was not available. For a run that recorded no harness.
  ///
  /// In en, this message translates to:
  /// **'This task’s harness wasn’t available on the computer.'**
  String get scheduledTaskRunFailureHarness;

  /// Failed run details: the task's model was no longer offered. For a run that recorded no model. A run never swaps in another model.
  ///
  /// In en, this message translates to:
  /// **'The harness didn’t offer this task’s model anymore.'**
  String get scheduledTaskRunFailureModel;

  /// Failed run details: the folder of the project that run tried to use was missing.
  ///
  /// In en, this message translates to:
  /// **'The folder {path} wasn’t found on the computer.'**
  String scheduledTaskRunFailureProjectAt(String path);

  /// Failed run details: the harness that run tried to use was not available.
  ///
  /// In en, this message translates to:
  /// **'{harness} wasn’t available on the computer.'**
  String scheduledTaskRunFailureHarnessNamed(String harness);

  /// Failed run details: the model that run tried to use was no longer offered. A run never swaps in another model.
  ///
  /// In en, this message translates to:
  /// **'{harness} didn’t offer {model} anymore.'**
  String scheduledTaskRunFailureModelNamed(String harness, String model);

  /// Failed run details: starting the run's session failed.
  ///
  /// In en, this message translates to:
  /// **'The computer couldn’t start the session. Sesori Bridge’s log on that computer has the error.'**
  String get scheduledTaskRunFailureStart;

  /// Failed run details: a reason from a newer computer.
  ///
  /// In en, this message translates to:
  /// **'The computer gave a reason this app doesn’t know. Update the app to see it.'**
  String get scheduledTaskRunFailureUnknown;

  /// Failed run details: what to do when the project folder was missing.
  ///
  /// In en, this message translates to:
  /// **'Put the folder back, or pick another project in the task editor.'**
  String get scheduledTaskRunFailureNextProject;

  /// Failed run details: what to do when the harness was not available.
  ///
  /// In en, this message translates to:
  /// **'Check it in harness settings, or pick another harness in the task editor.'**
  String get scheduledTaskRunFailureNextHarness;

  /// Failed run details: what to do when the model is no longer offered.
  ///
  /// In en, this message translates to:
  /// **'Pick another model in the task editor.'**
  String get scheduledTaskRunFailureNextModel;

  /// Failed run details: what to do when the session did not start.
  ///
  /// In en, this message translates to:
  /// **'Run now tries again.'**
  String get scheduledTaskRunFailureNextStart;

  /// Closes the failed run details sheet.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get scheduledTaskRunFailureClose;

  /// Alert when tapping a run whose session was deleted.
  ///
  /// In en, this message translates to:
  /// **'This run’s session was deleted.'**
  String get scheduledTaskRunSessionDeleted;

  /// Title of the screen that sets up a new scheduled task, and the Scheduled page's add button label.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get scheduledTaskNew;

  /// Title of the screen that edits a scheduled task.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get scheduledTaskEditTitle;

  /// Task page action that opens the task in the editor.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get scheduledTaskEdit;

  /// The task editor's submit button.
  ///
  /// In en, this message translates to:
  /// **'Save task'**
  String get scheduledTaskSave;

  /// Task editor row label for how each run starts and handles approvals.
  ///
  /// In en, this message translates to:
  /// **'Each run'**
  String get scheduledTaskEachRun;

  /// When sheet preset: the task runs one time.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get scheduledTaskRepeatOnce;

  /// When sheet preset: the task runs every day.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get scheduledTaskRepeatDaily;

  /// When sheet preset: the task runs Monday to Friday.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get scheduledTaskRepeatWeekdays;

  /// When sheet preset: the task runs on chosen days of the week.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get scheduledTaskRepeatWeekly;

  /// When sheet preset: the task runs every few hours.
  ///
  /// In en, this message translates to:
  /// **'Every few hours'**
  String get scheduledTaskRepeatEveryHours;

  /// When sheet field for the time of day a task runs.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get scheduledTaskTime;

  /// When sheet field for a one-off task's date and time.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get scheduledTaskDateAndTime;

  /// When sheet field for when an every-few-hours task first runs.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get scheduledTaskStarting;

  /// Accessibility label of the button that shortens the every-few-hours interval.
  ///
  /// In en, this message translates to:
  /// **'Fewer hours'**
  String get scheduledTaskFewerHours;

  /// Accessibility label of the button that lengthens the every-few-hours interval.
  ///
  /// In en, this message translates to:
  /// **'More hours'**
  String get scheduledTaskMoreHours;

  /// When sheet heading for what happens to a run missed while the computer was off.
  ///
  /// In en, this message translates to:
  /// **'If the computer was off'**
  String get scheduledTaskMissedHeading;

  /// Missed-run choice: run once as soon as the computer is back.
  ///
  /// In en, this message translates to:
  /// **'Run when it’s back'**
  String get scheduledTaskRunWhenBack;

  /// Missed-run choice: skip the missed run.
  ///
  /// In en, this message translates to:
  /// **'Wait for the next time'**
  String get scheduledTaskWaitForNext;

  /// Each run choice: every run starts its own session.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get scheduledTaskStartsNewSession;

  /// Each run choice: every run continues the session the first run started.
  ///
  /// In en, this message translates to:
  /// **'Continue in the same session'**
  String get scheduledTaskContinuesSession;

  /// Each run sheet switch, under Continue in the same session: compact the session between runs.
  ///
  /// In en, this message translates to:
  /// **'Auto-compact'**
  String get scheduledTaskAutoCompact;

  /// Subtitle under the Auto-compact switch explaining what it does.
  ///
  /// In en, this message translates to:
  /// **'Compacts the session before its prompt cache goes cold, so the next run starts small.'**
  String get scheduledTaskAutoCompactDetail;

  /// Notice shown when the user taps the Auto-compact switch, which stays off because the task's harness cannot compact a session when asked.
  ///
  /// In en, this message translates to:
  /// **'{harness} can\'t compact on request'**
  String scheduledTaskAutoCompactUnsupported(String harness);

  /// Each run sheet heading for how a run answers permission requests.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get scheduledTaskApprovalsHeading;

  /// Approval choice: a run waits for the user to answer each request.
  ///
  /// In en, this message translates to:
  /// **'Ask me'**
  String get scheduledTaskApprovalsAsk;

  /// Approval choice: a run approves every request on its own.
  ///
  /// In en, this message translates to:
  /// **'Approve everything'**
  String get scheduledTaskApprovalsAll;

  /// Shown in the task editor while the computer saves the task.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get scheduledTaskSaving;

  /// Shown in the task editor when saving failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the task. Try again.'**
  String get scheduledTaskSaveFailed;

  /// When line error: a one-off task's time is already past.
  ///
  /// In en, this message translates to:
  /// **'Pick a time that hasn’t passed'**
  String get scheduledTaskOnceInPast;

  /// When line error: a weekly task has no days.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one day'**
  String get scheduledTaskNoDays;

  /// When line error: the computer refused the schedule or its time zone.
  ///
  /// In en, this message translates to:
  /// **'This computer can’t use this schedule'**
  String get scheduledTaskInvalidSchedule;

  /// Task editor error: the prompt is empty.
  ///
  /// In en, this message translates to:
  /// **'Write what the task should do'**
  String get scheduledTaskEmptyPrompt;

  /// Task editor error: the computer no longer has the chosen project.
  ///
  /// In en, this message translates to:
  /// **'This project isn’t on the computer anymore'**
  String get scheduledTaskUnknownProject;

  /// Task editor error: the computer does not offer the chosen harness.
  ///
  /// In en, this message translates to:
  /// **'This harness isn’t available on the computer'**
  String get scheduledTaskUnknownHarness;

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

  /// Menu item on an agent's question page that closes it without answering and tells the agent so.
  ///
  /// In en, this message translates to:
  /// **'Dismiss page'**
  String get questionPageDismiss;

  /// Title of the confirmation shown when the user taps Dismiss page on a question page where they have already picked or written something. Dismissing tells the agent the page was closed and discards those picks.
  ///
  /// In en, this message translates to:
  /// **'Dismiss without sending your answers?'**
  String get questionPageDismissConfirmTitle;

  /// Destructive button of the dismiss confirmation on a question page. It closes the page without answering and tells the agent so.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get questionPageDismissConfirmAction;

  /// Button of the dismiss confirmation on a question page that keeps the page open with everything the user entered.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get questionPageDismissConfirmCancel;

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
  /// **'{count, plural, =1{The agent sees it as \"no answer\" and may ask again.} other{The agent sees them as \"no answer\" and may ask again.}}'**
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

  /// No description provided for @questionPageAnsweredElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Answered on another device'**
  String get questionPageAnsweredElsewhere;

  /// No description provided for @questionPageDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get questionPageDismissed;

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

  /// No description provided for @questionPageDismissFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t dismiss the page. Try again.'**
  String get questionPageDismissFailed;

  /// No description provided for @questionPageUnknownResult.
  ///
  /// In en, this message translates to:
  /// **'Sesori didn\'t understand the reply. Update the app and try again.'**
  String get questionPageUnknownResult;

  /// No description provided for @questionPageChanged.
  ///
  /// In en, this message translates to:
  /// **'Sesori updated this page while you had it open. Your answers are kept; check them and send again.'**
  String get questionPageChanged;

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

  /// No description provided for @sesoriTabQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get sesoriTabQuestions;

  /// No description provided for @sesoriTabTodos.
  ///
  /// In en, this message translates to:
  /// **'To-dos'**
  String get sesoriTabTodos;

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

  /// State of an agent, or of Sesori, that is not working.
  ///
  /// In en, this message translates to:
  /// **'idle'**
  String get sesoriAgentIdle;

  /// State of an agent, or of Sesori, in the middle of a turn.
  ///
  /// In en, this message translates to:
  /// **'working'**
  String get sesoriAgentWorking;

  /// How many sub-tasks a working agent runs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sub-task} other{{count} sub-tasks}}'**
  String sesoriAgentSubTasks(int count);

  /// State of a paused agent with the reason the bridge gave.
  ///
  /// In en, this message translates to:
  /// **'paused · {reason}'**
  String sesoriAgentPaused(String reason);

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

  /// Agent page tab: what the agent and Sesori said to each other.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get sesoriAgentTabMessages;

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
  /// **'Sesori may have retired it.'**
  String get sesoriAgentMissingBody;

  /// Line at the top of an agent page's Messages tab, saying what the tab holds.
  ///
  /// In en, this message translates to:
  /// **'What Sesori and {name} said to each other'**
  String sesoriAgentMessagesSubtitle(String name);

  /// Messages tab with no messages.
  ///
  /// In en, this message translates to:
  /// **'{name} and Sesori haven\'t talked yet.'**
  String sesoriAgentMessagesEmpty(String name);

  /// Note under a message that waits for its recipient, such as a paused agent.
  ///
  /// In en, this message translates to:
  /// **'Not delivered yet'**
  String get sesoriAgentMessageWaiting;

  /// Agent page button that starts a question to Sesori about the agent in Sesori's chat.
  ///
  /// In en, this message translates to:
  /// **'Ask Sesori about {name}'**
  String sesoriAskAbout(String name);

  /// What the Ask Sesori button adds to Sesori's composer; the user finishes and sends it. Keep the trailing space.
  ///
  /// In en, this message translates to:
  /// **'About {name}: '**
  String sesoriAskAboutDraft(String name);

  /// Heading over an agent's open work items.
  ///
  /// In en, this message translates to:
  /// **'Open · {count}'**
  String sesoriWorkOpen(int count);

  /// Heading over the duties that add work to an agent's list.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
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

  /// Work tab with no items and no duties.
  ///
  /// In en, this message translates to:
  /// **'No work yet.'**
  String get sesoriWorkEmpty;

  /// Progress of a work item's steps.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String sesoriWorkSubtasksDone(int done, int total);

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

  /// Calendar chip that shows every label.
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

  /// Note under the calendar.
  ///
  /// In en, this message translates to:
  /// **'Agents create, move and label these. Ask Sesori in the chat to change them.'**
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
  /// **'Agents watch these and fix what comes up. Ask Sesori in the chat to stop watching one or to merge it.'**
  String get sesoriPullRequestsFooter;

  /// Screen reader hint of a watched pull request row.
  ///
  /// In en, this message translates to:
  /// **'Opens on GitHub'**
  String get sesoriPullRequestOpenHint;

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

  /// Pill beside the Questions or To-dos heading: how many items still wait for the user.
  ///
  /// In en, this message translates to:
  /// **'{count} open'**
  String sesoriInboxOpenCount(int count);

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

  /// No description provided for @sesoriInboxQuestionChanged.
  ///
  /// In en, this message translates to:
  /// **'Sesori updated this question, so your answer wasn\'t sent. Check it and answer again.'**
  String get sesoriInboxQuestionChanged;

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

  /// No description provided for @sesoriQuestionAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get sesoriQuestionAnswer;

  /// Beside a question's one-tap answers; opens the full question to answer in words.
  ///
  /// In en, this message translates to:
  /// **'Reply…'**
  String get sesoriQuestionReply;

  /// No description provided for @sesoriQuestionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No questions wait for you.'**
  String get sesoriQuestionsEmpty;

  /// No description provided for @sesoriQuestionsAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get sesoriQuestionsAnswered;

  /// Summary of an answered question page with several answers or none.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No answers} =1{1 answer} other{{count} answers}}'**
  String sesoriAnswerCount(int count);

  /// No description provided for @sesoriTodosTitle.
  ///
  /// In en, this message translates to:
  /// **'Your to-dos'**
  String get sesoriTodosTitle;

  /// No description provided for @sesoriTodosEmpty.
  ///
  /// In en, this message translates to:
  /// **'No To-dos wait for you.'**
  String get sesoriTodosEmpty;

  /// Which agent waits on a To-do.
  ///
  /// In en, this message translates to:
  /// **'for {agent}'**
  String sesoriTodoFor(String agent);

  /// No description provided for @sesoriTodoDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sesoriTodoDone;

  /// No description provided for @sesoriTodoCantDo.
  ///
  /// In en, this message translates to:
  /// **'Can\'t do'**
  String get sesoriTodoCantDo;

  /// No description provided for @sesoriTodoCantDoTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t do this?'**
  String get sesoriTodoCantDoTitle;

  /// No description provided for @sesoriTodoCantDoLabel.
  ///
  /// In en, this message translates to:
  /// **'Why not?'**
  String get sesoriTodoCantDoLabel;

  /// No description provided for @sesoriTodoCantDoHint.
  ///
  /// In en, this message translates to:
  /// **'The agent reads this to plan around it'**
  String get sesoriTodoCantDoHint;

  /// No description provided for @sesoriTodoCantDoNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Tell the agent why, so it can plan around it.'**
  String get sesoriTodoCantDoNoteRequired;

  /// No description provided for @sesoriTodoSheetSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sesoriTodoSheetSend;

  /// No description provided for @sesoriTodoSheetCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sesoriTodoSheetCancel;

  /// Title of the sheet that shows one To-do.
  ///
  /// In en, this message translates to:
  /// **'To-do'**
  String get sesoriTodoTitle;

  /// Heading over the To-dos the user or Sesori closed lately.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get sesoriTodosHistory;

  /// Asks Sesori a question about a To-do; the To-do stays open.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get sesoriTodoAsk;

  /// No description provided for @sesoriTodoAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask Sesori about this'**
  String get sesoriTodoAskTitle;

  /// No description provided for @sesoriTodoAskLabel.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get sesoriTodoAskLabel;

  /// No description provided for @sesoriTodoAskHint.
  ///
  /// In en, this message translates to:
  /// **'Sesori answers by updating the To-do'**
  String get sesoriTodoAskHint;

  /// No description provided for @sesoriTodoAskRequired.
  ///
  /// In en, this message translates to:
  /// **'Write your question first.'**
  String get sesoriTodoAskRequired;

  /// No description provided for @sesoriTodoAlreadyClosed.
  ///
  /// In en, this message translates to:
  /// **'This To-do is already closed.'**
  String get sesoriTodoAlreadyClosed;

  /// Under a Can't do note or a question longer than the computer accepts.
  ///
  /// In en, this message translates to:
  /// **'Keep it to 4,000 characters or fewer.'**
  String get sesoriTodoTextTooLong;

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

  /// Alert after tapping a link whose address the app doesn't open, such as a local file or an unknown scheme.
  ///
  /// In en, this message translates to:
  /// **'This link can\'t be opened'**
  String get sesoriLinkCantOpen;

  /// Tag on a To-do the user asked Sesori about, while Sesori has not answered.
  ///
  /// In en, this message translates to:
  /// **'Asked'**
  String get sesoriTodoAskedTag;

  /// Tag on a To-do Sesori changed after filing it.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get sesoriTodoUpdatedTag;

  /// The question the user asked Sesori about a To-do.
  ///
  /// In en, this message translates to:
  /// **'Asked · {question}'**
  String sesoriTodoAsked(String question);

  /// Under the user's question, when Sesori answered by changing the To-do without a reply line.
  ///
  /// In en, this message translates to:
  /// **'Sesori updated the To-do.'**
  String get sesoriTodoAnsweredNoReply;

  /// No description provided for @sesoriTodoOutcomeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sesoriTodoOutcomeDone;

  /// No description provided for @sesoriTodoOutcomeDoneNote.
  ///
  /// In en, this message translates to:
  /// **'Done · {note}'**
  String sesoriTodoOutcomeDoneNote(String note);

  /// A To-do the user couldn't do, with their reason.
  ///
  /// In en, this message translates to:
  /// **'Can\'t do · {note}'**
  String sesoriTodoOutcomeCantDo(String note);

  /// A To-do Sesori took back, with its reason.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn by Sesori · {reason}'**
  String sesoriTodoOutcomeWithdrawn(String reason);

  /// No description provided for @sesoriConnecting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your computer…'**
  String get sesoriConnecting;

  /// No description provided for @sesoriConnectingBody.
  ///
  /// In en, this message translates to:
  /// **'Sesori opens once your computer is connected. Not set up yet? Open sessions to connect it.'**
  String get sesoriConnectingBody;

  /// Link from Sesori's home to the classic session list, where a computer can also be connected.
  ///
  /// In en, this message translates to:
  /// **'Open sessions'**
  String get sesoriOpenSessions;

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

  /// No description provided for @sesoriFirstRunTitle.
  ///
  /// In en, this message translates to:
  /// **'Meet Sesori'**
  String get sesoriFirstRunTitle;

  /// No description provided for @sesoriFirstRunIntro.
  ///
  /// In en, this message translates to:
  /// **'Sesori runs your agents and keeps you posted. Pick the AI it thinks with.'**
  String get sesoriFirstRunIntro;

  /// No description provided for @sesoriFirstRunFound.
  ///
  /// In en, this message translates to:
  /// **'Found on this computer'**
  String get sesoriFirstRunFound;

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

  /// No description provided for @sesoriFirstRunFooter.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s AI is shown in Settings.'**
  String get sesoriFirstRunFooter;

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

  /// Settings row naming the coding harness the open Sesori profile runs on; its value is the harness's name.
  ///
  /// In en, this message translates to:
  /// **'Sesori\'s AI'**
  String get settingsSesoriAi;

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
