#!/usr/bin/env bash
# run.sh — OneVault's tests. No network, no real GitHub, no real Claude: bare repos stand in
# for GitHub and small stubs stand in for `claude` and `gh` (see lib.sh).
#
#   tests/run.sh                    the kit's scripts run with `bash` from the PATH
#   TEST_BASH=/bin/bash tests/run.sh   ... with macOS's bash 3.2, as CI does

set -u
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"
EX="$ROOT/demo/summaries"

pass=0 fail=0
check() {         # check DESCRIPTION OUTPUT PATTERN : PATTERN (fixed string) must be in OUTPUT
  if printf '%s\n' "$2" | grep -qF -- "$3"; then pass=$((pass + 1))
  else fail=$((fail + 1)); printf 'FAIL: %s\n  expected: %s\n  got:\n%s\n' "$1" "$3" "$(printf '%s\n' "$2" | sed 's/^/    /')"; fi
}
check_not() {     # check_not DESCRIPTION OUTPUT PATTERN
  if printf '%s\n' "$2" | grep -qF -- "$3"; then
    fail=$((fail + 1)); printf 'FAIL: %s\n  did not expect: %s\n' "$1" "$3"
  else pass=$((pass + 1)); fi
}
on_github() { git --git-dir="$T/origin/$1.git" show "main:$2" 2>/dev/null; }

sandbox
trap cleanup_sandbox EXIT

# ---------- the read loop: project-feeds.sh ----------

project web-app main "$EX/web-app.md"
project data-tool pr "$EX/data-tool.md"
project open-sim vault "$EX/open-sim.md"
project empty main
sed '/^## Status/d' "$EX/web-app.md" > "$T/no-status.md"
project bad main "$T/no-status.md"
sed 's/^format: 2/format: 1/' "$EX/web-app.md" > "$T/old-format.md"
project old main "$T/old-format.md"
sed 's/^stage: .*/stage: v2 | v3 in review/' "$EX/web-app.md" > "$T/pipe.md"
project pipe main "$T/pipe.md"
file_feed writing "$EX/writing.md" "$TODAY"
file_feed old-notes "$EX/writing.md" 2020-01-01
land data-tool

out=$(feeds check)
check "main flow, current"        "$out" "web-app: current: summary from $TODAY, nothing landed on GitHub since"
check "pr flow, stale"            "$out" "data-tool: STALE: summary from $TODAY; 1 change(s) landed on GitHub since"
check "vault flow, current"       "$out" "open-sim: current: summary (vault copy) from $TODAY"
check "no summary"                "$out" "empty: MISSING: no docs/PROJECT-SUMMARY.md on GitHub"
check "missing heading"           "$out" "bad: current"
check "missing heading flagged"   "$out" 'FORMAT: missing:"## Status"'
check "old format flagged"        "$out" "FORMAT: format:1(expected 2)"
check "file feed, current"        "$out" "writing: current: updated $TODAY, 0 day(s) ago"
check "file feed, stale"          "$out" "old-notes: STALE: updated 2020-01-01"

land open-sim
out=$(feeds check open-sim)
check "vault flow, stale"         "$out" "open-sim: STALE: summary (vault copy) from $TODAY; 1 change(s) landed"
check_not "names filter"          "$out" "web-app"

commit_file "$HOME/Projects/web-app" src/local.txt "wip" "Local only"
out=$(feeds check web-app)
check "unpushed work"             "$out" "1 local commit(s) on main not pushed"
check "local commits don't count" "$out" "web-app: current"
git -C "$HOME/Projects/web-app" reset -q --hard origin/main
commit_file "$HOME/Projects/open-sim" src/local.txt "wip" "Local only"
out=$(feeds check open-sim)
check "unpushed work, vault flow" "$out" "1 local commit(s) on main not pushed"
git -C "$HOME/Projects/open-sim" reset -q --hard origin/main

mv "$T/origin/web-app.git" "$T/origin/away.git"
out=$(feeds check web-app)
check "fetch failure is reported" "$out" "fetch failed, showing GitHub as last fetched"
mv "$T/origin/away.git" "$T/origin/web-app.git"

out=$(ONEVAULT_STALE_DAYS=100000 feeds check old-notes)
check "stale-days override"       "$out" "old-notes: current"

