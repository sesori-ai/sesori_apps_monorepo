import "dart:io";

import "package:sesori_bridge/src/api/public_internet_address.dart";
import "package:test/test.dart";

void main() {
  for (final (address, isPublic) in [
    ("93.184.216.34", true),
    ("198.18.0.1", true),
    ("0.0.0.0", false),
    ("10.0.0.1", false),
    ("127.0.0.1", false),
    ("169.254.1.1", false),
    ("172.15.255.255", true),
    ("172.16.0.1", false),
    ("172.31.255.255", false),
    ("172.32.0.1", true),
    ("192.168.1.1", false),
    ("224.0.0.1", false),
    ("255.255.255.255", false),
    // 100.64.0.0/10, shared by the customers of a provider.
    ("100.63.255.255", true),
    ("100.64.0.1", false),
    ("100.127.255.255", false),
    ("100.128.0.1", true),
    ("2606:4700::1111", true),
    ("::", false),
    ("::1", false),
    ("fe80::1", false),
    ("fd00::1", false),
    ("ff02::1", false),
    // An IPv4 address in IPv6 form is what that one is.
    ("::ffff:93.184.216.34", true),
    ("::ffff:192.168.1.1", false),
    ("::ffff:127.0.0.1", false),
    ("::93.184.216.34", false),
    ("64:ff9b::5db8:d822", true),
    ("64:ff9b::c0a8:101", false),
    ("64:ff9b:1::5db8:d822", false),
    // 6to4 can wrap a private one.
    ("2002:5db8:d822::1", false),
    ("2002:c0a8:101::1", false),
  ]) {
    test("$address is ${isPublic ? "" : "not "}public", () {
      expect(PublicInternetAddress.matches(address: InternetAddress(address)), isPublic);
    });
  }
}
