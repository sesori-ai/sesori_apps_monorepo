import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/widgets/desktop_transcript_width.dart";

/// Sesori's chat on desktop, with its opening until the user acts there.
class const DesktopSesoriChatOpening({super.key, required final String sessionId, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SesoriOpeningCubit(repository: getIt<SesoriOpeningRepository>(), sessionId: sessionId),
    child: SesoriOpening(
      sessionId: sessionId,
      transcriptWidth: desktopTranscriptWidth,
      openExternalLink: openDesktopExternalLink,
      child: child,
    ),
  );
}