out=$(feeds full web-app)
check "full: header"              "$out" "# Project feeds (read-only)"
check "full: whole summary"       "$out" "## Status"
check "full: heading line"        "$out" "## web-app (active): v0.4 live on staging"
out=$(feeds web-app)
check "digest: next items"        "$out" "## Next big items"
check_not "digest: no status"     "$out" "## Status"
out=$(feeds table)
check "table: header row"         "$out" "| Project | Status | Stage | Next action | Blocked on | Freshness |"
check "table: current row"        "$out" "| web-app | active | v0.4 live on staging"
check "table: next action"        "$out" "| Build the three-step onboarding flow and test it with five pilot users | nothing | current |"
check "table: stale changes"      "$out" "| STALE, 1 change(s) |"
check "table: missing summary"    "$out" "| empty | - | - | - | - | MISSING |"
check "table: format problem"     "$out" "| current; FORMAT |"
check "table: stale file feed"    "$out" "| old-notes | active |"
check "table: stale days"         "$out" "STALE, "
check "table: pipe escaped"       "$out" 'v2 \| v3 in review'
check "table: ranking note"       "$out" "The ranking is the vault's"
check_not "table: no summaries"   "$out" "## What it is"
commit_file "$HOME/Projects/web-app" src/local.txt "wip" "Local only"
check "table: not pushed"         "$(feeds table web-app)" "| current; not pushed |"
git -C "$HOME/Projects/web-app" reset -q --hard origin/main
out=$(feeds check nope)
check "unknown name"              "$out" "no project named: nope"

# ---------- the vault's own plan ----------

printf '# Vault\n\n## Active Focus\n\n| Item | Status |\n|------|--------|\n| Web App | Onboarding next, 2020-01-01 |\n| Data Tool | Beta due, %s |\n| Open Sim | Paused, no date yet |\n\n## Private\n' "$TODAY" > "$VAULT/CLAUDE.md"
out=$(feeds check)
check "plan: undated week"        "$out" 'vault plan: STALE: "This week" in TODO.md has no date (plan the week)'
check "plan: row behind summary"  "$out" "vault plan: STALE: Active Focus row for web-app is older than its summary (row's newest date 2020-01-01, summary from $TODAY)"
check_not "plan: row up to date"  "$out" "row for data-tool"
check_not "plan: row without date" "$out" "row for open-sim"
check_not "plan: no row, no flag" "$out" "row for empty"
sed -i.bak 's/^## This week.*/## This week (from 2020-01-01)/' "$VAULT/TODO.md"
out=$(feeds check)
check "plan: old week"            "$out" '"This week" in TODO.md is from 2020-01-01'
out=$(feeds full)
check "plan: full shows it"       "$out" "## Vault plan"
check "plan: full says what to do" "$out" "Bring the plan up to date before planning"
out=$(feeds check web-app)
check "plan: names filter rows"   "$out" "row for web-app"
check_not "plan: names skip week" "$out" "This week"
check_not "plan: not in table"    "$(feeds table)" "vault plan"
sed -i.bak "s/^## This week.*/## This week (from $TODAY)/" "$VAULT/TODO.md"
sed -i.bak "s/| Web App | Onboarding next, 2020-01-01 |/| Web App | Onboarding next, checked $TODAY |/" "$VAULT/CLAUDE.md"
rm -f "$VAULT/TODO.md.bak" "$VAULT/CLAUDE.md.bak"
check "plan: current"             "$(feeds check)" "vault plan: current"
check "plan: full, current"       "$(feeds full)" 'current: "This week" is recent'

# ---------- the claude.ai copy of the template ----------

C="$VAULT/.claude/project-feeds/summary-command.md"
cp "$C" "$T/command.bak"
check "template: kit copies match" "$(feeds check)" "claude.ai template: current"
check_not "template: quiet when current" "$(feeds full)" "## claude.ai template"
sed -i.bak -e 's/^format: 2/format: 3/' -e 's/^blocked_on: .*/blocked_by: <one line>/' "$C"
out=$(feeds check)
check "template: format drift"    "$out" "claude.ai template: OUT OF DATE: format:2(expected 3)"
check "template: missing field"   "$out" "missing:blocked_by"
check "template: extra field"     "$out" "extra:blocked_on"
check "template: names projects"  "$out" "paste it into these projects: writing, old-notes."
check "template: full shows it"   "$(feeds full)" "## claude.ai template"
check_not "template: names skip it" "$(feeds check web-app)" "claude.ai template"
sed -i.bak 's/^## Status$/## Where it stands/' "$C"
check "template: headings"        "$(feeds check)" "headings differ"
cp "$T/command.bak" "$C"; rm -f "$C.bak"
check "template: current again"   "$(feeds check)" "claude.ai template: current"

# ---------- decisions ----------

printf '%s\n' "- 2026-01-12 · data-tool, ranking · data-tool before web-app · the beta has a date · TODO.md" >> "$VAULT/DECISIONS.md"
commit_file "$HOME/Projects/data-tool" docs/decisions.md "# Decisions
- 2026-01-08 · import · reject rows, never fix them silently · the client audits the log · PR #14" "docs: decision log"
git -C "$HOME/Projects/data-tool" push -q origin main 2>/dev/null
out=$(feeds decisions)
check "decisions: vault"          "$out" "data-tool before web-app"
check "decisions: project"        "$out" "reject rows, never fix them silently"
check "decisions: no log listed"  "$out" "No decision log yet: web-app"
check_not "decisions: no comment" "$out" "Example:"
out=$(feeds decisions vault)
check "decisions: vault only"     "$out" "## vault"
check_not "decisions: vault only" "$out" "## data-tool"

# ---------- the write loop: run-summary.sh ----------

