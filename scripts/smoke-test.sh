#!/usr/bin/env bash
# End-to-end check of a running Super Hermes deployment.
# Exits non-zero on the first hard failure.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

pass() { printf '\033[0;32m✓\033[0m %s\n' "$*"; }
fail() { printf '\033[0;31m✗\033[0m %s\n' "$*"; exit 1; }
note() { printf '\033[0;33m•\033[0m %s\n' "$*"; }

envval() { grep -E "^$1=" .env 2>/dev/null | head -1 | cut -d= -f2-; }
PORT="${HERMES_API_PORT:-8642}"
KEY="$(envval API_SERVER_KEY)"

docker compose ps --status running --services 2>/dev/null | grep -qx hermes \
  && pass "container running" || fail "container is not running (docker compose up -d)"

curl -fsS "http://127.0.0.1:${PORT}/health" >/dev/null \
  && pass "API server /health on :${PORT}" || fail "API server not answering on :${PORT}"

code="$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/v1/models")"
[ "$code" = "401" ] && pass "API rejects requests without the key" || note "unauthenticated /v1/models returned HTTP $code"

docker compose exec -T hermes hermes config get model.default 2>/dev/null | tail -1 | sed 's/^/  model: /'
docker compose exec -T hermes hermes mcp list 2>/dev/null | grep -Eo '(context7|deepwiki|microsoft-learn|aws-knowledge)' | sort -u | tr '\n' ' ' | sed 's/^/  mcp: /'; echo
docker compose exec -T hermes hermes skills list 2>/dev/null | grep -Eo '(self-health-check|daily-briefing|mission-mode|contract-review|duckduckgo-search|rss-feeds|llm-wiki|dynamic-workflow)' | sort -u | tr '\n' ' ' | sed 's/^/  skills: /'; echo

if [ -z "$(envval OPENROUTER_API_KEY)" ]; then
  note "OPENROUTER_API_KEY is empty — skipping the live model test"
  exit 0
fi

reply="$(curl -fsS "http://127.0.0.1:${PORT}/v1/chat/completions" \
  -H "Authorization: Bearer ${KEY}" -H 'Content-Type: application/json' \
  -d '{"model":"hermes-agent","messages":[{"role":"user","content":"Reply with exactly: SUPER HERMES ONLINE"}]}' \
  --max-time 180)" || fail "chat completion request failed"
echo "$reply" | grep -q "SUPER HERMES ONLINE" \
  && pass "live model answered through the agent" \
  || fail "unexpected reply: $(echo "$reply" | head -c 300)"
