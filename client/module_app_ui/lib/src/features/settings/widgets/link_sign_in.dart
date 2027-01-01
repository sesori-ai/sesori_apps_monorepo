import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

/// Which site [challenge]'s page is on, when the bridge asks to say so.
String? linkSignInSite({
  required BuildContext context,
  required PluginAuthenticationLinkChallenge challenge,
}) => challenge.showsHost ? context.loc.harnessAuthenticationPageSite(challenge.authorizationUri.host) : null;

/// The code the user compares with the one on the sign-in page.
class const LinkSignInCode({super.key, required final String _code}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.loc.harnessAuthenticationMatchingCode,
          textAlign: TextAlign.center,
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
        ),
        const SizedBox(height: PregoSpacing.xs),
        SelectableText(
          _code,
          textAlign: TextAlign.center,
          style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary, letterSpacing: 2),
        ),
      ],
    );
  }
}
