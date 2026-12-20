#!/usr/bin/env bash
# Usage: BODY="<PR/MR description>" pr-gate.sh <base-sha> [--run]   Run in CI on pull/merge requests.
# With a "Feature: <slug>" line in BODY: runs check-feature.sh <slug> [--run], as before.
# Without one: passes only when no file changed between <base-sha> and HEAD is under src/ or tests/ (a config-
# or docs-only change, which has no feature to check). Renames count on both sides. If the diff cannot be
# computed (base not fetched), it fails: the gate never passes on what it could not see.
set -u
BASE="${1:?usage: BODY=... pr-gate.sh <base-sha> [--run]}"; shift
HERE=$(cd "$(dirname "$0")" && pwd)
slug=$(printf '%s\n' "${BODY:-}" | tr -d '\r' | grep -oE '^Feature: *[a-z0-9-]+' | head -1 | awk '{print $2}')
if [ -n "$slug" ]; then exec bash "$HERE/../check-feature.sh" "$slug" "$@"; fi

changed=$(git diff --name-only --no-renames "$BASE...HEAD" 2>/dev/null) || {
  echo "pr-gate: no 'Feature: <slug>' line, and cannot diff $BASE...HEAD (is the base commit fetched?)" >&2; exit 1; }
code=$(printf '%s\n' "$changed" | grep -E '^(src|tests)/' || true)
if [ -n "$code" ]; then
  echo "pr-gate: the description needs a line 'Feature: <slug>': this change touches src/ or tests/:" >&2
  printf '%s\n' "$code" | sed 's/^/  /' >&2
  exit 1
fi
echo "pr-gate: no 'Feature: <slug>' line and nothing under src/ or tests/ changed: no feature to check, passing."
