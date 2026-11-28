# OneVault

**One vault, N projects.** A second brain for everything you're building with Claude.

**The full picture, with diagrams:** https://spz0git.github.io/onevault/

## What

You run several projects with Claude: a few repos, a client tool, a side project, a newsletter in claude.ai. Each one has its own sessions and its own memory, and none of them knows the others exist. Neither does Claude, until you explain it all again.

OneVault gives you one place that knows. It is your vault (a folder of notes, an Obsidian vault or just a folder), where Claude starts every session already knowing where every project stands: what shipped, what's next, what's blocked, and whether that status is still current. From there it's your thinking partner across everything. Brainstorm a new project, rethink an old one, decide what gets this week, and check what you decided last month and why.

- **Every project's status, at every session start.** It's read from GitHub, and flagged when it's out of date.
- **Deeper context when a question needs it.** The vault can open any project's repo and read its code, docs and history, so cross-project questions get real answers, not guesses.
- **One ranking, one decision log, one weekly plan.** They're all kept in the vault, where every trade-off is made with all the facts.
- **Nothing to host.** It's built on Claude Code, git, the GitHub CLI and a few shell scripts.

## Why

Claude Code is great inside one project: its sessions are isolated and its memory is project-specific. Across projects, though, nothing connects them:

- **No cross-project view:** nothing shows everything that's running, in one place.
- **No ranking:** nothing records which project gets your time this week, or why.
- **No current statuses:** you only know where each project really stands by opening it.
- **No shared context:** material from one project isn't carried into another.
- **No decision log:** what was decided, when and for which project is scattered across chats.
- **No time management:** the week's plan has to be rebuilt from memory.

The usual workaround is you: you carry the statuses in your head and re-explain the context every time you switch. Having Claude read every repo in full at every session start would be slow and expensive. OneVault keeps a short summary of each project, in one format, loaded every time, and the vault reads deeper only when a question needs it.

## Try it as a demo

This builds a throwaway vault with four fictional projects, shows what Claude would see at the start of a session, and deletes everything afterwards. Local folders stand in for GitHub, so nothing touches the network or your files.

```bash
git clone https://github.com/spz0git/onevault && cd onevault
demo/run.sh            # what Claude reads at session start: every project's summary
demo/run.sh check      # one line per project: current or STALE
demo/run.sh table      # every project in one table: status, stage, next action, freshness
demo/run.sh decisions  # the decision logs
```

## Install

OneVault runs in **Claude Code**: in the terminal, the desktop app, an IDE extension, or on the web (cloud sessions). It doesn't run in claude.ai chats or Projects, because they have no hooks or shell. A claude.ai project can still be one of your N projects, though: its summary is pasted into the vault (see Flows).

