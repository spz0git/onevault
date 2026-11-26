---
description: Read the decision logs (the vault's and every project's), or answer "why is it like this?"
argument-hint: "[project ...] [question]"
allowed-tools: Bash(.claude/hooks/project-feeds.sh *)
---

Run `.claude/hooks/project-feeds.sh decisions` from the vault root, with any project names from: $ARGUMENTS
(no names: the vault's `DECISIONS.md` and every project's `docs/decisions.md` on GitHub's main; `vault` alone: only the vault's).

Then:
- If I asked a question, answer it from the lines that bear on it, quoting each line's date and where it points. If no line covers it, say so; don't guess a reason.
- Otherwise: the decisions of the last 14 days across all logs, newest first, grouped by project, and any two decisions that contradict each other.
- Recording happens in the conversation where a decision is made, not here (see "Decisions" in `CLAUDE.md`). Don't edit project logs from the vault.
