# Optional: Obsidian review marks

OneVault doesn't need Obsidian. If your vault is an Obsidian vault, this section makes Claude's edits to your notes easy to review there: every change is visible in the file itself. The install offers to add it to the vault's `CLAUDE.md`.

```markdown
**Document reviews (posts, chapters, notes):** mark every change in the file itself, so the owner can see what to check in Obsidian.
- `==highlight==` new or changed wording, TODOs and CHECKs; `~~strike~~` text proposed for cutting. Only the changed words, never a whole paragraph that is mostly the owner's.
- A `> [!info]` note at the top lists each change, why, and the decisions left for the owner. Typo and grammar fixes are listed there, not highlighted.
- Never invent personal evidence; propose shapes for the owner to fill. The owner removes the marks and the note once they accept; check for leftovers (and stray strikethrough) before calling a document ready.
```

`==highlight==` and `> [!info]` callouts are Obsidian syntax; other Markdown editors show them as plain text, which still works, only less prettily.
