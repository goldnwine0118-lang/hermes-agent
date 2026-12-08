#!/usr/bin/env bash
# Super Hermes bootstrap — idempotent. Safe to re-run at any time.
#   1. creates .env from .env.example and generates the local secrets
#   2. seeds ./data with the curated config, SOUL.md and house skills
#      (never overwrites files you or Hermes already changed)
#   3. starts the container and installs the extra official skills
#
# HERMES_PROFILE=free   seed the $0-model profile (hermes/config.free.yaml)
#                       instead of the paid one; only used on first seed.
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"

say()  { printf '\033[0;36m→\033[0m %s\n' "$*"; }
ok()   { printf '\033[0;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33m!\033[0m %s\n' "$*"; }

command -v docker >/dev/null || { echo "Docker is required: https://docs.docker.com/engine/install/" >&2; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "Docker Compose v2 is required (docker compose ...)." >&2; exit 1; }

rand() { head -c 48 /dev/urandom | od -An -tx1 | tr -d ' \n' | head -c "$1"; }

# set_env KEY VALUE — set KEY in .env only if it is currently empty
set_env() {
  local key="$1" value="$2"
  if grep -qE "^${key}=.+" .env; then return; fi
  if grep -qE "^${key}=" .env; then
    local tmp; tmp="$(mktemp)"
    awk -v k="$key" -v v="$value" 'BEGIN{FS=OFS="="} $1==k{$0=k"="v} {print}' .env >"$tmp" && cat "$tmp" >.env && rm -f "$tmp"
  else
    printf '%s=%s\n' "$key" "$value" >>.env
  fi
}

# ── 1. secrets ──────────────────────────────────────────────────────────────
if [ ! -f .env ]; then
  install -m 600 .env.example .env
  ok "Created .env"
fi
chmod 600 .env
# Values passed in the environment (e.g. by install.sh) fill empty slots.
for key in OPENROUTER_API_KEY TELEGRAM_BOT_TOKEN TELEGRAM_ALLOWED_USERS TELEGRAM_HOME_CHANNEL; do
  if [ -n "${!key:-}" ]; then set_env "$key" "${!key}"; fi
done
set_env API_SERVER_KEY "$(rand 64)"
set_env HERMES_DASHBOARD_BASIC_AUTH_PASSWORD "$(rand 24)"
set_env HERMES_DASHBOARD_BASIC_AUTH_SECRET "$(rand 64)"
ok "Secrets ready in .env"

# Run the container as the user who owns this checkout so ./data stays editable.
if [ "$(id -u)" != "0" ]; then
  export HERMES_UID="${HERMES_UID:-$(id -u)}" HERMES_GID="${HERMES_GID:-$(id -g)}"
fi

# ── 2. data volume ──────────────────────────────────────────────────────────
mkdir -p data/skills
case "${HERMES_PROFILE:-super}" in
  free)  PROFILE_FILE=hermes/config.free.yaml ;;
  super) PROFILE_FILE=hermes/config.yaml ;;
  *) echo "Unknown HERMES_PROFILE '${HERMES_PROFILE}' (use: super or free)" >&2; exit 2 ;;
esac
if [ -f data/config.yaml ]; then
  [ -z "${HERMES_PROFILE:-}" ] || warn "data/config.yaml already exists — HERMES_PROFILE ignored. To switch: cp $PROFILE_FILE data/config.yaml && docker compose restart"
else
  cp "$PROFILE_FILE" data/config.yaml
  ok "Seeded data/config.yaml from $PROFILE_FILE"
fi
if [ ! -f data/SOUL.md ] || [ ! -s data/SOUL.md ]; then cp hermes/SOUL.md data/SOUL.md; ok "Seeded data/SOUL.md"; fi
# House skills are ours: refresh them on every run.
rm -rf data/skills/super-hermes
cp -R hermes/skills/super-hermes data/skills/super-hermes
ok "Installed Super Hermes house skills"

# ── 3. start ────────────────────────────────────────────────────────────────
say "Pulling and starting Hermes (first pull is ~1 GB)…"
if ! docker compose pull --quiet; then
  # Docker Hub rate limits are common on shared IPs; a cached image is fine.
  if docker image inspect "${HERMES_IMAGE:-nousresearch/hermes-agent:stable}" >/dev/null 2>&1; then
    warn "Pull failed — using the image already on this machine"
  else
    echo "Could not pull the Hermes image. Retry in a few minutes, or run: docker login" >&2
    exit 1
  fi
fi
docker compose up -d

say "Waiting for the gateway to come up…"
for _ in $(seq 1 60); do
  if docker compose exec -T hermes curl --max-time 3 -fsS http://127.0.0.1:8642/health >/dev/null 2>&1; then break; fi
  sleep 3
done
if docker compose exec -T hermes curl --max-time 3 -fsS http://127.0.0.1:8642/health >/dev/null 2>&1; then
  ok "Gateway is healthy"
else
  echo "Gateway failed its health check. Inspect: docker compose logs hermes" >&2
  exit 1
fi

# Official optional skills that need no extra API keys.
for skill in research/duckduckgo-search research/rss-feeds \
             autonomous-ai-agents/dynamic-workflow; do
  if docker compose exec -T hermes hermes skills install "official/$skill" --yes </dev/null >/dev/null 2>&1; then
    ok "Skill official/$skill"
  else
    warn "Could not install official/$skill (retry later: docker compose exec hermes hermes skills install official/$skill)"
  fi
done

echo
if grep -qE '^OPENROUTER_API_KEY=.+' .env; then
  ok "Super Hermes is running."
else
  warn "Add OPENROUTER_API_KEY to $ROOT/.env, then: docker compose up -d"
fi
cat <<EOF

  Chat in the terminal:  docker compose exec -it hermes hermes
  Health report:         ./scripts/smoke-test.sh
  Dashboard (via SSH):   ssh -L 9119:localhost:9119 <server>  →  http://localhost:9119
                         user: admin   password: see HERMES_DASHBOARD_BASIC_AUTH_PASSWORD in .env
EOF
