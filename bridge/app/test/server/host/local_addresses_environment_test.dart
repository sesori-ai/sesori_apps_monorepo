import "package:sesori_bridge/src/server/host/local_addresses_environment.dart";
import "package:test/test.dart";

void main() {
  const proxy = {"HTTP_PROXY": "http://proxy:1"};
  const local = "localhost,127.0.0.1,::1";

  test("changes nothing without a proxy", () {
    for (final environment in [
      <String, String>{},
      {"NO_PROXY": "internal"},
      {"HTTP_PROXY": "", "https_proxy": " "},
    ]) {
      expect(localAddressesEnvironment(environment: environment), isEmpty);
    }
  });

  test("adds the local addresses for every proxy variable, in both spellings", () {
    for (final name in ["HTTP_PROXY", "http_proxy", "HTTPS_PROXY", "https_proxy", "ALL_PROXY", "all_proxy"]) {
      expect(
        localAddressesEnvironment(environment: {name: "http://proxy:1"}),
        {"NO_PROXY": local, "no_proxy": local},
        reason: name,
      );
    }
  });

  test("keeps the user's entries from either spelling, once", () {
    for (final (own, expected) in [
      ({"NO_PROXY": "internal"}, "internal,$local"),
      ({"no_proxy": "internal"}, "internal,$local"),
      ({"NO_PROXY": "a, b", "no_proxy": "b c"}, "a,b,c,$local"),
      ({"NO_PROXY": "127.0.0.1,a"}, "127.0.0.1,a,localhost,::1"),
      ({"NO_PROXY": "*"}, "*"),
      ({"NO_PROXY": "a", "no_proxy": "*"}, "*"),
    ]) {
      expect(
        localAddressesEnvironment(environment: {...proxy, ...own}),
        {"NO_PROXY": expected, "no_proxy": expected},
        reason: "$own",
      );
    }
  });
}
