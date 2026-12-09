import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

PullRequestWatchListItem _item({
  required String repository,
  required int number,
  required PullRequestWatchStatus status,
  String sessionId = "session-1",
}) => PullRequestWatchListItem(
  sessionId: sessionId,
  sessionTitle: null,
  projectId: "project-1",
  watch: SessionPullRequestWatch(
    repository: repository,
    number: number,
    title: "Fixture $number",
    url: "https://github.com/$repository/pull/$number",
    autoMerge: false,
    status: status,
  ),
);

const _agentOnIt = PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.conflict]);
const _toMerge = PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]);
const _waiting = PullRequestWatchStatus.waiting();
const _ready = PullRequestWatchStatus.ready();

final _now = DateTime(2026, 12, 8, 15);
final _today = DateTime(2026, 12, 8).millisecondsSinceEpoch;
final _yesterday = DateTime(2026, 12, 7, 23).millisecondsSinceEpoch;

List<String> _shape(List<PullRequestWatchSection> sections) => [
  for (final section in sections) "${section.group.name}: ${section.rows.map((item) => item.watch.number).join(", ")}",
];

void main() {
  test("groups by status, open ones by repository and number, merged ones newest first", () {
    final sections = arrangePullRequestWatches(
      watches: [
        _item(repository: "acme/b", number: 1, status: _waiting),
        _item(repository: "acme/a", number: 7, status: _waiting),
        _item(repository: "acme/a", number: 3, status: const PullRequestWatchStatus.unknown()),
        _item(
          repository: "acme/a",
          number: 4,
          status: PullRequestWatchStatus.merged(mergedAt: _today + 10),
        ),
        _item(
          repository: "acme/a",
          number: 5,
          status: PullRequestWatchStatus.merged(mergedAt: _today + 20),
        ),
        _item(repository: "acme/a", number: 9, status: _agentOnIt),
        _item(repository: "acme/a", number: 8, status: _ready),
        _item(repository: "acme/a", number: 6, status: _toMerge),
      ],
      sessionId: null,
      now: _now,
      shown: null,
    );

    expect(_shape(sections), [
      "toMerge: 6",
      "agentOnIt: 9",
      "waiting: 3, 7, 1",
      "mergesAutomatically: 8",
      "merged: 5, 4",
    ]);
  });

  test("while open, rows keep their place; ended ones leave and new ones join their group's end", () {
    final shown = arrangePullRequestWatches(
      watches: [
        _item(repository: "acme/a", number: 1, status: _agentOnIt),
        _item(repository: "acme/a", number: 2, status: _waiting),
        _item(repository: "acme/a", number: 3, status: _waiting),
      ],
      sessionId: null,
      now: _now,
      shown: null,
    );

    final next = arrangePullRequestWatches(
      watches: [
        _item(repository: "acme/a", number: 1, status: _ready),
        _item(repository: "acme/a", number: 3, status: _waiting),
        _item(repository: "acme/a", number: 4, status: _agentOnIt),
        _item(repository: "acme/a", number: 0, status: _waiting),
      ],
      sessionId: null,
      now: _now,
      shown: shown,
    );

    expect(_shape(next), [
      "agentOnIt: 1, 4",
      "waiting: 3, 0",
    ]);
    expect(next.first.rows.first.watch.status, _ready);
    expect(pullRequestWatchesMisgrouped(sections: shown), isFalse);
    expect(pullRequestWatchesMisgrouped(sections: next), isTrue, reason: "#1 is ready but under Agent on it");
  });

  test("a new row that joins its group out of order is out of place until the list regroups", () {
    final shown = arrangePullRequestWatches(
      watches: [_item(repository: "acme/a", number: 20, status: _waiting)],
      sessionId: null,
      now: _now,
      shown: null,
    );
    final watches = [
      _item(repository: "acme/a", number: 20, status: _waiting),
      _item(repository: "acme/a", number: 10, status: _waiting),
    ];

    final held = arrangePullRequestWatches(watches: watches, sessionId: null, now: _now, shown: shown);

    expect(_shape(held), ["waiting: 20, 10"]);
    expect(pullRequestWatchesMisgrouped(sections: held), isTrue, reason: "both are Waiting, but #10 sorts first");
    final regrouped = arrangePullRequestWatches(watches: watches, sessionId: null, now: _now, shown: null);
    expect(_shape(regrouped), ["waiting: 10, 20"]);
    expect(pullRequestWatchesMisgrouped(sections: regrouped), isFalse);
  });

  test("a session's list holds only that session's watches", () {
    final sections = arrangePullRequestWatches(
      watches: [
        _item(repository: "acme/a", number: 1, status: _waiting),
        _item(repository: "acme/a", number: 2, status: _waiting, sessionId: "session-2"),
      ],
      sessionId: "session-2",
      now: _now,
      shown: null,
    );

    expect(_shape(sections), [
      "waiting: 2",
    ]);
  });

  test("a merged row of an earlier day stays in its session's list and leaves the list of all sessions", () {
    final watches = [
      _item(
        repository: "acme/a",
        number: 1,
        status: PullRequestWatchStatus.merged(mergedAt: _yesterday),
      ),
      _item(
        repository: "acme/a",
        number: 2,
        status: PullRequestWatchStatus.merged(mergedAt: _today),
      ),
      _item(repository: "acme/a", number: 3, status: _waiting),
    ];

    expect(_shape(arrangePullRequestWatches(watches: watches, sessionId: null, now: _now, shown: null)), [
      "waiting: 3",
      "merged: 2",
    ]);
    expect(_shape(arrangePullRequestWatches(watches: watches, sessionId: "session-1", now: _now, shown: null)), [
      "waiting: 3",
      "merged: 2, 1",
    ]);
  });

  test("a row that merged while the list was open is misgrouped until it regroups under Merged", () {
    final shown = arrangePullRequestWatches(
      watches: [_item(repository: "acme/a", number: 1, status: _ready)],
      sessionId: null,
      now: _now,
      shown: null,
    );
    final merged = [
      _item(
        repository: "acme/a",
        number: 1,
        status: PullRequestWatchStatus.merged(mergedAt: _today),
      ),
    ];

    final held = arrangePullRequestWatches(watches: merged, sessionId: null, now: _now, shown: shown);
    expect(_shape(held), ["mergesAutomatically: 1"]);
    expect(pullRequestWatchesMisgrouped(sections: held), isTrue);
    expect(_shape(arrangePullRequestWatches(watches: merged, sessionId: null, now: _now, shown: null)), ["merged: 1"]);
  });
}
