// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Desktop stills of the proposed Full Disk Access setup screen
// (.plan/active/full-disk-access-setup on plan/full-disk-access-setup).
// The screen is composed from the app's own Prego components, laid out like
// SesoriFirstRunView (top-aligned column, 600 pt wide at most), and rendered
// with the real desktop theme (buildPregoDesktopThemeData) and fonts.
//
// Run from client/desktop:
//   flutter test test/proposal/full_disk_access_setup_mock_test.dart
// PNGs land in /tmp/fda-mocks/ at 2x.
import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

/// Which proposal the screen shows.
enum FdaOption() {
  /// (a) Setup can't continue until access is granted.
  required,

  /// (b) Strongly recommended, with Skip for now.
  recommended,
}

/// Which moment of the screen.
enum FdaMoment() {
  ask,
  granted,
}

/// One wording draft for the screen.
class const FdaCopy({
  required final String title,
  required final String body,
  required final String primary,
  required final String checkAgain,
  required final String skip,
  required final String skipNote,
  required final String managedNote,
  required final String grantedTitle,
  required final String grantedBody,
  required final String continueLabel,
});

const List<String> _steps = [
  "Open System Settings › Privacy & Security › Full Disk Access.",
  "Turn on Sesori. macOS may ask for your password.",
  "Come back here. Sesori notices on its own.",
];

/// Draft 1, recommended: what the agent needs, and why the phone can't help.
const draftOne = FdaCopy(
  title: "Let your agents work in any folder",
  body:
      "Agents open folders like Desktop, Documents and Downloads as they work. Without Full Disk Access, "
      "macOS stops them with a prompt on this Mac, and you can't answer it from your phone.",
  primary: "Open System Settings",
  checkAgain: "Check again",
  skip: "Skip for now",
  skipNote: "Agents may stop at macOS prompts until it's on. Sesori will remind you.",
  managedNote:
      "Can't turn it on? Your organisation may manage this Mac. Ask your admin, or use Sesori on another computer.",
  grantedTitle: "Full Disk Access is on",
  grantedBody: "Your agents can work in any folder, even when you're on your phone.",
  continueLabel: "Continue",
);

/// Draft 2: leads with being away.
const draftTwo = FdaCopy(
  title: "Keep agents going while you're away",
  body:
      "When an agent opens a protected folder, macOS asks on this Mac. If you're on your phone, nobody can "
      "answer, and the agent waits. Full Disk Access lets it carry on.",
  primary: "Open System Settings",
  checkAgain: "I turned it on",
  skip: "Not now",
  skipNote: "You can turn it on later in Settings › Bridge.",
  managedNote:
      "Can't turn it on? Your organisation may manage this Mac. Ask your admin, or use Sesori on another computer.",
  grantedTitle: "You're all set",
  grantedBody: "Agents won't stop for folder prompts any more.",
  continueLabel: "Continue",
);

/// Draft 3: names the setting first, plainest.
const draftThree = FdaCopy(
  title: "Turn on Full Disk Access",
  body:
      "Sesori runs AI agents on this Mac. Full Disk Access lets them open the folders your tasks need "
      "without macOS pausing them for permission.",
  primary: "Open System Settings",
  checkAgain: "Check again",
  skip: "Skip",
  skipNote: "Without it, agents can pause at macOS prompts.",
  managedNote:
      "Can't turn it on? Your organisation may manage this Mac. Ask your admin, or use Sesori on another computer.",
  grantedTitle: "Full Disk Access is on",
  grantedBody: "Agents can open any folder without stopping to ask.",
  continueLabel: "Continue",
);

