/// Whether the auth server takes issue reports (`POST /issue-reports`). While
/// false, the app hides Settings › Report an issue and the bridge neither
/// lists nor runs `report_issue`.
///
/// Set it to true once sesori-ai/sesori_auth_server#136 is deployed.
const bool issueReportsEnabled = false;
