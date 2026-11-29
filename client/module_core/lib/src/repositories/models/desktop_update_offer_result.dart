import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

/// The outcome of reading or changing a Desktop-supervised bridge's update
/// offer.
sealed class const DesktopUpdateOfferResult();

/// The bridge answered with its current [offer].
final class const DesktopUpdateOfferLoaded({required final DesktopUpdateOffer offer}) extends DesktopUpdateOfferResult;

/// The bridge has no update routes: a command-line bridge, or one older than
/// them.
final class const DesktopUpdateOfferUnsupported() extends DesktopUpdateOfferResult;

/// The bridge refused a restart because Desktop no longer has an update ready.
final class const DesktopUpdateNotReady() extends DesktopUpdateOfferResult;

final class const DesktopUpdateOfferFailure({required final ApiError error}) extends DesktopUpdateOfferResult;
