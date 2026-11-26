#!/usr/bin/env bash
# run-summary.sh — regenerate one project's summary from the vault, in that project.
#
#   run-summary.sh <project>        (a name from .claude/project-feeds/registry.tsv)
#
# 1. Fetches the repo and checks out GitHub's main in a temporary worktree (your own
#    checkout, branch and uncommitted work are never touched).
# 2. Copies the vault's summary command into the worktree as .claude/commands/summary.md
#    and runs `claude -p "/summary write-only"` there. Flow "vault" puts no command file in
#    the repo; the command text is the prompt instead, so the summary can't list the file
#    as part of the repo.
# 3. That Claude may read anything in the repo but may only write docs/PROJECT-SUMMARY.md.
# 4. Checks the result against the template, commits the summary and the command, and
#    delivers it the repo's way: flow "main" pushes to main, flow "pr" opens and merges a PR.
#    Flow "vault" (a public repo) commits nothing there: the previous summary is copied in
#    from the vault for Claude to read, and the new one is copied back to
#    .claude/project-feeds/<project>.md. Commit the vault afterwards.
#
# Env: CLAUDE_BIN (default: claude), GH_BIN (default: gh). Bash 3.2 compatible.

set -u
name="${1:-}"
[ -n "$name" ] || { echo "usage: run-summary.sh <project>"; exit 2; }

VAULT="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
FEEDS="$VAULT/.claude/project-feeds"
REGISTRY="$FEEDS/registry.tsv"
COMMAND="$FEEDS/summary-command.md"
SUMMARY_PATH="docs/PROJECT-SUMMARY.md"
CLAUDE_BIN="${CLAUDE_BIN:-claude}"
GH_BIN="${GH_BIN:-gh}"
tab=$(printf '\t')

fail() { echo "$name: FAILED: $*"; exit 1; }

