import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";

const _stepDuration = Duration(milliseconds: 200);

/// Shows Apple's own sign-in sheet; null when the user closed it.
typedef AppleSheetLauncher = Future<AppleSignInProof?> Function();

/// "Delete account" below Log out. Opens the sheet that confirms, proves and
/// deletes; reads the [DeleteAccountCubit] from context.
class const DeleteAccountRow({
  super.key,
  required final AuthUser account,

  /// Null where Apple accounts confirm in the browser, like the others.
  required final AppleSheetLauncher? showAppleSheet,

  /// Answers a tap while the account page can't start this.
  required final VoidCallback? onBlockedTap,
}) extends StatefulWidget {
  @override
  State<DeleteAccountRow> createState() => _DeleteAccountRowState();
}

class _DeleteAccountRowState() extends State<DeleteAccountRow> {
  bool _isSheetOpen = false;

  Future<void> _openSheet() async {
    if (_isSheetOpen) return;
    _isSheetOpen = true;
    final cubit = context.read<DeleteAccountCubit>();
    final topInset = MediaQuery.paddingOf(context).top;
    await showPregoModalRoute<void>(
      context: context,
      routeSettings: null,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _DeleteAccountSheet(
          account: widget.account,
          showAppleSheet: widget.showAppleSheet,
          topInset: topInset,
        ),
      ),
    );
    _isSheetOpen = false;
    if (!cubit.isClosed) cubit.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DeleteAccountCubit, DeleteAccountState>(
      // Closed while deleting, so the user still learns that it failed.
      listenWhen: (_, state) => state is DeleteAccountFailed && !_isSheetOpen,
      listener: (_, _) => unawaited(_openSheet()),
      child: PregoGroupedRow(
        iconDot: null,
        icon: TablerRegular.trash,
        destructive: true,
        title: Text(context.loc.deleteAccountTitle),
        onTap: widget.onBlockedTap ?? () => unawaited(_openSheet()),
      ),
    );
  }
}

class const _DeleteAccountSheet({
  required final AuthUser account,
  required final AppleSheetLauncher? showAppleSheet,
  required final double topInset,
}) extends StatefulWidget {
  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState() extends State<_DeleteAccountSheet> {
  DeleteAccountState? _shown;

  @override
  Widget build(BuildContext context) {
    final latest = context.watch<DeleteAccountCubit>().state;
    // Closing starts over, which must not show while the sheet still leaves.
    final isOpen = ModalRoute.of(context)?.isCurrent ?? true;
    final state = isOpen ? latest : _shown ?? latest;
    _shown = state;
    final loc = context.loc;
    final reducedMotion = context.isReducedMotion;
    final step = switch (state) {
      DeleteAccountUnavailable() || DeleteAccountConfirming() => const _Confirm(key: ValueKey("confirm")),
      DeleteAccountSigningIn(:final problem, :final waiting) => _SignInAgain(
        key: const ValueKey("sign-in"),
        account: widget.account,
        showAppleSheet: widget.showAppleSheet,
        problem: problem,
        waiting: waiting,
      ),
      DeleteAccountDeleting() => const _Deleting(key: ValueKey("deleting")),
      DeleteAccountFailed(:final mayBeDeleted) => _Failed(key: const ValueKey("failed"), mayBeDeleted: mayBeDeleted),
    };
    return PregoModalSurface(
      title: switch (state) {
        DeleteAccountUnavailable() || DeleteAccountConfirming() => loc.deleteAccountTitle,
        DeleteAccountSigningIn() => loc.deleteAccountSignInTitle,
        DeleteAccountDeleting() => loc.deleteAccountDeletingTitle,
        DeleteAccountFailed(mayBeDeleted: true) => loc.deleteAccountUnclearTitle,
        DeleteAccountFailed() => loc.deleteAccountFailedTitle,
      },
      subtitle: null,
      onBack: null,
      onClose: state is DeleteAccountDeleting ? null : () => context.pop(),
      width: PregoModalWidth.regular,
      anchorsTop: false,
      handleBottomSafeArea: true,
      topInset: widget.topInset,
      child: PregoSingleChildScrollView(
        controller: null,
        padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
        // Under reduced motion no wrappers at all: a zero-length
        // AnimatedSize would re-dirty itself mid-layout.
        child: reducedMotion
            ? step
            : AnimatedSize(
                duration: _stepDuration,
                curve: Curves.easeOut,
                alignment: AlignmentDirectional.topStart,
                child: AnimatedSwitcher(
                  duration: _stepDuration,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: AlignmentDirectional.topStart,
                    children: [
                      // Out of the layout, so the sheet takes the new step's height.
                      for (final child in previous)
                        PositionedDirectional(key: child.key, top: 0, start: 0, end: 0, child: child),
                      // The same wrapper, so a step keeps its state as it leaves.
                      if (current != null) PositionedDirectional(key: current.key, child: current),
                    ],
                  ),
                  child: step,
                ),
              ),
      ),
    );
  }
}

