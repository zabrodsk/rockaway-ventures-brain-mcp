$ErrorActionPreference = "Stop"

$TeamLabel = "Rockaway Ventures"
$McpName = "rockaway-ventures"
$McpUrl = "https://clawdbot--mac-mini.taild9e247.ts.net:8447/mcp"
$QmdMcpName = "rockaway-ventures-qmd"
$QmdMcpUrl = "https://clawdbot--mac-mini.taild9e247.ts.net:8445/mcp"
$SkillName = "rockaway-ventures-brain"
$SkillRawUrl = "https://raw.githubusercontent.com/zabrodsk/rockaway-ventures-brain-mcp/main/skills/rockaway-ventures-brain/SKILL.md"

if (Get-Variable PSNativeCommandUseErrorActionPreference -Scope Global -ErrorAction SilentlyContinue) {
  $global:PSNativeCommandUseErrorActionPreference = $false
}

function Invoke-NativeQuiet {
  param(
    [string]$Command,
    [string[]]$Arguments
  )

  $PreviousErrorActionPreference = $ErrorActionPreference
  $ErrorActionPreference = "SilentlyContinue"
  try {
    & $Command @Arguments *> $null
  } catch {
  } finally {
    $ErrorActionPreference = $PreviousErrorActionPreference
  }
}

function Set-CodexMcpConfigNoAuth {
  param(
    [string]$ServerName,
    [string]$Url
  )

  $CodexDir = Join-Path $HOME ".codex"
  $ConfigPath = Join-Path $CodexDir "config.toml"
  New-Item -ItemType Directory -Force -Path $CodexDir | Out-Null

  $Block = "[mcp_servers.$ServerName]`nurl = `"$Url`"`n"
  if (Test-Path $ConfigPath) {
    $Content = Get-Content -Raw -Path $ConfigPath
    $Pattern = "(?ms)^\[mcp_servers\." + [regex]::Escape($ServerName) + "\]\s.*?(?=^\[|\z)"
    if ([regex]::IsMatch($Content, $Pattern)) {
      $Content = [regex]::Replace($Content, $Pattern, $Block)
    } else {
      if ($Content.Length -gt 0 -and -not $Content.EndsWith("`n")) {
        $Content += "`n"
      }
      $Content += "`n" + $Block
    }
  } else {
    $Content = $Block
  }

  [System.IO.File]::WriteAllText($ConfigPath, $Content, [System.Text.UTF8Encoding]::new($false))
  Write-Host "Codex config ensured: $ConfigPath"
}

function Set-ClaudeMcpConfig {
  param(
    [string]$ServerName,
    [string]$Url,
    [string]$Token
  )

  # Write straight into ~/.claude.json (user scope) — the file Claude Code and the
  # Claude desktop app's agent/Cowork mode both read — so setup works without the
  # `claude` CLI. Works on Windows PowerShell 5.1 and PowerShell 7+.
  $ConfigPath = Join-Path $HOME ".claude.json"
  $Data = $null
  if (Test-Path $ConfigPath) {
    try { $Data = Get-Content -Raw -Path $ConfigPath | ConvertFrom-Json } catch { $Data = $null }
  }
  if ($null -eq $Data) { $Data = [pscustomobject]@{} }
  if (-not ($Data.PSObject.Properties.Name -contains 'mcpServers') -or $null -eq $Data.mcpServers) {
    $Data | Add-Member -NotePropertyName 'mcpServers' -NotePropertyValue ([pscustomobject]@{}) -Force
  }
  $Entry = [ordered]@{ type = 'http'; url = $Url }
  if (-not [string]::IsNullOrWhiteSpace($Token)) {
    $Entry['headers'] = [ordered]@{ Authorization = "Bearer $Token" }
  }
  $Data.mcpServers | Add-Member -NotePropertyName $ServerName -NotePropertyValue ([pscustomobject]$Entry) -Force
  $Json = $Data | ConvertTo-Json -Depth 20
  [System.IO.File]::WriteAllText($ConfigPath, $Json, [System.Text.UTF8Encoding]::new($false))
  Write-Host "Claude config ensured (~/.claude.json): $ServerName"
}

function Install-RockawayBrainSkill {
  $Source = $null
  $TempRoot = $null

  if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) {
    $Candidate = Join-Path $PSScriptRoot "skills\$SkillName"
    if (Test-Path (Join-Path $Candidate "SKILL.md")) {
      $Source = $Candidate
    }
  }

  if (-not $Source) {
    $TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("rockaway-brain-skill-" + [guid]::NewGuid().ToString("N"))
    $Source = Join-Path $TempRoot $SkillName
    New-Item -ItemType Directory -Force -Path $Source | Out-Null
    Invoke-WebRequest -Uri $SkillRawUrl -UseBasicParsing -OutFile (Join-Path $Source "SKILL.md")
  }

  try {
    foreach ($Base in @((Join-Path $HOME ".codex\skills"), (Join-Path $HOME ".claude\skills"))) {
      New-Item -ItemType Directory -Force -Path $Base | Out-Null
      $Dest = Join-Path $Base $SkillName
      if (Test-Path $Dest) {
        Remove-Item -Recurse -Force $Dest
      }
      Copy-Item -Recurse -Path $Source -Destination $Dest
    }
  } finally {
    if ($TempRoot -and (Test-Path $TempRoot)) {
      Remove-Item -Recurse -Force $TempRoot
    }
  }

  Write-Host "Rockaway brain skill installed: $SkillName"
}

Write-Host ""
Write-Host "$TeamLabel Brain MCP setup"
Write-Host "This connects local Claude Code and Codex to the read-only $TeamLabel brain over Tailscale."
Write-Host "Do not add this as a Claude custom connector; that path connects from Anthropic's cloud."
Write-Host "Make sure Tailscale is connected before running setup."

Install-RockawayBrainSkill

$Claude = Get-Command claude -ErrorAction SilentlyContinue
if ($Claude) {
  Invoke-NativeQuiet "claude" @("mcp", "remove", $McpName, "--scope", "user")
  Invoke-NativeQuiet "claude" @("mcp", "add", $McpName, "--scope", "user", "--transport", "http", $McpUrl)
  Invoke-NativeQuiet "claude" @("mcp", "remove", $QmdMcpName, "--scope", "user")
  Invoke-NativeQuiet "claude" @("mcp", "add", $QmdMcpName, "--scope", "user", "--transport", "http", $QmdMcpUrl)
}
Set-ClaudeMcpConfig $McpName $McpUrl $null
Set-ClaudeMcpConfig $QmdMcpName $QmdMcpUrl

$Codex = Get-Command codex -ErrorAction SilentlyContinue
if ($Codex) {
  Invoke-NativeQuiet "codex" @("mcp", "remove", $McpName)
  & codex mcp add $McpName --url $McpUrl
  Write-Host "Codex MCP configured: $McpName"
  Invoke-NativeQuiet "codex" @("mcp", "remove", $QmdMcpName)
  & codex mcp add $QmdMcpName --url $QmdMcpUrl
  Write-Host "Codex QMD MCP configured: $QmdMcpName"
} else {
  Write-Host "Codex CLI not found; writing Codex config directly."
}

Set-CodexMcpConfigNoAuth $McpName $McpUrl
Set-CodexMcpConfigNoAuth $QmdMcpName $QmdMcpUrl

Write-Host ""
Write-Host "Done."
Write-Host "Restart Claude Code or Codex if they were already open."
Write-Host ""
Write-Host "Try asking:"
Write-Host "  Use the Rockaway brain to answer this: what do we know about this company?"
Write-Host "  Use the Rockaway brain to enrich this CSV."
Write-Host ""
