import "package:flutter/foundation.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/apple_sign_in.dart";
import "../../core/di/injection.dart";

/// Mobile-shell composition for the shared profile view.
class const ProfileScreen({super.key}) extends StatelessWidget {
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
          create: (_) => ProductAnalyticsPreferenceCubit(service: getIt<ProductAnalyticsService>()),
        ),
        BlocProvider(
          create: (_) => DeleteAccountCubit(
            service: getIt<AccountDeletionService>(),
            // Signing out already ended everything this phone runs.
            onDeleted: ({required userId}) async {},
          ),
        ),
      ],
      child: const _MobileProfileView(),
    );
  }
}

class const _MobileProfileView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final settingsCubit = context.read<SettingsCubit>();
    return ProfileView(
      account: context.watch<SettingsCubit>().state.account,
      chrome: SettingsPageOwnBar(
        title: context.loc.settingsSectionAccount,
        connectionBanner: ConnectionBanner.maybeFor(context),
      ),
      showAppleSheet: defaultTargetPlatform == TargetPlatform.iOS ? showAppleDeletionSheet : null,
      logout: () async {
        await settingsCubit.logout();
        // The signed-out dispatcher then shows the sign-in screen.
        return settingsCubit.state.logoutStatus == SettingsLogoutStatus.success;
      },
    );
  }
}
