/// Why a form was declined without asking the user.
enum PluginFormDeclineReason() {
  /// It asked for something secret, which would show and be kept in the chat.
  secret,

  /// It has something Sesori can't show.
  unsupported;

  /// Why a form whose JSON [schema] was refused can't be shown: secret when
  /// one of its fields is declared write-only or a password.
  static PluginFormDeclineReason ofSchema({required Object? schema}) => switch (schema) {
    {"properties": final Map<Object?, Object?> properties}
        when properties.values.any((property) => _isSecret(property: property)) =>
      secret,
    _ => unsupported,
  };

  static bool _isSecret({required Object? property}) => switch (property) {
    {"writeOnly": true} || {"format": "password"} => true,
    _ => false,
  };
}
