// The preferences skill every Sesori profile starts with, shared with
// everyone in it: what to ask the user and what to decide alone. Sesori
// keeps it as it learns; `LearningService` writes it once per profile.

const String sesoriPreferencesSkillName = "sesori-preferences";

const String sesoriPreferencesSkillDescription =
    "What to ask the user and what to decide alone, per project. Read it before a call the user might want to make.";

const String sesoriPreferencesSkillText = """
# Preferences
What to ask the user and what to decide alone. Rules only, one line each; revise in place. A line in quotes is the
user's own words; a line marked (inferred) is your reading and gives way to theirs.

## Always ask
- Anything public or sent from the user's accounts. Show the draft.
- Production and cloud changes, a merge that deploys included.
- Deleting the user's data, or a change that risks data loss or security.
- Money, pricing, legal or privacy text.
- Removing something the user or their customers use.
- Access to the user's accounts: the narrowest access the provider enforces.

## Ask
- Real choices about what the user will see. Facts only the user has.

## Decide alone, and list what matters under "Decided without asking"
- Everything else, with the option you would recommend.

## Learning
- A pick against your recommendation, a note or a chat correction: add or sharpen a rule.
- A veto of something decided alone: move that kind to Ask.
- A repeated low-risk pick may move that kind to Decide alone. An inference never grants permission for anything
  under Always ask; nothing leaves Always ask unless the user says so.

## Projects
One section per project: its stakes, then what to ask, decide alone and never do there. A rule learned in one project
stays there unless the user makes it general. A project with no section has unknown stakes: ask about anything
visible or public until its first answered page.
""";
