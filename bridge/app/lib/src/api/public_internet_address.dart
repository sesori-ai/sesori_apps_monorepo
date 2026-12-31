import "dart:io";

/// Which addresses are on the internet, not on this computer, in its local
/// network or in a range kept for special uses. 198.18.0.0/15 counts, because
/// some VPN apps answer every name with an address of it.
abstract final class const PublicInternetAddress() {
  static bool matches({required InternetAddress address}) {
    final bytes = address.rawAddress;
    if (bytes.length == 4) return _isPublicV4(bytes: bytes);
    final v4 = bytes.sublist(12);
    // An IPv4 address in IPv6 form: mapped (::ffff:0:0/96), or through the
    // translator of a network that has only IPv6 (64:ff9b::/96).
    if (bytes.take(10).every((byte) => byte == 0) && bytes[10] == 0xff && bytes[11] == 0xff) {
      return _isPublicV4(bytes: v4);
    }
    if (bytes[0] == 0x00 && bytes[1] == 0x64 && bytes[2] == 0xff && bytes[3] == 0x9b) {
      return bytes.sublist(4, 12).every((byte) => byte == 0) && _isPublicV4(bytes: v4);
    }
    // Only 2000::/3 is given out for the internet; without 6to4 (2002::/16),
    // which can wrap a private IPv4 address.
    return bytes[0] & 0xe0 == 0x20 && !(bytes[0] == 0x20 && bytes[1] == 0x02);
  }

  static bool _isPublicV4({required List<int> bytes}) => switch ((bytes[0], bytes[1])) {
    (0 || 10 || 127, _) => false,
    (100, >= 64 && < 128) => false,
    (169, 254) => false,
    (172, >= 16 && < 32) => false,
    (192, 168) => false,
    (>= 224, _) => false,
    _ => true,
  };
}
