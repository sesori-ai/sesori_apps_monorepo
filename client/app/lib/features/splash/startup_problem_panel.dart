import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

/// Says that startup failed or stalled and offers a retry. The button shows
/// progress until [onRetry] completes, so a tap is always answered.
class const StartupProblemPanel({required final Future<void> Function() onRetry, super.key}) extends StatefulWidget {
  @override
  State<StartupProblemPanel> createState() => _StartupProblemPanelState();
}

class _StartupProblemPanelState() extends State<StartupProblemPanel> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;

    // The panel can sit outside any Scaffold (the splash and the startup
    // failure screen), so it supplies its own text defaults.
    return Material(
      type: .transparency,
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(
            loc.startupProblemMessage,
            textAlign: .center,
            style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary),
          ),
          const SizedBox(height: PregoSpacing.xl),
          PregoButtonsSolid(
            label: loc.startupProblemRetry,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.md,
            leadingIcon: TablerRegular.refresh,
            isLoading: _retrying,
            onPressed: _retrying ? null : _retry,
          ),
        ],
      ),
    );
  }
}
