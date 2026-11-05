#!/usr/bin/env bash
# Menjalankan server MCP proyek ini dengan versi yang dikunci.
# Dipanggil dari .mcp.json: bash .claude/mcp/run.sh <nama-server>
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

case "${1:-}" in
  playwright)
    args=(--headless --isolated --no-sandbox --output-dir "$root/.playwright-mcp")
    # Di sesi cloud Claude Code, Chromium sudah terpasang di /opt/pw-browsers.
    for chrome in /opt/pw-browsers/chromium-*/chrome-linux64/chrome; do
      if [ -x "$chrome" ]; then
        args+=(--executable-path "$chrome")
        break
      fi
    done
    exec npx -y @playwright/mcp@0.0.83 "${args[@]}"
    ;;
  memory)
    # Ingatan disimpan di folder proyek (tidak ikut git, lihat .gitignore).
    mkdir -p "$root/.memori"
    MEMORY_FILE_PATH="$root/.memori/memory.jsonl" exec npx -y @modelcontextprotocol/server-memory@2.0.0
    ;;
  sequential-thinking)
    exec npx -y @modelcontextprotocol/server-sequential-thinking@2.0.0
    ;;
  time)
    exec uvx mcp-server-time==2026.10.19 --local-timezone "${MCP_TIMEZONE:-Asia/Jakarta}"
    ;;
  duckdb)
    exec uvx mcp-server-motherduck==1.1.0 --db-path :memory: --read-write
    ;;
  *)
    echo "Pemakaian: $0 {playwright|memory|sequential-thinking|time|duckdb}" >&2
    exit 2
    ;;
esac
