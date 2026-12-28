#!/usr/bin/env bash
# Runs `dart analyze --fatal-infos` on a package or a workspace and proves that
# the custom lint rules (shared/no_slop_linter) were checked too.
#
# When the analyzer can't build that plugin, for example after a Dart update,
# it says nothing and reports success. So this plants one mistake in every
# package and fails when one of them isn't reported.
#
# Run `dart pub get` first.
#
#   tool/analyze.sh bridge           # the whole workspace, as CI does
#   tool/analyze.sh client/desktop   # one package
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "usage: $0 <package or workspace directory>" >&2
  exit 64
fi
cd "$1"

probes=()
for pubspec in pubspec.yaml */pubspec.yaml; do
  package="${pubspec%pubspec.yaml}"
  if [ -d "${package}lib" ]; then
    probes+=("${package}lib/zz_lint_probe.dart")
  fi
done
if [ ${#probes[@]} -eq 0 ]; then
  echo "No Dart package in: $1" >&2
  exit 1
fi

trap 'rm -f "${probes[@]}"' EXIT
for probe in "${probes[@]}"; do
  echo 'int zzLintProbe({required int? value}) => value!;' > "$probe"
done

# Always fails, because of the planted mistakes. The checks below decide.
output="$("${DART:-dart}" analyze --fatal-infos 2>&1)" || true

silent=()
for probe in "${probes[@]}"; do
  if ! grep -F " $probe:" <<< "$output" | grep -qF avoid_bang_operator; then
    silent+=("$probe")
  fi
done
if [ ${#silent[@]} -gt 0 ]; then
  echo "$output"
  echo "The custom lint rules did not run: the planted mistake wasn't reported in" >&2
  printf '  %s\n' "${silent[@]}" >&2
  echo "Check that shared/no_slop_linter still resolves and builds with this Dart version." >&2
  exit 1
fi

if ! grep -qE "^${#probes[@]} issues? found\.$" <<< "$output"; then
  grep -vF "zz_lint_probe.dart:" <<< "$output" || true
  echo "The count includes ${#probes[@]} planted mistake(s), not listed here." >&2
  exit 1
fi
echo "No issues found. The custom lint rules ran in ${#probes[@]} package(s)."
