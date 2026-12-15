import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("BridgeSettingUpdate", () {
    test("cadence variant round trips with its discriminator", () {
      const update = BridgeSettingUpdate.pullRequestRefreshInterval(intervalSeconds: 45);

      expect(
        update.toJson(),
        {"type": "pullRequestRefreshInterval", "intervalSeconds": 45},
      );
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("cadence interval rejects missing, null, non-numeric, and fractional values", () {
      for (final intervalSeconds in <Object?>[null, "45", 45.5]) {
        expect(
          () => BridgeSettingUpdate.fromJson({
            "type": "pullRequestRefreshInterval",
            "intervalSeconds": intervalSeconds,
          }),
          throwsFormatException,
        );
      }
      expect(
        () => BridgeSettingUpdate.fromJson(const {"type": "pullRequestRefreshInterval"}),
        throwsFormatException,
      );
    });

    test("yolo variant round trips with its discriminator", () {
      const update = BridgeSettingUpdate.yolo(enabled: true);

      expect(update.toJson(), {"type": "yolo", "enabled": true});
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("yolo enabled rejects missing, null, and non-boolean values", () {
      for (final enabled in <Object?>[null, "true", 1]) {
        expect(
          () => BridgeSettingUpdate.fromJson({"type": "yolo", "enabled": enabled}),
          throwsA(isA<TypeError>()),
        );
      }
      expect(() => BridgeSettingUpdate.fromJson(const {"type": "yolo"}), throwsA(isA<TypeError>()));
    });

    test("session-open warm-up variant round trips with its discriminator", () {
      const update = BridgeSettingUpdate.warmUpPluginsOnSessionOpen(enabled: false);

      expect(update.toJson(), {"type": "warmUpPluginsOnSessionOpen", "enabled": false});
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("session-open warm-up rejects missing, null, and non-boolean values", () {
      for (final enabled in <Object?>[null, "true", 1]) {
        expect(
          () => BridgeSettingUpdate.fromJson({"type": "warmUpPluginsOnSessionOpen", "enabled": enabled}),
          throwsA(isA<TypeError>()),
        );
      }
      expect(
        () => BridgeSettingUpdate.fromJson(const {"type": "warmUpPluginsOnSessionOpen"}),
        throwsA(isA<TypeError>()),
      );
    });

    test("tool group variant round trips with its discriminator", () {
      const update = BridgeSettingUpdate.toolGroup(id: "tasks", enabled: false);

      expect(update.toJson(), {"type": "toolGroup", "id": "tasks", "enabled": false});
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("agent tools variant round trips with its discriminator", () {
      const update = BridgeSettingUpdate.agentTools(enabled: false);

      expect(update.toJson(), {"type": "agentTools", "enabled": false});
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("release track variant round trips with its discriminator", () {
      const update = BridgeSettingUpdate.releaseTrack(track: BridgeReleaseTrack.internal);

      expect(update.toJson(), {"type": "releaseTrack", "track": "internal"});
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("release track a build does not know decodes as unknown", () {
      expect(
        BridgeSettingUpdate.fromJson(const {"type": "releaseTrack", "track": "beta"}),
        const BridgeSettingUpdate.releaseTrack(track: BridgeReleaseTrack.unknown),
      );
    });

    test("prevent sleep variant round trips with its discriminator", () {
      const update = BridgeSettingUpdate.preventSleep(enabled: false);

      expect(update.toJson(), {"type": "preventSleep", "enabled": false});
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("check-ins variant round trips, with no quiet hours left out", () {
      const update = BridgeSettingUpdate.checkIns(
        settings: CheckInSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 0),
      );

      expect(update.toJson(), {
        "type": "checkIns",
        "settings": {"cadenceMinutes": 60, "dailyCheckInCap": 0, "autoContinueAfterQuota": true},
      });
      expect(BridgeSettingUpdate.fromJson(update.toJson()), update);
    });

    test("check-ins settings reject a fractional cadence", () {
      expect(
        () => BridgeSettingUpdate.fromJson(const {
          "type": "checkIns",
          "settings": {"cadenceMinutes": 60.5, "dailyCheckInCap": 3},
        }),
        throwsFormatException,
      );
    });

    test("unknown setting types degrade to an explicit variant", () {
      expect(
        BridgeSettingUpdate.fromJson(const {"type": "futureSetting", "enabled": true}),
        const BridgeSettingUpdate.unknown(),
      );
    });
  });

  group("BridgeSettingUpdateRejection", () {
    test("cadence range rejection round trips with its discriminator", () {
      const rejection = BridgeSettingUpdateRejection.pullRequestRefreshIntervalOutOfRange(
        minimumIntervalSeconds: 15,
        maximumIntervalSeconds: 3600,
      );

      expect(
        rejection.toJson(),
        {
          "type": "pullRequestRefreshIntervalOutOfRange",
          "minimumIntervalSeconds": 15,
          "maximumIntervalSeconds": 3600,
        },
      );
      expect(BridgeSettingUpdateRejection.fromJson(rejection.toJson()), rejection);
    });

    test("range fields reject non-integer values", () {
      for (final field in ["minimumIntervalSeconds", "maximumIntervalSeconds"]) {
        expect(
          () => BridgeSettingUpdateRejection.fromJson({
            "type": "pullRequestRefreshIntervalOutOfRange",
            "minimumIntervalSeconds": 15,
            "maximumIntervalSeconds": 3600,
            field: 15.5,
          }),
          throwsFormatException,
        );
      }
    });

    test("unknown rejection types degrade to an explicit variant", () {
      expect(
        BridgeSettingUpdateRejection.fromJson(const {"type": "futureRejection"}),
        const BridgeSettingUpdateRejection.unknown(),
      );
    });
  });
}