You need:
- git, and the [GitHub CLI](https://cli.github.com), logged in;
- bash 3.2 or later, on macOS or Linux (WSL on Windows);
- project repos on GitHub with a `main` branch;
- the `claude` command in your terminal, because summaries are written by a headless `claude -p` run.

```bash
git clone https://github.com/spz0git/onevault && cd onevault && claude
```

Then say **"Install OneVault"**. Claude follows [INSTALL.md](INSTALL.md) and walks you through every step:
1. Create a vault (or use a folder you already have).
2. Choose your projects folder.
3. Copy the kit and merge the settings.
4. Set up `CLAUDE.md`.
5. Register your first projects.
6. Write their first summaries.

It asks before anything that writes into a project, and it never pushes without your yes.

### Updating

When a newer version of OneVault comes out: pull this repo, open Claude Code in it, and say **"Update OneVault in my vault"**. Claude copies the newer scripts and commands into the vault's `.claude/`. If you've edited one of them yourself, it shows you the difference and asks before replacing it. Your own files are never replaced: the registry, the summaries, `CLAUDE.md` and `DECISIONS.md`. If the summary format changed, run `/refresh all` afterwards.

## How it works

There are four roles:

- **You:** the ranking, the decisions and what comes next.
- **The coordinating agent:** Claude in the vault. It reads every summary, opens a project's repo when a question needs more, and plans with you. It doesn't change a project unless you ask, and every edit in the projects folder asks you first. When an experiment needs the vault's knowledge, it can clone repos, run code and merge PRs, but only on your say-so.
- **The project agents:** the Claude sessions inside each repo. They build the project and keep its summary current, and they never read the vault.
- **The summary agent:** a headless `claude -p` run. It rewrites one project's summary and may write only that file.

Two loops, one contract and one rule tie the roles together.

**The read loop, at every session start:**

```mermaid
flowchart LR
  A[SessionStart hook] --> B[cloud-repos.sh<br/>cloud sessions only]
  B --> C[project-feeds.sh]
  C -->|git fetch, in parallel| D[(GitHub<br/>each project's main)]
  D -->|docs/PROJECT-SUMMARY.md| E[freshness and<br/>format check]
  E --> F[every summary in<br/>Claude's context]
```

Summaries are read from each project's `main` on GitHub, not from your local checkout, so a half-finished branch never looks like progress.

**The write loop, on demand (`/refresh`):**

```mermaid
flowchart LR
  A["/refresh name"] --> B[run-summary.sh]
  B --> C[temporary worktree on<br/>the project's origin/main]
  C --> D["claude -p '/summary write-only'<br/>may write only the summary"]
  D --> E[template check]
  E -->|flow main| F[pushed to the<br/>project's main]
  E -->|flow pr| G[a docs PR in the<br/>project, merged]
  E -->|flow vault| H[written into the vault,<br/>nothing in the project]
```

Everything in the write loop happens in the **project's** repo, chosen by that project's flow in the registry (see Flows). Your own checkout, branch and uncommitted work are never touched: the run uses a temporary worktree that is removed afterwards.

**The contract** is the summary format, owned by the vault (see The summary).

**The rule:** projects never read the vault. Material from it is copied in by hand, when you choose. There are three reasons:
- **Privacy.** The vault holds your notes, your ranking and your decisions about every project. A project that read it could carry them into its code, its commits or a public repo, or into a cloud session that other people can see.
- **Focus.** A project's sessions work from that project's own files, not from everything you've ever written down.
- **Portability.** A project stays complete on its own. You can hand it to a collaborator or a client, or open-source it, and nothing is missing.

## The summary

Each project has one short Markdown file, `docs/PROJECT-SUMMARY.md` in its own repo, written in the same shape for every project. It's how the vault knows where a project stands without opening it. Because every summary has the same shape, the vault can compare projects at a glance.

- **Who writes it:** the project's own Claude session, with `/summary`, whenever the project's state changes (a phase done, a decision made, a new blocker). The vault does it with `/refresh` when a summary has fallen behind.
- **What's in it:** first a header of one-line fields that the scripts read: status, stage, next action, what it's blocked on, the commit it describes, the date, and whether it's confidential. Then four short sections: **What it is**, **Status**, **Features and scope** and **Next big items**. See [demo/summaries/web-app.md](demo/summaries/web-app.md) for a full one.
- **How long:** 250–450 words. Every summary loads at every session start, so nine projects cost about 30 KB (roughly 7,500 tokens).
- **The format version:** the header starts with `format: 2`, the version of the template. When the template changes, the number goes up, and any summary still on the old version is flagged until it's refreshed.
- **No priority:** a project can't rank itself against the others, so the summaries carry no priority field and the ranking happens in the vault.

The template and the `/summary` command live in the vault, in `.claude/project-feeds/summary-command.md`. To change what summaries say, edit that file and run `/refresh all`. Every project gets the new command and a new summary. Projects without a repo can't be refreshed: `claude-ai-instructions.md` holds their copy of the template, and the session start flags it when its fields or headings no longer match, naming the projects to paste it into again.

### Freshness

Every summary arrives with a freshness line:

- **current:** nothing has landed on the project's `main` since the summary did. This counts first-parent commits, so a merged PR counts once.
- **STALE:** *N* changes have landed since. Run `/refresh stale`.
- **MISSING** or **FORMAT PROBLEMS:** there's no summary, or it doesn't match the template.
- Unpushed local commits and failed fetches are flagged too.

### Your plan's freshness

The statuses stay current by themselves; the plan you keep by hand can drift. So the same check covers the vault's own side, at every session start:

- **"This week"** in `TODO.md` older than 7 days (`ONEVAULT_PLAN_DAYS`), or without a date.
- **An Active Focus row older than its project's summary:** the project has moved on since the row was last written. Claude compares the two and updates the row, or marks it checked, before planning.

Summaries kept in the vault (flow `vault`) are matched to the commit they describe. Pasted summaries (flow `file`) go stale after 14 days (`ONEVAULT_STALE_DAYS`).

## Flows

Each project in `.claude/project-feeds/registry.tsv` has a flow, which says how its summary lands:

| Flow | For | Where the summary lands |
|---|---|---|
| `main` | projects where you commit straight to main | committed and pushed to the project's `main` |
| `pr` | projects where work goes through pull requests | a small docs PR in the project, opened and merged |
| `vault` | public repos | the vault only (`.claude/project-feeds/<name>.md`), so your planning notes stay out of the public repo |
| `file` | projects without a repo (e.g. a claude.ai project) | pasted into the vault, using the text in `claude-ai-instructions.md` |

## Commands

| Command | What it does |
|---|---|
| `/projects [name ...]` | Re-reads the summaries mid-session and gives a cross-project view. `/projects table` shows every project in one table instead (status, not ranking) |
| `/refresh <name ...> \| all \| stale` | Regenerates summaries in their repos |
| `/decisions [name ...] [question]` | Reads the vault's `DECISIONS.md` and each project's `docs/decisions.md`, or answers "why is it like this?" |
| `/new-project [name]` | Creates the GitHub repo, the scaffold, the registry row and the first summary |

## Cloud sessions

On your own computer there is nothing to set up per session: the registry lists your projects once, their clones are in your projects folder, and every session reads them. This section is only about running the vault in the cloud, on Anthropic's servers, where the repos aren't on disk until the session is given them.

When you start a Claude Code cloud session, add the vault plus the project repos you want to read (one session can hold several). `cloud-repos.sh` links each one to its registry path before the summaries load. A registered project you didn't add shows as "not in this session". Anthropic documents `CLAUDE_CODE_REMOTE=true` in cloud sessions, but not where the repos are cloned; the script relies on them being cloned next to each other, as they are today.

**Claude Projects** (beta) keep a fixed set of repos, so every thread starts with them without choosing. But Project threads don't run the hooks in `.claude/settings.json`, so the summaries don't load at the start. In a Project thread, ask Claude to run `.claude/hooks/cloud-repos.sh` and then `/projects` (not yet tested: it depends on Project threads setting `CLAUDE_CODE_REMOTE` and cloning the repos side by side, which the docs don't say).

## Vault conventions

The `CLAUDE.md` template (`kit/CLAUDE-template.md`) gives the vault these sections:
- a structure table;
- key files;
- an Active Focus table: the ranking, kept in `CLAUDE.md` so it's in every session;
- the project-feeds and decisions rules;
- a Private list;
- your working style.

The reasons for each are in [docs/conventions.md](docs/conventions.md). How the ranking becomes the week is in [docs/prioritization-and-time.md](docs/prioritization-and-time.md). For Obsidian users, there are optional review marks in [docs/obsidian.md](docs/obsidian.md).

## Privacy model

- **Projects never read the vault** (see The rule, above).
- **The vault changes a project only when you ask.** The exceptions are `/refresh`, which writes one summary file and the `/summary` command, and `/new-project`. Every edit in the projects folder asks first.
- **Keep the vault repo private.** It holds your notes, the ranking and the decision log.
- `confidential: true` in a summary tells the coordinating agent that the project's details stay out of anything shared.
- Public repos use flow `vault`, so your planning notes never land in them.

## Limits

- Only `main` is read. A project needs a GitHub repo with a `main` branch (or a `file` feed).
- Branch protection with required checks blocks the `pr` flow's immediate merge. The script stops and tells you to merge the PR on GitHub.
- Every refresh is one headless Claude Code run, which costs money on your plan. `/refresh stale` runs only the ones that need it.
- Claude Projects threads load `CLAUDE.md` but skip the `settings.json` hooks, so the summaries don't load at the start there (see Cloud sessions).
- The cloud clone layout is observed behaviour, not documented by Anthropic.

## Contributing

For changes to OneVault itself. The scripts must keep working on macOS's bash 3.2 and on Linux. Run the tests and shellcheck before opening a PR:

```bash
tests/run.sh                         # bare repos stand in for GitHub, stubs for claude and gh
TEST_BASH=/bin/bash tests/run.sh     # macOS: with bash 3.2, as CI does
shellcheck -x kit/claude/hooks/*.sh tests/*.sh demo/*.sh
```

CI runs both on Ubuntu (bash 5) and macOS (bash 3.2).

## Licence

MIT. See [LICENSE](LICENSE).
