import "dart:async";
import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/added_mcp_client.dart";
import "package:sesori_bridge/src/api/added_mcp_sign_in_api.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/added_mcp_connection_repository.dart";
import "package:sesori_bridge/src/repositories/added_mcp_sign_in_repository.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge/src/routing/cancel_added_mcp_sign_in_handler.dart";
import "package:sesori_bridge/src/routing/finish_added_mcp_sign_in_handler.dart";
import "package:sesori_bridge/src/routing/start_added_mcp_sign_in_handler.dart";
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:sesori_bridge/src/services/added_mcp_sign_in_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/added_mcp_test_support.dart";
import "../../helpers/inbox_test_support.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/secret_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stub_mcp_server.dart";
import "../../helpers/stub_sign_in_server.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

void main() {
  late FakeOsSecretStorageApi storage;
  late AppDatabase database;
  late StubMcpServer mcp;
  late StubSignInServer signInServer;
  late AddedMcpServerService servers;
  late AddedMcpSignInService signIns;

  /// What the names of the sign-in servers lead to.
  late List<InternetAddress> found;
  SocketException? lookupFailure;

  Future<void> startServices({
    bool hasSecretStore = true,
    Duration openLimit = AddedMcpSignInService.defaultOpenLimit,
  }) async {
    storage = FakeOsSecretStorageApi(available: hasSecretStore);
    final agents = await loadTestSesoriAgents(database: database);
    final notices = ScriptedSessionNotices();
    final repository = await loadTestAddedMcpServers(database: database, storage: storage);
    servers = AddedMcpServerService(
      servers: repository,
      connections: AddedMcpConnectionRepository(
        createClient: AddedMcpClient.new,
        useLimit: const Duration(seconds: 10),
        idleLimit: const Duration(minutes: 1),
      ),
      tokens: testAddedMcpTokens(servers: repository, clock: clock),
      agents: agents,
      notices: notices,
    );
    addTearDown(servers.dispose);
    signIns = AddedMcpSignInService(
      signIns: AddedMcpSignInRepository(
        api: AddedMcpSignInApi(
          limit: AddedMcpSignInApi.defaultLimit,
          lookup: (host) async => switch ((InternetAddress.tryParse(host), lookupFailure)) {
            (final literal?, _) => [literal],
            (null, final failure?) => throw failure,
            (null, null) => found,
          },
        ),
        clock: clock,
      ),
      servers: servers,
      setup: buildTestAddedMcpSetup(
        agents: agents,
        servers: servers,
        inbox: await loadTestInbox(database: database, agents: agents, notices: notices),
        notices: notices,
      ),
      openLimit: openLimit,
    );
    addTearDown(signIns.dispose);
  }

  setUp(() async {
    found = [];
    lookupFailure = null;
    database = createTestDatabase();
    addTearDown(database.close);
    await SesoriProfileDao(database: database).insertProfile(
      row: const SesoriProfileDto(
        id: "work",
        name: "Work",
        orchestratorPluginId: "codex",
        orchestratorAccountId: null,
        createdAt: 1,
        archivedAt: null,
      ),
    );
    mcp = await StubMcpServer.start();
    addTearDown(mcp.stop);
    signInServer = await StubSignInServer.start();
    addTearDown(signInServer.stop);
    signInServer.protects(mcp: mcp);
    await startServices();
  });

  Future<StartAddedMcpSignInResult> start({AddedMcpSignInTarget? target}) async {
    final response = await StartAddedMcpSignInHandler(signIns: signIns).routeForTest(
      makeRequest(
        "POST",
        "/added-mcp-servers/sign-in/start",
        body: jsonEncode(
          StartAddedMcpSignInRequest(
            attemptId: "try",
            target:
                target ?? AddedMcpSignInTarget.newServer(profileId: "work", name: "Posts", address: "${mcp.address}"),
          ),
        ),
      ),
    );
    expect(response.status, 200);
    return StartAddedMcpSignInResult.fromJson(jsonDecodeMap(response.body ?? ""));
  }

  Future<String> startedPage({AddedMcpSignInTarget? target}) async => switch (await start(target: target)) {
    StartAddedMcpSignInStarted(:final authorizationUrl) => authorizationUrl,
    final other => fail("Not started: $other"),
  };

  Future<FinishAddedMcpSignInResult> finish({required String returned}) async {
    final response = await FinishAddedMcpSignInHandler(signIns: signIns).routeForTest(
      makeRequest(
        "POST",
        "/added-mcp-servers/sign-in/finish",
        body: jsonEncode(FinishAddedMcpSignInRequest(attemptId: "try", callbackUrl: returned)),
      ),
    );
    expect(response.status, 200);
    expect(response.body, isNot(contains("token-1")));
    return FinishAddedMcpSignInResult.fromJson(jsonDecodeMap(response.body ?? ""));
  }

  Future<AddedMcpServerSummary> signIn({AddedMcpSignInTarget? target}) async {
    final page = await startedPage(target: target);
    return switch (await finish(returned: "${signInServer.agree(page: page)}")) {
      FinishAddedMcpSignInSignedIn(:final server) => server,
      final other => fail("Not signed in: $other"),
    };
  }

  Matcher notStarted(AddedMcpServerProblem problem) => equals(StartAddedMcpSignInResult.notStarted(problem: problem));
  Matcher notSignedIn(AddedMcpServerProblem problem) =>
      equals(FinishAddedMcpSignInResult.notSignedIn(problem: problem));

  for (final authMethod in ["none", "client_secret_post", "client_secret_basic"]) {
    test("signs in with $authMethod, keeps the tokens only in the secret store and uses them", () async {
      final log = captureLogOutput();
      signInServer.authMethod = authMethod;
      final page = await startedPage();
      expect(Uri.parse(page).queryParameters, containsPair("scope", "read offline_access"));
      expect(signInServer.registrations.single["redirect_uris"], [Uri.parse(page).queryParameters["redirect_uri"]]);

      final returned = "${signInServer.agree(page: page)}";
      final result = await finish(returned: returned);
      final server = switch (result) {
        FinishAddedMcpSignInSignedIn(:final server) => server,
        _ => fail("Not signed in: $result"),
      };
      expect(server.signIn, AddedMcpServerSignIn.browser);
      expect(server.users, AddedMcpServerUsers.all);

      await servers.callTool(id: server.id, tool: "echo", arguments: const {});
      expect(storage.values.values.map(utf8.decode), {
        "access-token-1",
        "renewal-token-1",
        if (authMethod != "none") "client-secret",
      });
      final rows = [
        for (final table in ["added_mcp_servers", "added_mcp_sign_ins"])
          for (final row in await database.customSelect("SELECT * FROM $table").get()) "${row.data}",
      ].join();
      for (final secret in ["token-1", "client-secret", "code-1", returned]) {
        expect(rows, isNot(contains(secret)));
        expect(log.text, isNot(contains(secret)));
      }

      // The next start's cleanup keeps them; removing the server doesn't.
      await loadTestAddedMcpServers(database: database, storage: storage);
      expect(storage.values, hasLength(authMethod == "none" ? 2 : 3));
      await servers.remove(id: server.id);
      expect(storage.values, isEmpty);
    });
  }

  test("refuses any return but the one of this sign-in, which works once", () async {
    final page = await startedPage();
    final right = signInServer.agree(page: page);
    final query = right.queryParameters;
    for (final wrong in [
      "not an address",
      "${right.replace(scheme: "https")}",
      "${right.replace(host: "localhost")}",
      "${right.replace(port: right.port + 1)}",
      "${right.replace(path: "/callback/")}",
      "${right.replace(userInfo: "a")}",
      "$right#a",
      "$right&state=${query["state"]}",
      "${right.replace(queryParameters: {...query, "state": "other"})}",
      "${right.replace(queryParameters: {...query}..remove("state"))}",
      "${right.replace(queryParameters: {...query, "iss": "https://other.example"})}",
      "${right.replace(queryParameters: {...query}..remove("iss"))}",
    ]) {
      expect(await finish(returned: wrong), notSignedIn(AddedMcpServerProblem.signInReturnRefused), reason: wrong);
    }
    expect(signInServer.tokenRequests, isEmpty);

    expect(await finish(returned: "$right"), isA<FinishAddedMcpSignInSignedIn>());
    expect(await finish(returned: "$right"), notSignedIn(AddedMcpServerProblem.signInExpired));
    expect(signInServer.tokenRequests, hasLength(1));
  });

  for (final (error, problem) in [
    ("access_denied", AddedMcpServerProblem.signInDeclined),
    ("server_error", AddedMcpServerProblem.signInRefused),
  ]) {
    test("ends the sign-in when the page returns $error", () async {
      final page = await startedPage();
      final returned = signInServer.returnOf(page: page, parameters: {"error": error});
      expect(await finish(returned: "$returned"), notSignedIn(problem));
      expect(await finish(returned: "$returned"), notSignedIn(AddedMcpServerProblem.signInExpired));
    });
  }

  test("ends the sign-in after its limit", () async {
    await startServices(openLimit: Duration.zero);
    final page = await startedPage();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(
      await finish(returned: "${signInServer.agree(page: page)}"),
      notSignedIn(AddedMcpServerProblem.signInExpired),
    );
  });

  for (final isAdded in [false, true]) {
    test("a cancelled sign-in stores nothing while it tries ${isAdded ? "an added" : "a new"} server", () async {
      AddedMcpSignInTarget? target;
      if (isAdded) {
        final added = await servers.add(
          attemptId: "add",
          profileId: "work",
          name: "Posts",
          address: "${mcp.address}",
          signIn: AddedMcpServerService.bearerSignIn(typed: signInServer.accessToken),
          access: const AddedMcpAllAgents(),
          purpose: null,
          allowed: null,
        );
        target = AddedMcpSignInTarget.addedServer(serverId: added.id);
      }
      final before = {...storage.values};
      final page = await startedPage(target: target);
      mcp.requests.clear();
      final holdsList = Completer<void>();
      mcp.holdsList = holdsList.future;
      final result = finish(returned: "${signInServer.agree(page: page)}");
      while (mcp.count(rpcMethod: "tools/list") == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await CancelAddedMcpSignInHandler(signIns: signIns).routeForTest(
        makeRequest(
          "POST",
          "/added-mcp-servers/sign-in/cancel",
          body: jsonEncode(const CancelAddedMcpSignInRequest(attemptId: "try")),
        ),
      );
      expect(await result, isA<FinishAddedMcpSignInNotSignedIn>());
      holdsList.complete();
      expect(await servers.serversOf(profileId: "work"), hasLength(isAdded ? 1 : 0));
      expect(storage.values, before);
    });
  }

  for (final isCancelled in [true, false]) {
    test("keeps the present sign-in when ${isCancelled ? "cancelled" : "the address changes"} while storing", () async {
      final other = await StubMcpServer.start();
      addTearDown(other.stop);
      final added = await signIn();
      final before = {...storage.values};
      final target = AddedMcpSignInTarget.addedServer(serverId: added.id);
      final page = await startedPage(target: target);
      Future<void>? changing;
      storage.onWrite = () {
        storage.onWrite = null;
        if (isCancelled) return signIns.cancel(attemptId: "try");
        changing = servers.change(
          attemptId: null,
          id: added.id,
          name: null,
          address: "${other.address}",
          signIn: const AddedMcpNewNoSignIn(),
          access: null,
          allowed: null,
        );
      };
      final result = await finish(returned: "${signInServer.agree(page: page)}");
      await changing;
      final server = (await servers.serversOf(profileId: "work")).single;
      if (isCancelled) {
        expect(result, isA<FinishAddedMcpSignInNotSignedIn>());
        expect(server.signIn, isA<AddedMcpBrowserSignIn>());
        expect(storage.values, before);
      } else {
        expect(server.address, other.address);
        expect(server.signIn, isA<AddedMcpNoSignIn>());
        expect(storage.values, isEmpty);
      }
    });
  }

  test("a sign-in that replaced a cancelled one can be cancelled too", () async {
    Future<Completer<void>> trying() async {
      mcp.requests.clear();
      final held = Completer<void>();
      mcp.holdsList = held.future;
      return held;
    }

    Future<void> asked() async {
      while (mcp.count(rpcMethod: "tools/list") == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    final firstPage = await startedPage();
    final firstHeld = await trying();
    final first = finish(returned: "${signInServer.agree(page: firstPage)}");
    await asked();
    final secondPage = await startedPage();
    expect(await first, isA<FinishAddedMcpSignInNotSignedIn>());
    firstHeld.complete();

    final secondHeld = await trying();
    final second = finish(returned: "${signInServer.agree(page: secondPage)}");
    await asked();
    signIns.cancel(attemptId: "try");
    expect(await second, isA<FinishAddedMcpSignInNotSignedIn>());
    secondHeld.complete();
    expect(await servers.serversOf(profileId: "work"), isEmpty);
    expect(storage.values, isEmpty);
  });

  for (final (said, expiry) in <(String, Duration?)>[
    ("3600", const Duration(hours: 1)),
    ("1.5", const Duration(seconds: 1)),
    ("0", null),
    ("-1", null),
    ("1e18", null),
    ("1e999", null),
    ("null", null),
  ]) {
    test("reads a token's time of $said seconds as ${expiry ?? "not said"}", () async {
      final page = await startedPage();
      signInServer.tokenAnswer = (status: 200, body: '{"access_token":"access-token-1","expires_in":$said}');
      expect(
        await finish(returned: "${signInServer.agree(page: page)}"),
        isA<FinishAddedMcpSignInSignedIn>(),
      );
      final server = (await servers.serversOf(profileId: "work")).single;
      expect(
        server.signIn,
        isA<AddedMcpBrowserSignIn>().having(
          (signIn) => signIn.expiresAt?.difference(clock.now()).inMinutes,
          "minutes left",
          expiry?.inMinutes == null ? isNull : closeTo(expiry?.inMinutes ?? 0, 1),
        ),
      );
    });
  }

  test("signs in again to a server, replacing its key, and not once its address changed", () async {
    final other = await StubMcpServer.start();
    addTearDown(other.stop);
    final added = await servers.add(
      attemptId: "add",
      profileId: "work",
      name: "Posts",
      address: "${mcp.address}",
      signIn: AddedMcpServerService.bearerSignIn(typed: signInServer.accessToken),
      access: const AddedMcpAllAgents(),
      purpose: null,
      allowed: null,
    );
    final target = AddedMcpSignInTarget.addedServer(serverId: added.id);
    final server = await signIn(target: target);
    expect((server.id, server.signIn), (added.id, AddedMcpServerSignIn.browser));
    expect(storage.values.values.map(utf8.decode), {"access-token-1", "renewal-token-1"});
    await signIn(target: target);
    expect(storage.values, hasLength(2));

    final page = await startedPage(target: target);
    await servers.change(
      attemptId: null,
      id: added.id,
      name: null,
      address: "${other.address}",
      signIn: const AddedMcpNewNoSignIn(),
      access: null,
      allowed: null,
    );
    expect(storage.values, isEmpty);
    expect(
      await finish(returned: "${signInServer.agree(page: page)}"),
      notSignedIn(AddedMcpServerProblem.serverChanged),
    );
    expect(storage.values, isEmpty);
    expect(other.requests.map((request) => request.headers.value("authorization")), everyElement(isNull));

    await servers.remove(id: added.id);
    expect(await start(target: target), notStarted(AddedMcpServerProblem.serverChanged));
  });

  for (final (name, metadata, problem) in <(String, Map<String, Object?>, AddedMcpServerProblem)>[
    ("offers no registration", {"registration_endpoint": null}, AddedMcpServerProblem.browserSignInUnavailable),
    ("offers no PKCE", {"code_challenge_methods_supported": null}, AddedMcpServerProblem.browserSignInUnavailable),
    ("names another issuer", {"issuer": "https://a.example"}, AddedMcpServerProblem.browserSignInUnavailable),
    (
      "has an unencrypted page",
      {"authorization_endpoint": "http://a.example/"},
      AddedMcpServerProblem.signInAddressRefused,
    ),
    (
      "has a page in the local network",
      {"authorization_endpoint": "https://10.0.0.1/"},
      AddedMcpServerProblem.signInAddressRefused,
    ),
    (
      "has another kind of page",
      {"authorization_endpoint": "file:///etc/hosts"},
      AddedMcpServerProblem.signInAddressRefused,
    ),
    ("gives tokens unencrypted", {"token_endpoint": "http://a.example/"}, AddedMcpServerProblem.signInAddressRefused),
  ]) {
    test("does not start with a sign-in server that $name", () async {
      signInServer.metadata = metadata;
      expect(await start(), notStarted(problem));
      expect(signInServer.registrations, isEmpty);
    });
  }

  test("does not connect to a name that leads into the local network", () async {
    found = [InternetAddress("93.184.216.34"), InternetAddress("192.168.1.1")];
    signInServer.metadata = {"registration_endpoint": "https://a.example/register"};
    expect(await start(), notStarted(AddedMcpServerProblem.signInAddressRefused));
  });

  test("says so when a sign-in address can't be reached", () async {
    for (final endpoint in ["https://a.example/register", "http://127.0.0.1:1/register"]) {
      signInServer.metadata = {"registration_endpoint": endpoint};
      expect(await start(), notStarted(AddedMcpServerProblem.unreachable));
    }
  });

  test("logs why a request failed, without the address", () async {
    final closing = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(closing.close);
    closing.listen((socket) => socket.listen((_) => socket.close(), onError: (_, _) {}));
    final log = captureLogOutput();
    expect(
      await start(
        target: AddedMcpSignInTarget.newServer(
          profileId: "work",
          name: "Posts",
          address: "http://127.0.0.1:${closing.port}/mcp?key=made-up-key",
        ),
      ),
      notStarted(AddedMcpServerProblem.unreachable),
    );
    expect(log.text, contains("HttpException: Connection closed"));
    expect(log.text, isNot(contains("made-up-key")));
  });

  test("logs why a name was not found, without the name", () async {
    lookupFailure = const SocketException(
      "Failed host lookup: 'made-up.example'",
      osError: OSError("nodename nor servname provided, or not known", 8),
    );
    signInServer.metadata = {"registration_endpoint": "https://made-up.example/register"};
    final log = captureLogOutput();
    expect(await start(), notStarted(AddedMcpServerProblem.unreachable));
    expect(log.text, contains("Failed host lookup"));
    expect(log.text, contains("nodename nor servname provided"));
    expect(log.text, isNot(contains("made-up")));
  });

  test("finds the sign-in server's other description behind a web page answered with 200", () async {
    signInServer.descriptionPath = "/.well-known/openid-configuration";
    expect(await start(), isA<StartAddedMcpSignInStarted>());
  });

  test("does not start with a server that says nothing about signing in", () async {
    mcp
      ..challenge = null
      ..pages = {};
    expect(await start(), notStarted(AddedMcpServerProblem.browserSignInUnavailable));
  });

  test("does not start where no sign-in can be kept, or for a server that can't be added", () async {
    expect(
      await start(
        target: const AddedMcpSignInTarget.newServer(profileId: "work", name: "Posts", address: "http://a.example"),
      ),
      notStarted(AddedMcpServerProblem.invalidAddress),
    );
    await startServices(hasSecretStore: false);
    expect(await start(), notStarted(AddedMcpServerProblem.noSecretStore));
    expect(mcp.requests, isEmpty);
  });

  for (final (name, answer, problem) in [
    ("refuses the code", (status: 400, body: '{"error":"invalid_grant"}'), AddedMcpServerProblem.signInRefused),
    ("can't be read", (status: 200, body: "<token-1>"), AddedMcpServerProblem.signInRefused),
    ("sends elsewhere", (status: 302, body: ""), AddedMcpServerProblem.redirect),
    (
      "has a token this computer can't keep",
      (status: 200, body: jsonEncode({"access_token": "a" * 3000})),
      AddedMcpServerProblem.signInTooLong,
    ),
    (
      "has a token the server refuses",
      (status: 200, body: '{"access_token":"other"}'),
      AddedMcpServerProblem.signInRefused,
    ),
  ]) {
    test("stores nothing when the token answer $name", () async {
      final log = captureLogOutput();
      storage.maxValueBytes = 2560;
      final page = await startedPage();
      signInServer.tokenAnswer = answer;
      expect(await finish(returned: "${signInServer.agree(page: page)}"), notSignedIn(problem));
      expect(await servers.serversOf(profileId: "work"), isEmpty);
      expect(storage.values, isEmpty);
      expect(log.text, isNot(contains("token-1")));
    });
  }
}
