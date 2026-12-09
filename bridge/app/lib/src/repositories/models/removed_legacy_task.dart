import "package:sesori_shared/sesori_shared.dart" show TaskSchedule;

/// A 1.x scheduled task the update deleted, which [profileId]'s orchestrator
/// is still to be told of.
final class const RemovedLegacyTask({
  required final String profileId,
  required final String name,
  required final TaskSchedule schedule,
  required final String timeZone,
});
