import "package:sesori_shared/sesori_shared.dart";

/// One pick on the new-profile screen: adding the profile [profileName] with
/// its orchestrator on the harness [pluginId]. Each pick is its own attempt,
/// compared by identity, so an older add can never close a newer screen.
final class SesoriProfileAddAttempt({required final String profileName, required final String pluginId});

/// The profile [profile] that the bridge kept for [attempt], whose answer the
/// app never got, found by a later load and opened.
typedef SesoriKeptProfileAdd = ({SesoriProfileAddAttempt attempt, SesoriProfileSummary profile});
