---
format: 2
project: open-sim
title: Open Sim
kind: code
source: https://github.com/example/open-sim
commit: 0000000
updated: 2026-01-05
status: paused
stage: v1.2 released 2026-01-03; open source, 140 stars; paused until the web app's pilot starts
next_action: Answer the two open issues about Windows installs, then pause until 2026-02
blocked_on: nothing
confidential: false
---

# Open Sim

## What it is
An open-source traffic simulator for teaching: students draw a road network and watch how signal timing changes queues. Public repo, so its summary lives only in the owner's vault (flow `vault`). Live demo on GitHub Pages.

## Status
- v1.2 released 2026-01-03: saved scenarios and a speed slider.
- 140 stars, 6 open issues (2 about Windows installs), 1 outside pull request under review.
- CI green on main.
- Paused by the owner on 2026-01-05 until the web app's pilot is running.

## Features and scope
- Draw roads, junctions and signals on a grid.
- Simulate cars with simple rules, at up to ten times real speed.
- Change signal timing while it runs, and see the queue lengths.
- Save and share scenarios as a link.
- Out of scope: real map data, pedestrians, and research-grade accuracy.

## Next big items
1. Fix the Windows install notes (two issues) — Claude · half a day.
2. Review the outside pull request (roundabouts) — owner · 1 hour.
3. A teacher's guide with three ready-made lessons — owner and Claude · 2 days, after the pause.
