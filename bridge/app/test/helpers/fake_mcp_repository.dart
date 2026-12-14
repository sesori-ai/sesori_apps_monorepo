import "package:sesori_bridge/src/repositories/mcp_repository.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Answers every inventory read with [inventory]; any other call fails.
class FakeMcpRepository({var McpInventoryResult inventory = const McpInventoryResult.unknown()})
    implements McpRepository {
  final List<(String, McpScope)> inventoryReads = [];

  @override
  Future<McpInventoryResult> getInventory({required String pluginId, required McpScope scope}) async {
    inventoryReads.add((pluginId, scope));
    return inventory;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