class const _Confirm({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Body(text: loc.deleteAccountMessage),
        _Label(text: loc.deleteAccountDeletedLabel),
        for (final text in [
          loc.deleteAccountDeletedSignIn,
          loc.deleteAccountDeletedNotifications,
          loc.deleteAccountDeletedFeedback,
        ])
          PregoIconTextLine(icon: TablerRegular.trash, iconLabel: null, text: text),
        _Label(text: loc.deleteAccountKeptLabel),
        for (final text in [loc.deleteAccountKeptWork, loc.deleteAccountKeptSignIns])
          PregoIconTextLine(icon: TablerRegular.check, iconLabel: null, text: text),
        const SizedBox(height: PregoSpacing.xl),
        _Body(text: loc.deleteAccountLater),
        const SizedBox(height: PregoSpacing.x2l),
        PregoSheetActions(
          secondary: _CloseButton(label: loc.deleteAccountCancel),
          primary: _DestructiveButton(
            key: const Key("delete_account_continue"),
            label: loc.deleteAccountContinue,
            icon: null,
            isLoading: false,
            onPressed: context.read<DeleteAccountCubit>().confirm,
          ),
        ),
      ],
    );
  }
}

class const _SignInAgain({
  super.key,
  required final AuthUser account,
  required final AppleSheetLauncher? showAppleSheet,
  required final DeleteAccountProofProblem? problem,
  required final bool waiting,
}) extends StatefulWidget {
  @override
  State<_SignInAgain> createState() => _SignInAgainState();
}

class _SignInAgainState() extends State<_SignInAgain> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _prove() {
    if (widget.waiting) return;
    final cubit = context.read<DeleteAccountCubit>();
    final showAppleSheet = widget.showAppleSheet;
    switch (widget.account.provider) {
      case EmailAuthProvider():
        if (_formKey.currentState?.validate() ?? false) {
          unawaited(cubit.proveWithPassword(password: _password.text));
        }
      case AppleAuthProvider() when showAppleSheet != null:
        unawaited(cubit.proveWithApple(showSheet: showAppleSheet));
      case AppleAuthProvider() || GitHubAuthProvider() || GoogleAuthProvider():
        unawaited(cubit.proveInBrowser());
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final provider = widget.account.provider;
    final providerAccount = Text(loc.deleteAccountProviderAccount(provider.label));
    final name = widget.account.providerUsername ?? widget.account.email;
    final isEmail = provider is EmailAuthProvider;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          switch (widget.problem) {
            null => _Body(text: loc.deleteAccountSignInMessage),
            DeleteAccountProofProblem.differentAccount => _Problem(text: loc.deleteAccountDifferentAccount),
            DeleteAccountProofProblem.wrongPassword => _Problem(text: loc.loginEmailPasswordMismatch),
          },
          const SizedBox(height: PregoSpacing.xl),
          PregoGroupedRows(
            children: [
              PregoGroupedRow(
                iconDot: null,
                leading: const PregoAvatarUser(),
                leadingWidth: 40,
                title: name == null ? providerAccount : Text(name),
                subtitle: name == null ? null : providerAccount,
              ),
            ],
          ),
          if (isEmail) ...[
            const SizedBox(height: PregoSpacing.xl),
            PregoInputField(
              key: const Key("delete_account_password"),
              controller: _password,
              label: loc.passwordLabel,
              enabled: !widget.waiting,
              obscureText: true,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: (value) => value == null || value.isEmpty ? loc.passwordRequired : null,
              onSubmitted: (_) => _prove(),
            ),
          ],
          const SizedBox(height: PregoSpacing.x2l),
          PregoSheetActions(
            minWidthForRow: 380,
            secondary: _CloseButton(label: loc.deleteAccountCancel),
            primary: _DestructiveButton(
              key: const Key("delete_account_sign_in"),
              label: loc.deleteAccountSignInAction,
              icon: switch (provider) {
                GitHubAuthProvider() => VESPRSolid.github,
                AppleAuthProvider() => VESPRSolid.apple,
                GoogleAuthProvider() => VESPRSolid.google,
                EmailAuthProvider() => null,
              },
              isLoading: widget.waiting,
              onPressed: _prove,
            ),
          ),
        ],
      ),
    );
  }
}

