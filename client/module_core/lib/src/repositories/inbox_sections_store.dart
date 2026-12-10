import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";

import "../foundation/models/inbox_settled_section.dart";
import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";

/// Remembers which settled inbox lists the user unfolded, per profile on each
/// computer. An ordinary plaintext device preference that survives logout.
@lazySingleton
class InboxSectionsStore({required final PersisterRepository _persister}) {
  /// The sections of [profileId]'s inbox on [bridgeId] the user left
  /// unfolded. A section never toggled, or one storage fails to read, is
  /// folded.
  Future<Set<InboxSettledSection>> readExpanded({required String bridgeId, required String profileId}) async {
    try {
      return {
        for (final section in InboxSettledSection.values)
          if (await _persister.readBoolOrDefault(
            key: InboxSettledExpandedKey(bridgeId: bridgeId, profileId: profileId, section: section),
            defaultValue: false,
          ))
            section,
      };
    } on Object catch (error, stackTrace) {
      logw("Failed to read the unfolded inbox sections", error, stackTrace);
      return const {};
    }
  }

  /// A failed write only costs the choice its persistence, so it is logged
  /// rather than surfaced.
  Future<void> writeExpanded({
    required String bridgeId,
    required String profileId,
    required InboxSettledSection section,
    required bool expanded,
  }) async {
    try {
      await _persister.writeBool(
        key: InboxSettledExpandedKey(bridgeId: bridgeId, profileId: profileId, section: section),
        value: expanded,
      );
    } on Object catch (error, stackTrace) {
      logw("Failed to persist an unfolded inbox section", error, stackTrace);
    }
  }
}
