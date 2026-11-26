#!/usr/bin/env bash
# run.sh — see OneVault before installing it. Builds a throwaway vault with four fictional
# projects (local bare repos stand in for GitHub; nothing touches the network or your files),
# prints what Claude would read at session start, and deletes it all.
#
#   demo/run.sh              what the SessionStart hook loads (every summary in full)
#   demo/run.sh check        one line per project: freshness and format
#   demo/run.sh digest       frontmatter and "Next big items" only
#   demo/run.sh decisions    the vault's decision log and each project's

set -u
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/../tests/lib.sh"
EX="$ROOT/demo/summaries"

sandbox
trap cleanup_sandbox EXIT
project web-app main "$EX/web-app.md"       # commits straight to main
project data-tool pr "$EX/data-tool.md"     # lands work through pull requests
project open-sim vault "$EX/open-sim.md"    # public repo: its summary stays in the vault
file_feed writing "$EX/writing.md" "$TODAY" # a claude.ai project, summary pasted in
land data-tool                              # changes after its summary: shows as STALE

# the vault's own plan: this week is current, but data-tool's Active Focus row predates its summary
sed -i.bak "s/^## This week.*/## This week (from $TODAY)/" "$VAULT/TODO.md" && rm -f "$VAULT/TODO.md.bak"
cat > "$VAULT/CLAUDE.md" <<EOF
# Demo vault

## Active Focus

| Item | Status |
|------|--------|
| Web App | Onboarding next, pilot from 2026-02-01; checked $TODAY |
| Data Tool | Phase 2 in review, 2026-01-05 |
| Open Sim | Paused until the web app's pilot starts |
EOF

cat >> "$VAULT/DECISIONS.md" <<'EOF'
- 2026-01-05 · open-sim · paused until the web app's pilot is running · one project at a time until the pilot starts · TODO.md
- 2026-01-12 · data-tool, ranking · data-tool before web-app until the beta ships · the beta has a date, web-app doesn't · TODO.md
EOF
commit_file "$HOME/Projects/data-tool" docs/decisions.md "# Decisions
- 2026-01-08 · import · reject bad rows and log them, never fix them silently · the client audits the log · PR #14" "docs: decision log"
git -C "$HOME/Projects/data-tool" push -q origin main 2>/dev/null

feeds "${1:-full}"
