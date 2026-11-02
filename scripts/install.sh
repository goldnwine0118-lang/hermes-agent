#!/usr/bin/env bash
# One-command Super Hermes install for a fresh Linux server (Ubuntu/Debian).
#
#   curl -fsSL https://raw.githubusercontent.com/goldnwine0118-lang/hermes-agent/main/scripts/install.sh | bash
#
# Optional environment overrides:
#   INSTALL_DIR (default ~/super-hermes)   REPO_URL   BRANCH (default main)
#   HERMES_PROFILE (super | free)
#   OPENROUTER_API_KEY  TELEGRAM_BOT_TOKEN  TELEGRAM_ALLOWED_USERS  — skip the prompts
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/goldnwine0118-lang/hermes-agent.git}"
BRANCH="${BRANCH:-main}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/super-hermes}"

SUDO=""
[ "$(id -u)" = "0" ] || SUDO="sudo"

echo "☤ Installing Super Hermes into $INSTALL_DIR"

# ── Docker ──────────────────────────────────────────────────────────────────
if ! command -v docker >/dev/null 2>&1; then
  echo "→ Installing Docker (official convenience script)…"
  curl -fsSL https://get.docker.com | $SUDO sh
fi
if [ -n "$SUDO" ] && ! docker info >/dev/null 2>&1; then
  $SUDO usermod -aG docker "$USER" || true
  echo "→ Added $USER to the docker group; using sudo for this run."
  DOCKER_SUDO="sudo -E"
fi
command -v git >/dev/null 2>&1 || { $SUDO apt-get update -qq && $SUDO apt-get install -y -qq git; }

# ── Code ────────────────────────────────────────────────────────────────────
if [ -d "$INSTALL_DIR/.git" ]; then
  git -C "$INSTALL_DIR" pull --ff-only
else
  git clone --depth 1 --branch "$BRANCH" "$REPO_URL" "$INSTALL_DIR"
fi
cd "$INSTALL_DIR"

# ── Keys (prompted only when a terminal is attached) ───────────────────────
ask() {
  local var="$1" prompt="$2" secret="${3:-}"
  if [ -n "${!var:-}" ] || [ ! -r /dev/tty ]; then return; fi
  if [ -f .env ] && grep -qE "^${var}=.+" .env; then return; fi
  local value
  if [ -n "$secret" ]; then read -rsp "$prompt" value </dev/tty; echo; else read -rp "$prompt" value </dev/tty; fi
  export "$var=$value"
}
if [ -z "${HERMES_PROFILE:-}" ] && [ -r /dev/tty ] && [ ! -f data/config.yaml ]; then
  echo "Choose a profile:"
  echo "  1) super — Claude Opus 5.5 + paid fallbacks (best results, needs OpenRouter credit)"
  echo "  2) free  — OpenRouter :free models (\$0, rate-limited, weaker on long tasks)"
  read -rp "Profile [1/2, default 1]: " choice </dev/tty
  case "$choice" in 2|free) HERMES_PROFILE=free ;; *) HERMES_PROFILE=super ;; esac
  export HERMES_PROFILE
fi
ask OPENROUTER_API_KEY     "OpenRouter API key (https://openrouter.ai/keys): " secret
ask TELEGRAM_BOT_TOKEN     "Telegram bot token from @BotFather (Enter to skip): " secret
if [ -n "${TELEGRAM_BOT_TOKEN:-}" ]; then
  ask TELEGRAM_ALLOWED_USERS "Your Telegram numeric user ID (from @userinfobot): "
  export TELEGRAM_HOME_CHANNEL="${TELEGRAM_HOME_CHANNEL:-${TELEGRAM_ALLOWED_USERS:-}}"
fi

${DOCKER_SUDO:-} ./scripts/bootstrap.sh
