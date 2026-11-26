---
description: Read the full project summaries (all, or the named ones), read-only
argument-hint: "[table] [project ...]"
allowed-tools: Bash(.claude/hooks/project-feeds.sh *)
---

Run `.claude/hooks/project-feeds.sh full $ARGUMENTS` from the vault root and treat its output as the current state of those projects.

If the arguments start with `table`, run `.claude/hooks/project-feeds.sh table` with the remaining names instead, show its table as it is, and stop: no cross-project view unless I ask.

Then:
- Lead with anything marked STALE, MISSING, "not pushed" or FORMAT PROBLEMS, and say what fixes it (`/refresh <name>`, a push, or for a file feed a fresh copy from its claude.ai project). A STALE **Vault plan** line is the vault's own plan falling behind: offer to bring it up to date (see "Project feeds" in `CLAUDE.md`).
- If I asked something specific, answer it from the summaries. Otherwise give a cross-project view: each project's stage and next big items, what is waiting on me, and where projects compete for my time.
- Ranking across projects is decided here, against `TODO.md` and the Active Focus table in `CLAUDE.md`, not by the summaries.
- Don't edit files in the project repos from here. Summaries change only through `/refresh`.
