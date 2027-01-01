import "../host/host_json_store.dart";
import "../host/host_process_service.dart";
import "plugin_config.dart";
import "start_abort_signal.dart";

/// Optional descriptor capability for an interactive backend login flow.
abstract interface class InteractivePluginAuthenticationDescriptor() {
  /// Starts one plugin-owned authentication operation.
  ///
  /// The first actionable event is a challenge. The plugin must release every
  /// process and subscription it owns before the stream completes or errors.
  /// Aborting settles with `PluginStartAbortedException` after cleanup.
  ///
  /// [target] says whose login this is: the computer's own, or an added
  /// account's. The bridge sends an account target only to a plugin declaring
  /// `PluginControlCapability.accounts`. [stateDirectory] exists by then, also
  /// for a harness that never started on this computer.
  ///
  /// [acceptsBrowserReturn] says that the app passes the sign-in page's return
  /// on. Without it, a plugin that also has a way with a code uses that one.
  PluginAuthenticationOperation authenticate({
    required PluginAuthenticationTarget target,
    required bool acceptsBrowserReturn,
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required HostJsonStore store,
    required StartAbortSignal aborted,
  });
}

/// What an added account is called when the user gives it no name.
enum PluginAccountDefaultName() {
  /// The email its sign-in reports.
  accountEmail,

  /// "Account N", numbered in the order accounts were added.
  numbered,
}

/// What the user has to know before removing an added account.
enum PluginAccountRemovalNotice() {
  /// Claude keeps the account's sign-in active until the user ends it on
  /// claude.ai.
  claudeAiSignInStaysActive,
}

/// Descriptor capability of a plugin that offers added accounts. It declares
/// `PluginControlCapability.accounts` on the platforms where they work; on the
/// others, Sesori reports accounts as unavailable on this platform.
abstract interface class PluginAccountsDescriptor() {
  /// What the bridge names an account the user added without a name.
  PluginAccountDefaultName get accountDefaultName;

  /// What the user has to know before removing an added account, or null.
  PluginAccountRemovalNotice? get accountRemovalNotice;

  /// Deletes the stored sign-in of [accountId], kept in [store] or under
  /// [stateDirectory]. Runs whether or not the harness is running; a no-op
  /// when nothing is stored.
  Future<void> forgetAccount({
    required String accountId,
    required HostJsonStore store,
    required String stateDirectory,
  });

  /// The email the login of [accountId], or of the computer when null,
  /// reports, read only from what the harness keeps on this computer: never
  /// over the network, and never anything but the email. Null when it keeps
  /// none.
  Future<String?> accountEmail({
    required String? accountId,
    required Map<String, String> environment,
    required String stateDirectory,
  });
}

/// Descriptor capability of a plugin that declares
/// `PluginControlCapability.signInAgain`.
abstract interface class PluginSignInAgainDescriptor() {
  /// Whether a running harness keeps the computer's login it started with, so
  /// Sesori restarts it once the computer signs in again, when no work runs.
  bool get restartsAfterSignInAgain;
}

/// Whose login an authentication operation signs in.
sealed class const PluginAuthenticationTarget() {
  /// The computer's own harness login, shared with the harness's own CLI.
  const factory computer() = PluginAuthenticationComputerTarget;

  /// An added account. Signing in an account that already has a stored login
  /// replaces only that login.
  const factory account({required String accountId}) = PluginAuthenticationAccountTarget;
}

final class const PluginAuthenticationComputerTarget() extends PluginAuthenticationTarget;

final class const PluginAuthenticationAccountTarget({required final String accountId})
    extends PluginAuthenticationTarget;

/// One plugin-owned login attempt with challenge events coupled to its continuation behavior.
sealed class const PluginAuthenticationOperation() {
  const factory deviceCode({
    required Stream<PluginAuthenticationDeviceCodeEvent> events,
  }) = PluginAuthenticationDeviceCodeOperation;

  const factory browser({
    required Stream<PluginAuthenticationBrowserEvent> events,
    required Future<void> Function({required Uri redirectUri}) submitRedirect,
  }) = PluginAuthenticationBrowserOperation;

  const factory pastedCode({
    required Stream<PluginAuthenticationPastedCodeEvent> events,
    required Future<void> Function({required String code}) submitCode,
  }) = PluginAuthenticationPastedCodeOperation;

  const factory browserOrPastedCode({
    required Stream<PluginAuthenticationBrowserOrPastedCodeEvent> events,
    required Future<void> Function({required Uri redirectUri}) submitRedirect,
    required Future<void> Function({required String code}) submitCode,
  }) = PluginAuthenticationBrowserOrPastedCodeOperation;

  const factory link({
    required Stream<PluginAuthenticationLinkEvent> events,
  }) = PluginAuthenticationLinkOperation;

  Stream<PluginAuthenticationEvent> get events;
}

/// Device-code login has no browser redirect for the bridge to submit.
final class const PluginAuthenticationDeviceCodeOperation({
  @override required final Stream<PluginAuthenticationDeviceCodeEvent> events,
}) extends PluginAuthenticationOperation;

