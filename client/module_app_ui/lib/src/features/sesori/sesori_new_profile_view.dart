import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "sesori_first_run_view.dart";
import "sesori_status_view.dart";

/// A new profile's own first run: its name, then the harness its Sesori
/// thinks with. Reads [SesoriNewProfileCubit] and calls [onAdded] once the
/// profile is added and open.
class const SesoriNewProfileView({
  super.key,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onAdded,
}) extends StatefulWidget {
  @override
  State<SesoriNewProfileView> createState() => _SesoriNewProfileViewState();
}

class _SesoriNewProfileViewState() extends State<SesoriNewProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nameFocus = FocusNode();

  /// A pick without a name says so under the field and focuses it.
  Future<void> _use({required String pluginId}) async {
    if (_formKey.currentState?.validate() != true) {
      _nameFocus.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    final added = await context.read<SesoriNewProfileCubit>().create(profileName: _name.text, pluginId: pluginId);
    if (added && mounted) widget.onAdded();
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return switch (context.watch<SesoriNewProfileCubit>().state) {
      SesoriNewProfileUnavailable() => SesoriStatusView(
        leading: const PregoActivityIndicator(color: null),
        title: loc.sesoriConnecting,
        body: null,
        actions: const [],
      ),
      SesoriNewProfilePicking(:final eligibleHarnesses, :final setup) => Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.x2l, vertical: PregoSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PregoInputField(
                key: const Key("sesori-new-profile-name"),
                controller: _name,
                focusNode: _nameFocus,
                label: loc.sesoriNewProfileNameLabel,
                hintText: loc.sesoriNewProfileNameHint,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                validator: (value) => (value ?? "").trim().isEmpty ? loc.sesoriNewProfileNameRequired : null,
              ),
              const SizedBox(height: PregoSpacing.lg),
              Text(
                loc.sesoriNewProfileIntro,
                style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary),
              ),
              const SizedBox(height: PregoSpacing.x2l),
              Text(
                loc.sesoriNewProfileHarnesses.toUpperCase(),
                style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary),
              ),
              const SizedBox(height: PregoSpacing.sm),
              SesoriHarnessPicker(
                harnesses: eligibleHarnesses,
                setup: setup,
                onUse: ({required pluginId}) => unawaited(_use(pluginId: pluginId)),
                onOpenHarnessSettings: widget.onOpenHarnessSettings,
              ),
              const SizedBox(height: PregoSpacing.lg),
              Text(
                loc.sesoriNewProfileFooter,
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
              ),
            ],
          ),
        ),
      ),
    };
  }
}
