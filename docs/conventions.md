# Vault conventions, and why each one exists

The scripts move the summaries; these conventions make the vault agent useful once they arrive. Each is a section in the vault's `CLAUDE.md` (see `kit/CLAUDE-template.md`).

| Convention | What it is | Why |
|---|---|---|
| **Structure table** | One row per top-level folder: what it holds | The agent finds material without searching the whole vault, and knows that project code lives elsewhere |
| **Key files** | The few files the agent should know by name (`TODO.md`, `DECISIONS.md`) | Saves a search on every session, and names the files that hold state |
| **Active Focus** | The ranking: a table in `CLAUDE.md` (not a separate file), one row per project or item, top first, with absolute dates and a "Next:" | `CLAUDE.md` is loaded into every session, so the ranking is always in front of the vault agent. It lives in one place the owner edits. Absolute dates stay true when the session is read a month later |
| **Ranking in the vault only** | Summaries carry no priority field | A project can't judge its own importance against the others. Keeping priority out of the summaries keeps them factual |
| **Project feeds** | The section that explains the summaries, freshness, `/refresh` and the cloud setup | The agent knows what the session-start output means and what to do when a summary is STALE |
| **Decisions** | Record each decision in `DECISIONS.md` in the same turn; grep before reopening | Long chats lose decisions, and new sessions reopen settled questions. One line each keeps the log cheap to write and to search. It is searched, never loaded, so it can grow for years |
| **Private** | Files the agent never surfaces | One rule covers the vault agent. The projects never read the vault at all, so they need no rule |
| **Working style** | How the owner wants Claude to work | Every session starts with it, without repeating it |
| **Read projects freely, change them only when asked** | The vault reads any project's repo when a question needs it, but changes files there only when the owner asks (plus `/refresh` and `/new-project`) | A project has one source of truth: its own repo and its own sessions. The settings ask before any edit there, so a change is always the owner's call |
| **One-way reading** | Projects never read the vault; material is copied in by hand | The vault holds private notes. A project that read it at runtime could leak them into code, commits or a public repo |

Optional, for Obsidian users: the review marks in [obsidian.md](obsidian.md).
