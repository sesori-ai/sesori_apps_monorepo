// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_agent_worktrees.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriAgentWorktreeList _$SesoriAgentWorktreeListFromJson(Map json) =>
    _SesoriAgentWorktreeList(
      worktrees: (json['worktrees'] as List<dynamic>)
          .map(
            (e) => SesoriAgentWorktree.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

Map<String, dynamic> _$SesoriAgentWorktreeListToJson(
  _SesoriAgentWorktreeList instance,
) => <String, dynamic>{
  'worktrees': instance.worktrees.map((e) => e.toJson()).toList(),
};

_SesoriAgentWorktree _$SesoriAgentWorktreeFromJson(Map json) =>
    _SesoriAgentWorktree(
      id: json['id'] as String,
      path: json['path'] as String,
      branch: json['branch'] as String,
      verdict: $enumDecode(
        _$SesoriAgentWorktreeVerdictEnumMap,
        json['verdict'],
        unknownValue: SesoriAgentWorktreeVerdict.unknown,
      ),
    );

Map<String, dynamic> _$SesoriAgentWorktreeToJson(
  _SesoriAgentWorktree instance,
) => <String, dynamic>{
  'id': instance.id,
  'path': instance.path,
  'branch': instance.branch,
  'verdict': _$SesoriAgentWorktreeVerdictEnumMap[instance.verdict]!,
};

const _$SesoriAgentWorktreeVerdictEnumMap = {
  SesoriAgentWorktreeVerdict.removable: 'removable',
  SesoriAgentWorktreeVerdict.folderGone: 'folderGone',
  SesoriAgentWorktreeVerdict.outsideRoot: 'outsideRoot',
  SesoriAgentWorktreeVerdict.agentPaused: 'agentPaused',
  SesoriAgentWorktreeVerdict.agentRunning: 'agentRunning',
  SesoriAgentWorktreeVerdict.agentHasOpenWork: 'agentHasOpenWork',
  SesoriAgentWorktreeVerdict.uncommittedChanges: 'uncommittedChanges',
  SesoriAgentWorktreeVerdict.commitsOnNoBranch: 'commitsOnNoBranch',
  SesoriAgentWorktreeVerdict.noPullRequest: 'noPullRequest',
  SesoriAgentWorktreeVerdict.pullRequestOpen: 'pullRequestOpen',
  SesoriAgentWorktreeVerdict.pullRequestClosed: 'pullRequestClosed',
  SesoriAgentWorktreeVerdict.commitsAfterMerge: 'commitsAfterMerge',
  SesoriAgentWorktreeVerdict.pullRequestUnchecked: 'pullRequestUnchecked',
  SesoriAgentWorktreeVerdict.removalFailed: 'removalFailed',
  SesoriAgentWorktreeVerdict.unknown: 'unknown',
};

_RemoveAgentWorktreeRequest _$RemoveAgentWorktreeRequestFromJson(Map json) =>
    _RemoveAgentWorktreeRequest(worktreeId: json['worktreeId'] as String);

Map<String, dynamic> _$RemoveAgentWorktreeRequestToJson(
  _RemoveAgentWorktreeRequest instance,
) => <String, dynamic>{'worktreeId': instance.worktreeId};

_SesoriAgentWorktreeRemoval _$SesoriAgentWorktreeRemovalFromJson(Map json) =>
    _SesoriAgentWorktreeRemoval(
      verdict: $enumDecode(
        _$SesoriAgentWorktreeVerdictEnumMap,
        json['verdict'],
        unknownValue: SesoriAgentWorktreeVerdict.unknown,
      ),
      worktrees: (json['worktrees'] as List<dynamic>)
          .map(
            (e) => SesoriAgentWorktree.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );

Map<String, dynamic> _$SesoriAgentWorktreeRemovalToJson(
  _SesoriAgentWorktreeRemoval instance,
) => <String, dynamic>{
  'verdict': _$SesoriAgentWorktreeVerdictEnumMap[instance.verdict]!,
  'worktrees': instance.worktrees.map((e) => e.toJson()).toList(),
};
