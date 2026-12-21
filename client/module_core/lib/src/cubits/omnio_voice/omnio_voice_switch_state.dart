/// Whether the Omnio voice test's developer switch shows, and where it
/// stands.
sealed class const OmnioVoiceSwitchState();

/// The auth server has not said yet whether this account may use the test.
final class const OmnioVoiceSwitchChecking() extends OmnioVoiceSwitchState;

/// This account may not use the test, or the check failed.
final class const OmnioVoiceSwitchHidden() extends OmnioVoiceSwitchState;

/// This account may use the test, and the switch is [enabled] or not.
final class const OmnioVoiceSwitchShown({required final bool enabled}) extends OmnioVoiceSwitchState;
