import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../widgets/voice_field_input.dart";
import "../../widgets/voice_fields.dart";
import "../../widgets/voice_text_field.dart";
import "../settings/widgets/settings_section.dart";
import "../settings/widgets/settings_window_page.dart";
import "issue_report_confirmation_sheet.dart";
import "issue_report_versions_preview.dart";

/// Opens the editor on an agent's report To-do, as each shell composes
/// [showIssueReportEditor].
typedef IssueReportEditorOpener = Future<void> Function({
  required BuildContext context,
  required IssueReportFromAgent origin,
});

/// Shows the editor for [origin] in a sheet on touch and a dialog under a
/// pointer. Shells supply composition; the shared presentation never resolves
/// DI.
Future<void> showIssueReportEditor({
  required BuildContext context,
  required IssueReportOrigin origin,
  required IssueReportService Function() createService,
}) => showPregoModal<void>(
  context: context,
  title: context.loc.issueReportPageTitle,
  bodySize: PregoBottomSheetBodySize.seventyPercent,
  builder: (modalContext) => BlocProvider(
    create: (_) => IssueReportCubit(service: createService(), origin: origin),
    child: IssueReportEditorView(
      chrome: SettingsPageInModal(),
      onDone: () => modalContext.popModal(),
    ),
  ),
);

/// The issue report editor: title, description, the attachments each with a
/// tick and its full preview, and the contact box. **Send** opens a
/// confirmation with the exact payload; only its **Send** sends.
///
/// Reads and drives the [IssueReportCubit] the product shell provides.
class const IssueReportEditorView({
  super.key,
  required final SettingsPageChrome chrome,

  /// Leaves the editor once the report was sent.
  required final VoidCallback onDone,
}) extends StatefulWidget {
  @override
  State<IssueReportEditorView> createState() => _IssueReportEditorViewState();
}

class _IssueReportEditorViewState() extends State<IssueReportEditorView> {
  final _formKey = GlobalKey<FormState>();
  late final IssueReportState _initial = context.read<IssueReportCubit>().state;
  late final _title = TextEditingController(text: _initial.title);
  late final _description = TextEditingController(text: _initial.description);
  late final _excerpt = TextEditingController(text: _initial.excerpt);
  late final _contactEmail = TextEditingController(text: _initial.contactEmail);
  VoiceFields? _voiceFields;

  static int _opened = 0;

  /// The description, the only text of the editor that can be spoken: a log
  /// excerpt is not for words.
  late final VoiceFieldId _voiceField = (
    // Each editor has its own, so words for a closed one never go into the
    // next, also when that opens the same To-do's report again.
    surface: "issue-report-${_opened++}",
    kind: VoiceFieldKind.note,
    id: "description",
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _voiceFields = VoiceFieldsScope.maybeOf(context)?..open(surface: _voiceField.surface, receiver: _addWords);
  }

  @override
  void dispose() {
    _voiceFields?.close(surface: _voiceField.surface, receiver: _addWords);
    _title.dispose();
    _description.dispose();
    _excerpt.dispose();
    _contactEmail.dispose();
    super.dispose();
  }

  /// Puts [words] spoken for the description in at its cursor.
  bool _addWords({required VoiceFieldId field, required String words}) {
    _description.value = insertSpokenWords(value: _description.value, words: words, maxLength: null);
    // Text set from here never reaches the field's own onChanged.
    context.read<IssueReportCubit>().updateDescription(description: _description.text);
    return true;
  }

  /// A Send with a field the server would refuse shows why under that field.
  void _send() {
    if (_voiceFields?.holdsBack(context: context, surface: _voiceField.surface) ?? false) return;
    if (_formKey.currentState?.validate() != true) return;
    unawaited(context.read<IssueReportCubit>().review());
  }

