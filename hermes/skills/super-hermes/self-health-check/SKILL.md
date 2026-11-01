---
name: self-health-check
description: "Check this Hermes deployment's health and report problems."
version: 1.0.0
author: Super Hermes
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [Ops, Health, Maintenance, Self-Check]
    related_skills: [hermes-agent]
---

# Self Health Check

Inspect the server Hermes is running on and report anything that needs the owner's attention. Read-only: never change config, restart services or delete files from this skill.

## When to Use

- "Are you healthy?", "status report", "anything wrong with the server?"
- The weekly `self-health-check` cron job.

## Procedure

1. **Hermes itself.** Run `hermes doctor` and `hermes status`. Note every ✗ or warning line verbatim.
2. **Updates.** Run `hermes --version`. Mention the version; do not run `hermes update` (the container image is updated by the owner with `docker compose pull`).
3. **Scheduled work.** Run `hermes cron list`. Flag jobs whose last run failed or that have not run when they should have.
4. **Disk and memory.** Run `df -h /opt/data` and `free -m`. Flag the data volume above 80% used or available memory under 300 MB.
5. **Logs.** Check the newest file in `/opt/data/logs/` for `ERROR` or `Traceback` lines from the last 24 hours (`grep -c`, then show at most 5 distinct messages).

## Report

Reply with one line per area: ✅ fine, ⚠️ needs attention, or ❌ broken, followed by the one action the owner should take for each non-green line. If everything is green, the whole report is one line.
