#!/usr/bin/env bash
# End-to-end check of a running Super Hermes deployment.
# Exits non-zero on the first hard failure.
set -euo pipefail
cd "$(dirname "$0")/.."

pass() { printf '\033[0;32m✓\033[0m %s\n' "$*"; }
fail() { printf '\033[0;31m✗\033[0m %s\n' "$*" >&2; exit 1; }
note() { printf '\033[0;33m•\033[0m %s\n' "$*"; }

# Read the first matching .env value without a grep/head pipeline (which can
# trip pipefail when grep receives SIGPIPE). Values are not shell-evaluated.
envval() {
  [ -f .env ] || return 0
  awk -F= -v key="$1" '$1 == key { sub(/^[^=]*=/, ""); print; exit }' .env
}

PORT="${HERMES_API_PORT:-$(envval HERMES_API_PORT)}"
PORT="${PORT:-8642}"
KEY="$(envval API_SERVER_KEY)"
OPENROUTER_KEY="$(envval OPENROUTER_API_KEY)"

if docker compose ps --status running --services 2>/dev/null | grep -qx hermes; then
  pass "container running"
else
  fail "container is not running (docker compose up -d)"
fi

curl -fsS "http://127.0.0.1:${PORT}/health" >/dev/null \
  && pass "API server /health on :${PORT}" \
  || fail "API server not answering on :${PORT}"

# API access control is a deployment security invariant, not an optional note.
code="$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/v1/models")" \
  || fail "could not reach /v1/models"
case "$code" in
  401|403) pass "API rejects requests without the key" ;;
  *) fail "unauthenticated /v1/models returned HTTP $code (expected 401 or 403)" ;;
esac

[ -n "$KEY" ] || fail "API_SERVER_KEY is empty in .env"
curl --max-time 10 -fsS -H "Authorization: Bearer ${KEY}" \
  "http://127.0.0.1:${PORT}/v1/models" >/dev/null \
  || fail "configured API key could not list models"
pass "configured API key can list models"

model="$(docker compose exec -T hermes hermes config get model.default 2>/dev/null | tail -1)" \
  || fail "could not read the configured model"
[ -n "$model" ] || fail "configured model is empty"
printf '  model: %s\n' "$model"

mcp_output="$(docker compose exec -T hermes hermes mcp list 2>/dev/null)" \
  || fail "could not list MCP servers"
mcp="$(printf '%s\n' "$mcp_output" | grep -Eo '(context7|deepwiki|microsoft-learn|aws-knowledge)' | sort -u | tr '\n' ' ' || true)"
printf '  mcp: %s\n' "${mcp:-none detected}"

skills_output="$(docker compose exec -T hermes hermes skills list 2>/dev/null)" \
  || fail "could not list skills"
skills="$(printf '%s\n' "$skills_output" | grep -Eo '(self-health-check|daily-briefing|mission-mode|contract-review|duckduckgo-search|rss-feeds|llm-wiki|dynamic-workflow)' | sort -u | tr '\n' ' ' || true)"
printf '  skills: %s\n' "${skills:-none detected}"
for required_skill in self-health-check daily-briefing mission-mode contract-review; do
  grep -Fq "$required_skill" <<<"$skills_output" \
    || fail "required Super Hermes skill '$required_skill' is not visible to Hermes"
done
pass "all four Super Hermes skills are visible"

if [ -z "$OPENROUTER_KEY" ]; then
  note "OPENROUTER_API_KEY is empty — skipping the live model test"
  exit 0
fi

reply="$(curl -fsS "http://127.0.0.1:${PORT}/v1/chat/completions" \
  -H "Authorization: Bearer ${KEY}" -H 'Content-Type: application/json' \
  -d '{"model":"hermes-agent","messages":[{"role":"user","content":"Reply with exactly: SUPER HERMES ONLINE"}]}' \
  --max-time 180)" || fail "authenticated chat completion request failed"
echo "$reply" | grep -q "SUPER HERMES ONLINE" \
  && pass "live model answered through the agent" \
  || fail "unexpected reply: $(echo "$reply" | head -c 300)"
