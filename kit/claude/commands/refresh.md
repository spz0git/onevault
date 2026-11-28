---
description: Regenerate project summaries in their repos with the vault's /summary command
argument-hint: "<project ...> | all | stale"
allowed-tools: Bash(.claude/hooks/run-summary.sh *), Bash(.claude/hooks/project-feeds.sh *)
---

Regenerate the summaries for: $ARGUMENTS

1. Work out the list of projects:
   - `all`: every `git` row in `.claude/project-feeds/registry.tsv`.
   - `stale`, or no arguments: run `.claude/hooks/project-feeds.sh check` and take every git project marked STALE, MISSING or FORMAT PROBLEMS.
   - Otherwise: the names given. A `file` project can't be regenerated from here: say to paste a fresh summary from its claude.ai project.
2. For each project, one at a time, run `.claude/hooks/run-summary.sh <name>` with a 10-minute timeout. Each run copies the vault's summary command into the repo, has Claude write the summary there from GitHub's `main`, and pushes it (or merges a docs PR, by the registry's `flow`). Flow `vault` (a public repo) writes the summary to `.claude/project-feeds/<name>.md` instead and commits nothing in the repo; commit the vault after. Don't run two at once.
3. If a run fails, report its error line and carry on with the next.
4. Finish with `.claude/hooks/project-feeds.sh check`, and a short table: project, result, words, stage.
5. If the check says the claude.ai template is OUT OF DATE, offer to update `.claude/project-feeds/claude-ai-instructions.md` to match the summary command (same fields and headings; keep its own wording), then name each `file` project I need to paste it into. After `all`, name the `file` projects anyway if the command's rules changed: they don't get the new command, so their copy needs pasting again.

The format lives in `.claude/project-feeds/summary-command.md`. If I say the summaries are too long, miss something or read badly, change that file (the template and its rules) and then run `/refresh all`, so every project gets the new version of the command and a new summary.
