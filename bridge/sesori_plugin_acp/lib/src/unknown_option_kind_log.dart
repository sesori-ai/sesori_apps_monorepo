import "dart:math" show min;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "acp_protocol.dart";
import "acp_stdio_client.dart";

const _acpKinds = {"allow_once", "allow_always", "reject_once", "reject_always"};

final Set<(String, String)> _logged = {};

/// Logs that [harness] offered an approval option of a [kind] Sesori doesn't
/// know, once per kind and bridge start. The kind comes from outside, so it is
/// cut to 40 characters and to those of a plain name. An option's label and id
/// never belong here: they can hold the command.
void logUnknownOptionKind({required String harness, required String kind}) {
  final name = kind.substring(0, min(kind.length, 40)).replaceAll(RegExp("[^A-Za-z0-9_-]"), "_");
  if (_logged.add((harness, name))) Log.w("[$harness] unknown approval option kind: $name");
}

/// [logUnknownOptionKind] for each option of an ACP permission [request].
void logUnknownAcpOptionKinds({required String harness, required AcpServerRequest request}) {
  if (request.method != AcpMethods.sessionRequestPermission) return;
  if (request.params["options"] case final List<dynamic> options) {
    for (final option in options) {
      if (option case {"kind": final String kind} when !_acpKinds.contains(kind)) {
        logUnknownOptionKind(harness: harness, kind: kind);
      }
    }
  }
}