/// Browser login accepts one redirect URI through the active operation. When
/// the harness can't start it, the plugin may answer with a device code instead.
///
/// The URI holds a one-time code. Neither an error of [submitRedirect] nor a
/// [PluginAuthenticationFailed.message] may contain it, as the bridge logs both.
final class const PluginAuthenticationBrowserOperation({
  @override required final Stream<PluginAuthenticationBrowserEvent> events,
  required final Future<void> Function({required Uri redirectUri}) submitRedirect,
}) extends PluginAuthenticationOperation;

/// Pasted-code login accepts one code the user copies from the provider's page
/// after approving access. The bridge calls [submitCode] at most once; it
/// returns once the plugin has the code. A code shape the plugin rejects ends
/// the operation through [events] with [PluginAuthenticationFailed].
///
/// The bridge passes a trimmed, non-empty code of at most 512 characters with
/// no whitespace or control characters. It logs errors thrown by [submitCode]
/// and every [PluginAuthenticationFailed.message], so neither may contain the
/// code.
final class const PluginAuthenticationPastedCodeOperation({
  @override required final Stream<PluginAuthenticationPastedCodeEvent> events,
  required final Future<void> Function({required String code}) submitCode,
}) extends PluginAuthenticationOperation;

/// A login that learns only once it runs whether the browser can return. Its
/// challenge says which of the two submissions it waits for. The rules of
/// [PluginAuthenticationBrowserOperation] and
/// [PluginAuthenticationPastedCodeOperation] apply to them.
final class const PluginAuthenticationBrowserOrPastedCodeOperation({
  @override required final Stream<PluginAuthenticationBrowserOrPastedCodeEvent> events,
  required final Future<void> Function({required Uri redirectUri}) submitRedirect,
  required final Future<void> Function({required String code}) submitCode,
}) extends PluginAuthenticationOperation;

/// Link login needs nothing back: the user approves on the provider's page, and
/// the harness notices by itself. The link is private to this sign-in, so no
/// [PluginAuthenticationFailed.message] may contain it, as the bridge logs it.
final class const PluginAuthenticationLinkOperation({
  @override required final Stream<PluginAuthenticationLinkEvent> events,
}) extends PluginAuthenticationOperation;

sealed class const PluginAuthenticationEvent();

sealed class const PluginAuthenticationDeviceCodeEvent() implements PluginAuthenticationEvent;

sealed class const PluginAuthenticationBrowserEvent() implements PluginAuthenticationEvent;

sealed class const PluginAuthenticationPastedCodeEvent() implements PluginAuthenticationEvent;

sealed class const PluginAuthenticationBrowserOrPastedCodeEvent() implements PluginAuthenticationEvent;

sealed class const PluginAuthenticationLinkEvent() implements PluginAuthenticationEvent;

final class const PluginAuthenticationDeviceCodeChallenge({
  required final Uri verificationUri,
  required final String userCode,
}) extends PluginAuthenticationEvent implements PluginAuthenticationDeviceCodeEvent, PluginAuthenticationBrowserEvent;

final class const PluginAuthenticationBrowserChallenge({
  required final Uri authorizationUri,
  required final Uri expectedCallbackUri,
}) extends PluginAuthenticationEvent
    implements PluginAuthenticationBrowserEvent, PluginAuthenticationBrowserOrPastedCodeEvent;

/// [authorizationUri] is an absolute HTTPS sign-in page the user opens.
final class const PluginAuthenticationPastedCodeChallenge({required final Uri authorizationUri})
    extends PluginAuthenticationEvent
    implements PluginAuthenticationPastedCodeEvent, PluginAuthenticationBrowserOrPastedCodeEvent;

/// [authorizationUri] is an absolute HTTPS sign-in page on one of the provider's
/// own hosts. [matchingCode] is a code the page should show too, for the user to
/// compare; null when the harness prints none. With [showsHost] the app says
/// which site the page is on, for a harness whose page is on another brand's.
final class const PluginAuthenticationLinkChallenge({
  required final Uri authorizationUri,
  required final String? matchingCode,
  required final bool showsHost,
}) extends PluginAuthenticationEvent implements PluginAuthenticationLinkEvent;

/// The login finished. [suggestedLabel] is a name for a new account the
/// plugin read from the login, such as its email, or null.
final class const PluginAuthenticationCompleted({required final String? suggestedLabel})
    extends PluginAuthenticationEvent
    implements
        PluginAuthenticationDeviceCodeEvent,
        PluginAuthenticationBrowserEvent,
        PluginAuthenticationPastedCodeEvent,
        PluginAuthenticationBrowserOrPastedCodeEvent,
        PluginAuthenticationLinkEvent;

/// An added account's sign-in worked, but the harness on this computer is set
/// up with another credential (an API key, gateway or cloud provider) that
/// takes precedence, so the account would never be used. Nothing was stored.
final class const PluginAuthenticationAccountOverridden()
    extends PluginAuthenticationEvent
    implements
        PluginAuthenticationDeviceCodeEvent,
        PluginAuthenticationBrowserEvent,
        PluginAuthenticationPastedCodeEvent,
        PluginAuthenticationBrowserOrPastedCodeEvent;

final class const PluginAuthenticationFailed({required final String message})
    extends PluginAuthenticationEvent
    implements
        PluginAuthenticationDeviceCodeEvent,
        PluginAuthenticationBrowserEvent,
        PluginAuthenticationPastedCodeEvent,
        PluginAuthenticationBrowserOrPastedCodeEvent,
        PluginAuthenticationLinkEvent;