class const _Deleting({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xl),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: SizedBox.square(dimension: 28, child: PregoActivityIndicator(color: null))),
        const SizedBox(height: PregoSpacing.xl),
        Semantics(
          liveRegion: true,
          child: Text(
            context.loc.deleteAccountDeletingMessage,
            textAlign: TextAlign.center,
            style: _bodyStyle(context: context),
          ),
        ),
      ],
    ),
  );
}

class const _Failed({super.key, required final bool mayBeDeleted}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: _Body(text: mayBeDeleted ? loc.deleteAccountUnclearMessage : loc.deleteAccountFailedMessage),
        ),
        const SizedBox(height: PregoSpacing.x2l),
        PregoSheetActions(
          secondary: _CloseButton(label: loc.deleteAccountClose),
          primary: _DestructiveButton(
            key: const Key("delete_account_retry"),
            label: loc.deleteAccountRetry,
            icon: null,
            isLoading: false,
            onPressed: () => unawaited(context.read<DeleteAccountCubit>().retry()),
          ),
        ),
      ],
    );
  }
}

TextStyle _bodyStyle({required BuildContext context}) =>
    context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary);

class const _Body({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(text, style: _bodyStyle(context: context));
}

class const _Label({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xl, bottom: PregoSpacing.xs),
    child: Text(
      text,
      style: context.prego.textTheme.textSm.bold.copyWith(color: context.prego.colors.textPrimary),
    ),
  );
}

/// Why the last sign-in didn't count, on red.
class const _Problem({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: prego.colors.bgErrorPrimary,
          borderRadius: BorderRadius.circular(PregoRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Icon(TablerRegular.alert_circle, size: PregoIconSize.md, color: prego.colors.fgErrorPrimary),
              Expanded(
                child: Text(text, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _CloseButton({required final String label}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoButtonsSolid(
    key: const Key("delete_account_close"),
    label: label,
    labelWraps: true,
    hierarchy: PregoButtonsSolidHierarchy.secondary,
    size: PregoButtonsSolidSize.lg,
    fullWidth: true,
    onPressed: () => context.pop(),
  );
}

class const _DestructiveButton({
  super.key,
  required final String label,
  required final IconData? icon,
  required final bool isLoading,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoButtonsSolid(
    label: label,
    labelWraps: true,
    leadingIcon: icon,
    hierarchy: PregoButtonsSolidHierarchy.primary,
    type: PregoButtonsSolidType.destructive,
    size: PregoButtonsSolidSize.lg,
    fullWidth: true,
    isLoading: isLoading,
    onPressed: onPressed,
  );
}

/// The note above the sign-in screen after a deletion, and what it still asks
/// of the user.
({String title, String? message}) accountDeletedNote({
  required AppLocalizations loc,
  required AppleAccess appleAccess,
}) => (
  title: loc.accountDeletedTitle,
  message: switch (appleAccess) {
    AppleAccess.notRemoved => loc.accountDeletedAppleAccessLeft,
    AppleAccess.removed || AppleAccess.notApplicable || AppleAccess.unknown => null,
  },
);