/// The proposed screen, in the first run's column.
class const FullDiskAccessSetupMock({
  super.key,
  required final FdaOption option,
  required final FdaMoment moment,
  required final FdaCopy copy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final granted = moment == FdaMoment.granted;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.x5l, PregoSpacing.xl, PregoSpacing.x3l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: granted ? prego.colors.bgSuccessSecondary : prego.colors.bgSurface2,
                      border: Border.all(color: prego.colors.borderSecondary),
                      borderRadius: BorderRadius.circular(PregoRadius.xl),
                    ),
                    child: SizedBox.square(
                      dimension: 72,
                      child: Icon(
                        granted ? TablerRegular.circle_check : TablerRegular.shield_lock,
                        size: 36,
                        color: granted ? prego.colors.fgSuccessPrimary : prego.colors.fgBrandPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: PregoSpacing.x3l),
                Text(
                  granted ? copy.grantedTitle : copy.title,
                  textAlign: TextAlign.center,
                  style: prego.textTheme.displayXs.medium.copyWith(color: prego.colors.textPrimary),
                ),
                const SizedBox(height: PregoSpacing.md),
                Text(
                  granted ? copy.grantedBody : copy.body,
                  textAlign: TextAlign.center,
                  style: prego.textTheme.textLg.regular.copyWith(color: prego.colors.textTertiary),
                ),
                const SizedBox(height: PregoSpacing.x3l),
                if (!granted) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: prego.colors.bgSurface2,
                      border: Border.all(color: prego.colors.borderSecondary),
                      borderRadius: BorderRadius.circular(PregoRadius.xl),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(PregoSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: PregoSpacing.md,
                        children: [
                          for (final (index, step) in _steps.indexed)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    "${index + 1}.",
                                    style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textTertiary),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    step,
                                    style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: PregoSpacing.x3l),
                ],
                Center(
                  child: PregoButtonsSolid(
                    label: granted ? copy.continueLabel : copy.primary,
                    hierarchy: PregoButtonsSolidHierarchy.primary,
                    size: PregoButtonsSolidSize.lg,
                    onPressed: () {},
                  ),
                ),
                if (!granted)
                  ...switch (option) {
                    FdaOption.recommended => [
                      const SizedBox(height: PregoSpacing.md),
                      Center(
                        child: PregoButtonsSolid(
                          label: copy.skip,
                          hierarchy: PregoButtonsSolidHierarchy.link,
                          size: PregoButtonsSolidSize.sm,
                          onPressed: () {},
                        ),
                      ),
                      const SizedBox(height: PregoSpacing.xs),
                      Text(
                        copy.skipNote,
                        textAlign: TextAlign.center,
                        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textQuaternary),
                      ),
                    ],
                    FdaOption.required => [
                      const SizedBox(height: PregoSpacing.md),
                      Center(
                        child: PregoButtonsSolid(
                          label: copy.checkAgain,
                          hierarchy: PregoButtonsSolidHierarchy.secondary,
                          size: PregoButtonsSolidSize.sm,
                          onPressed: () {},
                        ),
                      ),
                      const SizedBox(height: PregoSpacing.x2l),
                      Text(
                        copy.managedNote,
                        textAlign: TextAlign.center,
                        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                      ),
                      const SizedBox(height: PregoSpacing.sm),
                      Center(
                        child: PregoButtonsSolid(
                          label: "Settings",
                          hierarchy: PregoButtonsSolidHierarchy.link,
                          size: PregoButtonsSolidSize.sm,
                          onPressed: () {},
                        ),
                      ),
                    ],
                  },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _loadFonts() async {
  final satoshi = FontLoader(PregoTextTheme.fontFamily);
  for (final weight in ["Regular", "Medium", "Bold"]) {
    satoshi.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
  }
  await satoshi.load();
  for (final (family, file) in [
    ("TablerRegular", "Regular"),
    ("TablerLight", "Light"),
    ("TablerSolid", "Solid"),
  ]) {
    final loader = FontLoader("packages/theme_prego/$family");
    loader.addFont(rootBundle.load("packages/theme_prego/assets/fonts/TablerIcons/TablerIcons-$file.ttf"));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  final cases = <(String, FdaOption, FdaMoment, FdaCopy)>[
    ("desktop-b-recommended-ask", FdaOption.recommended, FdaMoment.ask, draftOne),
    ("desktop-a-required-ask", FdaOption.required, FdaMoment.ask, draftOne),
    ("desktop-granted", FdaOption.recommended, FdaMoment.granted, draftOne),
    ("desktop-b-recommended-ask-draft2", FdaOption.recommended, FdaMoment.ask, draftTwo),
    ("desktop-b-recommended-ask-draft3", FdaOption.recommended, FdaMoment.ask, draftThree),
    ("desktop-granted-draft2", FdaOption.recommended, FdaMoment.granted, draftTwo),
  ];
  for (final (name, option, moment, copy) in cases) {
    for (final brightness in Brightness.values) {
      final file = "$name-${brightness.name}";
      testWidgets(file, (tester) async {
        tester.view.physicalSize = const Size(2200, 1560);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: PregoInteractionMode.pointer,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildPregoDesktopThemeData(brightness: brightness),
              home: RepaintBoundary(
                key: const ValueKey("shot"),
                child: FullDiskAccessSetupMock(option: option, moment: moment, copy: copy),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey("shot")));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          expect(bytes, isNotNull);
          if (bytes == null) return;
          final out = File("/tmp/fda-mocks/$file.png");
          await out.parent.create(recursive: true);
          await out.writeAsBytes(bytes.buffer.asUint8List());
        });
      });
    }
  }
}
