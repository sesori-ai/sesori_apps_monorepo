import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock, containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/learning_repository.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "pr_format_skill.dart";
import "sesori_preferences_skill.dart";
import "session_notice_service.dart";

/// Why [LearningService] refused a call.
enum LearningRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may do this.
  orchestratorOnly,
  blankInstructions,
  instructionsTooLong,

  /// The caller's profile has no skill of that id that the caller loads.
  unknownSkill,

  /// The skill belongs to agents, whose contents the orchestrator never
  /// reads.
  agentSkill,

  /// The caller loads the skill but may not change it.
  notYours,
  blankName,
  nameTooLong,
  blankDescription,
  descriptionTooLong,
  blankText,
  textTooLong,

  /// A name or description holds a marker that frames a notice, which could
  /// hide part of the notice that names it from the user.
  noticeMarker,

  /// The caller's profile has no agent of that id.
  unknownAgent,

  /// Only a skill attached to agents can be attached to more.
  notAttachable,
  alreadyShared,
}

class const LearningRefusedException({required final LearningRefusal reason}) implements Exception {
  @override
  String toString() => "LearningRefusedException: ${reason.name}";
}

/// What [LearningService.saveSkill] stored.
final class const SavedSkill({
  required final SesoriSkill skill,

  /// False when it replaced a skill of the same id.
  required final bool created,
});

