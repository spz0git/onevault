# OneVault

This repo is the source of OneVault, not a vault. `kit/` is what gets installed into the owner's vault.

- **To install:** when asked to install OneVault (or set it up), follow `INSTALL.md` step by step. It works for someone with no vault at all.
- **To update an installed vault:** copy the newer `kit/claude/` files over the vault's `.claude/`. For any file that differs, show the owner the difference and ask before replacing it (they may have edited it). Never replace the owner's files: `registry.tsv`, the summaries in `project-feeds/`, `settings.json` (merge new entries as in INSTALL.md step 4), `CLAUDE.md` and `DECISIONS.md`. If `summary-command.md` changed, tell the owner to run `/refresh all` in the vault.
- **To try it first:** `demo/run.sh` builds a throwaway vault with fictional projects and prints what Claude sees at session start.
- **To change it:** the scripts in `kit/claude/hooks/` must keep running on macOS's bash 3.2 (no associative arrays, `mapfile` or `timeout`) and on Linux. Run `tests/run.sh` (and `TEST_BASH=/bin/bash tests/run.sh` on a Mac) and `shellcheck -x kit/claude/hooks/*.sh tests/*.sh demo/*.sh` before committing. Add a test for every behaviour change.
- **`docs/index.html`** is the explainer page, served by GitHub Pages from `docs/` on `main`. When a change alters what OneVault does, update the page in the same commit, so it never contradicts the README.
- **Shared files use "the owner"**, never a real name, and fictional examples only.
