import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/project_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late MockRelayHttpApiClient client;
  late ProjectApi api;

  setUp(() {
    client = MockRelayHttpApiClient();
    api = ProjectApi(client: client);
  });

  group("listProjects", () {
    test("returns projects from GET /projects, decoded in the background", () async {
      const projects = Projects(
        data: [
          ProjectSummary(id: "project-1", name: "Project 1", path: "/project-1", time: null),
        ],
      );
      when(
        () => client.getDecodedInBackground<Projects>(
          path: "/projects",
          fromJson: any(named: "fromJson"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(projects));

      final response = await api.listProjects();

      expect(response, ApiResponse<Projects>.success(projects));
      verify(
        () => client.getDecodedInBackground<Projects>(
          path: "/projects",
          fromJson: any(named: "fromJson"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("propagates GET /projects errors", () async {
      final error = ApiError.generic();
      when(
        () => client.getDecodedInBackground<Projects>(
          path: "/projects",
          fromJson: any(named: "fromJson"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(error));

      final response = await api.listProjects();

      expect(response, ApiResponse<Projects>.error(error));
      verify(
        () => client.getDecodedInBackground<Projects>(
          path: "/projects",
          fromJson: any(named: "fromJson"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });
  });
}
