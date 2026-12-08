import "dart:convert";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a skill round-trips with its audience under a kind", () {
    const skill = SesoriSkill(
      id: "check-search-console",
      name: "Check Search Console",
      description: "Before any ranking report.",
      audience: SesoriSkillAudience.everyone(returnToAgentIds: ["agent-1"]),
      learnedByAgentId: "agent-1",
      createdAt: 5,
      text: "Open it.",
    );
    final json = jsonDecode(jsonEncode(skill)) as Map<String, dynamic>;

    expect(json["audience"], {
      "kind": "everyone",
      "returnToAgentIds": ["agent-1"],
    });
    expect(SesoriSkill.fromJson(json), skill);
  });

  test("an audience from a newer bridge reads as unknown", () {
    expect(SesoriSkillAudience.fromJson({"kind": "team"}), const SesoriSkillAudience.unknown());
  });
}
