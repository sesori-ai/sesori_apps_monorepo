#!/bin/bash
# An isolated HOME for a test bridge, so neither it nor its harness reaches your sign-ins, configs or keychain.
#   sandbox.sh init <dir>     create it, with a throwaway keychain as its only keychain
#   sandbox.sh check <dir>    PASS/FAIL self-check
#   sandbox.sh env <dir>      print the assignments for: env -i $(sandbox.sh env <dir>) <command>
#   sandbox.sh destroy <dir>  delete the throwaway keychain, then the directory
# In zsh, never put the output of `env` in a variable: it would not be split, and HOME would end up unset.
set -eu
[ $# -eq 2 ] || { echo "usage: sandbox.sh init|check|env|destroy <dir>" >&2; exit 2; }
cmd=$1 dir=${2%/}
case $dir in
  *[[:space:]]* | */..* | */./*) echo "not a plain path: $dir" >&2; exit 2 ;;
  /private/tmp/?*) ;;
  *) echo "the sandbox must be under /private/tmp" >&2; exit 2 ;;
esac
home=$dir/home
keychain=$home/Library/Keychains/sandbox.keychain-db

# GIT_CONFIG_NOSYSTEM drops git's system-wide osxkeychain helper. CLAUDE_CONFIG_DIR also pins Claude Code's keychain
# item, so the real one stays out of reach.
sandbox_env() {
  printf '%s\n' "HOME=$home" "PATH=$home/bin:/usr/bin:/bin:/usr/sbin:/sbin" "TMPDIR=$dir/tmp" \
    "XDG_CONFIG_HOME=$home/.config" "XDG_DATA_HOME=$home/.local/share" \
    "XDG_CACHE_HOME=$home/.cache" "XDG_STATE_HOME=$home/.local/state" \
    "CLAUDE_CONFIG_DIR=$home/.claude" "CLAUDE_CODE_TMPDIR=$dir/tmp" "GIT_CONFIG_NOSYSTEM=1"
}
# shellcheck disable=SC2046 # one word per assignment is the point
sandboxed() { env -i $(sandbox_env) "$@"; }

case $cmd in
  init)
    umask 077
    mkdir "$dir"
    mkdir -p "$home/bin" "$home/.config" "$home/.local/share" "$home/.local/state" "$home/.cache" "$home/.claude" \
      "$home/Library/Keychains" "$home/Library/Preferences" "$dir/tmp" "$dir/data" "$dir/log" "$dir/work"
    # No GitHub sign-in in here. And the bridge looks for other bridges with pgrep: it must never find yours.
    printf '#!/bin/sh\nexit 1\n' | tee "$home/bin/gh" > "$home/bin/pgrep"
    chmod 700 "$home/bin/gh" "$home/bin/pgrep"
    # Without a keychain of its own, a program that saves a token here would pop up a system dialog.
    sandboxed security create-keychain -p sandbox "$keychain"
    sandboxed security list-keychains -d user -s "$keychain"
    sandboxed security default-keychain -d user -s "$keychain"
    sandboxed security unlock-keychain -p sandbox "$keychain"
    sandboxed security set-keychain-settings "$keychain"
    ;;
  check)
    failed=0
    expect() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1"; failed=1; fi; }
    expect "HOME is the sandbox" "$(sandboxed sh -c 'echo "$HOME"')" "$home"
    expect "gh is the stand-in" "$(sandboxed sh -c 'command -v gh')" "$home/bin/gh"
    expect "pgrep is the stand-in" "$(sandboxed sh -c 'command -v pgrep')" "$home/bin/pgrep"
    expect "the only user keychain is the throwaway one" \
      "$(sandboxed security list-keychains -d user | tr -d ' "')" "$keychain"
    expect "the default keychain is the throwaway one" "$(sandboxed security default-keychain | tr -d ' "')" "$keychain"
    expect "your own default keychain is untouched" "$(security default-keychain | grep -cF "$dir/" || true)" 0
    exit $failed
    ;;
  env) sandbox_env ;;
  destroy)
    if [ -f "$keychain" ]; then sandboxed security delete-keychain "$keychain"; fi
    rm -rf "$dir"
    ;;
  *) echo "unknown command: $cmd" >&2; exit 2 ;;
esac
