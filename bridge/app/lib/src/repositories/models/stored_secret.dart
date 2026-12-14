import "package:sesori_shared/sesori_shared.dart" show PageSecretForm, PageSecretRetention;

/// What the user typed on a secret question. Never serialized, logged or
/// printed: it has no `toJson`, and its `toString` is [Object]'s.
sealed class const SecretValue() {
  PageSecretForm get form;
}

/// A [PageSecretForm.key] secret.
final class const SecretKeyValue({required final String key}) extends SecretValue {
  @override
  PageSecretForm get form => PageSecretForm.key;
}

/// A [PageSecretForm.usernamePassword] secret.
final class const SecretLoginValue({required final String username, required final String password})
    extends SecretValue {
  @override
  PageSecretForm get form => PageSecretForm.usernamePassword;
}

/// A secret the user gave on question [title], and the sessions its id was
/// told to: only they may use it, and only they may forget an ephemeral one.
final class const StoredSecret({
  required final String id,
  required final SecretValue value,
  required final PageSecretRetention retention,
  required final String title,
  required final Set<String> receiverSessionIds,
  required final DateTime receivedAt,
});
