---
format: 2
project: web-app
title: Web App
kind: code
source: https://github.com/example/web-app
commit: 0000000
updated: 2026-01-12
status: active
stage: v0.4 live on staging (2026-01-09); sign-up and billing done, onboarding next
next_action: Build the three-step onboarding flow and test it with five pilot users
blocked_on: nothing
confidential: false
---

# Web App

## What it is
A booking app for small fitness studios: classes, memberships and payments in one place, for studios with one to three locations. Built by the owner with Claude Code, committed straight to main. Staging at staging.example.com; no production deployment yet.

## Status
- v0.4 on staging since 2026-01-09: sign-up, studio setup and card billing work end to end.
- Tests: 84 unit and 12 end-to-end, all green in CI on the last push (2026-01-11).
- Two pilot studios have agreed to try it from 2026-02-01.
- Waiting on the owner: the pricing page wording, and the pilot studios' class lists.

## Features and scope
- Studio sign-up and setup (locations, rooms, instructors).
- Class schedule with recurring classes and capacity limits.
- Member accounts, bookings and a waitlist.
- Card payments and monthly memberships.
- Email reminders the day before a class.
- An admin view of today's classes and bookings.
- Out of scope: a native mobile app, payroll for instructors, and studios with more than three locations.

## Next big items
1. Onboarding flow (three steps, skippable) — Claude · 3 days.
2. Import the pilot studios' class lists — owner, then Claude · 1 day.
3. Production deployment and backups — Claude · 2 days.
4. Pilot with two studios, from 2026-02-01 — owner · four weeks.
5. Decide the price after the pilot — owner · one decision.
