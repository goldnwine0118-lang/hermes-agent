---
name: daily-briefing
description: "Compile the owner's morning briefing from news, feeds and memory."
version: 1.0.0
author: Super Hermes
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Briefing, News, Productivity, Cron]
    related_skills: [rss-feeds, duckduckgo-search, competitor-news-monitor]
---

# Daily Briefing

Produce a short, skimmable morning briefing tailored to what the owner cares about.

## When to Use

- "Brief me", "what's new today", "morning update".
- The `daily-briefing` cron job.
- "Set up a daily briefing at 7am" → create the cron job (see Scheduling).

## Procedure

1. **Recall interests.** Read the owner's profile and memories for topics, companies, locations and feeds they follow. If nothing is saved yet, use: AI agents, open-source LLMs, and the owner's stated location for weather — and ask once at the end which topics to track.
2. **Gather.** For each topic, run a web search limited to the last 24 hours (the `web` tools, or the `duckduckgo-search` skill when no search key is configured). For saved RSS feeds, use the `rss-feeds` skill. Open the top 1–2 primary sources per topic instead of trusting snippets.
3. **Filter.** Drop duplicates, rumors without a primary source, and anything older than 36 hours.
4. **Write.** At most 8 bullets total, grouped by topic, each: one sentence of what happened + why it matters to the owner + link. Then one "today" line (weather or the owner's own scheduled items, if known).
5. **Learn.** If the owner reacts ("more of this", "skip crypto"), save that preference to memory.

## Scheduling

When asked to schedule it, create a cron job that loads this skill, for example a daily run at 07:00 in the owner's time zone delivered to their home channel. Confirm the time zone if it is not in memory.
