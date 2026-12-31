import "package:sesori_bridge/src/foundation/command_short_name.dart";
import "package:test/test.dart";

void main() {
  const shown = {
    "npm run dev": "npm run dev",
    "npm run test:watch -- --token=madeupkey": "npm run test:watch",
    "flutter test test/a_test.dart": "flutter test",
    "cd client && PORT=3000 npm run dev": "npm run dev",
    "/bin/zsh -lc 'npm run dev'": "npm run dev",
    "/usr/local/bin/python3.12 serve.py --key madeupkey": "python3.12",
    "./gradlew assemble": "gradlew assemble",
    // Keys in front, in flags, headers and addresses.
    "API_KEY=madeupkey npm run dev": "npm run dev",
    "API_KEY='made up key' DB=x npm start": "npm start",
    "curl -H 'Authorization: Bearer madeupkey' https://x.test": "curl",
    "curl https://user:madeupkey@x.test/?token=madeupkey": "curl",
    "git clone https://madeupkey@x.test/a.git": "git clone",
    "docker login -p madeupkey": "docker login",
    "docker login sk-made-up-key-a1b2c3": "docker login",
    // A bare word after a program we don't know may be a password.
    "sshpass madeupkey ssh host": "sshpass",
    "mytool login madeupkey": "mytool",
  };
  shown.forEach((command, name) => test(command, () => expect(commandShortName(command: command), name)));

  const onlyCounted = [
    "",
    'API_KEY="made \$(cat up) key" npm run dev',
    r"API_KEY=made\ up\ key npm run dev",
    r"API_KEY=$(cat madeupkey) npm run dev",
    "(npm run dev)",
    "madeupkey;npm run dev",
    "sk-madeup-a1b2c3d4e5f6",
    "gh1madeup2key3",
    "\"\$TOOL\" madeupkey",
  ];
  for (final command in onlyCounted) {
    test("only counted: $command", () => expect(commandShortName(command: command), isNull));
  }
}
