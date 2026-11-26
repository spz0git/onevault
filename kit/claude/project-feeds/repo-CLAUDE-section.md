# The project-summary rule for each project repo's CLAUDE.md

`/new-project` and the install add one of these to a project's `CLAUDE.md`, by the project's flow in the registry. Flow `vault` (a public repo) and `file` projects get nothing: their summary lives in the vault.

## Flow `main` (work is committed straight to main)

```markdown
## Project summary
`docs/PROJECT-SUMMARY.md` feeds the owner's vault, which reads it from GitHub. When a session changes where the project stands (a feature or phase done, a decision made, a new blocker, a different next step), run `/summary` before the session's last commit and push. The command is managed from the vault; don't edit it here. This repo never reads the vault: material from it is copied in by hand.
```

## Flow `pr` (work lands through pull requests)

```markdown
## Project summary
`docs/PROJECT-SUMMARY.md` feeds the owner's vault, which reads it from `origin/main`. When a PR changes where the project stands, run `/summary` on the branch before the merge. It is documentation: no gate, no version, no republish. The command is managed from the vault; don't edit it here. This repo never reads the vault: material from it is copied in by hand.
```
