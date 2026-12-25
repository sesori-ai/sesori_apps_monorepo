"""Bridge build configuration contracts; native release builds remain CI evidence."""
import re
import unittest
from pathlib import Path

WORKFLOW = Path(__file__).resolve().parents[1] / "workflows/_reusable-bridge-build.yml"


class BridgeBuildWorkflowTest(unittest.TestCase):
    def setUp(self):
        self.workflow = WORKFLOW.read_text()
        self.steps = re.findall(r"(?ms)^      - .*?(?=^      - |\Z)", self.workflow)

    def step_using(self, action):
        matches = [step for step in self.steps if f"uses: {action}" in step]
        self.assertEqual(len(matches), 1, action)
        return matches[0]

    def test_every_target_uses_the_source_pinned_standalone_dart_sdk(self):
        checkouts = [step for step in self.steps if "uses: actions/checkout@" in step]
        self.assertEqual(len(checkouts), 2)
        self.assertIn("ref: ${{ inputs.ref }}", checkouts[0])
        self.assertIn("path: .ci-workflow", checkouts[1])
        self.assertNotIn("ref: ${{ inputs.ref }}", checkouts[1])
        resolver = self.step_using("./.ci-workflow/.github/actions/resolve-flutter-dart-version")
        setup = self.step_using("dart-lang/setup-dart@")
        self.assertIn("id: dart-version", resolver)
        self.assertIn("sdk: ${{ steps.dart-version.outputs.version }}", setup)
        for step in (resolver, setup):
            self.assertNotRegex(step, r"(?m)^        if:")
        self.assertNotIn("uses: ./.ci-workflow/.github/actions/setup-flutter", self.workflow)
        self.assertNotIn("matrix.use_asdf", self.workflow)

    def test_pub_dependencies_are_cached_per_host_and_resolved_for_all_targets(self):
        cache = self.step_using("actions/cache@")
        self.assertIn("${{ runner.os }}-${{ runner.arch }}-pub-", cache)
        self.assertIn("hashFiles('bridge/pubspec.lock')", cache)
        self.assertNotRegex(cache, r"(?m)^        if:")
        dependencies = [step for step in self.steps if "run: dart pub get\n" in step]
        self.assertEqual(len(dependencies), 1)
        self.assertIn("working-directory: bridge\n", dependencies[0])
        self.assertNotRegex(dependencies[0], r"(?m)^        if:")

    def test_six_archives_keep_the_complete_cli_bundle(self):
        self.assertEqual(
            set(re.findall(r"asset_name: (\S+)", self.workflow)),
            {f"sesori-bridge-{os}-{arch}" for os in ("macos", "linux", "windows") for arch in ("x64", "arm64")},
        )
        self.assertIn("run: dart build cli -o build/cli", self.workflow)
        self.assertIn("-C build/cli/bundle .", self.workflow)
        self.assertIn('Compress-Archive -Path "bridge/app/build/cli/bundle/*"', self.workflow)

    def test_internal_releases_run_the_macos_tests_before_signing(self):
        tests = [i for i, step in enumerate(self.steps) if "_native_test.dart" in step]
        self.assertEqual(len(tests), 2)
        for i in tests:
            self.assertIn("if: inputs.macos_native_tests && matrix.asset_name == 'sesori-bridge-macos-arm64'\n", self.steps[i])
            self.assertNotIn("continue-on-error", self.steps[i])
        signing = next(i for i, step in enumerate(self.steps) if "name: Import signing certificate" in step)
        self.assertLess(max(tests), signing)
        release = WORKFLOW.with_name("release-all-platforms.yml").read_text()
        self.assertRegex(release, r"_reusable-bridge-build\.yml\n    with:\n(      .*\n)*      macos_native_tests: true\n")

    def test_macos_cli_is_signed_for_the_keychain_and_probed_before_upload(self):
        signing = next(step for step in self.steps if "name: Sign macOS bundle" in step)
        self.assertIn("--identifier sesori-bridge --options runtime", signing)
        self.assertIn("--entitlements ../../client/desktop/macos/Bridge.entitlements", signing)
        smoke = next(step for step in self.steps if "name: Smoke-test archived binary (Unix)" in step)
        self.assertLess(self.steps.index(signing), self.steps.index(smoke))  # A hardened-runtime kill fails the build.
        verification = next(step for step in self.steps if "name: Verify signed macOS archive" in step)
        self.assertIn('[ -z "$updated_cdhash" ] || [ "$shipped_cdhash" = "$updated_cdhash" ]', verification)
        self.assertIn("--identifier sesori-bridge --options runtime", verification)
        self.assertIn("--identifier bridge --options runtime", verification)
        gate = verification.index("""if ! grep -q "'secret-store-probe'" bin/bridge.dart; then""")
        self.assertIn("final name = 'secret-store-probe';", (WORKFLOW.parents[2] / "bridge/app/bin/bridge.dart").read_text())
        self.assertLess(verification.index('codesign --verify --strict --verbose=2 "$verification_dir/bin/sesori-bridge"'),
                        gate)  # Older sources keep the archive checks.
        probes = [verification.index(f"secret-store-probe --step {step}") for step in ("write", "refused", "read")]
        self.assertEqual([gate, *probes], sorted([gate, *probes]))  # Older rebuilt tags skip the probe.
        self.assertIn("::warning::This source has no secret-store-probe", verification)
        self.assertIn('keychain="$HOME/Library/Keychains/build.keychain-db"', verification)
        for binary, step in (("$shipped", "write"), ("$foreign", "refused"), ("$updated", "read")):
            self.assertIn(f'"{binary}" secret-store-probe --step {step} --keychain "$keychain"', verification)
        self.assertLess(self.steps.index(verification), self.steps.index(self.step_using("actions/upload-artifact@")))

    def test_only_a_stable_submission_stamps_a_stable_release(self):
        workflows = WORKFLOW.parent
        stamping = {path.name: re.findall(r"(?m)^      stable_release: (.+)$", path.read_text())
                    for path in workflows.glob("*.yml")}
        self.assertEqual({name: values for name, values in stamping.items() if values},
                         {"submit-release.yml": ["true"] * 3})
        submit = (workflows / "submit-release.yml").read_text()
        for job in ("build-bridge", "build-desktop-macos", "build-desktop-linux"):
            body = re.search(rf"(?ms)^  {job}:\n.*?(?=^  \S|\Z)", submit).group()
            self.assertIn("inputs.track == 'production'", body)
            self.assertIn("stable_release: true", body)
        desktop = (workflows / "desktop-qualification.yml").read_text()
        # A manual run can't stamp: only the workflow_call inputs declare it.
        self.assertEqual(desktop.count("      stable_release:\n"), 1)
        self.assertLess(desktop.index("      stable_release:\n"), desktop.index("  workflow_dispatch:"))
        for workflow in (self.workflow, desktop):
            self.assertRegex(workflow, r"      stable_release:\n(?:        .*\n)*        default: false\n")

    def test_the_stamp_is_checked_and_applied_before_the_build(self):
        checkout = next(step for step in self.steps if "path: .ci-workflow" in step)
        self.assertIn("            tool/release\n", checkout)
        stamp = next(step for step in self.steps if "name: Stamp stable release" in step)
        self.assertIn("if: inputs.stable_release\n", stamp)
        self.assertLess(stamp.index('"$TARGET_VERSION" == *-*'), stamp.index("stamp_stable_release.dart"))
        self.assertIn(".ci-workflow/tool/release/stable_stamp_support.dart --source .", stamp)
        order = [next(i for i, step in enumerate(self.steps) if f"name: {name}\n" in step)
                 for name in ("Apply build version", "Stamp stable release", "Build binary")]
        self.assertEqual(order, sorted(order))

    def test_each_desktop_job_checks_the_staging_tool_it_runs(self):
        desktop = (WORKFLOW.parent / "desktop-qualification.yml").read_text()
        for job, tool in (("macos-distribution", ".ci-workflow/client/desktop/tool/stage_desktop_bundle.dart"),
                          ("linux-distribution", "client/desktop/tool/stage_desktop_bundle.dart")):
            body = re.search(rf"(?ms)^  {job}:\n.*?(?=^  \S|\Z)", desktop).group()
            self.assertIn(f"--staging-tool {tool})", body)
            self.assertIn('${stamp[@]+"${stamp[@]}"}', body)


if __name__ == "__main__":
    unittest.main()
