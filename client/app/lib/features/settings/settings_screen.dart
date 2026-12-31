import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/platform/package_info_client.dart";
import "../../core/routing/app_router.dart";
import "../../core/widgets/feedback_voice_input_scope.dart";
import "../../core/widgets/legal_document_sheet.dart";

/// Mobile-shell composition for the shared settings view.
class const SettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => SettingsCubit(
            authSession: getIt<AuthSession>(),
            notificationRegistrationService: getIt<NotificationRegistrationService>(),
            productAnalyticsService: getIt<ProductAnalyticsService>(),
          ),
        ),
        BlocProvider(
          create: (_) => FeedbackSheetCubit(
            appReviewClient: getIt<AppReviewClient>(),
            feedbackRepository: getIt<FeedbackRepository>(),
            feedbackPromptService: getIt<FeedbackPromptService>(),
            productAnalyticsService: getIt<ProductAnalyticsService>(),
            source: FeedbackSource.settings,
          ),
        ),
        BlocProvider(
          create: (_) => BridgeSettingsCubit(
            service: getIt<BridgeSettingsService>(),
            connectionService: getIt<ConnectionService>(),
          ),
        ),
        BlocProvider(create: (_) => FounderCallCubit(founderCallService: getIt<FounderCallService>())),
        BlocProvider(create: (_) => OmnioVoiceSwitchCubit(repository: getIt<OmnioRepository>())),
        BlocProvider(
          create: (_) => SesoriSettingsCubit(
            profileService: getIt<SesoriProfileService>(),
            bridgeSettings: getIt<BridgeSettingsService>(),
            agentsService: getIt<SesoriAgentsService>(),
            connectionService: getIt<ConnectionService>(),
            sseEventTracker: getIt<SseEventTracker>(),
          ),
        ),
      ],
      child: const _MobileSettingsView(),
    );
  }
}

class const _MobileSettingsView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final founderCall = context.watch<FounderCallCubit>().state;
    return SettingsView(
      account: context.watch<SettingsCubit>().state.account,
      connectionBanner: ConnectionBanner.maybeFor(context),
      onClose: () => context.pop(),
      onOpenProfile: () => context.pushRoute(const AppRoute.settingsProfile()),
      onOpenNotifications: () => context.pushRoute(const AppRoute.settingsNotifications()),
      onOpenHarnesses: () => context.pushRoute(
        const AppRoute.settingsHarnesses(presentation: HarnessSettingsPresentation.pushed),
      ),
      onOpenSecrets: () => context.pushRoute(const AppRoute.settingsSecrets()),
      onOpenDefaultInput: () => context.pushRoute(const AppRoute.settingsDefaultInput()),
      onReportIssue: () => context.pushRoute(const AppRoute.settingsReportIssue()),
      onOpenRateSesori: () => unawaited(_openRateSesori(context: context)),
      // The dispatcher lands on the new computer's home, which
      // replaces this page.
      onSwitchComputer: ({required bridgeId, required source}) =>
          unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source)),
      onManageComputers: () => context.pushRoute(const AppRoute.settingsComputers()),
      sesoriSettings: SesoriSettingsSection(
        onOpenCheckIns: () => unawaited(context.pushRoute<void>(const AppRoute.settingsCheckIns())),
        onOpenSkills: () => unawaited(context.pushRoute<void>(const AppRoute.settingsSkills())),
        onOpenMcpServers: () => unawaited(context.pushRoute<void>(const AppRoute.settingsMcpServers())),
        aiWritesOf: ({required agentId}) => getIt<SesoriAiWriteService>().of(target: agentId),
        loadModels: getIt<SesoriAgentsService>().loadModels,
      ),
      developerSettings: const OmnioVoiceSettingsSection(),
      onBookCall: switch (founderCall) {
        FounderCallHidden() => null,
        FounderCallAvailable(:final bookingUrl) => () => unawaited(_bookCall(context: context, bookingUrl: bookingUrl)),
      },
      openSupportLink: ({required url}) async {
        await openExternalLink(url: url, mode: UrlLaunchMode.externalApp);
      },
      openLegalDocument: ({required document}) => showLegalDocumentSheet(context, document: document),
      loadAppVersionInfo: _loadAppVersionInfo,
      // The logo's frame reserves the drop-shadow space and therefore the gap
      // down to the product name, matching the existing mobile settings view.
      footerLogo: const SesoriLogo(squareSize: 52),
    );
  }
}

Future<void> _bookCall({required BuildContext context, required Uri bookingUrl}) async {
  final cubit = context.read<FounderCallCubit>();
  if (await openExternalLink(url: bookingUrl, mode: UrlLaunchMode.inAppBrowser)) {
    cubit.recordLinkOpened(surface: FounderCallSurface.settings);
  }
}

Future<void> _openRateSesori({required BuildContext context}) async {
  final cubit = context.read<FeedbackSheetCubit>();
  final outcome = await showFeedbackSheet(
    context: context,
    cubit: cubit,
    voiceInputScopeBuilder: ({required child}) => FeedbackVoiceInputScope(child: child),
  );
  switch (outcome) {
    case FeedbackSheetOutcomeLoveLeaveReview():
      if (!await cubit.requestStoreReview()) showLinkOpenFailed(navigatorKey: appRootNavigatorKey);
    case FeedbackSheetOutcomeLoveNotNow() || FeedbackSheetOutcomeCouldBeBetter() || FeedbackSheetOutcomeDismissed():
      break;
  }
}

Future<AppVersionInfo?> _loadAppVersionInfo() async {
  try {
    final info = await getIt<PackageInfoClient>().read();
    return AppVersionInfo(version: info.version, buildNumber: info.buildNumber);
  } on Object catch (error, stackTrace) {
    logw("Failed to load mobile package information", error, stackTrace);
    return null;
  }
}
