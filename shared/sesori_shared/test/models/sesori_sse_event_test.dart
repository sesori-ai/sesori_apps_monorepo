import 'package:sesori_shared/sesori_shared.dart';
import 'package:test/test.dart';

void main() {
  test('MCP authentication change carries only invalidation', () {
    const event = SesoriSseEvent.mcpAuthenticationChanged();
    expect(event.toJson(), {'type': 'mcp.authentication.changed'});
    expect(SesoriSseEvent.fromJson(event.toJson()), event);
  });

  test('scheduled tasks change carries only invalidation', () {
    const event = SesoriSseEvent.scheduledTasksChanged();
    expect(event.toJson(), {'type': 'scheduledTasks.changed'});
    expect(SesoriSseEvent.fromJson(event.toJson()), event);
  });

  test('work list change round-trips its agent id', () {
    const event = SesoriSseEvent.workListChanged(agentId: 'agent-1');
    expect(event.toJson(), {'type': 'workList.changed', 'agentId': 'agent-1'});
    expect(SesoriSseEvent.fromJson(event.toJson()), event);
  });

  test('plugin management change round-trips its snapshot token', () {
    const event = SesoriSseEvent.pluginManagementChanged(snapshotToken: 'snapshot-token');

    final json = event.toJson();

    expect(json, {'type': 'plugin.management.changed', 'snapshotToken': 'snapshot-token'});
    expect(SesoriSseEvent.fromJson(json), event);
  });

  test('plugin authentication progress round-trips terminal variants', () {
    const events = <SesoriSseEvent>[
      SesoriSseEvent.pluginAuthenticationProgress(
        pluginId: 'codex',
        progress: PluginAuthenticationProgress.completed(),
      ),
      SesoriSseEvent.pluginAuthenticationProgress(
        pluginId: 'codex',
        progress: PluginAuthenticationProgress.failed(
          message: 'Sanitized failure',
        ),
      ),
      SesoriSseEvent.pluginAuthenticationProgress(
        pluginId: 'codex',
        progress: PluginAuthenticationProgress.cancelled(),
      ),
    ];

    for (final event in events) {
      expect(SesoriSseEvent.fromJson(event.toJson()), event);
    }
    expect(events.first.toJson(), {
      'type': 'plugin.authentication.progress',
      'pluginId': 'codex',
      'progress': {'type': 'completed', 'appliesAfterRestart': false},
    });
    expect(events.first, isNot(isA<SesoriSessionEvent>()));
  });

  test('future plugin authentication progress fails closed to unknown', () {
    final event = SesoriSseEvent.fromJson({
      'type': 'plugin.authentication.progress',
      'pluginId': 'codex',
      'progress': {'type': 'future'},
    });

    expect(
      event,
      const SesoriSseEvent.pluginAuthenticationProgress(
        pluginId: 'codex',
        progress: PluginAuthenticationProgress.unknown(),
      ),
    );
  });

  group('plugin install progress', () {
    test('round-trips a downloading phase with percent and bytes', () {
      const event = SesoriSseEvent.pluginInstallProgress(
        pluginId: 'codex',
        phase: PluginInstallPhase.downloading,
        percent: 42,
        receivedBytes: 42000000,
        totalBytes: 100000000,
        message: null,
      );

      final json = event.toJson();

      expect(json, {
        'type': 'plugin.install.progress',
        'pluginId': 'codex',
        'phase': 'downloading',
        'percent': 42,
        'receivedBytes': 42000000,
        'totalBytes': 100000000,
      });
      expect(SesoriSseEvent.fromJson(json), event);
    });

    test('round-trips a terminal failure with a message', () {
      const event = SesoriSseEvent.pluginInstallProgress(
        pluginId: 'opencode',
        phase: PluginInstallPhase.failed,
        percent: null,
        receivedBytes: null,
        totalBytes: null,
        message: 'checksum verification failed',
      );

      final json = event.toJson();

      expect(json['phase'], 'failed');
      expect(json['message'], 'checksum verification failed');
      expect(SesoriSseEvent.fromJson(json), event);
    });

    test('future phases decode to unknown', () {
      final parsed = SesoriSseEvent.fromJson({
        'type': 'plugin.install.progress',
        'pluginId': 'codex',
        'phase': 'futurePhase',
      });

      expect(parsed, isA<SesoriPluginInstallProgress>());
      final cast = parsed as SesoriPluginInstallProgress;
      expect(cast.phase, PluginInstallPhase.unknown);
      expect(cast.percent, isNull);
      expect(cast.message, isNull);
    });

    test('is not a session-scoped event', () {
      const event = SesoriSseEvent.pluginInstallProgress(
        pluginId: 'codex',
        phase: PluginInstallPhase.completed,
        percent: null,
        receivedBytes: null,
        totalBytes: null,
        message: null,
      );
      expect(event, isNot(isA<SesoriSessionEvent>()));
    });
  });

  test('prompt settlement round-trips as a session-scoped event', () {
    const event = SesoriSseEvent.sessionPromptSettled(
      sessionID: 'session-1',
      promptID: 'prompt-1',
    );

    final json = event.toJson();

    expect(json, {
      'type': 'session.prompt-settled',
      'sessionID': 'session-1',
      'promptID': 'prompt-1',
    });
    expect(SesoriSseEvent.fromJson(json), event);
    expect(event, isA<SesoriSessionEvent>());
  });

  test('session options update round-trips a project-scoped catalog', () {
    const event = SesoriSseEvent.sessionOptionsUpdated(pluginId: 'cursor', projectId: 'project-1');

    final json = event.toJson();

    expect(json, {'type': 'session.options_updated', 'pluginId': 'cursor', 'projectId': 'project-1'});
    expect(SesoriSseEvent.fromJson(json), event);
  });

  test('session options update round-trips a plugin-scoped catalog', () {
    const event = SesoriSseEvent.sessionOptionsUpdated(pluginId: 'cursor', projectId: null);

    final json = event.toJson();

    // A plugin-scoped catalog omits the project rather than sending null, and
    // the omission must decode back to "applies to every project".
    expect(json, {'type': 'session.options_updated', 'pluginId': 'cursor'});
    expect(SesoriSseEvent.fromJson(json), event);
  });

  group('tui.toast.show session scope', () {
    test('round-trips a session-attributed toast', () {
      const event = SesoriSseEvent.tuiToastShow(
        sessionID: 'session-1',
        title: 'Pi',
        message: 'Extension finished',
        variant: 'success',
      );

      final json = event.toJson();

      expect(json, {
        'type': 'tui.toast.show',
        'sessionID': 'session-1',
        'title': 'Pi',
        'message': 'Extension finished',
        'variant': 'success',
      });
      expect(SesoriSseEvent.fromJson(json), event);
      expect(event, isA<SesoriSessionEvent>());
    });

    test('accepts legacy session omission as an unattributed toast', () {
      final event = SesoriSseEvent.fromJson({
        'type': 'tui.toast.show',
        'title': 'Notice',
        'message': 'Still global',
        'variant': 'info',
      });

      expect(
        event,
        const SesoriSseEvent.tuiToastShow(
          sessionID: null,
          title: 'Notice',
          message: 'Still global',
          variant: 'info',
        ),
      );
      expect(event.toJson(), {
        'type': 'tui.toast.show',
        'title': 'Notice',
        'message': 'Still global',
        'variant': 'info',
      });
      expect(event, isA<SesoriSessionEvent>());
    });
  });

  // ---------------------------------------------------------------------------
  // Round-trip JSON compatibility
  // ---------------------------------------------------------------------------

  group('session.unseen_changed compatibility', () {
    test('accepts omission as null and omits null on encode', () {
      final event = SesoriSseEvent.fromJson({
        'type': 'session.unseen_changed',
        'projectID': 'project-1',
        'sessionId': 'session-1',
        'unseen': false,
        'projectHasUnseenChanges': false,
      });

      expect(event, isA<SesoriSessionUnseenChanged>());
      final change = event as SesoriSessionUnseenChanged;
      expect(change.lastUserActivityAt, isNull);
      expect(change.toJson(), isNot(contains('lastUserActivityAt')));
    });

    test('round-trips a committed marker', () {
      const event = SesoriSseEvent.sessionUnseenChanged(
        projectID: 'project-1',
        sessionId: 'session-1',
        unseen: true,
        projectHasUnseenChanges: true,
        lastUserActivityAt: 1234,
      );

      expect(event.toJson()['lastUserActivityAt'], 1234);
      expect(SesoriSseEvent.fromJson(event.toJson()), event);
    });
  });

  group('sessionStatus round-trip', () {
    test('busy status serializes and deserializes correctly', () {
      const event = SesoriSseEvent.sessionStatus(
        sessionID: 'ses_abc',
        status: SessionStatus.busy(since: null),
      );
      final json = event.toJson();

      expect(json['type'], 'session.status');
      expect(json['sessionID'], 'ses_abc');
      expect((json['status'] as Map<String, dynamic>)['type'], 'busy');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriSessionStatus>());
      final cast = parsed as SesoriSessionStatus;
      expect(cast.sessionID, 'ses_abc');
      expect(cast.status, isA<SessionStatusBusy>());
    });

    test('idle status serializes and deserializes correctly', () {
      const event = SesoriSseEvent.sessionStatus(
        sessionID: 'ses_idle',
        status: SessionStatus.idle(),
      );
      final json = event.toJson();

      expect(json['type'], 'session.status');
      expect(json['sessionID'], 'ses_idle');
      expect((json['status'] as Map<String, dynamic>)['type'], 'idle');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriSessionStatus>());
      final cast = parsed as SesoriSessionStatus;
      expect(cast.sessionID, 'ses_idle');
      expect(cast.status, isA<SessionStatusIdle>());
    });

    test('retry status serializes and deserializes correctly', () {
      const event = SesoriSseEvent.sessionStatus(
        sessionID: 'ses_retry',
        status: SessionStatus.retry(attempt: 3, message: 'overload', next: 5000, since: null),
      );
      final json = event.toJson();

      expect(json['type'], 'session.status');
      expect(json['sessionID'], 'ses_retry');
      final statusJson = json['status'] as Map<String, dynamic>;
      expect(statusJson['type'], 'retry');
      expect(statusJson['attempt'], 3);
      expect(statusJson['message'], 'overload');
      expect(statusJson['next'], 5000);

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriSessionStatus>());
      final cast = parsed as SesoriSessionStatus;
      expect(cast.sessionID, 'ses_retry');
      expect(cast.status, isA<SessionStatusRetry>());
      final retry = cast.status as SessionStatusRetry;
      expect(retry.attempt, 3);
      expect(retry.message, 'overload');
      expect(retry.next, 5000);
    });

    test('busy and retry carry an optional busy time that older bridges omit', () {
      const statuses = [
        SessionStatus.busy(since: 1234),
        SessionStatus.retry(attempt: 1, message: 'overload', next: 5000, since: 1234),
      ];
      for (final status in statuses) {
        expect(status.toJson()['since'], 1234);
        expect(SessionStatus.fromJson(status.toJson()), status);
      }

      expect(SessionStatus.fromJson(const {'type': 'busy'}), const SessionStatus.busy(since: null));
      expect(const SessionStatus.busy(since: null).toJson(), {'type': 'busy'});
      expect(
        SessionStatus.fromJson(const {'type': 'retry', 'attempt': 1, 'message': 'overload', 'next': 5000}),
        const SessionStatus.retry(attempt: 1, message: 'overload', next: 5000, since: null),
      );
    });
  });

  group('sessionCreated round-trip', () {
    test('serializes and deserializes Session info correctly', () {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: 'ses_001',
        pluginId: legacyMissingPluginId,
        projectID: 'proj_001',
        directory: '/home/user/project',
        parentID: null,
        title: null,
        time: null,
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );
      const event = SesoriSseEvent.sessionCreated(info: session);
      final json = event.toJson();

      expect(json['type'], 'session.created');
      final infoJson = json['info'] as Map<String, dynamic>;
      expect(infoJson['id'], 'ses_001');
      expect(infoJson['projectID'], 'proj_001');
      expect(infoJson['directory'], '/home/user/project');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriSessionCreated>());
      final cast = parsed as SesoriSessionCreated;
      expect(cast.info.id, 'ses_001');
      expect(cast.info.projectID, 'proj_001');
      expect(cast.info.directory, '/home/user/project');
    });
  });

  group('sessionUpdated round-trip', () {
    test('serializes and deserializes correctly', () {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: 'ses_002',
        pluginId: legacyMissingPluginId,
        projectID: 'proj_002',
        directory: '/home/user/other',
        parentID: null,
        title: 'My Session',
        time: null,
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );
      const event = SesoriSseEvent.sessionUpdated(info: session);
      final json = event.toJson();

      expect(json['type'], 'session.updated');
      final infoJson = json['info'] as Map<String, dynamic>;
      expect(infoJson['id'], 'ses_002');
      expect(infoJson['title'], 'My Session');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriSessionUpdated>());
      final cast = parsed as SesoriSessionUpdated;
      expect(cast.info.id, 'ses_002');
      expect(cast.info.title, 'My Session');
    });
  });

  group('sessionDeleted round-trip', () {
    test('serializes and deserializes correctly', () {
      const session = Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: 'ses_003',
        pluginId: legacyMissingPluginId,
        projectID: 'proj_003',
        directory: '/deleted/path',
        parentID: null,
        title: null,
        time: null,
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      );
      const event = SesoriSseEvent.sessionDeleted(info: session);
      final json = event.toJson();

      expect(json['type'], 'session.deleted');
      final infoJson = json['info'] as Map<String, dynamic>;
      expect(infoJson['id'], 'ses_003');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriSessionDeleted>());
      final cast = parsed as SesoriSessionDeleted;
      expect(cast.info.id, 'ses_003');
    });
  });

  group('messageUpdated round-trip', () {
    test('serializes and deserializes Message info correctly', () {
      const message = Message.assistant(
        id: 'msg_001',
        sessionID: 'ses_abc',
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      );
      const event = SesoriSseEvent.messageUpdated(info: message);
      final json = event.toJson();

      expect(json['type'], 'message.updated');
      final infoJson = json['info'] as Map<String, dynamic>;
      expect(infoJson['id'], 'msg_001');
      expect(infoJson['sessionID'], 'ses_abc');
      expect(infoJson['role'], 'assistant');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriMessageUpdated>());
      final cast = parsed as SesoriMessageUpdated;
      expect(cast.info.id, 'msg_001');
      expect(cast.info.sessionID, 'ses_abc');
      expect(cast.info, isA<MessageAssistant>());
    });

    test('preserves the message time through a round-trip', () {
      const message = Message.assistant(
        id: 'msg_002',
        sessionID: 'ses_abc',
        agent: null,
        modelID: null,
        providerID: null,
        time: MessageTime(created: 1718400000000, completed: 1718400005000),
        notice: null,
      );
      const event = SesoriSseEvent.messageUpdated(info: message);

      final parsed = SesoriSseEvent.fromJson(event.toJson()) as SesoriMessageUpdated;
      expect(parsed.info.time, const MessageTime(created: 1718400000000, completed: 1718400005000));
    });

    test('parses time from a raw message.updated payload (live SSE path)', () {
      // Mirrors the bridge's live streaming path, where the upstream wire
      // message JSON (which nests time under the "time" key) is re-parsed
      // straight into the shared Message model rather than going through
      // the plugin mapper. A drift in either side's "time" key would drop
      // timestamps on every streaming token, so guard it explicitly.
      final parsed = SesoriSseEvent.fromJson({
        'type': 'message.updated',
        'info': {
          'role': 'assistant',
          'id': 'msg_003',
          'sessionID': 'ses_abc',
          'agent': null,
          'modelID': null,
          'providerID': null,
          'time': {'created': 1718400000000, 'completed': null},
        },
      }) as SesoriMessageUpdated;

      expect(parsed.info.time, const MessageTime(created: 1718400000000, completed: null));
    });
  });

  group('serverHeartbeat round-trip', () {
    test('serializes and deserializes correctly', () {
      const event = SesoriSseEvent.serverHeartbeat();
      final json = event.toJson();

      expect(json['type'], 'server.heartbeat');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriServerHeartbeat>());
    });
  });

  group('serverConnected round-trip', () {
    test('serializes and deserializes correctly', () {
      const event = SesoriSseEvent.serverConnected();
      final json = event.toJson();

      expect(json['type'], 'server.connected');

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriServerConnected>());
    });
  });

  // ---------------------------------------------------------------------------
  // projectsSummary serialization
  // ---------------------------------------------------------------------------

  group('projectsSummary serialization', () {
    test('serializes correctly', () {
      const event = SesoriSseEvent.projectsSummary(
        projects: [
          ProjectActivitySummary(
            id: '/foo',
            activeSessions: [
              ActiveSession(sending: null, id: 's1', lastUserActivityAt: null, updatedAt: null),
              ActiveSession(sending: null, id: 's2', lastUserActivityAt: null, updatedAt: null),
            ],
          ),
          ProjectActivitySummary(id: '/bar', activeSessions: []),
        ],
      );
      final json = event.toJson();

      expect(json['type'], 'projects.summary');
      expect(json['projects'], hasLength(2));
      final first = (json['projects'] as List)[0] as Map<String, dynamic>;
      expect(first['id'], '/foo');
      expect(first['activeSessions'], <Map<String, dynamic>>[
        {
          'id': 's1',
          'mainAgentRunning': false,
          'awaitingInput': false,
          'isRetrying': false,
          'childSessionIds': <String>[],
          'backgroundCommands': <Map<String, dynamic>>[],
        },
        {
          'id': 's2',
          'mainAgentRunning': false,
          'awaitingInput': false,
          'isRetrying': false,
          'childSessionIds': <String>[],
          'backgroundCommands': <Map<String, dynamic>>[],
        },
      ]);
      final second = (json['projects'] as List)[1] as Map<String, dynamic>;
      expect(second['id'], '/bar');
      expect(second['activeSessions'], <Map<String, dynamic>>[]);
    });

    test('carries a session being sent, and reads an older bridge without it as not sending', () {
      const sending = ActiveSession(
        id: 's1',
        lastUserActivityAt: null,
        updatedAt: null,
        sending: ActiveSessionSending(targetTitle: 'Target'),
      );
      final json = sending.toJson();
      expect(json['sending'], {'targetTitle': 'Target'});
      expect(ActiveSession.fromJson(json), sending);

      final older = ActiveSession.fromJson({'id': 's1'});
      expect(older.sending, isNull);
    });

    test('deserializes correctly', () {
      final json = <String, dynamic>{
        'type': 'projects.summary',
        'projects': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': '/foo',
            'activeSessions': <Map<String, dynamic>>[
              {
                'id': 's1',
                'mainAgentRunning': false,
                'awaitingInput': false,
                'isRetrying': false,
                'childSessionIds': <String>[],
                'backgroundCommands': <Map<String, dynamic>>[],
              },
              {
                'id': 's2',
                'mainAgentRunning': false,
                'awaitingInput': false,
                'isRetrying': false,
                'childSessionIds': <String>[],
                'backgroundCommands': <Map<String, dynamic>>[],
              },
              {
                'id': 's3',
                'mainAgentRunning': false,
                'awaitingInput': false,
                'isRetrying': false,
                'childSessionIds': <String>[],
                'backgroundCommands': <Map<String, dynamic>>[],
              },
            ],
          },
        ],
      };
      final event = SesoriSseEvent.fromJson(json);

      expect(event, isA<SesoriProjectsSummary>());
      final cast = event as SesoriProjectsSummary;
      expect(cast.projects, hasLength(1));
      expect(cast.projects.first.id, '/foo');
      expect(cast.projects.first.activeSessions.length, 3);
      expect(cast.projects.first.activeSessions[0].id, 's1');
      expect(cast.projects.first.activeSessions[1].id, 's2');
      expect(cast.projects.first.activeSessions[2].id, 's3');
    });

    test('round-trips correctly', () {
      const original = SesoriSseEvent.projectsSummary(
        projects: [
          ProjectActivitySummary(
            id: '/alpha',
            activeSessions: [
              ActiveSession(sending: null, id: 's1', lastUserActivityAt: null, updatedAt: null),
              ActiveSession(sending: null, id: 's2', lastUserActivityAt: null, updatedAt: null),
              ActiveSession(sending: null, id: 's3', lastUserActivityAt: null, updatedAt: null),
              ActiveSession(sending: null, id: 's4', lastUserActivityAt: null, updatedAt: null),
              ActiveSession(sending: null, id: 's5', lastUserActivityAt: null, updatedAt: null),
            ],
          ),
          ProjectActivitySummary(
            id: '/beta',
            activeSessions: [ActiveSession(sending: null, id: 's1', lastUserActivityAt: null, updatedAt: null)],
          ),
          ProjectActivitySummary(id: '/gamma', activeSessions: []),
        ],
      );
      final json = original.toJson();
      final parsed = SesoriSseEvent.fromJson(json);

      expect(parsed, isA<SesoriProjectsSummary>());
      final cast = parsed as SesoriProjectsSummary;
      expect(cast.projects, hasLength(3));
      expect(cast.projects[0].id, '/alpha');
      expect(cast.projects[0].activeSessions.length, 5);
      expect(cast.projects[1].id, '/beta');
      expect(cast.projects[1].activeSessions.length, 1);
      expect(cast.projects[2].id, '/gamma');
      expect(cast.projects[2].activeSessions.length, 0);
    });

    test('empty projects list round-trips correctly', () {
      const event = SesoriSseEvent.projectsSummary(projects: []);
      final json = event.toJson();

      expect(json['type'], 'projects.summary');
      expect(json['projects'], isEmpty);

      final parsed = SesoriSseEvent.fromJson(json);
      expect(parsed, isA<SesoriProjectsSummary>());
      final cast = parsed as SesoriProjectsSummary;
      expect(cast.projects, isEmpty);
    });
  });

  group('projectUpdated round-trip', () {
    test('decodes an older payload without timestamp metadata', () {
      final parsed = SesoriSseEvent.fromJson({
        'type': 'project.updated',
      });

      expect(parsed, isA<SesoriProjectUpdated>());
      final event = parsed as SesoriProjectUpdated;
      expect(event.projectID, isNull);
      expect(event.updatedAt, isNull);
    });

    test('preserves populated timestamp metadata', () {
      const event = SesoriSseEvent.projectUpdated(
        projectID: 'project-1',
        updatedAt: 1718400000000,
      );

      final json = event.toJson();
      final parsed = SesoriSseEvent.fromJson(json);

      expect(json['projectID'], 'project-1');
      expect(json['updatedAt'], 1718400000000);
      expect(parsed, event);
    });
  });

  // ---------------------------------------------------------------------------
  // Session-scoped event marker (SesoriSessionEvent)
  // ---------------------------------------------------------------------------

  group('SesoriSessionEvent marker interface', () {
    test('sessionCreated implements SesoriSessionEvent', () {
      const created = SesoriSseEvent.sessionCreated(
        info: Session(
          approvalOverride: null,
          autoContinuation: null,
          branchName: null,
          id: 'x',
          pluginId: legacyMissingPluginId,
          projectID: 'p',
          directory: '/d',
          parentID: null,
          title: null,
          time: null,
          promptDefaults: null,
          lastUserActivityAt: null,
          pinOrder: null,
          scheduledTask: null,
          interruption: null,
          forkedFrom: null,
          accountId: null,
        ),
      );
      expect(created, isA<SesoriSessionEvent>());
    });

    test('sessionUpdated implements SesoriSessionEvent', () {
      const updated = SesoriSseEvent.sessionUpdated(
        info: Session(
          approvalOverride: null,
          autoContinuation: null,
          branchName: null,
          id: 'x',
          pluginId: legacyMissingPluginId,
          projectID: 'p',
          directory: '/d',
          parentID: null,
          title: null,
          time: null,
          promptDefaults: null,
          lastUserActivityAt: null,
          pinOrder: null,
          scheduledTask: null,
          interruption: null,
          forkedFrom: null,
          accountId: null,
        ),
      );
      expect(updated, isA<SesoriSessionEvent>());
    });

    test('sessionDeleted implements SesoriSessionEvent', () {
      const deleted = SesoriSseEvent.sessionDeleted(
        info: Session(
          approvalOverride: null,
          autoContinuation: null,
          branchName: null,
          id: 'x',
          pluginId: legacyMissingPluginId,
          projectID: 'p',
          directory: '/d',
          parentID: null,
          title: null,
          time: null,
          promptDefaults: null,
          lastUserActivityAt: null,
          pinOrder: null,
          scheduledTask: null,
          interruption: null,
          forkedFrom: null,
          accountId: null,
        ),
      );
      expect(deleted, isA<SesoriSessionEvent>());
    });

    test('sessionPromptSettled implements SesoriSessionEvent', () {
      const event = SesoriSseEvent.sessionPromptSettled(sessionID: 'x', promptID: 'p');
      expect(event, isA<SesoriSessionEvent>());
    });

    test('sessionStatus implements SesoriSessionEvent', () {
      const status = SesoriSseEvent.sessionStatus(
        sessionID: 'x',
        status: SessionStatus.idle(),
      );
      expect(status, isA<SesoriSessionEvent>());
    });

    test('messageUpdated implements SesoriSessionEvent', () {
      const event = SesoriSseEvent.messageUpdated(
        info: Message.user(
          invocation: null,
          handoff: null,
          promptId: null,
          id: 'm',
          sessionID: 's',
          agent: null,
          time: null,
        ),
      );
      expect(event, isA<SesoriSessionEvent>());
    });

    test('projectsSummary does NOT implement SesoriSessionEvent', () {
      const event = SesoriSseEvent.projectsSummary(projects: []);
      expect(event, isNot(isA<SesoriSessionEvent>()));
    });

    test('serverHeartbeat does NOT implement SesoriSessionEvent', () {
      const event = SesoriSseEvent.serverHeartbeat();
      expect(event, isNot(isA<SesoriSessionEvent>()));
    });

    test('serverConnected does NOT implement SesoriSessionEvent', () {
      const event = SesoriSseEvent.serverConnected();
      expect(event, isNot(isA<SesoriSessionEvent>()));
    });
  });

  // ---------------------------------------------------------------------------
  // ProjectActivitySummary defaults
  // ---------------------------------------------------------------------------

  group('ProjectActivitySummary', () {
    test('requires id and activeSessions', () {
      const summary = ProjectActivitySummary(id: '/test', activeSessions: []);
      expect(summary.id, '/test');
      expect(summary.activeSessions, <ActiveSession>[]);
    });

    test('accepts explicit activeSessions list', () {
      const summary = ProjectActivitySummary(
        id: '/test',
        activeSessions: [
          ActiveSession(sending: null, id: 's1', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's2', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's3', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's4', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's5', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's6', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's7', lastUserActivityAt: null, updatedAt: null),
        ],
      );
      expect(summary.id, '/test');
      expect(summary.activeSessions.length, 7);
    });

    test('serializes id and activeSessions to JSON', () {
      const summary = ProjectActivitySummary(
        id: '/my/path',
        activeSessions: [
          ActiveSession(sending: null, id: 's1', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's2', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's3', lastUserActivityAt: null, updatedAt: null),
          ActiveSession(sending: null, id: 's4', lastUserActivityAt: null, updatedAt: null),
        ],
      );
      final json = summary.toJson();
      expect(json['id'], '/my/path');
      expect(json['activeSessions'], <Map<String, dynamic>>[
        {
          'id': 's1',
          'mainAgentRunning': false,
          'awaitingInput': false,
          'isRetrying': false,
          'childSessionIds': <String>[],
          'backgroundCommands': <Map<String, dynamic>>[],
        },
        {
          'id': 's2',
          'mainAgentRunning': false,
          'awaitingInput': false,
          'isRetrying': false,
          'childSessionIds': <String>[],
          'backgroundCommands': <Map<String, dynamic>>[],
        },
        {
          'id': 's3',
          'mainAgentRunning': false,
          'awaitingInput': false,
          'isRetrying': false,
          'childSessionIds': <String>[],
          'backgroundCommands': <Map<String, dynamic>>[],
        },
        {
          'id': 's4',
          'mainAgentRunning': false,
          'awaitingInput': false,
          'isRetrying': false,
          'childSessionIds': <String>[],
          'backgroundCommands': <Map<String, dynamic>>[],
        },
      ]);
    });

    test('active root ordering facts are additive and nullable', () {
      final legacy = ActiveSession.fromJson({
        'id': 'legacy',
        'mainAgentRunning': true,
        'awaitingInput': false,
        'isRetrying': false,
        'childSessionIds': <String>[],
        'backgroundCommands': <Map<String, dynamic>>[],
      });
      expect(legacy.lastUserActivityAt, isNull);
      expect(legacy.updatedAt, isNull);
      expect(legacy.toJson(), isNot(contains('lastUserActivityAt')));
      expect(legacy.toJson(), isNot(contains('updatedAt')));

      const current = ActiveSession(
        sending: null,
        id: 'current',
        mainAgentRunning: true,
        lastUserActivityAt: 20,
        updatedAt: 10,
      );
      expect(current.toJson()['lastUserActivityAt'], 20);
      expect(current.toJson()['updatedAt'], 10);
    });

    test('deserializes from JSON correctly', () {
      final json = <String, dynamic>{
        'id': '/from/json',
        'activeSessions': <Map<String, dynamic>>[
          {
            'id': 's1',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's2',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's3',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's4',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's5',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's6',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's7',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's8',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
          {
            'id': 's9',
            'mainAgentRunning': false,
            'awaitingInput': false,
            'isRetrying': false,
            'childSessionIds': <String>[],
            'backgroundCommands': <Map<String, dynamic>>[],
          },
        ],
      };
      final summary = ProjectActivitySummary.fromJson(json);
      expect(summary.id, '/from/json');
      expect(summary.activeSessions.length, 9);
    });

    test('fromJson requires activeSessions', () {
      final json = {'id': '/no/sessions'};
      expect(
        () => ProjectActivitySummary.fromJson(json),
        throwsA(isA<TypeError>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Wire-format type strings — no regressions
  // ---------------------------------------------------------------------------

  group('wire-format type strings', () {
    test('sessionCreated uses session.created', () {
      final json = const SesoriSseEvent.sessionCreated(
        info: Session(
          approvalOverride: null,
          autoContinuation: null,
          branchName: null,
          id: 'i',
          pluginId: legacyMissingPluginId,
          projectID: 'p',
          directory: '/d',
          parentID: null,
          title: null,
          time: null,
          promptDefaults: null,
          lastUserActivityAt: null,
          pinOrder: null,
          scheduledTask: null,
          interruption: null,
          forkedFrom: null,
          accountId: null,
        ),
      ).toJson();
      expect(json['type'], 'session.created');
    });

    test('sessionUpdated uses session.updated', () {
      final json = const SesoriSseEvent.sessionUpdated(
        info: Session(
          approvalOverride: null,
          autoContinuation: null,
          branchName: null,
          id: 'i',
          pluginId: legacyMissingPluginId,
          projectID: 'p',
          directory: '/d',
          parentID: null,
          title: null,
          time: null,
          promptDefaults: null,
          lastUserActivityAt: null,
          pinOrder: null,
          scheduledTask: null,
          interruption: null,
          forkedFrom: null,
          accountId: null,
        ),
      ).toJson();
      expect(json['type'], 'session.updated');
    });

    test('sessionDeleted uses session.deleted', () {
      final json = const SesoriSseEvent.sessionDeleted(
        info: Session(
          approvalOverride: null,
          autoContinuation: null,
          branchName: null,
          id: 'i',
          pluginId: legacyMissingPluginId,
          projectID: 'p',
          directory: '/d',
          parentID: null,
          title: null,
          time: null,
          promptDefaults: null,
          lastUserActivityAt: null,
          pinOrder: null,
          scheduledTask: null,
          interruption: null,
          forkedFrom: null,
          accountId: null,
        ),
      ).toJson();
      expect(json['type'], 'session.deleted');
    });

    test('sessionPromptSettled uses session.prompt-settled', () {
      final json = const SesoriSseEvent.sessionPromptSettled(sessionID: 'x', promptID: 'p').toJson();
      expect(json['type'], 'session.prompt-settled');
    });

    test('sessionStatus uses session.status', () {
      final json = const SesoriSseEvent.sessionStatus(
        sessionID: 'x',
        status: SessionStatus.busy(since: null),
      ).toJson();
      expect(json['type'], 'session.status');
    });

    test('messageUpdated uses message.updated', () {
      final json = const SesoriSseEvent.messageUpdated(
        info: Message.user(
          invocation: null,
          handoff: null,
          promptId: null,
          id: 'm',
          sessionID: 's',
          agent: null,
          time: null,
        ),
      ).toJson();
      expect(json['type'], 'message.updated');
    });

    test('serverHeartbeat uses server.heartbeat', () {
      final json = const SesoriSseEvent.serverHeartbeat().toJson();
      expect(json['type'], 'server.heartbeat');
    });

    test('serverConnected uses server.connected', () {
      final json = const SesoriSseEvent.serverConnected().toJson();
      expect(json['type'], 'server.connected');
    });

    test('projectsSummary uses projects.summary', () {
      final json = const SesoriSseEvent.projectsSummary(projects: []).toJson();
      expect(json['type'], 'projects.summary');
    });
  });
}
