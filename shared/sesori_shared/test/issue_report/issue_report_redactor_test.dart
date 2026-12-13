import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  final redactor = IssueReportRedactor(
    context: const IssueReportRedactionContext(
      homeDirectory: "/Users/alexd/",
      userNames: ["alexd", "AlexDochioiu", "ab", "dev"],
      hostName: "alexd-mbp.local",
      projects: [
        IssueReportRedactionProject(root: "/Users/alexd/code/acme-billing", name: "acme-billing"),
        IssueReportRedactionProject(root: "/Users/alexd/code/app", name: "app"),
      ],
      repositorySlugs: ["acme-corp/billing-service"],
    ),
  );

  final patternOnly = IssueReportRedactor(
    context: const IssueReportRedactionContext(
      homeDirectory: null,
      userNames: [],
      hostName: null,
      projects: [],
      repositorySlugs: [],
    ),
  );

  group("known values", () {
    final cases = <(String, String, String)>[
      ("home directory", "Log at /Users/alexd/.sesori/bridge.log", "Log at ~/.sesori/bridge.log"),
      (
        "project root before home",
        "Failed in /Users/alexd/code/acme-billing/lib/main.dart",
        "Failed in <project-1>/lib/main.dart",
      ),
      ("project root alone", "Opened /Users/alexd/code/acme-billing.", "Opened <project-1>."),
      ("not a longer sibling path", "See /Users/alexd/code/acme-billingx/y", "See ~/code/acme-billingx/y"),
      ("second project root", "cd /Users/alexd/code/app && make", "cd <project-2> && make"),
      ("project name", "The acme-billing project crashed", "The <project-1> project crashed"),
      ("user name, any case", "Signed in as alexdochioiu", "Signed in as <user>"),
      ("OS user name", "owner alexd group staff", "owner <user> group staff"),
      ("host before the user it contains", "ssh alexd-mbp.local", "ssh <host>"),
      ("host first label", "Computer: alexd-mbp", "Computer: <host>"),
      ("repository slug", "git@github.com:acme-corp/billing-service.git", "git@github.com:<repo-1>.git"),
      ("short user name stays", "Tab bar is broken", "Tab bar is broken"),
      ("common project name stays", "The app crashed on dev builds", "The app crashed on dev builds"),
      ("whole words only", "alexdx and xalexd stay", "alexdx and xalexd stay"),
    ];
    for (final (name, input, expected) in cases) {
      test(name, () => expect(redactor.redact(text: input), expected));
    }
  });

  group("patterns", () {
    final cases = <(String, String, String)>[
      ("email", "Contact jane.doe+bugs@example.co.uk now", "Contact <email> now"),
      ("SSH remote is not an email", "git@github.com:org/repo", "git@github.com:org/repo"),
      ("GitHub classic token", "token ghp_${"a1B2" * 9}", "token <secret>"),
      ("GitHub fine-grained token", "github_pat_${"11ABCDEFG0" * 3}_x", "<secret>"),
      ("Anthropic key", "sk-ant-api03-${"Ab1_" * 8}", "<secret>"),
      ("OpenAI project key", "sk-proj-${"Zz9" * 10}", "<secret>"),
      ("Slack token", "xoxb-1234567890-abcdefghij", "<secret>"),
      ("AWS access key id", "AKIAIOSFODNN7EXAMPLE used", "<secret> used"),
      (
        "JWT",
        "jwt=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U",
        "jwt=<secret>",
      ),
      ("Bearer token", "curl -H Bearer abcdef123456789", "curl -H Bearer <secret>"),
      (
        "Authorization header",
        "Authorization: Basic dXNlcjpwYXNz\nnext line",
        "Authorization: <secret>\nnext line",
      ),
      (
        "quoted Authorization header in JSON",
        '{"Authorization": "Basic EXAMPLEvalue0123456789==", "Accept": "application/json"}',
        '{"Authorization": "<secret>", "Accept": "application/json"}',
      ),
      (
        "quoted Proxy-Authorization header in a dict",
        "{'proxy-authorization': 'Digest user=x', 'host': 'example.com'}",
        "{'proxy-authorization': '<secret>', 'host': 'example.com'}",
      ),
      (
        "truncated quoted secret value",
        '{"user":"x","password":"exampleSecret1234\nnext',
        '{"user":"x","password":"<secret>"\nnext',
      ),
      (
        "truncated quoted Authorization header",
        '{"Authorization":"Basic EXAMPLEvalue0123456789==',
        '{"Authorization":"<secret>"',
      ),
      (
        "PEM private key",
        "before\n-----BEGIN RSA PRIVATE KEY-----\nMIIEow\nIBAAK\n-----END RSA PRIVATE KEY-----\nafter",
        "before\n<secret>\nafter",
      ),
      ("truncated PEM private key", "-----BEGIN PRIVATE KEY-----\nMIIEow", "<secret>"),
      ("URL credentials", "clone https://bob:hunter2@git.example.com/x", "clone https://<secret>@git.example.com/x"),
      ("env assignment", "OPENAI_API_KEY=abc123def456 next", "OPENAI_API_KEY=<secret> next"),
      ("JSON assignment", '{"access_token": "Zq81.mm-Q2x"}', '{"access_token": "<secret>"}'),
      ("password assignment", "password: hunter22!", "password: <secret>"),
      (
        "quoted value through its closing quote",
        '{"password":"hunter22!;private-suffix"}',
        '{"password":"<secret>"}',
      ),
      ("quoted value with spaces", 'secret = "alpha beta123456"', 'secret = "<secret>"'),
      ("short single-quoted value", "api_key='abc'", "api_key='<secret>'"),
      ("quoted value with an escaped quote", r'"token": "ab\"cd;ef" next', '"token": "<secret>" next'),
      ("macOS home", "at /Users/someone/x.dart", "at ~/x.dart"),
      ("Linux home", "at /home/someone/x.dart", "at ~/x.dart"),
      ("Windows home", r"at C:\Users\Someone\x.dart", r"at ~\x.dart"),
      ("Windows home with a space", r"at C:\Users\Jane Smith\project\main.dart", r"at ~\project\main.dart"),
      (
        "Windows home with a space and forward slashes",
        "at C:/Users/Jane Smith/project/main.dart",
        "at ~/project/main.dart",
      ),
      ("Windows home at the end", r"in C:\Users\Jane today", "in ~ today"),
      ("URL path is not a home", "https://example.com/home/page", "https://example.com/home/page"),
    ];
    for (final (name, input, expected) in cases) {
      test(name, () => expect(patternOnly.redact(text: input), expected));
    }
  });

  group("no false hits", () {
    final cases = <(String, String)>[
      (
        "ordinary prose",
        "The bridge stopped after I opened the project. The key: it happens every time I press Send, and "
            "the token count looked wrong. A bearer of bad news.",
      ),
      (
        "commit shas and short hex",
        "Fixed in 4f9e2b1 (full a94a8fe5ccb19ba61c4c0873d391e987982fbbd3), see 0xdeadbeef.",
      ),
      ("versions and packages", "@sesori/bridge@2.0.0 on macOS 15.2, Flutter 3.38.1, max_tokens=4096"),
      ("relative paths", "lib/src/home/users/view.dart and ./Users.md"),
    ];
    for (final (name, input) in cases) {
      test(name, () => expect(redactor.redact(text: input), input));
    }
  });

  test("redacting twice changes nothing", () {
    const input = """
alexd@alexd-mbp.local opened /Users/alexd/code/acme-billing/lib/a.dart and /home/other/b.dart
Authorization: Bearer abcdef123456789
GITHUB_TOKEN=ghp_abcdefghijklmnopqrstuvwxyz0123456789 password=hunter22! https://bob:pw1@example.com
mail alexd@example.com about acme-corp/billing-service on alexd-mbp
-----BEGIN OPENSSH PRIVATE KEY-----
b3BlbnNzaC1rZXktdjEAAAAA
-----END OPENSSH PRIVATE KEY-----
""";
    final once = redactor.redact(text: input);
    expect(redactor.redact(text: once), once);
    for (final leaked in ["alexd", "acme", "hunter22", "ghp_", "b3Blbn", "bob:", "other"]) {
      expect(once, isNot(contains(leaked)), reason: once);
    }
  });

  test("an empty context applies only the patterns", () {
    expect(patternOnly.redact(text: "acme-billing on alexd-mbp"), "acme-billing on alexd-mbp");
  });
}