stubs
sed 's/^stage: .*/stage: v0.5 on staging, onboarding done/' "$EX/web-app.md" > "$T/web-app-new.md"
echo "work in progress" > "$HOME/Projects/web-app/src/app.txt"
out=$(STUB_SUMMARY="$T/web-app-new.md" summary web-app)
check "main: delivered"           "$out" "web-app: OK"
check "main: pushed"              "$out" "pushed to main"
check "main: on GitHub"           "$(on_github web-app docs/PROJECT-SUMMARY.md)" "stage: v0.5 on staging"
check "main: command installed"   "$(on_github web-app .claude/commands/summary.md)" "Write \`docs/PROJECT-SUMMARY.md\`"
check "main: runs /summary"       "$(cat "$STUB_LOG")" "prompt: /summary write-only"
check "main: checkout untouched"  "$(cat "$HOME/Projects/web-app/src/app.txt")" "work in progress"
check "main: now current"         "$(feeds check web-app)" "web-app: current"
out=$(STUB_SUMMARY=keep summary web-app)
check "main: unchanged"           "$out" "summary unchanged, nothing to commit"

out=$(STUB_SUMMARY="$EX/data-tool.md" summary data-tool)
check "pr: merged"                "$out" "merged through https://github.com/example/project/pull/7"
check "pr: on GitHub"             "$(on_github data-tool docs/PROJECT-SUMMARY.md)" "project: data-tool"
check_not "pr: branch deleted"    "$(git --git-dir="$T/origin/data-tool.git" branch)" "docs/summary-"
check "pr: now current"           "$(feeds check data-tool)" "data-tool: current"

out=$(STUB_SUMMARY="$EX/open-sim.md" summary open-sim)
check "vault: copied back"        "$out" "written to .claude/project-feeds/open-sim.md"
# The vault's command must not appear in the repo Claude reads, or the summary lists it as a repo file.
log=$(cat "$STUB_LOG")
check "vault: no command file"    "$log" "command file: no"
check "vault: command inline"     "$log" "Write \`docs/PROJECT-SUMMARY.md\` for this repository"
check "vault: write-only passed"  "$log" "Arguments: write-only"
check_not "vault: no frontmatter" "$log" "argument-hint:"
check "vault: nothing in repo"    "$(on_github open-sim docs/PROJECT-SUMMARY.md || echo none)" "none"
check "vault: now current"        "$(feeds check open-sim)" "open-sim: current: summary (vault copy)"
out=$(STUB_SUMMARY="$EX/open-sim.md" summary open-sim)
check "vault: unchanged"          "$out" "summary unchanged, nothing to copy"

before=$(on_github web-app docs/PROJECT-SUMMARY.md)
out=$(STUB_SUMMARY="$T/no-status.md" summary web-app)
check "bad summary rejected"      "$out" 'FAILED: summary is missing headings: "## Status"'
check "bad summary not pushed"    "$(on_github web-app docs/PROJECT-SUMMARY.md | cksum)" "$(printf '%s\n' "$before" | cksum)"

check "file feed refused"         "$(summary writing)" "a file feed, not a repo"
check "unknown project"           "$(summary nope)" "nope: FAILED: not in"
check "no worktrees left"         "$(git -C "$HOME/Projects/web-app" worktree list | wc -l | tr -d ' ')" "1"

check "summary command ignores itself" "$(cat "$ROOT/kit/claude/project-feeds/summary-command.md")" "Never list or describe it in the summary."

# ---------- cloud sessions: cloud-repos.sh ----------

# shellcheck disable=SC2119
check "off the cloud: silent"     "[$(cloud)]" "[]"

C="$T/cloud"
mkdir -p "$C"
cp -R "$VAULT" "$C/vault"
git clone -q --depth 1 "file://$T/origin/web-app.git" "$C/web-app" 2>/dev/null
printf 'web-app\tgit\t~/Projects/web-app\tmain\nopen-sim\tgit\t~/Projects/open-sim\tvault\nelsewhere\tgit\t/srv/elsewhere\tmain\n' \
  > "$C/vault/.claude/project-feeds/registry.tsv"
out=$(HOME="$C/home" CLAUDE_PROJECT_DIR="$C/vault" CLAUDE_CODE_REMOTE=true "$SH" "$C/vault/.claude/hooks/cloud-repos.sh" 2>&1)
check "cloud: link made"          "$(readlink "$C/home/Projects/web-app")" "$C/web-app"
check "cloud: unselected repo"    "$out" "not in this session: open-sim"
check "cloud: non-~ path"         "$out" "skipped (location does not start with ~/): elsewhere"
check "cloud: shallow deepened"   "$(git -C "$C/web-app" rev-list --count HEAD)" "$(git --git-dir="$T/origin/web-app.git" rev-list --count main)"

# shellcheck disable=SC2016  # expanded by the shell under test
echo "$pass passed, $fail failed ($("$SH" -c 'echo "$BASH_VERSION"'))"
[ "$fail" -eq 0 ]
