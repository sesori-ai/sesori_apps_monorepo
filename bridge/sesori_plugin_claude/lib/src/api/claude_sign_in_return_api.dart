import "dart:io" as io;

/// Opens the sign-in page's return at the address Claude Code listens on.
class ClaudeSignInReturnApi({final Duration _budget = const Duration(seconds: 20)}) {
  /// The answer's status code. A redirect isn't followed: it only leads to a
  /// page for the user.
  ///
  /// Errors can name [returnUri], which holds a one-time code: never log them.
  Future<int> open({required Uri returnUri}) async {
    // The local return address is always fetched directly.
    final client = io.HttpClient()..findProxy = (_) => "DIRECT";
    try {
      return await _get(client: client, uri: returnUri).timeout(_budget);
    } finally {
      client.close(force: true);
    }
  }

  Future<int> _get({required io.HttpClient client, required Uri uri}) async {
    final request = await client.getUrl(uri);
    request.followRedirects = false;
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  }
}
