import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("RelayMessage.keyExchange", () {
    test("round-trips the v2 fields", () {
      const original = RelayMessage.keyExchange(publicKey: "ephemeral", deviceKey: "device", signature: "sig");
      final json = original.toJson();

      expect(
        json,
        equals({"type": "key_exchange", "publicKey": "ephemeral", "deviceKey": "device", "signature": "sig"}),
      );
      expect(RelayMessage.fromJson(json), equals(original));
    });

    test("encodes a legacy exchange exactly as v1.16 apps do", () {
      const legacy = RelayMessage.keyExchange(publicKey: "ephemeral", deviceKey: null, signature: null);

      expect(legacy.toJson(), equals({"type": "key_exchange", "publicKey": "ephemeral"}));
    });

    test("parses a v1.16 exchange without the v2 fields", () {
      final parsed = RelayMessage.fromJson(const {"type": "key_exchange", "publicKey": "ephemeral"});

      expect(parsed, equals(const RelayMessage.keyExchange(publicKey: "ephemeral", deviceKey: null, signature: null)));
    });
  });

  group("RelayMessage.ready", () {
    test("round-trips the v2 fields", () {
      const original = RelayMessage.ready(
        publicKey: "ephemeral",
        roomKey: "room",
        bridgeId: "br_abc12345",
        identityKey: "identity",
        signature: "sig",
      );

      expect(RelayMessage.fromJson(original.toJson()), equals(original));
    });

    test("encodes a legacy ready exactly as v1.16 bridges do", () {
      const legacy = RelayMessage.ready(
        publicKey: "ephemeral",
        roomKey: "room",
        bridgeId: null,
        identityKey: null,
        signature: null,
      );

      expect(legacy.toJson(), equals({"type": "ready", "publicKey": "ephemeral", "roomKey": "room"}));
    });

    test("parses a v1.16 ready without the v2 fields", () {
      final parsed = RelayMessage.fromJson(const {"type": "ready", "publicKey": "ephemeral", "roomKey": "room"});

      expect(parsed, isA<RelayReady>().having((ready) => ready.signature, "signature", isNull));
    });
  });

  group("RelayMessage.keyExchangeRejected", () {
    test("round-trips every known reason with snake_case values", () {
      const wire = {
        KeyExchangeRejectedReason.invalidSignature: "invalid_signature",
        KeyExchangeRejectedReason.unknownDeviceKey: "unknown_device_key",
        KeyExchangeRejectedReason.legacyClientRefused: "legacy_client_refused",
        KeyExchangeRejectedReason.directoryUnavailable: "directory_unavailable",
        KeyExchangeRejectedReason.unknown: "unknown",
      };
      expect(wire.keys, unorderedEquals(KeyExchangeRejectedReason.values));

      wire.forEach((reason, value) {
        final original = RelayMessage.keyExchangeRejected(reason: reason);
        final json = original.toJson();

        expect(json, equals({"type": "key_exchange_rejected", "reason": value}));
        expect(RelayMessage.fromJson(json), equals(original));
      });
    });

    test("parses a reason this app does not know as unknown", () {
      final parsed = RelayMessage.fromJson(const {"type": "key_exchange_rejected", "reason": "account_suspended"});

      expect(parsed, equals(const RelayMessage.keyExchangeRejected(reason: KeyExchangeRejectedReason.unknown)));
    });
  });
}
