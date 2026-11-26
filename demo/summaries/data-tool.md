---
format: 2
project: data-tool
title: Data Tool
kind: code
source: https://github.com/example/data-tool
commit: 0000000
updated: 2026-01-10
status: active
stage: Phase 2 of 4 merged (CSV and spreadsheet import, PR #14, 2026-01-08); beta for one client due 2026-01-30
next_action: Phase 3: the weekly report, starting with the template the client approved
blocked_on: The client's sample data for February (external, promised for 2026-01-15)
confidential: true
---

# Data Tool

## What it is
A small internal tool for one client: it imports their sales exports, cleans them and produces a weekly report for their leadership meeting. Built through pull requests in cloud Claude Code sessions. Runs as a scheduled job; there is no public page.

## Status
- Phase 1 (data model, cleaning rules) merged 2026-12-18; phase 2 (CSV and spreadsheet import) merged with PR #14 on 2026-01-08.
- CI green: 41 tests, including the client's three messiest real files.
- Beta for the client due 2026-01-30.
- Waiting on the client: February's sample data (promised 2026-01-15).
- Waiting on the owner: confirm the report goes out on Monday mornings.

## Features and scope
- Import from CSV and spreadsheet exports, with a check of every column.
- Cleaning rules: duplicates, currency formats, renamed products.
- A log of every rejected row, with the reason.
- Out of scope: live connections to the client's systems, dashboards, and any data beyond sales.

## Next big items
1. Phase 3: the weekly report (the approved template, as a PDF and an email) — Claude · 4 days.
2. Phase 4: the schedule and failure alerts — Claude · 2 days.
3. Beta with the client, 2026-01-30 — owner · one meeting.
4. Handover notes for the client's analyst — Claude, reviewed by the owner · 1 day.
