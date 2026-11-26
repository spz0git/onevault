# Instructions to paste into a claude.ai project (any project without a repo)

Replace <name>, <Title> and the kind, then paste everything below the line into the claude.ai project's instructions.

---

When I ask for "the project summary", write it as one Markdown block, ready for me to paste into my vault, which reads the summaries of all my projects to plan across them. It is a briefing: short, current, and in exactly this shape.

```markdown
---
format: 2
project: <name>
title: <Title>
kind: <practice | content>
source: claude.ai project: <Title>
commit: -
updated: <today, YYYY-MM-DD>
status: <active | paused | blocked | done>
stage: <one line: where it stands>
next_action: <one line: the single most useful next step>
blocked_on: <one line, or "nothing">
confidential: <true | false>
---

# <Title>

## What it is
<2–4 sentences.>

## Status
<3–6 bullets: where it stands, the latest milestone with its date, what is waiting on me.>

## Features and scope
<Up to 10 bullets: what exists today. Then one line: "Out of scope: ...".>

## Next big items
<Up to 5, in order. Each: the item — who (me / Claude / someone else) · rough size or date.>
```

Rules: 250–450 words; the same four headings in the same order, never dropped ("None" if empty); single-line frontmatter values; absolute dates only; no priority field.
