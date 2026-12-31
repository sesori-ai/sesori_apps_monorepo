// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_inbox.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriInbox _$SesoriInboxFromJson(Map json) => _SesoriInbox(
  pages: (json['pages'] as List<dynamic>)
      .map((e) => SesoriInboxPage.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
  todos: (json['todos'] as List<dynamic>)
      .map((e) => SesoriInboxTodo.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
  settledPageCount: (json['settledPageCount'] as num).toInt(),
  settledTodoCount: (json['settledTodoCount'] as num).toInt(),
  olderPages: json['olderPages'] as String?,
  olderTodos: json['olderTodos'] as String?,
  unread: (json['unread'] as num?)?.toInt(),
  handedOverPages: (json['handedOverPages'] as List<dynamic>?)
      ?.map(
        (e) => SesoriInboxPage.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  handedOverTodos: (json['handedOverTodos'] as List<dynamic>?)
      ?.map(
        (e) => SesoriInboxTodo.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
);

Map<String, dynamic> _$SesoriInboxToJson(
  _SesoriInbox instance,
) => <String, dynamic>{
  'pages': instance.pages.map((e) => e.toJson()).toList(),
  'todos': instance.todos.map((e) => e.toJson()).toList(),
  'settledPageCount': instance.settledPageCount,
  'settledTodoCount': instance.settledTodoCount,
  'olderPages': ?instance.olderPages,
  'olderTodos': ?instance.olderTodos,
  'unread': ?instance.unread,
  'handedOverPages': ?instance.handedOverPages?.map((e) => e.toJson()).toList(),
  'handedOverTodos': ?instance.handedOverTodos?.map((e) => e.toJson()).toList(),
};

_SesoriInboxSettledPages _$SesoriInboxSettledPagesFromJson(Map json) =>
    _SesoriInboxSettledPages(
      pages: (json['pages'] as List<dynamic>)
          .map(
            (e) =>
                SesoriInboxPage.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      older: json['older'] as String?,
    );

Map<String, dynamic> _$SesoriInboxSettledPagesToJson(
  _SesoriInboxSettledPages instance,
) => <String, dynamic>{
  'pages': instance.pages.map((e) => e.toJson()).toList(),
  'older': ?instance.older,
};

_SesoriInboxSettledTodos _$SesoriInboxSettledTodosFromJson(Map json) =>
    _SesoriInboxSettledTodos(
      todos: (json['todos'] as List<dynamic>)
          .map(
            (e) =>
                SesoriInboxTodo.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      older: json['older'] as String?,
    );

Map<String, dynamic> _$SesoriInboxSettledTodosToJson(
  _SesoriInboxSettledTodos instance,
) => <String, dynamic>{
  'todos': instance.todos.map((e) => e.toJson()).toList(),
  'older': ?instance.older,
};

_SesoriInboxSentPart _$SesoriInboxSentPartFromJson(Map json) =>
    _SesoriInboxSentPart(
      question: PageQuestion.fromJson(
        Map<String, dynamic>.from(json['question'] as Map),
      ),
      answer: PageAnswer.fromJson(
        Map<String, dynamic>.from(json['answer'] as Map),
      ),
    );

Map<String, dynamic> _$SesoriInboxSentPartToJson(
  _SesoriInboxSentPart instance,
) => <String, dynamic>{
  'question': instance.question.toJson(),
  'answer': instance.answer.toJson(),
};

_SesoriInboxAgentTag _$SesoriInboxAgentTagFromJson(Map json) =>
    _SesoriInboxAgentTag(
      id: json['id'] as String,
      name: json['name'] as String,
    );

Map<String, dynamic> _$SesoriInboxAgentTagToJson(
  _SesoriInboxAgentTag instance,
) => <String, dynamic>{'id': instance.id, 'name': instance.name};

_SesoriInboxPage _$SesoriInboxPageFromJson(Map json) => _SesoriInboxPage(
  page: PendingPage.fromJson(Map<String, dynamic>.from(json['page'] as Map)),
  priority: $enumDecode(
    _$SesoriInboxPriorityEnumMap,
    json['priority'],
    unknownValue: SesoriInboxPriority.unknown,
  ),
  forAgent: json['forAgent'] == null
      ? null
      : SesoriInboxAgentTag.fromJson(
          Map<String, dynamic>.from(json['forAgent'] as Map),
        ),
  createdAt: (json['createdAt'] as num).toInt(),
  openedAt: (json['openedAt'] as num?)?.toInt(),
  updatedAt: (json['updatedAt'] as num?)?.toInt(),
  revision: (json['revision'] as num).toInt(),
  state: SesoriInboxPageState.fromJson(
    Map<String, dynamic>.from(json['state'] as Map),
  ),
  readAt: (json['readAt'] as num?)?.toInt(),
  lastReadAt: (json['lastReadAt'] as num?)?.toInt(),
  snoozedUntil: (json['snoozedUntil'] as num?)?.toInt(),
  returnedAt: (json['returnedAt'] as num?)?.toInt(),
  notificationId: (json['notificationId'] as num?)?.toInt(),
  opening: $enumDecodeNullable(
    _$SesoriOpeningPageEnumMap,
    json['opening'],
    unknownValue: SesoriOpeningPage.unknown,
  ),
  handedOverAt: (json['handedOverAt'] as num?)?.toInt(),
  result: json['result'] as String?,
  sentParts: (json['sentParts'] as List<dynamic>?)
      ?.map(
        (e) =>
            SesoriInboxSentPart.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  refineNote: json['refineNote'] as String?,
  replyMode: $enumDecodeNullable(
    _$SesoriInboxPageReplyModeEnumMap,
    json['replyMode'],
    unknownValue: SesoriInboxPageReplyMode.unknown,
  ),
);

Map<String, dynamic> _$SesoriInboxPageToJson(_SesoriInboxPage instance) =>
    <String, dynamic>{
      'page': instance.page.toJson(),
      'priority': _$SesoriInboxPriorityEnumMap[instance.priority]!,
      'forAgent': ?instance.forAgent?.toJson(),
      'createdAt': instance.createdAt,
      'openedAt': ?instance.openedAt,
      'updatedAt': ?instance.updatedAt,
      'revision': instance.revision,
      'state': instance.state.toJson(),
      'readAt': ?instance.readAt,
      'lastReadAt': ?instance.lastReadAt,
      'snoozedUntil': ?instance.snoozedUntil,
      'returnedAt': ?instance.returnedAt,
      'notificationId': ?instance.notificationId,
      'opening': ?_$SesoriOpeningPageEnumMap[instance.opening],
      'handedOverAt': ?instance.handedOverAt,
      'result': ?instance.result,
      'sentParts': ?instance.sentParts?.map((e) => e.toJson()).toList(),
      'refineNote': ?instance.refineNote,
      'replyMode': ?_$SesoriInboxPageReplyModeEnumMap[instance.replyMode],
    };

const _$SesoriInboxPriorityEnumMap = {
  SesoriInboxPriority.urgent: 'urgent',
  SesoriInboxPriority.high: 'high',
  SesoriInboxPriority.normal: 'normal',
  SesoriInboxPriority.whenever: 'whenever',
  SesoriInboxPriority.unknown: 'unknown',
};

const _$SesoriOpeningPageEnumMap = {
  SesoriOpeningPage.pastSessions: 'pastSessions',
  SesoriOpeningPage.offer: 'offer',
  SesoriOpeningPage.unknown: 'unknown',
};

const _$SesoriInboxPageReplyModeEnumMap = {
  SesoriInboxPageReplyMode.parts: 'parts',
  SesoriInboxPageReplyMode.decision: 'decision',
  SesoriInboxPageReplyMode.unknown: 'unknown',
};

SesoriInboxPageUnknown _$SesoriInboxPageUnknownFromJson(Map json) =>
    SesoriInboxPageUnknown($type: json['type'] as String?);

Map<String, dynamic> _$SesoriInboxPageUnknownToJson(
  SesoriInboxPageUnknown instance,
) => <String, dynamic>{'type': instance.$type};

SesoriInboxPagePending _$SesoriInboxPagePendingFromJson(Map json) =>
    SesoriInboxPagePending($type: json['type'] as String?);

Map<String, dynamic> _$SesoriInboxPagePendingToJson(
  SesoriInboxPagePending instance,
) => <String, dynamic>{'type': instance.$type};

SesoriInboxPageAnswered _$SesoriInboxPageAnsweredFromJson(Map json) =>
    SesoriInboxPageAnswered(
      answers: (json['answers'] as List<dynamic>)
          .map((e) => PageAnswer.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      note: json['note'] as String?,
      settledAt: (json['settledAt'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriInboxPageAnsweredToJson(
  SesoriInboxPageAnswered instance,
) => <String, dynamic>{
  'answers': instance.answers.map((e) => e.toJson()).toList(),
  'note': ?instance.note,
  'settledAt': instance.settledAt,
  'type': instance.$type,
};

SesoriInboxPageWithdrawn _$SesoriInboxPageWithdrawnFromJson(Map json) =>
    SesoriInboxPageWithdrawn(
      reason: json['reason'] as String,
      settledAt: (json['settledAt'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriInboxPageWithdrawnToJson(
  SesoriInboxPageWithdrawn instance,
) => <String, dynamic>{
  'reason': instance.reason,
  'settledAt': instance.settledAt,
  'type': instance.$type,
};

SesoriInboxPageRejected _$SesoriInboxPageRejectedFromJson(Map json) =>
    SesoriInboxPageRejected(
      note: json['note'] as String?,
      settledAt: (json['settledAt'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriInboxPageRejectedToJson(
  SesoriInboxPageRejected instance,
) => <String, dynamic>{
  'note': ?instance.note,
  'settledAt': instance.settledAt,
  'type': instance.$type,
};

_SesoriInboxTodo _$SesoriInboxTodoFromJson(Map json) => _SesoriInboxTodo(
  id: json['id'] as String,
  title: json['title'] as String,
  details: json['details'] as String,
  summary: json['summary'] as String?,
  priority: $enumDecode(
    _$SesoriInboxPriorityEnumMap,
    json['priority'],
    unknownValue: SesoriInboxPriority.unknown,
  ),
  forAgent: json['forAgent'] == null
      ? null
      : SesoriInboxAgentTag.fromJson(
          Map<String, dynamic>.from(json['forAgent'] as Map),
        ),
  createdAt: (json['createdAt'] as num).toInt(),
  updatedAt: (json['updatedAt'] as num?)?.toInt(),
  question: json['question'] == null
      ? null
      : SesoriInboxTodoQuestion.fromJson(
          Map<String, dynamic>.from(json['question'] as Map),
        ),
  state: SesoriInboxTodoState.fromJson(
    Map<String, dynamic>.from(json['state'] as Map),
  ),
  readAt: (json['readAt'] as num?)?.toInt(),
  lastReadAt: (json['lastReadAt'] as num?)?.toInt(),
  snoozedUntil: (json['snoozedUntil'] as num?)?.toInt(),
  returnedAt: (json['returnedAt'] as num?)?.toInt(),
  notificationId: (json['notificationId'] as num?)?.toInt(),
  handedOverAt: (json['handedOverAt'] as num?)?.toInt(),
  result: json['result'] as String?,
  kind: _todoKindFromJson(
    _readTodoKindKeys(json, 'kind') as Map<String, dynamic>,
  ),
);

Map<String, dynamic> _$SesoriInboxTodoToJson(_SesoriInboxTodo instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'details': instance.details,
      'summary': ?instance.summary,
      'priority': _$SesoriInboxPriorityEnumMap[instance.priority]!,
      'forAgent': ?instance.forAgent?.toJson(),
      'createdAt': instance.createdAt,
      'updatedAt': ?instance.updatedAt,
      'question': ?instance.question?.toJson(),
      'state': instance.state.toJson(),
      'readAt': ?instance.readAt,
      'lastReadAt': ?instance.lastReadAt,
      'snoozedUntil': ?instance.snoozedUntil,
      'returnedAt': ?instance.returnedAt,
      'notificationId': ?instance.notificationId,
      'handedOverAt': ?instance.handedOverAt,
      'result': ?instance.result,
    };

_SesoriInboxIssueReport _$SesoriInboxIssueReportFromJson(Map json) =>
    _SesoriInboxIssueReport(
      excerpt: json['excerpt'] as String?,
      versions: IssueReportVersions.fromJson(
        Map<String, dynamic>.from(json['versions'] as Map),
      ),
    );

Map<String, dynamic> _$SesoriInboxIssueReportToJson(
  _SesoriInboxIssueReport instance,
) => <String, dynamic>{
  'excerpt': ?instance.excerpt,
  'versions': instance.versions.toJson(),
};

_IssueReportVersions _$IssueReportVersionsFromJson(Map json) =>
    _IssueReportVersions(
      bridgeVersion: json['bridgeVersion'] as String,
      harness: json['harness'] as String,
      harnessVersion: json['harnessVersion'] as String?,
      os: json['os'] as String,
    );

Map<String, dynamic> _$IssueReportVersionsToJson(
  _IssueReportVersions instance,
) => <String, dynamic>{
  'bridgeVersion': instance.bridgeVersion,
  'harness': instance.harness,
  'harnessVersion': ?instance.harnessVersion,
  'os': instance.os,
};

_SesoriInboxTodoNotification _$SesoriInboxTodoNotificationFromJson(Map json) =>
    _SesoriInboxTodoNotification(
      kind: $enumDecode(
        _$SesoriNotificationKindEnumMap,
        json['kind'],
        unknownValue: SesoriNotificationKind.unknown,
      ),
      reason: json['reason'] as String,
    );

Map<String, dynamic> _$SesoriInboxTodoNotificationToJson(
  _SesoriInboxTodoNotification instance,
) => <String, dynamic>{
  'kind': _$SesoriNotificationKindEnumMap[instance.kind]!,
  'reason': instance.reason,
};

const _$SesoriNotificationKindEnumMap = {
  SesoriNotificationKind.requested: 'requested',
  SesoriNotificationKind.urgent: 'urgent',
  SesoriNotificationKind.unknown: 'unknown',
};

SesoriApprovalUnknown _$SesoriApprovalUnknownFromJson(Map json) =>
    SesoriApprovalUnknown($type: json['type'] as String?);

Map<String, dynamic> _$SesoriApprovalUnknownToJson(
  SesoriApprovalUnknown instance,
) => <String, dynamic>{'type': instance.$type};

SesoriApprovalSecretRun _$SesoriApprovalSecretRunFromJson(Map json) =>
    SesoriApprovalSecretRun(
      command: json['command'] as String,
      folder: json['folder'] as String,
      secretId: json['secretId'] as String,
      secretTitle: json['secretTitle'] as String,
      form: $enumDecode(
        _$PageSecretFormEnumMap,
        json['form'],
        unknownValue: PageSecretForm.unknown,
      ),
      retention: $enumDecode(
        _$PageSecretRetentionEnumMap,
        json['retention'],
        unknownValue: PageSecretRetention.unknown,
      ),
      sessionId: json['sessionId'] as String,
      sessionTitle: json['sessionTitle'] as String?,
      reason: json['reason'] as String?,
      timeOffer: json['timeOffer'] == null
          ? null
          : SesoriSecretTimeOffer.fromJson(
              Map<String, dynamic>.from(json['timeOffer'] as Map),
            ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriApprovalSecretRunToJson(
  SesoriApprovalSecretRun instance,
) => <String, dynamic>{
  'command': instance.command,
  'folder': instance.folder,
  'secretId': instance.secretId,
  'secretTitle': instance.secretTitle,
  'form': _$PageSecretFormEnumMap[instance.form]!,
  'retention': _$PageSecretRetentionEnumMap[instance.retention]!,
  'sessionId': instance.sessionId,
  'sessionTitle': ?instance.sessionTitle,
  'reason': ?instance.reason,
  'timeOffer': ?instance.timeOffer?.toJson(),
  'type': instance.$type,
};

const _$PageSecretFormEnumMap = {
  PageSecretForm.key: 'key',
  PageSecretForm.usernamePassword: 'usernamePassword',
  PageSecretForm.unknown: 'unknown',
};

const _$PageSecretRetentionEnumMap = {
  PageSecretRetention.persistent: 'persistent',
  PageSecretRetention.ephemeral: 'ephemeral',
  PageSecretRetention.unknown: 'unknown',
};

SesoriApprovalReplyTokenCommand _$SesoriApprovalReplyTokenCommandFromJson(
  Map json,
) => SesoriApprovalReplyTokenCommand(
  command: json['command'] as String,
  sessionId: json['sessionId'] as String,
  sessionTitle: json['sessionTitle'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriApprovalReplyTokenCommandToJson(
  SesoriApprovalReplyTokenCommand instance,
) => <String, dynamic>{
  'command': instance.command,
  'sessionId': instance.sessionId,
  'sessionTitle': ?instance.sessionTitle,
  'type': instance.$type,
};

SesoriApprovalSecretSave _$SesoriApprovalSecretSaveFromJson(Map json) =>
    SesoriApprovalSecretSave(
      command: json['command'] as String,
      folder: json['folder'] as String,
      secretTitle: json['secretTitle'] as String,
      retention: $enumDecode(
        _$PageSecretRetentionEnumMap,
        json['retention'],
        unknownValue: PageSecretRetention.unknown,
      ),
      sessionId: json['sessionId'] as String,
      sessionTitle: json['sessionTitle'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriApprovalSecretSaveToJson(
  SesoriApprovalSecretSave instance,
) => <String, dynamic>{
  'command': instance.command,
  'folder': instance.folder,
  'secretTitle': instance.secretTitle,
  'retention': _$PageSecretRetentionEnumMap[instance.retention]!,
  'sessionId': instance.sessionId,
  'sessionTitle': ?instance.sessionTitle,
  'type': instance.$type,
};

SesoriApprovalMcpServerSetup _$SesoriApprovalMcpServerSetupFromJson(Map json) =>
    SesoriApprovalMcpServerSetup(
      serverName: json['serverName'] as String,
      connection: McpServerSetupConnection.fromJson(
        Map<String, dynamic>.from(json['connection'] as Map),
      ),
      replaces: json['replaces'] == null
          ? null
          : McpServerSetupReplaced.fromJson(
              Map<String, dynamic>.from(json['replaces'] as Map),
            ),
      access: McpServerSetupAccess.fromJson(
        Map<String, dynamic>.from(json['access'] as Map),
      ),
      purpose: json['purpose'] as String?,
      why: json['why'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriApprovalMcpServerSetupToJson(
  SesoriApprovalMcpServerSetup instance,
) => <String, dynamic>{
  'serverName': instance.serverName,
  'connection': instance.connection.toJson(),
  'replaces': ?instance.replaces?.toJson(),
  'access': instance.access.toJson(),
  'purpose': ?instance.purpose,
  'why': instance.why,
  'type': instance.$type,
};

McpServerSetupConnectionUnknown _$McpServerSetupConnectionUnknownFromJson(
  Map json,
) => McpServerSetupConnectionUnknown($type: json['type'] as String?);

Map<String, dynamic> _$McpServerSetupConnectionUnknownToJson(
  McpServerSetupConnectionUnknown instance,
) => <String, dynamic>{'type': instance.$type};

McpServerSetupWeb _$McpServerSetupWebFromJson(Map json) => McpServerSetupWeb(
  address: json['address'] as String,
  signIn: $enumDecode(
    _$AddedMcpServerSignInEnumMap,
    json['signIn'],
    unknownValue: AddedMcpServerSignIn.unknown,
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$McpServerSetupWebToJson(McpServerSetupWeb instance) =>
    <String, dynamic>{
      'address': instance.address,
      'signIn': _$AddedMcpServerSignInEnumMap[instance.signIn]!,
      'type': instance.$type,
    };

const _$AddedMcpServerSignInEnumMap = {
  AddedMcpServerSignIn.none: 'none',
  AddedMcpServerSignIn.key: 'key',
  AddedMcpServerSignIn.browser: 'browser',
  AddedMcpServerSignIn.unknown: 'unknown',
};

_McpServerSetupReplaced _$McpServerSetupReplacedFromJson(Map json) =>
    _McpServerSetupReplaced(
      serverId: json['serverId'] as String,
      connection: McpServerSetupConnection.fromJson(
        Map<String, dynamic>.from(json['connection'] as Map),
      ),
    );

Map<String, dynamic> _$McpServerSetupReplacedToJson(
  _McpServerSetupReplaced instance,
) => <String, dynamic>{
  'serverId': instance.serverId,
  'connection': instance.connection.toJson(),
};

McpServerSetupAccessUnknown _$McpServerSetupAccessUnknownFromJson(Map json) =>
    McpServerSetupAccessUnknown($type: json['type'] as String?);

Map<String, dynamic> _$McpServerSetupAccessUnknownToJson(
  McpServerSetupAccessUnknown instance,
) => <String, dynamic>{'type': instance.$type};

McpServerSetupAllAgents _$McpServerSetupAllAgentsFromJson(Map json) =>
    McpServerSetupAllAgents($type: json['type'] as String?);

Map<String, dynamic> _$McpServerSetupAllAgentsToJson(
  McpServerSetupAllAgents instance,
) => <String, dynamic>{'type': instance.$type};

McpServerSetupChosenAgents _$McpServerSetupChosenAgentsFromJson(Map json) =>
    McpServerSetupChosenAgents(
      agents: (json['agents'] as List<dynamic>)
          .map(
            (e) => McpServerSetupAgent.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$McpServerSetupChosenAgentsToJson(
  McpServerSetupChosenAgents instance,
) => <String, dynamic>{
  'agents': instance.agents.map((e) => e.toJson()).toList(),
  'type': instance.$type,
};

_McpServerSetupAgent _$McpServerSetupAgentFromJson(Map json) =>
    _McpServerSetupAgent(
      id: json['id'] as String,
      name: json['name'] as String,
    );

Map<String, dynamic> _$McpServerSetupAgentToJson(
  _McpServerSetupAgent instance,
) => <String, dynamic>{'id': instance.id, 'name': instance.name};

_SesoriSecretTimeOffer _$SesoriSecretTimeOfferFromJson(Map json) =>
    _SesoriSecretTimeOffer(
      askedMinutes: (json['askedMinutes'] as num?)?.toInt(),
      secretExpiresAt: (json['secretExpiresAt'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SesoriSecretTimeOfferToJson(
  _SesoriSecretTimeOffer instance,
) => <String, dynamic>{
  'askedMinutes': ?instance.askedMinutes,
  'secretExpiresAt': ?instance.secretExpiresAt,
};

_SesoriInboxTodoMcpSignIn _$SesoriInboxTodoMcpSignInFromJson(Map json) =>
    _SesoriInboxTodoMcpSignIn(
      inventory: McpInventoryRequest.fromJson(
        Map<String, dynamic>.from(json['inventory'] as Map),
      ),
      serverKey: json['serverKey'] as String,
      serverName: json['serverName'] as String?,
    );

Map<String, dynamic> _$SesoriInboxTodoMcpSignInToJson(
  _SesoriInboxTodoMcpSignIn instance,
) => <String, dynamic>{
  'inventory': instance.inventory.toJson(),
  'serverKey': instance.serverKey,
  'serverName': ?instance.serverName,
};

SesoriInboxTodoUnknown _$SesoriInboxTodoUnknownFromJson(Map json) =>
    SesoriInboxTodoUnknown($type: json['type'] as String?);

Map<String, dynamic> _$SesoriInboxTodoUnknownToJson(
  SesoriInboxTodoUnknown instance,
) => <String, dynamic>{'type': instance.$type};

SesoriInboxTodoOpen _$SesoriInboxTodoOpenFromJson(Map json) =>
    SesoriInboxTodoOpen($type: json['type'] as String?);

Map<String, dynamic> _$SesoriInboxTodoOpenToJson(
  SesoriInboxTodoOpen instance,
) => <String, dynamic>{'type': instance.$type};

SesoriInboxTodoDone _$SesoriInboxTodoDoneFromJson(Map json) =>
    SesoriInboxTodoDone(
      note: json['note'] as String?,
      settledAt: (json['settledAt'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriInboxTodoDoneToJson(
  SesoriInboxTodoDone instance,
) => <String, dynamic>{
  'note': ?instance.note,
  'settledAt': instance.settledAt,
  'type': instance.$type,
};

SesoriInboxTodoCantDo _$SesoriInboxTodoCantDoFromJson(Map json) =>
    SesoriInboxTodoCantDo(
      note: json['note'] as String,
      settledAt: (json['settledAt'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriInboxTodoCantDoToJson(
  SesoriInboxTodoCantDo instance,
) => <String, dynamic>{
  'note': instance.note,
  'settledAt': instance.settledAt,
  'type': instance.$type,
};

SesoriInboxTodoWithdrawn _$SesoriInboxTodoWithdrawnFromJson(Map json) =>
    SesoriInboxTodoWithdrawn(
      reason: json['reason'] as String,
      settledAt: (json['settledAt'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriInboxTodoWithdrawnToJson(
  SesoriInboxTodoWithdrawn instance,
) => <String, dynamic>{
  'reason': instance.reason,
  'settledAt': instance.settledAt,
  'type': instance.$type,
};

SesoriInboxTodoQuestionUnknown _$SesoriInboxTodoQuestionUnknownFromJson(
  Map json,
) => SesoriInboxTodoQuestionUnknown($type: json['type'] as String?);

Map<String, dynamic> _$SesoriInboxTodoQuestionUnknownToJson(
  SesoriInboxTodoQuestionUnknown instance,
) => <String, dynamic>{'type': instance.$type};

SesoriInboxTodoQuestionAsked _$SesoriInboxTodoQuestionAskedFromJson(Map json) =>
    SesoriInboxTodoQuestionAsked(
      question: json['question'] as String,
      askedAt: (json['askedAt'] as num).toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriInboxTodoQuestionAskedToJson(
  SesoriInboxTodoQuestionAsked instance,
) => <String, dynamic>{
  'question': instance.question,
  'askedAt': instance.askedAt,
  'type': instance.$type,
};

SesoriInboxTodoQuestionAnswered _$SesoriInboxTodoQuestionAnsweredFromJson(
  Map json,
) => SesoriInboxTodoQuestionAnswered(
  question: json['question'] as String,
  askedAt: (json['askedAt'] as num).toInt(),
  reply: json['reply'] as String?,
  answeredAt: (json['answeredAt'] as num).toInt(),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriInboxTodoQuestionAnsweredToJson(
  SesoriInboxTodoQuestionAnswered instance,
) => <String, dynamic>{
  'question': instance.question,
  'askedAt': instance.askedAt,
  'reply': ?instance.reply,
  'answeredAt': instance.answeredAt,
  'type': instance.$type,
};

_OpenInboxPageRequest _$OpenInboxPageRequestFromJson(Map json) =>
    _OpenInboxPageRequest(pageId: json['pageId'] as String);

Map<String, dynamic> _$OpenInboxPageRequestToJson(
  _OpenInboxPageRequest instance,
) => <String, dynamic>{'pageId': instance.pageId};

_SetInboxItemReadRequest _$SetInboxItemReadRequestFromJson(Map json) =>
    _SetInboxItemReadRequest(
      kind: $enumDecode(
        _$SesoriInboxItemKindEnumMap,
        json['kind'],
        unknownValue: SesoriInboxItemKind.unknown,
      ),
      id: json['id'] as String,
      read: json['read'] as bool,
    );

Map<String, dynamic> _$SetInboxItemReadRequestToJson(
  _SetInboxItemReadRequest instance,
) => <String, dynamic>{
  'kind': _$SesoriInboxItemKindEnumMap[instance.kind]!,
  'id': instance.id,
  'read': instance.read,
};

const _$SesoriInboxItemKindEnumMap = {
  SesoriInboxItemKind.page: 'page',
  SesoriInboxItemKind.todo: 'todo',
  SesoriInboxItemKind.unknown: 'unknown',
};

_SnoozeInboxItemRequest _$SnoozeInboxItemRequestFromJson(Map json) =>
    _SnoozeInboxItemRequest(
      kind: $enumDecode(
        _$SesoriInboxItemKindEnumMap,
        json['kind'],
        unknownValue: SesoriInboxItemKind.unknown,
      ),
      id: json['id'] as String,
      until: (json['until'] as num).toInt(),
    );

Map<String, dynamic> _$SnoozeInboxItemRequestToJson(
  _SnoozeInboxItemRequest instance,
) => <String, dynamic>{
  'kind': _$SesoriInboxItemKindEnumMap[instance.kind]!,
  'id': instance.id,
  'until': instance.until,
};

_SubmitInboxPageRequest _$SubmitInboxPageRequestFromJson(Map json) =>
    _SubmitInboxPageRequest(
      pageId: json['pageId'] as String,
      revision: (json['revision'] as num).toInt(),
      answers: (json['answers'] as List<dynamic>)
          .map((e) => PageAnswer.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      note: json['note'] as String?,
    );

Map<String, dynamic> _$SubmitInboxPageRequestToJson(
  _SubmitInboxPageRequest instance,
) => <String, dynamic>{
  'pageId': instance.pageId,
  'revision': instance.revision,
  'answers': instance.answers.map((e) => e.toJson()).toList(),
  'note': ?instance.note,
};

_ReturnInboxPageRequest _$ReturnInboxPageRequestFromJson(Map json) =>
    _ReturnInboxPageRequest(
      pageId: json['pageId'] as String,
      revision: (json['revision'] as num).toInt(),
      answers: (json['answers'] as List<dynamic>)
          .map((e) => PageAnswer.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      note: json['note'] as String?,
    );

Map<String, dynamic> _$ReturnInboxPageRequestToJson(
  _ReturnInboxPageRequest instance,
) => <String, dynamic>{
  'pageId': instance.pageId,
  'revision': instance.revision,
  'answers': instance.answers.map((e) => e.toJson()).toList(),
  'note': ?instance.note,
};

_RejectInboxPageRequest _$RejectInboxPageRequestFromJson(Map json) =>
    _RejectInboxPageRequest(
      pageId: json['pageId'] as String,
      note: json['note'] as String?,
    );

Map<String, dynamic> _$RejectInboxPageRequestToJson(
  _RejectInboxPageRequest instance,
) => <String, dynamic>{'pageId': instance.pageId, 'note': ?instance.note};

_SettleTodoRequest _$SettleTodoRequestFromJson(Map json) => _SettleTodoRequest(
  todoId: json['todoId'] as String,
  outcome: SesoriTodoOutcome.fromJson(
    Map<String, dynamic>.from(json['outcome'] as Map),
  ),
);

Map<String, dynamic> _$SettleTodoRequestToJson(_SettleTodoRequest instance) =>
    <String, dynamic>{
      'todoId': instance.todoId,
      'outcome': instance.outcome.toJson(),
    };

_AskTodoRequest _$AskTodoRequestFromJson(Map json) => _AskTodoRequest(
  todoId: json['todoId'] as String,
  question: json['question'] as String,
);

Map<String, dynamic> _$AskTodoRequestToJson(_AskTodoRequest instance) =>
    <String, dynamic>{'todoId': instance.todoId, 'question': instance.question};

_AnswerApprovalRequest _$AnswerApprovalRequestFromJson(Map json) =>
    _AnswerApprovalRequest(
      todoId: json['todoId'] as String,
      decision: $enumDecode(
        _$SesoriApprovalDecisionEnumMap,
        json['decision'],
        unknownValue: SesoriApprovalDecision.unknown,
      ),
      allowForSeconds: (json['allowForSeconds'] as num?)?.toInt(),
      note: json['note'] as String?,
      key: json['key'] as String?,
      attemptId: json['attemptId'] as String?,
    );

Map<String, dynamic> _$AnswerApprovalRequestToJson(
  _AnswerApprovalRequest instance,
) => <String, dynamic>{
  'todoId': instance.todoId,
  'decision': _$SesoriApprovalDecisionEnumMap[instance.decision]!,
  'allowForSeconds': ?instance.allowForSeconds,
  'note': ?instance.note,
  'key': ?instance.key,
  'attemptId': ?instance.attemptId,
};

const _$SesoriApprovalDecisionEnumMap = {
  SesoriApprovalDecision.approve: 'approve',
  SesoriApprovalDecision.deny: 'deny',
  SesoriApprovalDecision.alwaysAllow: 'alwaysAllow',
  SesoriApprovalDecision.allowForTime: 'allowForTime',
  SesoriApprovalDecision.unknown: 'unknown',
};

SesoriTodoOutcomeUnknown _$SesoriTodoOutcomeUnknownFromJson(Map json) =>
    SesoriTodoOutcomeUnknown($type: json['type'] as String?);

Map<String, dynamic> _$SesoriTodoOutcomeUnknownToJson(
  SesoriTodoOutcomeUnknown instance,
) => <String, dynamic>{'type': instance.$type};

SesoriTodoDone _$SesoriTodoDoneFromJson(Map json) => SesoriTodoDone(
  note: json['note'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriTodoDoneToJson(SesoriTodoDone instance) =>
    <String, dynamic>{'note': ?instance.note, 'type': instance.$type};

SesoriTodoCantDo _$SesoriTodoCantDoFromJson(Map json) => SesoriTodoCantDo(
  note: json['note'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriTodoCantDoToJson(SesoriTodoCantDo instance) =>
    <String, dynamic>{'note': instance.note, 'type': instance.$type};

TodoSettleUnknown _$TodoSettleUnknownFromJson(Map json) =>
    TodoSettleUnknown($type: json['type'] as String?);

Map<String, dynamic> _$TodoSettleUnknownToJson(TodoSettleUnknown instance) =>
    <String, dynamic>{'type': instance.$type};

TodoSettleAccepted _$TodoSettleAcceptedFromJson(Map json) =>
    TodoSettleAccepted($type: json['type'] as String?);

Map<String, dynamic> _$TodoSettleAcceptedToJson(TodoSettleAccepted instance) =>
    <String, dynamic>{'type': instance.$type};

TodoSettleAlreadySettled _$TodoSettleAlreadySettledFromJson(Map json) =>
    TodoSettleAlreadySettled($type: json['type'] as String?);

Map<String, dynamic> _$TodoSettleAlreadySettledToJson(
  TodoSettleAlreadySettled instance,
) => <String, dynamic>{'type': instance.$type};

TodoSettleTryFailed _$TodoSettleTryFailedFromJson(Map json) =>
    TodoSettleTryFailed(
      problem: $enumDecode(
        _$AddedMcpServerProblemEnumMap,
        json['problem'],
        unknownValue: AddedMcpServerProblem.unknown,
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$TodoSettleTryFailedToJson(
  TodoSettleTryFailed instance,
) => <String, dynamic>{
  'problem': _$AddedMcpServerProblemEnumMap[instance.problem]!,
  'type': instance.$type,
};

const _$AddedMcpServerProblemEnumMap = {
  AddedMcpServerProblem.invalidName: 'invalidName',
  AddedMcpServerProblem.nameTaken: 'nameTaken',
  AddedMcpServerProblem.invalidAddress: 'invalidAddress',
  AddedMcpServerProblem.invalidKey: 'invalidKey',
  AddedMcpServerProblem.keyTooLong: 'keyTooLong',
  AddedMcpServerProblem.noSecretStore: 'noSecretStore',
  AddedMcpServerProblem.keyRefused: 'keyRefused',
  AddedMcpServerProblem.keyNeeded: 'keyNeeded',
  AddedMcpServerProblem.accessRefused: 'accessRefused',
  AddedMcpServerProblem.unreachable: 'unreachable',
  AddedMcpServerProblem.timeout: 'timeout',
  AddedMcpServerProblem.redirect: 'redirect',
  AddedMcpServerProblem.notAnMcpServer: 'notAnMcpServer',
  AddedMcpServerProblem.serverError: 'serverError',
  AddedMcpServerProblem.tooLarge: 'tooLarge',
  AddedMcpServerProblem.compressed: 'compressed',
  AddedMcpServerProblem.cancelled: 'cancelled',
  AddedMcpServerProblem.browserSignInUnavailable: 'browserSignInUnavailable',
  AddedMcpServerProblem.signInAddressRefused: 'signInAddressRefused',
  AddedMcpServerProblem.signInDeclined: 'signInDeclined',
  AddedMcpServerProblem.signInExpired: 'signInExpired',
  AddedMcpServerProblem.signInReturnRefused: 'signInReturnRefused',
  AddedMcpServerProblem.signInRefused: 'signInRefused',
  AddedMcpServerProblem.signInTooLong: 'signInTooLong',
  AddedMcpServerProblem.serverChanged: 'serverChanged',
  AddedMcpServerProblem.setupClosed: 'setupClosed',
  AddedMcpServerProblem.unknown: 'unknown',
};
