import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  final now = DateTime(2026, 5, 4, 14, 40);
  int at({required int minutes}) => now.add(Duration(minutes: minutes)).millisecondsSinceEpoch;
  SecretPermissionNow read({
    required SesoriSecretPermission? permission,
    bool alwaysAllowed = false,
    List<String>? usableBy = const ["Orders", "Sesori"],
  }) => secretPermissionNow(
    secret: SesoriSecretSummary(
      id: "s1",
      title: "Shop key",
      note: null,
      form: PageSecretForm.key,
      retention: PageSecretRetention.persistent,
      askedBy: "Orders",
      usableBy: usableBy,
      receivedAt: 0,
      expiresAt: null,
      lastUsedAt: null,
      alwaysAllowed: alwaysAllowed,
      permission: permission,
    ),
    now: now,
  );
  SesoriSecretPermission times(Map<String, int> untils) => SesoriSecretPermission.forTime(
    times: [for (final MapEntry(:key, :value) in untils.entries) SesoriSecretTime(agentName: key, until: value)],
  );

  test("an older bridge knows only always or ask", () {
    expect(read(permission: null, alwaysAllowed: true), isA<SecretAlwaysAllowedNow>());
    expect(read(permission: null), isA<SecretAsksNow>().having((it) => it.endedAt, "endedAt", null));
  });

  test("a kind this app doesn't know is never allowed, whatever else the bridge says", () {
    expect(
      read(permission: const SesoriSecretPermission.unknown(), alwaysAllowed: true),
      isA<SecretPermissionUnknownNow>(),
    );
  });

  test("one end counts for all only when every agent has it", () {
    int? forAll(SesoriSecretPermission permission) => switch (read(permission: permission)) {
      SecretAllowedForTimeNow(:final untilForAll) => untilForAll,
      final other => fail("$other"),
    };
    expect(forAll(times({"Orders": at(minutes: 60), "Sesori": at(minutes: 60)})), at(minutes: 60));
    expect(forAll(times({"Orders": at(minutes: 60), "Sesori": at(minutes: 90)})), null);
    expect(forAll(times({"Orders": at(minutes: 60)})), null);
  });

  test("a time that is up asks again, for one agent and for all", () {
    expect(
      read(permission: times({"Orders": at(minutes: 0), "Sesori": at(minutes: 1)})),
      isA<SecretAllowedForTimeNow>()
          .having((it) => it.times.single.agentName, "still allowed", "Sesori")
          .having((it) => it.untilForAll, "untilForAll", null),
    );
    expect(
      read(permission: times({"Orders": at(minutes: -5), "Sesori": at(minutes: 0)})),
      isA<SecretAsksNow>().having((it) => it.endedAt, "endedAt", at(minutes: 0)),
    );
  });
}
