#!/usr/bin/env bash
# cloud-repos.sh — make each registered project's local path exist in a Claude Code cloud session.
#
# On your own machine this does nothing: the clones are already there.
# In a cloud session (CLAUDE_CODE_REMOTE=true) the vault is cloned next to the
# repos selected for the session, e.g. <parent>/my-vault and <parent>/my-app.
# For every git project in the registry whose location starts with ~/ (e.g. ~/Projects/my-app),
# this links that location to the clone next to the vault,
# so project-feeds.sh and run-summary.sh work unchanged. A repo that was not
# selected for the session is reported, not cloned: it is outside the session's access.
# Rows whose location does not start with ~/ are skipped, and reported.
# Observed behaviour, not documented by Anthropic: CLAUDE_CODE_REMOTE=true, and selected repos
# cloned next to the vault under their repo names.
# Shallow clones are deepened so freshness ("N changes since the summary") is real.
# Runs before project-feeds.sh in the SessionStart hook. Prints nothing when all is well.

set -u
[ "${CLAUDE_CODE_REMOTE:-}" = true ] || exit 0

VAULT="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
REGISTRY="$VAULT/.claude/project-feeds/registry.tsv"
PARENT=$(dirname "$VAULT")
DEPTH=200
tab=$(printf '\t')
missing=""
skipped=""

[ -f "$REGISTRY" ] || exit 0
while IFS="$tab" read -r name type loc _flow || [ -n "${name:-}" ]; do
  case "$name" in ''|'#'*) continue ;; esac
  [ "$type" = git ] || continue
  # shellcheck disable=SC2088
  case "$loc" in "~/"*) target="$HOME${loc#\~}" ;; *) skipped="$skipped $name"; continue ;; esac
  clone="$PARENT/$name"
  if ! git -C "$clone" rev-parse --git-dir >/dev/null 2>&1; then
    missing="$missing $name"; continue
  fi
  if [ "$(git -C "$clone" rev-parse --is-shallow-repository 2>/dev/null)" = true ]; then
    GIT_TERMINAL_PROMPT=0 git -C "$clone" fetch --quiet --depth="$DEPTH" origin main >/dev/null 2>&1
  fi
  [ -e "$target" ] && continue
  mkdir -p "$(dirname "$target")" && ln -s "$clone" "$target"
done < "$REGISTRY"

if [ -n "$missing" ]; then
  echo "cloud-repos: not in this session:$missing. Add them as repositories when starting a cloud session to read their summaries here."
fi
if [ -n "$skipped" ]; then
  echo "cloud-repos: skipped (location does not start with ~/):$skipped. Use a ~/ path in the registry to read them in cloud sessions."
fi
exit 0
