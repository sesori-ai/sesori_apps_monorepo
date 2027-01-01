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
    "docker login -p madeupkey": "docker",
    "docker login madeupkey": "docker",
    "npm config set madeupkey": "npm",
    "npm token create madeupkey": "npm",
    "bundle config madeupkey": "bundle",
    "git credential madeupkey": "git",
    "dart pub token add madeupkey": "dart",
    // Nothing after a known task, except the script's name.
    "docker run madeupkey": "docker run",
    "flutter run madeupkey": "flutter run",
    "cargo run madeupkey": "cargo run",
    "npm test madeupkey": "npm test",
    "npm run login madeupkey": "npm run login",
    "npm run --silent madeupkey": "npm run",
    "pnpm dev madeupkey": "pnpm dev",
    "yarn storybook madeupkey": "yarn storybook",
    "yarn run dev madeupkey": "yarn run dev",
    "make release madeupkey": "make release",
    "make KEY=made/upkey release": "make",
    // A bare word after a program we don't know may be a password.
    "sshpass madeupkey ssh host": "sshpass",
    "mytool login madeupkey": "mytool",
    // A command that sets the key itself shows only its own name.
    "env API_KEY=made/upkey npm run dev": "env",
    "export API_KEY=made/upkey; npm run dev": "export",
    "sudo API_KEY=made/upkey npm run dev": "sudo",
    "API_KEY=made/upkey\nnpm run dev": "npm run dev",
  };
  shown.forEach(
    (command, name) => test(command, () => expect(const CommandShortNamer().shortNameOf(command: command), name)),
  );

  const onlyCounted = [
    "",
    r'API_KEY="made $(cat up) key" npm run dev',
    r"API_KEY=made\ up\ key npm run dev",
    r"API_KEY=$(cat madeupkey) npm run dev",
    "(npm run dev)",
    "madeupkey;npm run dev",
    "sk-madeup-a1b2c3d4e5f6",
    "gh1madeup2key3",
    r'"$TOOL" madeupkey',
    // A value the leading-assignment rule can't skip never reads as a path.
    r"API_KEY=$PREFIX/madeupkey npm run dev",
    r'API_KEY="$PREFIX/madeupkey rest" npm run dev',
    "API_KEY=made/upkey",
    "API_KEY='made'/upkey npm test",
    r"API_KEY=made\ up/key npm test",
    "API_KEY=made/upkey&&npm run dev",
    "API_KEY=made/upkey && npm run dev",
    "API_KEY=made/upkey; npm run dev",
    "API_KEY=(made up/key) npm run dev",
    "API_KEY+=made/upkey npm run dev",
    "PORT=1 API_KEY='made'/upkey npm test",
    r"$env:API_KEY='made/upkey'; npm run dev",
    r"bash -lc 'API_KEY=$PREFIX/madeupkey npm run dev'",
    "/bin/zsh -lc 'API_KEY=made/upkey'",
    "https://user:madeupkey@x.test/madeupkey",
    "made;up/key",
  ];
  for (final command in onlyCounted) {
    test("only counted: $command", () => expect(const CommandShortNamer().shortNameOf(command: command), isNull));
  }
}
