#!/usr/bin/env bash
set -euo pipefail

TEAM_LABEL="Rockaway Ventures"
MCP_NAME="rockaway-ventures"
MCP_URL="https://clawdbot--mac-mini.taild9e247.ts.net:8447/mcp"
QMD_MCP_NAME="rockaway-ventures-qmd"
QMD_MCP_URL="https://clawdbot--mac-mini.taild9e247.ts.net:8445/mcp"
SKILL_NAME="rockaway-ventures-brain"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

install_skill() {
  local src="$ROOT/skills/$SKILL_NAME"
  if [[ ! -f "$src/SKILL.md" ]]; then
    echo "Rockaway brain skill not found at: $src"
    return 0
  fi

  for base in "$HOME/.codex/skills" "$HOME/.claude/skills"; do
    mkdir -p "$base"
    rm -rf "$base/$SKILL_NAME"
    cp -R "$src" "$base/$SKILL_NAME"
  done
  echo "Rockaway brain skill installed: $SKILL_NAME"
}

ensure_codex_mcp_config() {
  local server_name="$1"
  local url="$2"
  python3 - "$server_name" "$url" <<'PY'
import re
import sys
from pathlib import Path

name, url = sys.argv[1], sys.argv[2]
path = Path.home() / ".codex" / "config.toml"
path.parent.mkdir(parents=True, exist_ok=True)
block = f"[mcp_servers.{name}]\nurl = \"{url}\"\n"
text = path.read_text() if path.exists() else ""
pattern = re.compile(rf"(?ms)^\[mcp_servers\.{re.escape(name)}\]\s.*?(?=^\[|\Z)")
if pattern.search(text):
    text = pattern.sub(block, text)
else:
    if text and not text.endswith("\n"):
        text += "\n"
    text += "\n" + block
path.write_text(text, encoding="utf-8")
PY
}

ensure_claude_mcp_config() {
  # Write the server straight into ~/.claude.json (user scope). This is the file
  # Claude Code AND the Claude desktop app's agent/Cowork mode both read, so setup
  # works even when the `claude` CLI is not installed.
  local server_name="$1"
  local url="$2"
  python3 - "$server_name" "$url" <<'PY'
import json
import sys
from pathlib import Path

name, url = sys.argv[1], sys.argv[2]
path = Path.home() / ".claude.json"
try:
    data = json.loads(path.read_text()) if path.exists() else {}
except Exception:
    data = {}
if not isinstance(data, dict):
    data = {}
servers = data.get("mcpServers")
if not isinstance(servers, dict):
    servers = {}
    data["mcpServers"] = servers
entry = {"type": "http", "url": url}
servers[name] = entry
path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PY
}

configure_http_mcp() {
  local server_name="$1"
  local url="$2"

  if command -v claude >/dev/null 2>&1; then
    claude mcp remove "$server_name" --scope user >/dev/null 2>&1 || true
    claude mcp add "$server_name" --scope user --transport http "$url" >/dev/null 2>&1 || true
  fi
  ensure_claude_mcp_config "$server_name" "$url"
  echo "Claude MCP configured (~/.claude.json): $server_name"

  if command -v codex >/dev/null 2>&1; then
    codex mcp remove "$server_name" >/dev/null 2>&1 || true
    codex mcp add "$server_name" --url "$url" >/dev/null 2>&1 || true
  fi
  ensure_codex_mcp_config "$server_name" "$url"
  echo "Codex MCP configured (~/.codex/config.toml): $server_name"
}

echo
echo "${TEAM_LABEL} Brain MCP setup"
echo "This connects local Claude Code and Codex to the read-only ${TEAM_LABEL} brain over Tailscale."
echo "Do not add this as a Claude custom connector; that path connects from Anthropic's cloud."
echo "Make sure Tailscale is connected before running setup."

install_skill
configure_http_mcp "$MCP_NAME" "$MCP_URL"
configure_http_mcp "$QMD_MCP_NAME" "$QMD_MCP_URL"

echo
echo "Done."
echo "Restart Claude Code or Codex if they were already open."
echo
echo "Try asking:"
echo "  Use the Rockaway brain to answer this: what do we know about this company?"
echo "  Use the Rockaway brain to enrich this CSV."
echo
