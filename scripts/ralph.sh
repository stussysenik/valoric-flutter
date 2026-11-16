#!/usr/bin/env bash
# Ralph loop for OpenCode — iterate until the completion promise holds.
#
#   bash scripts/ralph.sh
#   RALPH_MAX_ITERS=40 bash scripts/ralph.sh
#
# Each iteration feeds scripts/ralph/prompt.md to a fresh `opencode run`.
# The loop stops when ALL of the following hold:
#   1. the agent wrote the .ralph-complete marker (it only does so after
#      verifying every promise item with real commands), and
#   2. this script's own objective gate passes:
#      flutter analyze + flutter test + scripts/build-web.sh
#
# The agent's marker alone is never trusted — the machine re-verifies.
set -uo pipefail

cd "$(dirname "$0")/.."

MAX_ITERS="${RALPH_MAX_ITERS:-25}"
MARKER=".ralph-complete"
PROMPT_FILE="scripts/ralph/prompt.md"

[ -f "$PROMPT_FILE" ] || { echo "ralph: missing $PROMPT_FILE"; exit 2; }
command -v opencode >/dev/null || { echo "ralph: opencode not in PATH"; exit 2; }

echo "═══ ralph: promise gate (cheap checks first) ═══"
if flutter analyze >/dev/null 2>&1 && bash scripts/build-web.sh >/dev/null 2>&1; then
  echo "═══ ralph: cheap gate green — running full test suite ═══"
  if flutter test >/dev/null 2>&1; then
    echo "═══ ralph: everything already green; one confirmation iteration ═══"
  fi
fi

for i in $(seq 1 "$MAX_ITERS"); do
  echo ""
  echo "═══════════════ ralph iteration $i/$MAX_ITERS ═══════════════"
  echo "[$(date '+%H:%M:%S')] starting opencode run"

  opencode run "$(cat "$PROMPT_FILE")"
  rc=$?

  echo "[$(date '+%H:%M:%S')] opencode run exited rc=$rc"

  # Objective gate: marker + machine-verified checks.
  if [ -f "$MARKER" ]; then
    echo "═══ ralph: marker present — machine-verifying the promise ═══"
    if flutter analyze >/dev/null 2>&1 \
       && bash scripts/build-web.sh >/dev/null 2>&1 \
       && flutter test >/dev/null 2>&1; then
      echo "═══ ralph: COMPLETION PROMISE MET after $i iteration(s) ═══"
      exit 0
    fi
    echo "═══ ralph: marker written but gate failed — clearing, continuing ═══"
    rm -f "$MARKER"
  fi

  [ "$i" -lt "$MAX_ITERS" ] && sleep 5
done

echo "═══ ralph: max iterations reached without meeting the promise ═══"
exit 1
