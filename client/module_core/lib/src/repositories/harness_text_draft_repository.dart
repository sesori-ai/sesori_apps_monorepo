import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../foundation/models/harness_text_edit.dart";

/// What the user typed in each computer's harness settings and that computer
/// does not have yet. They live in memory only, so an edit that could not be
/// saved opens with the same words again until it is saved, the user cancels
/// it or signs out, or the app quits.
@lazySingleton
class HarnessTextDraftRepository({required final AuthSession _authSession}) {
  final Map<({String? bridgeId, HarnessTextEdit edit}), String> _texts = {};
  late final StreamSubscription<AuthState> _authStates;

  this {
    _authStates = _authSession.authStateStream.listen((state) {
      if (state is AuthUnauthenticated) _texts.clear();
    });
  }

  String? get({required String? bridgeId, required HarnessTextEdit edit}) => _texts[(bridgeId: bridgeId, edit: edit)];

  void save({required String? bridgeId, required HarnessTextEdit edit, required String text}) =>
      _texts[(bridgeId: bridgeId, edit: edit)] = text;

  void remove({required String? bridgeId, required HarnessTextEdit edit}) =>
      _texts.remove((bridgeId: bridgeId, edit: edit));

  @disposeMethod
  Future<void> dispose() => _authStates.cancel();
}
