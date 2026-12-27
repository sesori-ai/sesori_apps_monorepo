import "../../errors/remote_failure_reason.dart";

/// Whether the account's computer list is known, so an empty one can be told
/// from one that has not arrived.
sealed class const RegisteredBridgesLoad();

/// No answer yet: nobody asked, or the request is running.
final class const RegisteredBridgesPending() extends RegisteredBridgesLoad;

/// The published list is the auth server's.
final class const RegisteredBridgesLoaded() extends RegisteredBridgesLoad;

/// The first request failed, so there is no list to show.
final class const RegisteredBridgesLoadFailed({required final RemoteFailureReason reason})
    extends RegisteredBridgesLoad;
