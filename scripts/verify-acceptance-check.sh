#!/bin/sh
# Verification harness for scripts/acceptance-check.sh (task T2).
# Exercises the positive paths (from repo root and from another directory),
# the negative paths (missing README.md; README.md without "HoldemAI") in a
# temporary copy outside the repository, and confirms tracked files are
# unmodified by the verification.
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd)
check="$repo_root/scripts/acceptance-check.sh"
harness_rel="scripts/verify-acceptance-check.sh"

fail=0
note() { printf '[verify] %s\n' "$1"; }

# --- Positive 1: run from the repository root ---
(
    cd "$repo_root"
    out=$(./scripts/acceptance-check.sh)
    rc=$?
    note "run from repo root: exit=$rc output=$out"
    [ "$rc" -eq 0 ] || exit 1
    echo "$out" | grep -q 'OK'
) || { note "FAIL: repo-root run did not exit 0"; fail=1; }

# --- Positive 2: run from a different working directory ---
(
    cd /tmp
    out=$("$repo_root/scripts/acceptance-check.sh")
    rc=$?
    note "run from /tmp: exit=$rc output=$out"
    [ "$rc" -eq 0 ] || exit 1
) || { note "FAIL: /tmp run did not exit 0"; fail=1; }

# --- Negative cases in a temporary copy outside the repo ---
tmp=$(mktemp -d "${TMPDIR:-/tmp}/acceptance-check-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts"
cp "$repo_root/scripts/acceptance-check.sh" "$tmp/scripts/"

# Negative 1: README.md missing
err=$(sh "$tmp/scripts/acceptance-check.sh" 2>&1 1>/dev/null) && rc=0 || rc=$?
note "missing README.md: exit=$rc stderr=$err"
[ "$rc" -ne 0 ] || { note "FAIL: missing README.md exited 0"; fail=1; }
printf '%s' "$err" | grep -qi 'README.md not found' \
    || { note "FAIL: missing README.md emitted no diagnostic"; fail=1; }

# Negative 2: README.md present without HoldemAI
printf '# Something Else\n\nNo project marker here.\n' > "$tmp/README.md"
err=$(sh "$tmp/scripts/acceptance-check.sh" 2>&1 1>/dev/null) && rc=0 || rc=$?
note "README without HoldemAI: exit=$rc stderr=$err"
[ "$rc" -ne 0 ] || { note "FAIL: README without HoldemAI exited 0"; fail=1; }
printf '%s' "$err" | grep -q 'HoldemAI' \
    || { note "FAIL: missing-string case emitted no diagnostic"; fail=1; }

# --- Tracked files unmodified by verification ---
cd "$repo_root"
status=$(git status --porcelain)
note "git status --porcelain: '${status}'"
# Only untracked entries allowed, and only for this harness file itself.
tracked_changes=$(printf '%s\n' "$status" | grep -v '^??' || true)
[ -z "$tracked_changes" ] \
    || { note "FAIL: tracked files modified: $tracked_changes"; fail=1; }
unexpected=$(printf '%s\n' "$status" | grep '^??' | grep -v "^?? $harness_rel\$" || true)
[ -z "$unexpected" ] \
    || { note "FAIL: unexpected untracked files: $unexpected"; fail=1; }
git diff --quiet -- README.md \
    || { note "FAIL: README.md differs from HEAD"; fail=1; }
git diff --cached --quiet -- README.md \
    || { note "FAIL: README.md staged changes differ from HEAD"; fail=1; }
note "README.md matches HEAD; no tracked-file modifications"

if [ "$fail" -eq 0 ]; then
    note "ALL CHECKS PASSED"
    exit 0
else
    note "VERIFICATION FAILED"
    exit 1
fi