/// What the orchestrator and agents of each profile learn: the `learning`
/// tool group, the skill routes, and the skill index briefs and duty notices
/// carry.
///
/// Each one edits only its own instructions. A skill is for everyone in the
/// profile, Sesori alone, or the agents it is attached to
/// ([SesoriSkillAudience]). An agent writes skills into its own set, and only
/// the orchestrator shares one with everyone. The orchestrator never reads
/// the agents' skills: it sees their names, to route work. A new skill of an
/// agent is told to the orchestrator after its turn, so the user sees it in
/// the chat.
class LearningService({
  required final SesoriAgentRepository _agents,
  required final LearningRepository _learning,
  required final SessionNoticeService _notices,
  required final Clock _clock,
}) {
  static const int maxNameLength = 80;
  static const int maxDescriptionLength = 300;

  /// Serializes skill changes, so two never pick one id or overwrite each
  /// other.
  final ParallelLock _lock = ParallelLock(maxParallelOperations: 1);

  /// [member]'s instructions, or null while it has none.
  Future<String?> instructionsOf({required SesoriAgent member}) => _learning.readInstructions(member: member);

  /// Gives a new [member] its first instructions.
  Future<void> seedInstructions({required SesoriAgent member, required String text}) =>
      _learning.writeInstructions(member: member, text: text);

  /// How many skills [profileId] has.
  int countSkills({required String profileId}) => _learning.countSkills(profileId: profileId);

  /// Gives [profileId] the bundled default skills, each shared with
  /// everyone, unless it was given that skill before: the profile keeps a
  /// record of each, so a skill the user edits or deletes is never written
  /// again. A skill the profile already keeps under the seed's id, such as
  /// a sesori-preferences skill Sesori wrote itself, stays as it is. A
  /// failure is logged, and tried again at the next call.
  Future<void> seedDefaultSkills({required String profileId}) => _lock.use(
    operation: () async {
      await _seed(
        profileId: profileId,
        skill: SeededSkill.prFormat,
        skillId: "pr-format",
        name: prFormatSkillName,
        description: prFormatSkillDescription,
        text: prFormatSkillText,
      );
      await _seed(
        profileId: profileId,
        skill: SeededSkill.preferences,
        skillId: "sesori-preferences",
        name: sesoriPreferencesSkillName,
        description: sesoriPreferencesSkillDescription,
        text: sesoriPreferencesSkillText,
      );
    },
  );

  Future<void> _seed({
    required String profileId,
    required SeededSkill skill,
    required String skillId,
    required String name,
    required String description,
    required String text,
  }) async {
    try {
      if (_learning.skillSeeded(profileId: profileId, skill: skill)) return;
      // A skill the profile already keeps under that id stays as it is, even
      // one that doesn't parse; an interrupted write's leftovers don't count.
      if (!_learning.skillFileExists(profileId: profileId, skillId: skillId)) {
        await _learning.writeSkill(
          profileId: profileId,
          skill: SesoriSkill(
            id: skillId,
            name: name,
            description: description,
            audience: const SesoriSkillAudience.everyone(returnToAgentIds: []),
            learnedByAgentId: null,
            createdAt: _clock.now().millisecondsSinceEpoch,
            text: text,
          ),
        );
      }
      await _learning.markSkillSeeded(profileId: profileId, skill: skill);
    } on Object catch (error, stackTrace) {
      Log.w("Could not give Sesori profile $profileId the $name skill", error, stackTrace);
    }
  }

  /// Replaces the caller's own instructions with [text].
  Future<void> updateInstructions({required SesoriToolCaller caller, required String text}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) throw const LearningRefusedException(reason: LearningRefusal.blankInstructions);
    if (!LearningRepository.instructionsFit(text: trimmed)) {
      throw const LearningRefusedException(reason: LearningRefusal.instructionsTooLong);
    }
    // Under the lock, and the member read inside it, so a move of the agent
    // to another profile does not leave this write in the old folder.
    await _lock.use(
      operation: () async {
        final member = await _member(caller: caller);
        await _learning.writeInstructions(member: member, text: trimmed);
      },
    );
  }

  /// The skill [skillId] when the caller loads it.
  Future<SesoriSkill> readSkill({required SesoriToolCaller caller, required String skillId}) async {
    final member = await _member(caller: caller);
    return await _loaded(member: member, skillId: skillId);
  }

  /// Saves a skill of the caller: a new one when [skillId] is null, which an
  /// orchestrator keeps to itself and an agent to its own set, or else the
  /// skill [skillId], which an orchestrator may change when it is not the
  /// agents' and an agent when it wrote it and it is still the agents'.
  Future<SavedSkill> saveSkill({
    required SesoriToolCaller caller,
    required String? skillId,
    required String name,
    required String description,
    required String text,
  }) async {
    final member = await _member(caller: caller);
    final checkedName = _line(
      text: name,
      maxLength: maxNameLength,
      blank: LearningRefusal.blankName,
      tooLong: LearningRefusal.nameTooLong,
    );
    final checkedDescription = _line(
      text: description,
      maxLength: maxDescriptionLength,
      blank: LearningRefusal.blankDescription,
      tooLong: LearningRefusal.descriptionTooLong,
    );
    final checkedText = text.trim();
    if (checkedText.isEmpty) throw const LearningRefusedException(reason: LearningRefusal.blankText);
    if (!LearningRepository.skillFits(text: checkedText)) {
      throw const LearningRefusedException(reason: LearningRefusal.textTooLong);
    }
    final saved = await _lock.use(
      operation: () async {
        if (skillId == null) {
          final skill = SesoriSkill(
            id: _learning.newSkillId(profileId: member.profileId, name: checkedName),
            name: checkedName,
            description: checkedDescription,
            audience: switch (member.role) {
              SesoriAgentRole.orchestrator => const SesoriSkillAudience.sesori(),
              SesoriAgentRole.agent => SesoriSkillAudience.agents(agentIds: [member.id]),
            },
            learnedByAgentId: member.role == SesoriAgentRole.agent ? member.id : null,
            createdAt: _clock.now().millisecondsSinceEpoch,
            text: checkedText,
          );
          await _learning.writeSkill(profileId: member.profileId, skill: skill);
          return SavedSkill(skill: skill, created: true);
        }
        final current = await _loaded(member: member, skillId: skillId);
        if (!_canChange(member: member, skill: current)) {
          throw const LearningRefusedException(reason: LearningRefusal.notYours);
        }
        final skill = current.copyWith(name: checkedName, description: checkedDescription, text: checkedText);
        await _learning.writeSkill(profileId: member.profileId, skill: skill);
        return SavedSkill(skill: skill, created: false);
      },
    );
    if (saved.created && member.role == SesoriAgentRole.agent) {
      unawaited(_tellLearned(agent: member, skill: saved.skill));
    }
    return saved;
  }

  /// Attaches the agents' skill [skillId] of the calling orchestrator's
  /// profile to its agents [agentIds] as well.
  Future<SesoriSkill> attachSkill({
    required SesoriToolCaller caller,
    required String skillId,
    required List<String> agentIds,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final members = await _agents.membersOfProfile(profileId: orchestrator.profileId);
    for (final agentId in agentIds) {
      if (!members.any((candidate) => candidate.id == agentId && candidate.role == SesoriAgentRole.agent)) {
        throw const LearningRefusedException(reason: LearningRefusal.unknownAgent);
      }
    }
    return await _lock.use(
      operation: () async {
        final skill = await _skillOfProfile(profileId: orchestrator.profileId, skillId: skillId);
        final audience = skill.audience;
        if (audience is! SesoriSkillAudienceAgents) {
          throw const LearningRefusedException(reason: LearningRefusal.notAttachable);
        }
        final attached = skill.copyWith(
          audience: SesoriSkillAudience.agents(agentIds: {...audience.agentIds, ...agentIds}.toList()),
        );
        await _learning.writeSkill(profileId: orchestrator.profileId, skill: attached);
        return attached;
      },
    );
  }

  /// Shares the skill [skillId] of the calling orchestrator's profile with
  /// everyone in it. It remembers the agents it was attached to, so
  /// [unshare] gives it back to them.
  Future<SesoriSkill> shareSkill({required SesoriToolCaller caller, required String skillId}) async {
    final orchestrator = await _orchestrator(caller: caller);
    return await _lock.use(
      operation: () async {
        final skill = await _skillOfProfile(profileId: orchestrator.profileId, skillId: skillId);
        final shared = skill.copyWith(
          audience: SesoriSkillAudience.everyone(
            returnToAgentIds: switch (skill.audience) {
              SesoriSkillAudienceAgents(:final agentIds) => agentIds,
              SesoriSkillAudienceSesori() => const [],
              SesoriSkillAudienceEveryone() => throw const LearningRefusedException(
                reason: LearningRefusal.alreadyShared,
              ),
              // The repository never reads one.
              SesoriSkillAudienceUnknown() => throw const LearningRefusedException(
                reason: LearningRefusal.unknownSkill,
              ),
            },
          ),
        );
        await _learning.writeSkill(profileId: orchestrator.profileId, skill: shared);
        return shared;
      },
    );
  }

  /// Moves the skills of [agent], as it was in its old profile, to
  /// [toProfileId], and returns them as they are there now: the ones only it
  /// loads go along, under a fresh id where the target profile uses theirs.
  /// Every other skill stays behind, and the agent leaves the agent list of
  /// each one it is on.
  Future<List<SesoriSkill>> moveAgentSkills({required SesoriAgent agent, required String toProfileId}) {
    return _lock.use(
      operation: () async {
        final from = agent.profileId;
        final moved = <SesoriSkill>[];
        for (final skill in await _learning.skillsOfProfile(profileId: from)) {
          switch (skill.audience) {
            case SesoriSkillAudienceAgents(:final agentIds) when agentIds.contains(agent.id):
              final others = [
                for (final agentId in agentIds)
                  if (agentId != agent.id) agentId,
              ];
              if (others.isNotEmpty) {
                await _learning.writeSkill(
                  profileId: from,
                  skill: skill.copyWith(audience: SesoriSkillAudience.agents(agentIds: others)),
                );
                continue;
              }
              final id = _learning.skillIdTaken(profileId: toProfileId, skillId: skill.id)
                  ? _learning.newSkillId(profileId: toProfileId, name: skill.name)
                  : skill.id;
              final copy = skill.copyWith(id: id);
              // Written before the original goes, so a failure leaves a copy
              // rather than nothing.
              await _learning.writeSkill(profileId: toProfileId, skill: copy);
              await _learning.deleteSkill(profileId: from, skillId: skill.id);
              moved.add(copy);
            case SesoriSkillAudienceEveryone(:final returnToAgentIds) when returnToAgentIds.contains(agent.id):
              await _learning.writeSkill(
                profileId: from,
                skill: skill.copyWith(
                  audience: SesoriSkillAudience.everyone(
                    returnToAgentIds: [
                      for (final agentId in returnToAgentIds)
                        if (agentId != agent.id) agentId,
                    ],
                  ),
                ),
              );
            case SesoriSkillAudienceAgents() ||
                SesoriSkillAudienceEveryone() ||
                SesoriSkillAudienceSesori() ||
                SesoriSkillAudienceUnknown():
              break;
          }
        }
        Log.i("Moved ${moved.length} skills of agent ${agent.id} from profile $from to $toProfileId");
        return moved;
      },
    );
  }

  /// Moves [agent]'s instructions, as it was in its old profile, to
  /// [toProfileId].
  Future<void> moveInstructions({required SesoriAgent agent, required String toProfileId}) => _lock.use(
    operation: () => _learning.moveInstructions(agent: agent, toProfileId: toProfileId),
  );

  /// The user's Undo of a share: the skill [skillId] of [profileId] goes back
  /// to the agents it is attached to, or to the orchestrator alone when it
  /// has none. A skill that is not shared stays as it is, with
  /// `wasShared` false, so a second Undo can say it was already undone. Null
  /// when the profile has no such skill.
  Future<({SesoriSkill skill, bool wasShared})?> unshare({required String profileId, required String skillId}) {
    return _lock.use(
      operation: () async {
        final skill = await _learning.readSkill(profileId: profileId, skillId: skillId);
        if (skill == null) return null;
        final audience = skill.audience;
        if (audience is! SesoriSkillAudienceEveryone) return (skill: skill, wasShared: false);
        final unshared = skill.copyWith(
          audience: audience.returnToAgentIds.isEmpty
              ? const SesoriSkillAudience.sesori()
              : SesoriSkillAudience.agents(agentIds: audience.returnToAgentIds),
        );
        await _learning.writeSkill(profileId: profileId, skill: unshared);
        Log.i("The user unshared skill $skillId of profile $profileId");
        return (skill: unshared, wasShared: true);
      },
    );
  }

  /// Every skill of [profileId], oldest first, for the app's Settings.
  Future<SesoriSkillList> skillList({required String profileId}) async =>
      SesoriSkillList(skills: await _learning.skillsOfProfile(profileId: profileId));

  /// The instructions, own skills and shared skills of the agent or
  /// orchestrator [agentId], retired or not, for its page in the app; null
  /// when there is none of that id.
  Future<SesoriAgentSkills?> agentSkills({required String agentId}) async {
    final member = await _agents.agentIncludingRetired(agentId: agentId);
    if (member == null) return null;
    final skills = await _learning.skillsOfProfile(profileId: member.profileId);
    return SesoriAgentSkills(
      instructions: await _learning.readInstructions(member: member),
      own: [
        for (final skill in skills)
          if (skill.audience is! SesoriSkillAudienceEveryone && _loads(member: member, skill: skill)) skill,
      ],
      shared: [
        for (final skill in skills)
          if (skill.audience is SesoriSkillAudienceEveryone) skill,
      ],
    );
  }

  /// The skills [member] loads, by id, name and description, for its brief
  /// and duty notices; for an orchestrator also each agent's skill names, so
  /// it can route work. Null when there are none, or when the skills cannot
  /// be listed, which is logged: the index helps, so it never stops a brief
  /// or notice.
  Future<String?> skillIndex({required SesoriAgent member}) async {
    try {
      return await _skillIndex(member: member);
    } on Object catch (error, stackTrace) {
      Log.w("Leaving out the skill index of ${member.id}", error, stackTrace);
      return null;
    }
  }

  Future<String?> _skillIndex({required SesoriAgent member}) async {
    final skills = await _learning.skillsOfProfile(profileId: member.profileId);
    final loaded = [
      for (final skill in skills)
        if (_loads(member: member, skill: skill)) _indexLine(skill: skill),
    ];
    final agentLines = <String>[];
    if (member.role == SesoriAgentRole.orchestrator) {
      for (final agent in await _agents.membersOfProfile(profileId: member.profileId)) {
        final names = [
          for (final skill in skills)
            if (skill.audience case SesoriSkillAudienceAgents(:final agentIds) when agentIds.contains(agent.id))
              skill.name,
        ];
        if (names.isNotEmpty) agentLines.add("- ${agent.name}: ${names.join("; ")}");
      }
    }
    if (loaded.isEmpty && agentLines.isEmpty) return null;
    return [
      if (loaded.isNotEmpty) "Your skills. Read one with read_skill before work it helps with:\n${loaded.join("\n")}",
      if (agentLines.isNotEmpty) "Your agents' skills, by name only, to route work:\n${agentLines.join("\n")}",
    ].join("\n\n");
  }

  static String _indexLine({required SesoriSkill skill}) {
    final shared = skill.audience is SesoriSkillAudienceEveryone ? ", shared" : "";
    return "- ${skill.name} (id: ${skill.id})$shared: ${skill.description}";
  }

  /// Tells the profile's orchestrator after its turn that [agent] learned
  /// [skill], so the user sees it in the chat.
  Future<void> _tellLearned({required SesoriAgent agent, required SesoriSkill skill}) async {
    final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
    // The profile's recovery logs a missing orchestrator.
    if (orchestrator == null) return;
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () => SessionNotice(
        summary: "${agent.name} learned a skill: “${skill.name}”.",
        guidance:
            "${agent.name} (id: ${agent.id}) saved a new skill, “${skill.name}” (id: ${skill.id}), which only it "
            "loads. Nothing to do now: it is in your skill index to route work. Share it with share_skill only "
            "when every agent should follow it.",
        reference: null,
        detail: SesoriNotice.skillLearned(
          skillId: skill.id,
          name: skill.name,
          agentId: agent.id,
          agentName: agent.name,
        ),
      ),
      onSent: null,
    );
    Log.i("Skill ${skill.id} notice to ${orchestrator.id}: ${outcome.name}");
  }

  /// The skill [skillId] of [member]'s profile when [member] loads it.
  Future<SesoriSkill> _loaded({required SesoriAgent member, required String skillId}) async {
    final skill = await _skillOfProfile(profileId: member.profileId, skillId: skillId);
    if (_loads(member: member, skill: skill)) return skill;
    if (member.role == SesoriAgentRole.orchestrator) {
      throw const LearningRefusedException(reason: LearningRefusal.agentSkill);
    }
    throw const LearningRefusedException(reason: LearningRefusal.unknownSkill);
  }

  Future<SesoriSkill> _skillOfProfile({required String profileId, required String skillId}) async =>
      await _learning.readSkill(profileId: profileId, skillId: skillId) ??
      (throw const LearningRefusedException(reason: LearningRefusal.unknownSkill));

  /// Whether [member] loads [skill].
  static bool _loads({required SesoriAgent member, required SesoriSkill skill}) => switch (skill.audience) {
    SesoriSkillAudienceEveryone() => true,
    SesoriSkillAudienceSesori() => member.role == SesoriAgentRole.orchestrator,
    SesoriSkillAudienceAgents(:final agentIds) => member.role == SesoriAgentRole.agent && agentIds.contains(member.id),
    SesoriSkillAudienceUnknown() => false,
  };

  /// Whether [member] may change [skill], which it loads: the orchestrator
  /// its own and the shared ones, an agent the unshared ones it wrote, so an
  /// agent a skill is attached to never rewrites another agent's.
  static bool _canChange({required SesoriAgent member, required SesoriSkill skill}) => switch (member.role) {
    SesoriAgentRole.orchestrator => true,
    SesoriAgentRole.agent => skill.audience is SesoriSkillAudienceAgents && skill.learnedByAgentId == member.id,
  };

  /// [text] as one trimmed line.
  static String _line({
    required String text,
    required int maxLength,
    required LearningRefusal blank,
    required LearningRefusal tooLong,
  }) {
    final line = text.trim().replaceAll(RegExp(r"\s+"), " ");
    if (line.isEmpty) throw LearningRefusedException(reason: blank);
    if (line.length > maxLength) throw LearningRefusedException(reason: tooLong);
    if (containsSessionNoticeMarker(text: line)) {
      throw const LearningRefusedException(reason: LearningRefusal.noticeMarker);
    }
    return line;
  }

  Future<SesoriAgent> _member({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const LearningRefusedException(reason: LearningRefusal.notSesori));

  Future<SesoriAgent> _orchestrator({required SesoriToolCaller caller}) async {
    final member = await _member(caller: caller);
    if (member.role != SesoriAgentRole.orchestrator) {
      throw const LearningRefusedException(reason: LearningRefusal.orchestratorOnly);
    }
    return member;
  }
}
