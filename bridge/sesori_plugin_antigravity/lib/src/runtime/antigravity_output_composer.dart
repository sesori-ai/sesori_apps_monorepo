import "package:acp_plugin/acp_plugin.dart";

import "../repositories/mappers/antigravity_stderr_mapper.dart";

/// Per-process interception; the ACP client still owns buffering and teardown.
class const AntigravityOutputComposer({required final AntigravityStderrMapper stderrMapper}) {
  AcpOutputInterceptors compose() => (
    stdout: null,
    stderr: AcpOutputInterceptor(maxLineBytes: 65536, consumeLine: stderrMapper.consumeLine),
  );
}