# ---------- registry row ----------
row=$(awk -F'\t' -v n="$name" '$1 == n { print; exit }' "$REGISTRY")
[ -n "$row" ] || fail "not in $REGISTRY"
IFS="$tab" read -r _ type loc flow <<EOF
$row
EOF
[ "$type" = git ] || { echo "$name: a $type feed, not a repo: paste a fresh summary into $loc instead."; exit 0; }
# shellcheck disable=SC2088
case "$loc" in "~"|"~/"*) repo="$HOME${loc#\~}" ;; /*) repo="$loc" ;; *) repo="$VAULT/$loc" ;; esac
case "$flow" in main|pr|vault) ;; *) fail "flow must be main, pr or vault in the registry (got '$flow')" ;; esac
VAULT_COPY="$FEEDS/$name.md"
[ -f "$COMMAND" ] || fail "no summary command at $COMMAND"
git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || fail "no git repo at $repo"

# ---------- fresh worktree on GitHub's main ----------
GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch --quiet origin || fail "git fetch failed"
wt=$(mktemp -d "${TMPDIR:-/tmp}/summary-$name.XXXXXX")
cleanup() { git -C "$repo" worktree remove --force "$wt" >/dev/null 2>&1; rm -rf "$wt"; git -C "$repo" worktree prune >/dev/null 2>&1; }
trap cleanup EXIT
rmdir "$wt"
git -C "$repo" worktree add --quiet --detach "$wt" origin/main || fail "could not create a worktree on origin/main"
base=$(git -C "$wt" rev-parse --short HEAD)

mkdir -p "$wt/docs"
if [ "$flow" = vault ]; then
  rm -f "$wt/$SUMMARY_PATH"
  [ -f "$VAULT_COPY" ] && cp "$VAULT_COPY" "$wt/$SUMMARY_PATH"
  # The command body without its frontmatter, with the arguments as a slash command passes them.
  prompt="$(awk 'NR == 1 && $0 == "---" { fm = 1; next } fm && $0 == "---" { fm = 0; next } !fm' "$COMMAND")

Arguments: write-only"
else
  mkdir -p "$wt/.claude/commands"
  cp "$COMMAND" "$wt/.claude/commands/summary.md"
  prompt="/summary write-only"
fi
before=$(cat "$wt/$SUMMARY_PATH" 2>/dev/null)

# ---------- Claude writes the summary ----------
echo "$name: writing the summary from origin/main ($base)..."
reply=$(cd "$wt" && env -u CLAUDECODE "$CLAUDE_BIN" -p "$prompt" \
  --allowedTools "Read" "Grep" "Glob" "Edit(./$SUMMARY_PATH)" \
                 "Bash(git log *)" "Bash(git show *)" "Bash(git diff *)" "Bash(git rev-parse *)" \
                 "Bash(gh pr list *)" "Bash(gh pr view *)" "Bash(gh run list *)" "Bash(gh run view *)" 2>&1) || fail "claude -p exited with an error: $reply"

# ---------- check it against the template ----------
[ -s "$wt/$SUMMARY_PATH" ] || fail "no $SUMMARY_PATH was written. Claude said: $reply"
tmpl=$(awk '/^```markdown/ { p = 1; next } p && /^```/ { exit } p { print }' "$COMMAND")
want_format=$(printf '%s\n' "$tmpl" | awk -F': *' '$1 == "format" { print $2; exit }')
got_format=$(awk -F': *' 'NR > 1 && $0 == "---" { exit } $1 == "format" { print $2; exit }' "$wt/$SUMMARY_PATH")
[ "$got_format" = "$want_format" ] || fail "summary has format '$got_format', template says '$want_format'"
missing=""
while IFS= read -r h; do
  grep -qxF "$h" "$wt/$SUMMARY_PATH" || missing="$missing \"$h\""
done <<EOF
$(printf '%s\n' "$tmpl" | grep '^## ')
EOF
[ -z "$missing" ] || fail "summary is missing headings:$missing"
words=$(awk 'NR == 1 && $0 == "---" { fm = 1; next } fm && $0 == "---" { fm = 0; next } !fm' "$wt/$SUMMARY_PATH" | wc -w | tr -d ' ')

# ---------- vault flow: copy back, commit nothing in the repo ----------
if [ "$flow" = vault ]; then
  if [ "$(cat "$wt/$SUMMARY_PATH")" = "$before" ]; then
    echo "$name: summary unchanged, nothing to copy."
    exit 0
  fi
  cp "$wt/$SUMMARY_PATH" "$VAULT_COPY" || fail "could not write $VAULT_COPY"
  echo "$name: OK, $words words, written to ${VAULT_COPY#"$VAULT"/} (nothing committed in the repo; commit the vault)."
  printf '%s\n' "$reply" | tail -5 | sed "s/^/  /"
  exit 0
fi

# ---------- commit and deliver ----------
git -C "$wt" add "$SUMMARY_PATH" .claude/commands/summary.md
if git -C "$wt" diff --cached --quiet; then
  echo "$name: summary unchanged, nothing to commit."
  exit 0
fi
git -C "$wt" commit --quiet -m "docs: refresh project summary" -m "Written by /summary, run from the vault (run-summary.sh)." \
  || fail "git commit failed"

if [ "$flow" = main ]; then
  GIT_TERMINAL_PROMPT=0 git -C "$wt" push --quiet origin HEAD:main \
    || fail "push to main was rejected (did something land meanwhile? run it again)"
  where="pushed to main"
else
  branch="docs/summary-$(date +%Y%m%d-%H%M%S)"
  GIT_TERMINAL_PROMPT=0 git -C "$wt" push --quiet origin "HEAD:refs/heads/$branch" || fail "push of $branch failed"
  url=$(cd "$wt" && "$GH_BIN" pr create --head "$branch" --base main \
        --title "docs: refresh project summary" \
        --body "Regenerated from the vault with /summary (documentation only: no gate, no version, no republish)." 2>&1) \
    || fail "gh pr create failed: $url (branch $branch is pushed)"
  (cd "$wt" && "$GH_BIN" pr merge "$branch" --merge >/dev/null 2>&1) \
    || fail "gh pr merge failed for $url; merge it on GitHub"
  GIT_TERMINAL_PROMPT=0 git -C "$wt" push --quiet origin --delete "$branch" >/dev/null 2>&1
  where="merged through $url"
fi

# ---------- bring a clean local main up to date ----------
git -C "$repo" fetch --quiet origin
if [ "$(git -C "$repo" symbolic-ref --short -q HEAD)" = main ] && [ -z "$(git -C "$repo" status --porcelain --untracked-files=no)" ]; then
  git -C "$repo" merge --quiet --ff-only origin/main 2>/dev/null && local_note="local main updated" || local_note="local main not fast-forwardable; pull when convenient"
else
  local_note="local checkout left as is (not on a clean main)"
fi

echo "$name: OK, $words words, $where; $local_note."
printf '%s\n' "$reply" | tail -5 | sed "s/^/  /"