  Future<void> _confirm({required IssueReportSubmitRequest request}) async {
    final cubit = context.read<IssueReportCubit>();
    final confirmed = await showIssueReportConfirmation(
      context: context,
      request: request,
      accountHasNoEmail: cubit.state.accountHasNoEmail,
    );
    if (confirmed) {
      await cubit.send();
    } else {
      cubit.cancelReview();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sent = context.select((IssueReportCubit cubit) => cubit.state.send is IssueReportSentStatus);
    return BlocListener<IssueReportCubit, IssueReportState>(
      listenWhen: (previous, next) => previous.send is! IssueReportConfirming && next.send is IssueReportConfirming,
      listener: (context, state) {
        if (state.send case IssueReportConfirming(:final request)) unawaited(_confirm(request: request));
      },
      child: SettingsChromePage(
        chrome: widget.chrome,
        onRefresh: null,
        slivers: [
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              PregoSpacing.xl,
              PregoSpacing.md,
              PregoSpacing.xl,
              PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverToBoxAdapter(
              child: PregoAnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: sent
                    ? _SentPanel(onDone: widget.onDone)
                    : Form(
                        key: _formKey,
                        child: _EditorFields(
                          title: _title,
                          description: _description,
                          excerpt: _excerpt,
                          contactEmail: _contactEmail,
                          voiceField: _voiceField,
                          onSend: _send,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _EditorFields({
  required final TextEditingController title,
  required final TextEditingController description,
  required final TextEditingController excerpt,
  required final TextEditingController contactEmail,
  required final VoiceFieldId voiceField,
  required final VoidCallback onSend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final cubit = context.read<IssueReportCubit>();
    final state = context.watch<IssueReportCubit>().state;
    final editable = state.send.canEdit;
    final hasExcerpt = state.excerpt != null;
    String? tooLong({required String? value, required int max}) =>
        (value ?? "").length > max ? loc.issueReportTooLong(max) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PregoInputField(
          key: const Key("issue-report-title"),
          controller: title,
          label: loc.issueReportTitleLabel,
          hintText: loc.issueReportTitleHint,
          enabled: editable,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (value) => cubit.updateTitle(title: value),
          validator: (value) => (value ?? "").trim().isEmpty
              ? loc.issueReportTitleRequired
              : tooLong(value: value?.trim(), max: issueReportTitleMaxLength),
        ),
        const SizedBox(height: PregoSpacing.lg),
        PregoInputField(
          key: const Key("issue-report-description"),
          controller: description,
          overlay: voiceInputFieldOverlay(
            context: context,
            field: voiceField,
            enabled: editable,
            // A closed editor keeps nothing.
            whenClosed: null,
          ),
          label: loc.issueReportDescriptionLabel,
          hintText: loc.issueReportDescriptionHint,
          enabled: editable,
          minLines: 5,
          maxLines: 12,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (value) => cubit.updateDescription(description: value),
          validator: (value) => (value ?? "").trim().isEmpty
              ? loc.issueReportDescriptionRequired
              : tooLong(value: value?.trim(), max: issueReportDescriptionMaxLength),
        ),
        const SizedBox(height: PregoSpacing.xl),
        SettingsSection(
          title: loc.issueReportAttachments,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PregoSpacing.sm,
            children: [
              PregoGroupedRows(
                children: [
                  _TickRow(
                    key: const Key("issue-report-versions"),
                    label: loc.issueReportVersions,
                    value: state.includeVersions,
                    onChanged: editable ? (include) => cubit.setIncludeVersions(include: include) : null,
                  ),
                ],
              ),
              _PreviewSurface(child: IssueReportVersionsPreview(versions: state.versions)),
              if (hasExcerpt) ...[
                const SizedBox(height: PregoSpacing.sm),
                PregoGroupedRows(
                  children: [
                    _TickRow(
                      key: const Key("issue-report-excerpt-tick"),
                      label: loc.issueReportExcerpt,
                      value: state.includeExcerpt,
                      onChanged: editable ? (include) => cubit.setIncludeExcerpt(include: include) : null,
                    ),
                  ],
                ),
                // The excerpt's full preview is its own field, editable as
                // the title and description are.
                PregoInputField(
                  key: const Key("issue-report-excerpt"),
                  controller: excerpt,
                  label: null,
                  enabled: editable,
                  minLines: 3,
                  maxLines: 12,
                  autocorrect: false,
                  onChanged: (value) => cubit.updateExcerpt(excerpt: value),
                  validator: (value) =>
                      state.includeExcerpt ? tooLong(value: value, max: issueReportExcerptMaxLength) : null,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: PregoSpacing.xl),
        PregoGroupedRows(
          children: [
            _TickRow(
              key: const Key("issue-report-contact"),
              label: loc.issueReportContact,
              value: state.contactAllowed,
              onChanged: editable ? (allowed) => cubit.setContactAllowed(allowed: allowed) : null,
            ),
          ],
        ),
        PregoAnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: state.asksForContactEmail
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: PregoSpacing.sm,
                    children: [
                      PregoInputField(
                        key: const Key("issue-report-contact-email"),
                        controller: contactEmail,
                        label: loc.issueReportContactEmailLabel,
                        enabled: editable,
                        autocorrect: false,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (value) => cubit.updateContactEmail(email: value),
                        validator: (value) {
                          final email = (value ?? "").trim();
                          return email.isEmpty || isIssueReportContactEmail(email: email) ? null : loc.emailInvalid;
                        },
                      ),
                      Text(
                        loc.issueReportContactEmailHelp,
                        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: PregoSpacing.lg),
        Text(
          loc.issueReportAccountNote,
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
        ),
        PregoAnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: switch (state.send) {
            IssueReportFailed(:final failure) => Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
              child: Text(
                switch (failure) {
                  IssueReportSendFailure.rateLimited => loc.issueReportFailedRateLimited,
                  IssueReportSendFailure.rejected => loc.issueReportFailedRejected,
                  IssueReportSendFailure.serverError => loc.issueReportFailedServerError,
                  IssueReportSendFailure.unavailable => loc.issueReportFailedUnavailable,
                },
                key: const Key("issue-report-failure"),
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
              ),
            ),
            IssueReportEditing() ||
            IssueReportPreparing() ||
            IssueReportConfirming() ||
            IssueReportSending() ||
            IssueReportSentStatus() => const SizedBox(width: double.infinity),
          },
        ),
        const SizedBox(height: PregoSpacing.lg),
        PregoButtonsSolid(
          key: const Key("issue-report-send"),
          label: loc.issueReportSend,
          hierarchy: PregoButtonsSolidHierarchy.primary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          isLoading: switch (state.send) {
            IssueReportPreparing() || IssueReportSending() => true,
            // The confirmation covers the editor; no spinner runs beneath it.
            IssueReportConfirming() || IssueReportEditing() || IssueReportFailed() || IssueReportSentStatus() => false,
          },
          onPressed: onSend,
        ),
      ],
    );
  }
}

/// A row with a tick box; a tap anywhere on it toggles the box.
class const _TickRow({
  super.key,
  required final String label,
  required final bool value,

  /// Null while the report is being sent.
  required final ValueChanged<bool>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return MergeSemantics(
      child: PregoGroupedRow(
        iconDot: null,
        leading: Checkbox(
          value: value,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          onChanged: onChanged == null ? null : (checked) => onChanged(checked ?? false),
        ),
        leadingWidth: 24,
        title: Text(label),
        onTap: onChanged == null ? null : () => onChanged(!value),
      ),
    );
  }
}

/// The read-only preview of an attachment, selectable as content is.
class const _PreviewSurface({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.prego.colors.bgSurface1,
      borderRadius: BorderRadius.circular(PregoRadius.lg),
    ),
    child: Padding(
      padding: const EdgeInsets.all(PregoSpacing.lg),
      child: PregoReadableSelectionArea(child: child),
    ),
  );
}

class const _SentPanel({required final VoidCallback onDone}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Column(
      key: const Key("issue-report-sent"),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PregoSpacing.x2l),
        Icon(TablerRegular.circle_check, size: 40, color: prego.colors.fgSuccessPrimary),
        const SizedBox(height: PregoSpacing.lg),
        Text(loc.issueReportSentTitle, textAlign: TextAlign.center, style: prego.textTheme.textLg.bold),
        const SizedBox(height: PregoSpacing.sm),
        Text(
          loc.issueReportSentBody,
          textAlign: TextAlign.center,
          style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary),
        ),
        const SizedBox(height: PregoSpacing.x2l),
        PregoButtonsSolid(
          key: const Key("issue-report-done"),
          label: loc.issueReportDone,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: onDone,
        ),
      ],
    );
  }
}
