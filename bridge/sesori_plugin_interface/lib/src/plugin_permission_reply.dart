/// Reply to a permission request from the AI assistant.
///
/// Mirrors the OpenCode `Permission.Reply` enum:
/// - [once] — approve just this one tool call
/// - [always] — approve future requests matching the suggested patterns for the rest of the session
/// - [reject] — deny the request
enum PluginPermissionReply() {
  once,
  always,
  reject,
}

/// What a step shows, in place of the harness's own wording, when the user
/// refused it in Sesori. The bridge uses it only where it is certain the user
/// refused that exact step (it replied [PluginPermissionReply.reject] for it),
/// so it never claims a refusal it is unsure of. It is a "not run" text: see
/// `PluginToolStateMapping` in the app, which keeps such texts on every kind of
/// step, not only shell commands.
const String permissionRefusedNotRunText = "You didn't allow this step";
