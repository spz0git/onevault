---
description: Start a new project - GitHub repo, scaffold, registry row and first summary
argument-hint: "[name] [what it is]"
---

Start a new project for me: $ARGUMENTS

## 1. Ask (one message, only what I haven't said)

- **Name**: lowercase-with-dashes; it becomes the repo name and the registry key.
- **What it is**, in a sentence or two, and for whom.
- **Kind**: a code project (GitHub repo) or a non-code one (a feed file in this vault).
- For code: **how work lands**. `pr` if it will mostly be built through pull requests (for example in cloud Claude Code sessions), `main` if I commit straight to main. **Public or private**: a public repo gets flow `vault`, so its summary stays out of the public repo.
- Anything it is modelled on (one of my repos to copy process from), and whether it is **confidential**.

Show me the plan (repo name, kind, flow, visibility, files you will create) and wait for my yes.

## 2. Code project

1. Check `gh auth status`. If gh isn't ready, stop and tell me how to fix it. The GitHub owner is `gh api user -q .login`.
2. The projects folder is the "Projects folder" line in this vault's `CLAUDE.md`. There: `gh repo create <owner>/<name> --private --clone --description "<one line>"` (`--public` if I said public). Make sure the branch is `main`.
3. Write the scaffold (every write in the projects folder asks me first; that's expected):
   - `README.md`: what it is and for whom, status "just started", how to run (if known yet).
   - `CLAUDE.md`: what it is, a read-first list, how to run, gotchas (empty for now), the working-style section from this vault's `CLAUDE.md` (or, if there is none: "Plain words, short paragraphs. Give a recommendation, not a survey. Stop at phase boundaries. Ask before destructive, irreversible, or money-spending actions."), and, for flow `main` or `pr`, that flow's rule from `.claude/project-feeds/repo-CLAUDE-section.md`. Never name this vault's folders or private paths in the repo.
   - `docs/PLAN.md`: the goal, what's in and out of scope, and a first phase list from what I told you, marked as a draft.
   - `docs/decisions.md`: the header of this vault's `DECISIONS.md` (the comment block), with "the vault's decision log" changed to "this project's decision log", and no lines.
   If it's modelled on another repo, copy that repo's process files only when I agreed in step 1.
4. Commit ("Start <name>: README, CLAUDE.md, plan") and `git push -u origin main`.
5. Add the row `<name>\tgit\t<projects folder>/<name>\t<flow>` to `.claude/project-feeds/registry.tsv` (tab-separated; write the folder as `~/...` when it is under my home folder, so cloud sessions can find it).
6. Run `.claude/hooks/run-summary.sh <name>` (10-minute timeout). It installs `/summary` in the repo (flow `vault`: it keeps the summary in this vault instead) and writes the first summary from what's there.

## 3. Non-code project

1. Write `.claude/project-feeds/<name>.md` in the format of the template in `.claude/project-feeds/summary-command.md` (`kind: practice` or `content`, `source:` where it lives, `commit: -`), from what I told you.
2. Add the row `<name>\tfile\t.claude/project-feeds/<name>.md\t-` to `.claude/project-feeds/registry.tsv`.
3. If it lives in a claude.ai project, give me the text to paste into that project's instructions so it writes summaries in the same format (see `.claude/project-feeds/claude-ai-instructions.md`).

## 4. Finish

Run `.claude/hooks/project-feeds.sh check <name>`, then ask whether to add the project to `TODO.md` and the Active Focus table in `CLAUDE.md`, and where it ranks against the others. Record the start in `DECISIONS.md`.
