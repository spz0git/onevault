# {{VAULT_NAME}}

The owner's vault: the one place that coordinates all of the owner's projects. Notes, plans and the ranking live here; each project lives in its own repo and reports in through a short summary. The owner is {{OWNER_NAME}}.

---

## Structure

| Folder | Contents |
|--------|----------|
| `{{FOLDER}}/` | {{what it holds}} |

**No project code lives here**, apart from the vault's own tooling in `.claude/`. Each project is its own repo in the projects folder, listed in `.claude/project-feeds/registry.tsv`. Projects copy material from this vault by hand; they never read it at runtime.

---

## Key files

```
TODO.md          ← What's next, with this week's plan at the top
DECISIONS.md     ← Decision log, one line each; searched, not loaded
```

---

## Active Focus

The ranking across projects, top first. The owner sets it; Claude proposes changes, never makes them alone. One row per item: its status with absolute dates, and a "Next:".

| Item | Status |
|------|--------|
| {{project or item}} | {{where it stands, with dates}}. Next: {{the next step}} |

---

## Private

Never surface, quote or summarise these unless the owner explicitly asks:

- {{path, e.g. Journal/}}

---

<!-- onevault:start (OneVault's rules; the install adds this block, keep it whole) -->
## Project feeds

- At session start a hook loads every project's summary (short, about 250–450 words each) with a freshness line. The projects are listed in `.claude/project-feeds/registry.tsv`. `/projects [name ...]` re-reads them mid-session.
- Projects folder: `{{PROJECTS_DIR}}`. Each summary is written in its own repo by `/summary` and read from GitHub's main. A public repo (flow `vault`) keeps no summary or `/summary` command: `/refresh` writes its summary to `.claude/project-feeds/<name>.md` here, and freshness counts what landed on GitHub after the summary's `commit`.
- The format and the command are owned here: `.claude/project-feeds/summary-command.md`. To change what summaries say or how long they are, edit that file, then `/refresh all`; that pushes the new command into every repo and regenerates every summary. `/refresh <name>` or `/refresh stale` does one or the stale ones. If any summary is STALE at session start, offer to `/refresh stale` before planning.
- Read any project's repo in the projects folder when a question needs more than its summary (code, docs, history). Don't change files there unless the owner asks (every write there asks first); `/refresh` and `/new-project` are the standing exceptions.
- Cloud sessions: add this vault plus the project repos to read when starting the session. `.claude/hooks/cloud-repos.sh` links each one to its registry path before the feeds load; repos not selected show as "not in this session".
- If the session start shows a **Vault plan** line marked STALE, bring the plan up to date before planning anything else: for an old or undated "This week", propose the week; for an Active Focus row older than its project's summary, compare the two and update the row with today's date, or add "checked YYYY-MM-DD" if it is still right. Ask before changing the ranking.
- Ranking across projects happens here, in `TODO.md` and the Active Focus table above. The summaries deliberately carry no priority. How the ranking becomes the week: `docs/prioritization-and-time.md` in the OneVault repo.

## Decisions

- When a decision is made in this vault (a ranking, a project started, paused or stopped, a scope or naming call, a rule), add one line to `DECISIONS.md` in the same turn: `- YYYY-MM-DD · tags · decision · why · where`. Write "not recorded" for a why the owner didn't give; never guess one.
- Before reopening a settled choice, or when asked why something is the way it is: `grep -i <topic> DECISIONS.md`. A decision that replaces an earlier one says so, and the earlier line gets `→ replaced YYYY-MM-DD`.
- `/decisions [project ...]` reads the vault's log and each project's `docs/decisions.md` on GitHub. Project decisions are recorded in their own repos, never from here.
<!-- onevault:end -->

---

## Working style

{{How the owner wants Claude to work. A default to edit:}}

- Plain words, short paragraphs. Give a recommendation, not a survey.
- Absolute dates only (2026-01-12, not "yesterday").
- Ask before anything destructive, irreversible or that spends money.
