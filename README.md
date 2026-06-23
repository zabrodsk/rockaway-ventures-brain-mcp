# Rockaway Ventures Brain MCP

This connects Claude Code or Codex to the read-only Rockaway Ventures brain.

After setup, you can chat naturally and ask questions like:

```text
Use the Rockaway brain to answer this: what do we know about this company?
Use the Rockaway brain to find recent notes about this founder.
Use the Rockaway brain to find open threads around this deal.
Use the Rockaway brain to enrich this CSV.
```

This repository connects the Rockaway Ventures brain and installs a small Rockaway brain skill so Claude Code or Codex knows how to ask it questions.

## What You Install

This one setup gives you both pieces:

```text
1. The read-only Rockaway Ventures brain connection.
2. The Rockaway Ventures brain skill.
3. A separate read-only QMD search connection for fast semantic recall.
```

After setup, the skill command is:

```text
$rockaway-ventures-brain
```

Use that command at the start of your message when you want Claude Code or Codex to use the Rockaway Ventures brain.

## Install On Windows

Open PowerShell and paste:

```powershell
irm https://raw.githubusercontent.com/zabrodsk/rockaway-ventures-brain-mcp/main/setup.ps1 | iex
```

The setup asks for your bearer token. The token is hidden while you type.

After setup finishes, restart Claude Code or Codex if it was already open.

## Install On Mac Or Linux

Open Terminal and paste:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/zabrodsk/rockaway-ventures-brain-mcp/main/bootstrap.sh)"
```

The setup asks for your bearer token. The token is hidden while you type.

After setup finishes, restart Claude Code or Codex if it was already open.

## What Gets Connected

```text
MCP name: rockaway-ventures
MCP URL:  http://clawdbot--mac-mini.taild9e247.ts.net:8789/rockaway-ventures/mcp
Access:   read-only

QMD MCP name: rockaway-ventures-qmd
QMD MCP URL:  https://clawdbot--mac-mini.taild9e247.ts.net:8445/mcp
QMD collection: rockaway-ventures
```

The brain and QMD connections are read-only. QMD search runs as a separate Mac mini QMD MCP; no local QMD install is needed. Existing GBrain MCP remains canonical for page expansion, links, backlinks, and stats.

The setup writes the Codex (`~/.codex/config.toml`) and Claude (`~/.claude.json`, user scope) config files directly, so it works whether or not the `codex` / `claude` CLIs are installed — including the Claude desktop app's agent / Cowork mode. The classic Claude desktop *chat* MCP panel (`claude_desktop_config.json`) is separate and not configured by this installer.

## How To Use It

After setup, use this skill command:

```text
$rockaway-ventures-brain
```

The easiest pattern is:

```text
$rockaway-ventures-brain Use the Rockaway brain to answer this: ...
```

Examples:

```text
$rockaway-ventures-brain Use the Rockaway brain to answer this: what do we know about Acme?
$rockaway-ventures-brain Use the Rockaway brain to find what we know about Jane Example.
$rockaway-ventures-brain Use the Rockaway brain to find notes related to the Series A process.
```

For CSV or spreadsheet lookup, tell Codex or Claude:

```text
$rockaway-ventures-brain Use the Rockaway brain to enrich this CSV.
```

Useful output columns are `row`, `match`, `confidence`, `summary`, `next step`, and `sources`.

To verify from a terminal:

```powershell
codex mcp list
```

You should see `rockaway-ventures` and `rockaway-ventures-qmd`.

## Need A Token?

Ask the Rockaway brain admin for a Rockaway Ventures bearer token. You also need to be on the Rockaway Tailscale network so `clawdbot--mac-mini.taild9e247.ts.net` is reachable.

## Troubleshooting

If `codex mcp list` or Claude Code shows `rockaway-ventures` failing to start (HTTP
404 or a connection error), the brain connection on the host is down — this is not a
problem with your install. The `rockaway-ventures-qmd` search connection runs
separately and is usually unaffected, so semantic search keeps working. Ask the
Rockaway brain admin to confirm the host brain services are running, then fully quit
and reopen Codex or Claude Code.

The `linear` MCP is independent of this toolkit. If it reports "not logged in,"
run `codex mcp login linear`.

## Setup Guide

Open or download the guide:

[Rockaway Ventures Brain MCP Guide.pdf](docs/Rockaway%20Ventures%20Brain%20MCP%20Guide.pdf)
