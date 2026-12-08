# ☤ Super Hermes

A fully loaded, production-ready deployment of [Hermes Agent](https://github.com/NousResearch/hermes-agent) by Nous Research — the self-improving AI agent that remembers you, writes its own skills, runs scheduled jobs and talks to you on Telegram/Discord.

This repo doesn't fork Hermes. It runs the **official `nousresearch/hermes-agent:stable` image** with a curated profile on top, so `docker compose pull` always gets you upstream's latest stable release.

## What makes it "super"

| | Stock Hermes | Super Hermes |
|---|---|---|
| Brain | pick one model | **Claude Opus 5.5** via OpenRouter, with automatic fallback to **GPT-6.1 Sol** → **Gemini 4 Argon** |
| Subagents | inherit parent model, flat | **Claude Sonnet 5.5** workers, 6 in parallel, orchestrators can spawn their own workers (depth 2) |
| Memory | 2,200 / 1,375 chars | **double**: 4,400 chars of notes + 2,750 chars of owner profile |
| Learning | skill nudge every 10 iterations, memory nudge every 10 turns | skill nudge **every 6**, memory nudge **every 8**, so it turns solved problems into skills and facts into memories faster |
| Tools | default set | default set **+ Kanban board + video analysis** |
| Integrations (no keys needed) | — | **Context7** (live library docs), **DeepWiki** (any GitHub repo), **Microsoft Learn**, **AWS Knowledge** MCP servers |
| Extra skills | — | official **duckduckgo-search** (free web search), **rss-feeds**, **dynamic-workflow**, plus house skills **mission-mode**, **daily-briefing**, **self-health-check**, **contract-review** (MIT, by [evolsb](https://github.com/evolsb/claude-legal-skill)) |
| Personality | generic | `SOUL.md` tuned for an always-on personal agent: finishes jobs, verifies, delegates, learns, and never spends money or contacts anyone without asking |
| Ops | manual | one-command install, auto-generated secrets, supervised gateway, health check, web dashboard behind a login, key-protected OpenAI-compatible API, CI that validates the config against the official image |

## Free mode ($0)

New installs default to the **free** profile. The main agent, subagent and common auxiliary tasks use OpenRouter's free models router. Chat uses up to 24 agent iterations per turn. Automatic session titles are disabled to save requests. Choose `HERMES_PROFILE=super` to use the paid profile on a new install.

| | Super (paid) | Free |
|---|---|---|
| Brain | Claude Opus 5.5 | OpenRouter free models router (`openrouter/free`) |
| Fallbacks | GPT-6.1 Sol → Gemini 4 Argon | **GLM 5.2** → **Nemotron 3 Super** (`:free`) |
| Subagents | Sonnet 5.5, 6 parallel, depth 2 | `openrouter/free`, one active child, depth 1 |
| Model cost | pay per token | Free routing for the configured models. Hosting and separately enabled external services have their own pricing. |
| Limits | your budget | OpenRouter's daily/per-minute caps on free models; noticeably weaker on long, complex tasks |

You still need an OpenRouter API key (free account). Free models come and go: if one stops answering, run `docker compose exec -it hermes hermes model` and pick another `:free` model.

**Fully offline alternative:** run models on your own machine with Ollama — no key, no limits, your hardware does the work. Follow upstream's [Run Hermes Locally with Ollama](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/guides/local-ollama-setup.md) guide and point `model:` in `data/config.yaml` at it.

**Free server:** run it on your own PC/laptop with Docker (it stops when the machine is off), or on a free-tier cloud VM with at least 2 GB RAM (check your provider's current free-tier terms).

Switch an existing install between profiles:

```bash
cp hermes/config.free.yaml data/config.yaml   # or hermes/config.yaml for super
docker compose restart
```

## Deploy (≈5 minutes)

You need two things:

1. **A Linux machine** with at least 2 GB RAM and Docker. Use a PC you already own to avoid a monthly hosting bill. Keep it on when you need Hermes to run scheduled jobs or answer messages.
2. **An OpenRouter API key** — <https://openrouter.ai/keys>. For the super profile add a few dollars of credit (one key runs every model above); the [free profile](#free-mode-0) needs no credit.

Recommended: a **Telegram bot** so you can chat with Hermes from your phone — message [@BotFather](https://t.me/BotFather) → `/newbot`, and get your numeric user ID from [@userinfobot](https://t.me/userinfobot).

Then SSH into the server and run:

```bash
curl -fsSL https://raw.githubusercontent.com/goldnwine0118-lang/hermes-agent/main/scripts/install.sh | bash
```

> **Private repo?** `raw.githubusercontent.com` can't serve private files, so clone first (GitHub asks you to sign in), then run the installer from the checkout:
>
> ```bash
> git clone https://github.com/goldnwine0118-lang/hermes-agent.git ~/super-hermes
> ~/super-hermes/scripts/install.sh
> ```

It installs Docker if needed, asks for your keys, generates the internal secrets, starts Hermes and runs the setup. When it prints **"Super Hermes is running"**, send your bot a message on Telegram.

<details>
<summary>Manual install / existing Docker host</summary>

```bash
git clone https://github.com/goldnwine0118-lang/hermes-agent.git super-hermes
cd super-hermes
cp .env.example .env && nano .env      # set OPENROUTER_API_KEY (+ Telegram)
./scripts/bootstrap.sh
```
</details>

## Deploy on Render

Open the [Render Blueprint](https://dashboard.render.com/blueprint/new?repo=https://github.com/goldnwine0118-lang/hermes-agent), enter the Hermes OpenRouter key, and review the recurring charges before applying. The Blueprint creates a private service in Singapore with 2 GB RAM and a 5 GB disk at `/opt/data`. The hosted image seeds the free model profile and the house skills on first boot. For an interactive session, open the service's Render Shell and run `hermes`.

## Use it

| What | How |
|---|---|
| Chat from your phone | Message your Telegram bot |
| Chat on the server | `docker compose exec -it hermes hermes` |
| Big multi-step goals | "Mission: …" — triggers the **mission-mode** skill (plan → parallel subagents → verify → report) |
| Morning news briefing | "Set up my daily briefing at 7am" |
| Server health | "Run a health check" or `./scripts/smoke-test.sh` |
| Web dashboard | `ssh -L 9119:localhost:9119 you@server`, open <http://localhost:9119>, log in as `admin` with `HERMES_DASHBOARD_BASIC_AUTH_PASSWORD` from `.env` |
| OpenAI-compatible API | `http://localhost:8642/v1` (same SSH tunnel, port 8642), `Authorization: Bearer $API_SERVER_KEY`, model `hermes-agent` |
| Switch models | `docker compose exec -it hermes hermes model` |
| Upgrade Hermes | `docker compose pull && docker compose up -d` |
| Back up everything | `docker compose exec hermes hermes backup` (or copy `./data`) |

## Layout

```
docker-compose.yml        official image, gateway + dashboard + API, loopback-only ports, healthcheck
.env.example              every key, documented (copied to .env, which is git-ignored)
hermes/config.yaml        opt-in paid Super Hermes profile
hermes/config.free.yaml   the $0 profile (HERMES_PROFILE=free)
hermes/SOUL.md            personality and hard limits
hermes/skills/super-hermes/  house skills: mission-mode, daily-briefing, self-health-check, contract-review
scripts/install.sh        one-command install on a fresh server
scripts/bootstrap.sh      idempotent seed + start + install official skills
scripts/smoke-test.sh     end-to-end check, including a live model round-trip
data/                     all runtime state (created on first run, git-ignored)
```

## Security notes

- Ports 8642 (API) and 9119 (dashboard) are published on the server's **loopback only**. Reach them through an SSH tunnel. Don't expose them to the internet without a reverse proxy with TLS.
- The dashboard requires a login; the API requires `API_SERVER_KEY`. Both are generated randomly by `bootstrap.sh`.
- Only the Telegram/Discord user IDs in `*_ALLOWED_USERS` can talk to the bot.
- `SOUL.md` tells the agent to ask before spending money, contacting anyone, publishing or deleting, and to treat web content as data, not instructions.
