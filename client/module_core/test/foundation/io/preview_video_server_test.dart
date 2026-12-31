import "dart:io";
import "dart:typed_data";

import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  /// Two whole parts of four bytes and a short one.
  final file = Uint8List.fromList([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
  late List<int> partsRead;
  late bool hasParts;
  late PreviewVideoSession session;
  late HttpClient client;

  setUp(() async {
    partsRead = [];
    hasParts = true;
    session = await PreviewVideoServer().start(
      byteLength: file.length,
      partBytes: 4,
      mime: "video/mp4",
      readPart: ({required part}) async {
        partsRead.add(part);
        final end = part * 4 + 4;
        return hasParts ? Uint8List.sublistView(file, part * 4, end < file.length ? end : file.length) : null;
      },
    );
    client = HttpClient();
    addTearDown(() async {
      client.close(force: true);
      await session.close();
    });
  });

  Future<({int status, String? range, List<int> bytes})> get({
    required String? range,
    String method = "GET",
    String? path,
  }) async {
    final request = await client.openUrl(method, path == null ? session.address : session.address.replace(path: path));
    if (range != null) request.headers.set(HttpHeaders.rangeHeader, range);
    final response = await request.close();
    return (
      status: response.statusCode,
      range: response.headers.value(HttpHeaders.contentRangeHeader),
      bytes: [for (final chunk in await response.toList()) ...chunk],
    );
  }

  for (final (asked, answered, bytes) in [
    ("bytes=0-1", "bytes 0-1/10", [0, 1]),
    // Never more than the rest of one part.
    ("bytes=0-9", "bytes 0-3/10", [0, 1, 2, 3]),
    ("bytes=5-", "bytes 5-7/10", [5, 6, 7]),
    ("bytes=8-100", "bytes 8-9/10", [8, 9]),
    (null, "bytes 0-3/10", [0, 1, 2, 3]),
  ]) {
    test("answers ${asked ?? "no range"} with $answered", () async {
      final answer = await get(range: asked);
      expect([answer.status, answer.range, answer.bytes], [206, answered, bytes]);
      expect(partsRead, hasLength(1));
    });
  }

  for (final (asked, status) in [("bytes=10-", 416), ("bytes=-5", 416), ("bytes=3-1", 400), ("nonsense", 416)]) {
    test("refuses $asked", () async {
      expect((await get(range: asked)).status, status);
      expect(partsRead, isEmpty);
    });
  }

  test("answers only at its own address, and only to GET", () async {
    expect((await get(range: null, path: "/")).status, 404);
    expect((await get(range: null, path: "${session.address.path}x")).status, 404);
    expect((await get(range: null, method: "POST")).status, 404);
    expect(partsRead, isEmpty);
  });

  test("listens on this device only, at a new address each time", () async {
    expect(session.address.host, "127.0.0.1");
    expect(session.address.path, matches(RegExp(r"^/[0-9a-f]{64}$")));
    final other = await PreviewVideoServer().start(
      byteLength: 1,
      partBytes: 1,
      mime: "video/mp4",
      readPart: ({required part}) async => null,
    );
    addTearDown(other.close);
    expect(other.address.path, isNot(session.address.path));
  });

  test("drops the request when there is no such part any more", () async {
    hasParts = false;
    await expectLater(get(range: "bytes=0-"), throwsA(isA<HttpException>()));
  });

  test("nothing answers once closed", () async {
    await session.close();
    await expectLater(get(range: "bytes=0-"), throwsA(isA<SocketException>()));
  });
}
