import "package:sesori_shared/sesori_shared.dart";

import "../l10n/app_localizations.dart";

/// The name shown for [project]: "No project" for the bridge's project of
/// folderless sessions, otherwise its [projectOwnName], the one a session
/// list's search matches.
String projectDisplayName({required AppLocalizations loc, required ProjectSummary project}) {
  if (project.kind == ProjectKind.scratch) return loc.projectPickerNoProject;
  return projectOwnName(project: project) ?? loc.projectListDefaultName;
}
