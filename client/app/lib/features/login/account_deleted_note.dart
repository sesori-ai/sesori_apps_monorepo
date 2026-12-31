import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

const _duration = Duration(milliseconds: 250);

/// "Account deleted" above the sign-in screen, which starts below the note
/// while it shows and moves back up when it goes, so the ring is never covered.
class const AccountDeletedNote({super.key, required final Widget child}) extends StatefulWidget {
  @override
  State<AccountDeletedNote> createState() => _AccountDeletedNoteState();
}

class _AccountDeletedNoteState() extends State<AccountDeletedNote> {
  double _noteHeight = 0;

  /// Kept while the note slides out, so its text stays.
  AppleAccess? _last;

  @override
  Widget build(BuildContext context) {
    final appleAccess = context.watch<AccountDeletedCubit>().state;
    final isVisible = appleAccess != null;
    final shown = _last = appleAccess ?? _last;
    final media = MediaQuery.of(context);
    final duration = context.isReducedMotion ? Duration.zero : _duration;
    return Stack(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: isVisible ? _noteHeight : 0),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (_, height, child) => MediaQuery(
            data: media.copyWith(padding: media.padding.copyWith(top: media.padding.top + height)),
            child: child ?? const SizedBox.shrink(),
          ),
          child: widget.child,
        ),
        if (shown != null)
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: SafeArea(
              bottom: false,
              child: IgnorePointer(
                ignoring: !isVisible,
                child: AnimatedSlide(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  offset: isVisible ? Offset.zero : const Offset(0, -2),
                  child: AnimatedOpacity(
                    duration: duration,
                    opacity: isVisible ? 1 : 0,
                    child: PregoSizeObserver(
                      onSizeChanged: (size) {
                        if (mounted) setState(() => _noteHeight = size.height);
                      },
                      // Scrolls where the largest text makes it taller than the screen.
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: media.size.height - media.padding.vertical),
                        child: PregoSingleChildScrollView(
                          controller: null,
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            PregoSpacing.xl,
                            PregoSpacing.md,
                            PregoSpacing.xl,
                            0,
                          ),
                          child: _Note(appleAccess: shown),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class const _Note({required final AppleAccess appleAccess}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final note = accountDeletedNote(loc: context.loc, appleAccess: appleAccess);
    return Semantics(
      liveRegion: true,
      child: PregoPopupAlertsNotifications(
        title: note.title,
        message: note.message,
        variant: PregoPopupAlertsNotificationsVariant.success,
        onClose: context.read<AccountDeletedCubit>().dismiss,
      ),
    );
  }
}
