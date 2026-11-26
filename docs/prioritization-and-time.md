# Prioritization and Time

OneVault doesn't schedule anything. Time management follows from one thing it does make easy: ranking the projects against each other, with every project's real status in front of you.

## The ranking is yours

OneVault doesn't decide what matters to you. You set the ranking, from your own goals, deadlines, income, energy and whatever else counts for you, and you change it when those change. Nothing ships pre-ranked, and no ranking method is built in: use whatever works for you.

Claude can help you get there. Ask it to:
- propose an order from the summaries;
- argue for and against an order;
- show where two projects compete for the same week;
- point out when the plan keeps not fitting.

But it proposes and you decide. A ranking Claude made alone would only be a guess about your priorities.

Set it up once during the install (it asks you in step 8). Then revisit it when something changes: a project ships, stalls or gets a deadline, or the week's plan keeps overflowing.

## How the ranking becomes the week

1. **See everything.** Every session starts with each project's summary: its stage, next step and blockers, and whether the summary is current. Nothing is ranked from memory.
2. **Rank in one place.** The ranking lives in the vault, in an Active Focus table in `CLAUDE.md` (one row per item: status and next step, absolute dates). Projects never rank themselves; their summaries carry no priority field.
3. **Plan the week from the ranking.** Once a week, ask the vault agent to propose the week's plan from the ranking and the summaries. Write it at the top of `TODO.md` under "This week (from YYYY-MM-DD)". What doesn't fit the week is visible, and it was dropped by choice.
4. **Write the time rules down.** These are the owner's limits, kept next to the plan so the vault agent applies them every time, for example:
   - "One project block a week at most."
   - "The most important project keeps its slots."
   - "Each block starts from a written list, not from scratch."
5. **Let the vault tell you when the plan is old.** Every session start also checks the plan itself: a "This week" older than seven days, or an Active Focus row older than its project's summary, shows as STALE until it is brought up to date.
6. **Record the calls.** When the ranking changes or a project is paused, add one line to `DECISIONS.md`, so the next session doesn't reopen it.

## Why it works

The hard part of managing time across projects is the trade-off, not the calendar: what gets this week, and what waits. The vault puts every project's status, the ranking, the rules and the past decisions in one conversation, so the trade-off gets made with all the facts, once a week, on purpose.

## Extending it

This is a placeholder for anyone who wants more, for example a `/week` command that drafts the plan, or a calendar connector that books the blocks once you approve them. Neither ships with OneVault.
