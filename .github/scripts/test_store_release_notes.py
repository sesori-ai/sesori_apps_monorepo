"""Source contracts: production promotion always uploads the public notes."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORKFLOW = ROOT / ".github" / "workflows" / "submit-release.yml"
ANDROID_FASTFILE = ROOT / "client" / "app" / "android" / "fastlane" / "Fastfile"


class StoreReleaseNotesTest(unittest.TestCase):
    def test_android_release_notes_path_ignores_the_listing_publish_gate(self):
        after = WORKFLOW.read_text().split("\n  submit-android:\n", 1)[1]
        # The job ends at the next top-level job key (two-space indent), whatever its name.
        android_job = re.split(r"\n  [A-Za-z0-9_-]+:\n", after, maxsplit=1)[0]
        line = next(l for l in android_job.splitlines() if l.strip().startswith("ANDROID_RELEASE_NOTES_PATH:"))
        self.assertIn("steps.cometa.outcome == 'success'", line)
        self.assertNotIn("steps.gate", line)
        self.assertIn("/store-metadata/android", line)

    def test_android_promotion_uploads_changelogs_whenever_release_notes_exist(self):
        lane = ANDROID_FASTFILE.read_text().split("lane :submit_android", 1)[1]
        self.assertIn('metadata_dir || metadata_dir_from_env("ANDROID_RELEASE_NOTES_PATH")', lane)
        self.assertIn("skip_upload_changelogs: release_notes_dir.nil?", lane)
        self.assertIn("skip_upload_metadata: !have_meta", lane)
        self.assertIn("play_opts[:metadata_path] = release_notes_dir if release_notes_dir", lane)

    def test_android_promotes_exactly_the_requested_build(self):
        lane = ANDROID_FASTFILE.read_text().split("lane :submit_android", 1)[1].split("\n  end\n", 1)[0]
        for option in ("track_promote_force: true", "version_code: version_code.to_i", "version_name: version_name"):
            self.assertIn(option, lane)

    def test_a_build_on_no_play_track_stops_the_run_before_any_submission(self):
        check = WORKFLOW.read_text().split("\n  check-builds:\n", 1)[1].split("\n  submit-ios:\n", 1)[0]
        self.assertIn("bundle exec fastlane check_build_on_track\n", check)
        self.assertIn("lane :check_build_on_track do", ANDROID_FASTFILE.read_text())

    def test_no_internal_upload_replaces_the_build_of_an_open_release(self):
        upload = (WORKFLOW.parent / "_reusable-android-internal.yml").read_text()
        rules = "cancel-in-progress: false\n{0}queue: max\n"
        self.assertIn("    concurrency:\n      group: submit-release-production\n      " + rules.format(" " * 6), upload)
        submit = re.sub(r"\n *#.*", "", WORKFLOW.read_text())
        self.assertIn("\n  group: submit-release-${{ inputs.track }}\n  " + rules.format("  "), submit)
        # A job of the run in its own group would wait for itself forever.
        self.assertEqual(1, submit.count("concurrency:"))
        self.assertNotIn("_reusable-android-internal.yml", submit)

    def test_no_store_gets_a_submission_before_both_have_the_build(self):
        workflow = WORKFLOW.read_text()
        for job in ("submit-ios", "submit-android"):
            self.assertIn("    needs: [resolve, check-builds]\n", workflow.split(f"\n  {job}:\n", 1)[1].split("    steps:\n", 1)[0])


if __name__ == "__main__":
    unittest.main()
