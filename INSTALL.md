# Installing OneVault

**To install:** clone this repo, open Claude Code in it (`claude`), and say **"Install OneVault"**. Claude follows this file and walks you through the setup, one question at a time. You don't need a vault to start.

Everything below is written for Claude, not for you. Read it if you want to see exactly what the install will do.

---

## Instructions for Claude

Follow the steps in order. Ask one short message at a time, only what you can't find out yourself, and propose a default for every question. Don't assume the owner already has a vault. Never push anything, and never write inside a project repo, without the owner's yes. Keep a running list of what you did; step 9 reports it.

## 0. Check the tools

Run these and report only what's missing, with the fix:

- `git --version` (any recent git)
- `gh auth status` (the GitHub CLI, logged in; fix: `gh auth login`)
- `bash --version` (3.2 or later; macOS's built-in bash is fine)
- `claude --version` (Claude Code must work as a terminal command, not only in an app: step 8 writes the first summaries with a headless `claude -p` run)

macOS or Linux. On Windows, use WSL.

## 1. The vault

Ask: **create a new vault, or use a folder you already have?** A vault is just a folder of Markdown notes with a `CLAUDE.md`; an Obsidian vault works, and so does an empty folder.

- **New** (default `~/Vault`): create the folder and `git init -b main`. Offer to back it up as a **private** GitHub repo (`gh repo create <name> --private --source <folder> --push`); it holds the owner's notes, so never make it public.
- **Existing**: check it's a folder the owner means (list its top level). If it's a git repo with uncommitted changes, say so and suggest committing first, so the install is one reviewable diff.

From here on, `<vault>` is that folder.

## 2. The projects folder

Ask where the owner keeps the clones of their project repos (default: `~/Projects`, or the folder where you find several git repos). Create it if it doesn't exist.

From here on, `<projects>` is that folder. Work out two forms of it:
- `PROJECTS_DIR`: the absolute path (e.g. `/Users/ana/Projects`).
- `PROJECTS_RULE`: the permission-rule form: `~/Projects` when it is under the home folder, otherwise `/` followed by the absolute path (e.g. `//data/projects`).

## 3. Copy the kit

Copy `kit/claude/` into `<vault>/.claude/`, keeping the folders (`hooks/`, `commands/`, `project-feeds/`), but **not** `settings-fragment.json` (step 4 merges it). Never overwrite an existing file: if one exists with different content, show the difference and ask. Then `chmod +x <vault>/.claude/hooks/*.sh`.

Copy `kit/DECISIONS.md` and `kit/TODO.md` to the vault's root, each only if the vault doesn't have one. If the owner already keeps a TODO file of their own, ask whether to add the "This week" and "Time rules" sections to it instead.

## 4. Settings

Merge `kit/claude/settings-fragment.json` into `<vault>/.claude/settings.json` (create it if missing), with `{{PROJECTS_DIR}}` and `{{PROJECTS_RULE}}` filled in. Merging means: add the array entries that aren't there yet, and add the SessionStart hook entry unless an identical command is already there. Never remove or change the owner's existing keys. Show the result and check it parses (`python3 -m json.tool` or `jq .`).

## 5. CLAUDE.md

- **No `CLAUDE.md` yet:** write one from `kit/CLAUDE-template.md`. Ask for the owner's name and a name for the vault; fill `{{PROJECTS_DIR}}` with the `~/` form when possible. Fill the Structure table from the vault's real top-level folders. Leave the Active Focus and Private placeholders for step 8, and keep the working-style defaults.
- **A `CLAUDE.md` exists:** don't rewrite it. Append the block between `<!-- onevault:start` and `<!-- onevault:end -->` from the template (filled in). If it has no ranking table, also add the Active Focus section, and ask whether there are private files or folders to list under "Private".

Then ask: **which files in the vault must Claude never surface?** (a journal, health notes, anything personal). Put them in the Private list. It is the only privacy rule the vault agent needs; the projects never read the vault at all.

## 6. Optional: Obsidian

Ask whether the owner uses Obsidian. If yes, offer the review-marks section from `docs/obsidian.md` and add it to `CLAUDE.md` if they want it. If no, skip it; nothing else depends on Obsidian.

## 7. The first projects

1. List the git repos in `<projects>` that have a remote (normally GitHub; another git remote works too, except for flow `pr`), with their visibility (`gh repo view --json visibility -q .visibility`, run in each; if `gh` can't see the repo, ask) and whether they have a `main` branch. Repos without `main` can't be read yet (see Limits in the README); say so and skip them.
2. Ask which to register. Start small: one or two is enough to see it work, and the rest can follow later with the same steps.
3. For each, work out its **flow** (how its summary will land) without expecting the owner to know the word. Ask in plain terms, for example "In this repo, do you commit straight to main, or does work go through pull requests?", and use the visibility from step 1. A public repo gets **`vault`** (the summary stays in the vault, out of the public repo); pull requests get **`pr`** (each summary lands as a small PR that is merged straight away); otherwise **`main`** (the summary is pushed to main). Then tell the owner in one sentence where that project's summary will be written, and that it can be changed later in the registry. Add the row to `<vault>/.claude/project-feeds/registry.tsv`, tab-separated, with a `~/` path when the clone is under the home folder: `<name>\tgit\t~/Projects/<name>\t<flow>`.
4. For flows `main` and `pr`, **after step 8** (so the first summary lands on a clean checkout and the local `main` is brought up to date): show the owner that flow's rule from `kit/claude/project-feeds/repo-CLAUDE-section.md`, say in one line why it matters (the project's own sessions then keep its summary current), and offer to add it to the project's `CLAUDE.md`. That is a change inside the project repo: ask first, and leave committing to the owner (their branch, their PR), unless they ask you to.
5. A project without a repo (a claude.ai project, a practice, a writing project): add a `file` row and give the owner the text from `kit/claude/project-feeds/claude-ai-instructions.md` to paste into that project; its summary is pasted into `<vault>/.claude/project-feeds/<name>.md`.

## 8. The first summaries

Say what it costs before running it: each summary is one headless Claude Code run (`claude -p`), a few minutes and a few cents to a dollar on the owner's plan. Then, for each registered git project, from `<vault>`, run `.claude/hooks/run-summary.sh <name>` with a 10-minute timeout, one at a time. Flow `main` pushes the summary to main, `pr` opens and merges a small docs PR, `vault` writes it into the vault. If a run fails, report its error line and carry on.

Then run `.claude/hooks/project-feeds.sh check`. Every project should say `current`. Now do step 7.4: offer the summary rule for each `main` and `pr` project.

Ask where the projects rank against each other, and fill the Active Focus table with them, top first. Put them in `TODO.md`'s Projects list in the same order, and ask for one or two time rules (offer the examples). Then propose the first week's plan from the ranking and, once the owner agrees, write it under "This week (from <today>)"; an undated week shows as STALE at every session start. Record the ranking as the first line in `DECISIONS.md`.

## 9. Finish

1. Report: the vault, the projects folder, what was copied, merged and written, the registered projects and their flows, and anything skipped and why.
2. If the vault is a git repo, offer to commit the install (one commit: "Install OneVault").
3. Tell the owner the next step: open Claude Code **in the vault** (`cd <vault> && claude`). The session starts with every project's summary already loaded. Try `/projects`, `/refresh stale` and `/decisions`; `/new-project` starts the next project.
