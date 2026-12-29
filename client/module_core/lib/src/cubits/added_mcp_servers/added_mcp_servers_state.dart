import "package:sesori_shared/sesori_shared.dart";

sealed class const AddedMcpServersState();

/// No Sesori profile is open.
final class const AddedMcpServersNoProfile() extends AddedMcpServersState;

final class const AddedMcpServersLoading() extends AddedMcpServersState;

final class const AddedMcpServersFailed() extends AddedMcpServersState;

final class const AddedMcpServersReady({
  required final String profileId,
  required final List<AddedMcpServerSummary> servers,

  /// The servers whose removal is on its way to the bridge, by id.
  required final Set<String> removing,
}) extends AddedMcpServersState;
