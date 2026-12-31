import "package:sesori_shared/sesori_shared.dart" show PageSecretForm, PageSecretRetention;

import "secret_permission.dart";

/// What the user typed on a secret question. Never serialized, logged or
/// printed: it has no `toJson`, and its `toString` is [Object]'s.
sealed class const SecretValue() {
  PageSecretForm get form;

  /// The environment a command run with it gets: `SESORI_SECRET` for a key,
  /// `SESORI_USERNAME` and `SESORI_PASSWORD` for a login.
  Map<String, String> get environment;
}

/// A [PageSecretForm.key] secret.
final class const SecretKeyValue({required final String key}) extends SecretValue {
  @override
  PageSecretForm get form => PageSecretForm.key;

  @override
  Map<String, String> get environment => {"SESORI_SECRET": key};
}

/// A [PageSecretForm.usernamePassword] secret.
final class const SecretLoginValue({required final String username, required final String password})
    extends SecretValue {
  @override
  PageSecretForm get form => PageSecretForm.usernamePassword;

  @override
  Map<String, String> get environment => {"SESORI_USERNAME": username, "SESORI_PASSWORD": password};
}

/// A secret kept under the name [title], and the sessions its id was told to:
/// only they may use it.
final class const StoredSecret({
  required final String id,
  required final SecretValue value,
  required final String title,

  /// What it is for, as the agent or the user wrote it.
  required final String? note,

  /// [PageSecretRetention.persistent] is kept in the secret store; any other
  /// retention, [PageSecretRetention.unknown] included, is kept in memory.
  required final PageSecretRetention retention,
  required final Set<String> receiverSessionIds,
  required final DateTime receivedAt,

  /// Which of its receivers' runs with it skip approval. Kept with the
  /// secret, so it ends with it.
  required final SecretPermission permission,

  /// The names it had before, as [comparableSecretName] gives them.
  required final Set<String> formerNames,

  /// When a run with it last started; null before the first.
  required final DateTime? lastUsedAt,
}) {
  StoredSecret usedAt({required DateTime at}) => _copyWith(
    title: title,
    note: note,
    receiverSessionIds: receiverSessionIds,
    permission: permission,
    formerNames: formerNames,
    lastUsedAt: at,
  );

  StoredSecret withPermission({required SecretPermission permission}) => _copyWith(
    title: title,
    note: note,
    receiverSessionIds: receiverSessionIds,
    permission: permission,
    formerNames: formerNames,
    lastUsedAt: lastUsedAt,
  );

  /// This secret named [title] with [note]; the name it had joins
  /// [formerNames].
  StoredSecret withLabel({required String title, required String? note}) => _copyWith(
    title: title,
    note: note,
    receiverSessionIds: receiverSessionIds,
    permission: permission,
    formerNames: title == this.title ? formerNames : {...formerNames, comparableSecretName(name: this.title)},
    lastUsedAt: lastUsedAt,
  );

  /// This secret with the session [from] among its receivers replaced by [to].
  StoredSecret withReceiverMoved({required String from, required String to}) => _copyWith(
    title: title,
    note: note,
    receiverSessionIds: movedReceivers(receivers: receiverSessionIds, from: from, to: to),
    permission: permission,
    formerNames: formerNames,
    lastUsedAt: lastUsedAt,
  );

  StoredSecret _copyWith({
    required String title,
    required String? note,
    required Set<String> receiverSessionIds,
    required SecretPermission permission,
    required Set<String> formerNames,
    required DateTime? lastUsedAt,
  }) => StoredSecret(
    id: id,
    value: value,
    title: title,
    note: note,
    retention: retention,
    receiverSessionIds: receiverSessionIds,
    receivedAt: receivedAt,
    permission: permission,
    formerNames: formerNames,
    lastUsedAt: lastUsedAt,
  );
}

/// [name] as two secret names are compared: the same for names told apart by
/// neither case, spacing nor an emoji's invisible parts.
String comparableSecretName({required String name}) =>
    name.replaceAll(RegExp("[\u200D\uFE0F]"), "").trim().toLowerCase().replaceAll(RegExp(r"\s+"), " ");

/// A persistent secret this computer's secret store could not give back on
/// this start, as when the keychain is locked: kept, but unusable until a
/// start where the store opens.
final class const LockedSecret({
  required final String id,
  required final String title,
  required final Set<String> formerNames,
  required final Set<String> receiverSessionIds,
}) {
  /// This secret with the session [from] among its receivers replaced by [to].
  LockedSecret withReceiverMoved({required String from, required String to}) => LockedSecret(
    id: id,
    title: title,
    formerNames: formerNames,
    receiverSessionIds: movedReceivers(receivers: receiverSessionIds, from: from, to: to),
  );
}

/// [receivers] with the session [from] replaced by [to].
Set<String> movedReceivers({required Set<String> receivers, required String from, required String to}) => {
  for (final id in receivers) id == from ? to : id,
};
