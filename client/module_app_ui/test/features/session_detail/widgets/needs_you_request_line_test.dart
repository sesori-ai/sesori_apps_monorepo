import "package:flutter_test/flutter_test.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/session_detail_loaded_view.dart";

void main() {
  test("a needs-you card previews a request's first line as plain text", () {
    expect(
      needsYouRequestLine(
        text:
            "**Turns on Approve everything: this task's runs will act without asking you.**\n\n"
            "Project: `sesori`",
      ),
      "Turns on Approve everything: this task's runs will act without asking you. …",
    );
    expect(needsYouRequestLine(text: "  # Run *the* `ls` command"), "Run the ls command");
    expect(needsYouRequestLine(text: "- Delete **build/**"), "Delete build/");
    expect(needsYouRequestLine(text: "Run rm -rf build"), "Run rm -rf build");
  });

  test("a needs-you card previews a command character for character", () {
    expect(needsYouRequestLine(text: "    rm *_a_* `b` ~~c~~ [x](y) <b>"), "rm *_a_* `b` ~~c~~ [x](y) <b>");
    expect(needsYouRequestLine(text: "    # one\n    two"), "# one …");
  });

  test("a needs-you card previews the command, not the sentence above it or the description below", () {
    const command = "cd ~/shop-app && rm -rf ./uploads/*_backup_* && psql -c 'DELETE FROM orders' && echo `date`";
    const description = "Claude's description: List files in the current directory";
    expect(needsYouRequestLine(text: "    $command\n\n$description"), "$command …");
    expect(
      needsYouRequestLine(text: "Runs outside Claude's sandbox.\n\n    $command\n\n$description"),
      "$command …",
    );
  });
}
