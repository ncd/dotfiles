#Requires -Version 5.1
<#
.SYNOPSIS
  Dotfiles installer for native Windows (PowerShell + winget).
.EXAMPLE
  .\install.ps1                         # all default modules
  .\install.ps1 -Modules claude,vscode  # selected modules
  .\install.ps1 -DryRun
  .\install.ps1 -Modules wsl            # install WSL Ubuntu, then run install.sh inside it
.NOTES
  One-liner on a fresh machine (PowerShell):
    irm https://raw.githubusercontent.com/ncd/dotfiles/master/install.ps1 | iex
#>
[CmdletBinding()]
param(
  [string[]]$Modules = @('packages', 'shell', 'git', 'runtimes', 'secrets', 'remote', 'vscode', 'claude', 'orca'),
  [switch]$DryRun,
  [string]$Repo = 'https://github.com/ncd/dotfiles.git'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# ---------- bootstrap (when run via irm | iex there is no checkout yet) ----------
$Dotfiles = if ($PSScriptRoot -and (Test-Path "$PSScriptRoot\lib")) { $PSScriptRoot } else { Join-Path $HOME '.dotfiles' }
if (-not (Test-Path "$Dotfiles\lib")) {
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
  }
  git clone $Repo $Dotfiles
  & "$Dotfiles\install.ps1" @PSBoundParameters
  return
}

$Backup = Join-Path $HOME ".dotfiles-backup\$(Get-Date -Format yyyyMMdd-HHmmss)"
$ConfigHome = Join-Path $HOME '.config'

function Info($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host " ✓ $m" -ForegroundColor Green }
function Warn($m) { Write-Host " ! $m" -ForegroundColor Yellow }
function Has($c)  { [bool](Get-Command $c -ErrorAction SilentlyContinue) }
function Invoke-Step([scriptblock]$Block, [string]$Desc) {
  if ($DryRun) { Write-Host "   [dry-run] $Desc" } else { & $Block }
}
function Update-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
              [Environment]::GetEnvironmentVariable('Path', 'User') + ";$HOME\.local\bin"
}
function Read-List($file) {
  Get-Content $file | ForEach-Object { ($_ -replace '#.*', '').Trim() } | Where-Object { $_ }
}

# Symlink if allowed (Developer Mode / admin), otherwise copy.
function Link-File($Src, $Dst) {
  $item = Get-Item $Dst -ErrorAction SilentlyContinue
  if ($item -and $item.LinkType -eq 'SymbolicLink' -and $item.Target -eq $Src) { return }
  Invoke-Step {
    New-Item -ItemType Directory -Force -Path (Split-Path $Dst) | Out-Null
    if ($item) {
      $rel = $Dst.Substring($HOME.Length).TrimStart('\')
      $bk = Join-Path $Backup $rel
      New-Item -ItemType Directory -Force -Path (Split-Path $bk) | Out-Null
      Move-Item $Dst $bk -Force
      Warn "backed up $Dst"
    }
    try { New-Item -ItemType SymbolicLink -Path $Dst -Target $Src -ErrorAction Stop | Out-Null; Ok "linked $Dst" }
    catch { Copy-Item $Src $Dst -Recurse -Force; Ok "copied $Dst (enable Developer Mode for symlinks)" }
  } "link $Src -> $Dst"
}

# ---------- modules ----------
function Install-Packages {
  if (-not (Has winget)) { throw 'winget not found. Install "App Installer" from the Microsoft Store.' }
  foreach ($id in Read-List "$Dotfiles\windows\winget.txt") {
    $listed = winget list --id $id -e --accept-source-agreements 2>$null | Select-String -SimpleMatch $id
    if ($listed) { continue }
    Invoke-Step { winget install --id $id -e --silent --accept-package-agreements --accept-source-agreements | Out-Null; Ok $id } "winget install $id"
  }
  Update-Path
  foreach ($mod in 'PSFzf') {
    if (-not (Get-Module -ListAvailable $mod)) {
      Invoke-Step { Install-Module $mod -Scope CurrentUser -Force -AllowClobber } "Install-Module $mod"
    }
  }
}

function Install-Shell {
  Link-File "$Dotfiles\home\.config\starship.toml" "$ConfigHome\starship.toml"
  # Dot-source the repo profile from both Windows PowerShell 5.1 and PowerShell 7.
  $docs = [Environment]::GetFolderPath('MyDocuments')
  $line = ". `"$Dotfiles\windows\profile.ps1`""
  foreach ($p in "$docs\PowerShell\Microsoft.PowerShell_profile.ps1", "$docs\WindowsPowerShell\Microsoft.PowerShell_profile.ps1") {
    if ((Test-Path $p) -and (Select-String -Path $p -SimpleMatch $line -Quiet)) { continue }
    Invoke-Step { New-Item -ItemType Directory -Force (Split-Path $p) | Out-Null; Add-Content $p "`n$line"; Ok "profile $p" } "add to $p"
  }
}

function Install-Git {
  Link-File "$Dotfiles\home\.config\git\config" "$ConfigHome\git\config"
  Link-File "$Dotfiles\home\.config\git\ignore" "$ConfigHome\git\ignore"
  Invoke-Step {
    git config --global core.autocrlf true
    if (Has delta) { git config --global core.pager delta; git config --global interactive.diffFilter 'delta --color-only' }
    if (-not (git config --global user.email)) {
      $n = Read-Host 'git user.name'; $e = Read-Host 'git user.email'
      if ($n) { git config --global user.name $n }; if ($e) { git config --global user.email $e }
    }
  } 'git identity + autocrlf'
}

function Install-Runtimes {
  Link-File "$Dotfiles\home\.config\mise\config.toml" "$ConfigHome\mise\conf.d\dotfiles.toml"
  if (Has mise) { Invoke-Step { mise install -y; mise exec -- corepack enable 2>$null } 'mise install' }
  else { Warn 'mise not found (run -Modules packages first)' }
}

function Install-VSCode {
  $user = Join-Path $env:APPDATA 'Code\User'
  Link-File "$Dotfiles\vscode\settings.json"    "$user\settings.json"
  Link-File "$Dotfiles\vscode\keybindings.json" "$user\keybindings.json"
  if (-not (Has code)) { Warn 'code CLI not on PATH; reopen terminal and rerun -Modules vscode'; return }
  $installed = (code --list-extensions) | ForEach-Object { $_.ToLower() }
  foreach ($ext in Read-List "$Dotfiles\vscode\extensions.txt") {
    if ($installed -contains $ext.ToLower()) { continue }
    Invoke-Step { code --install-extension $ext --force | Out-Null; Ok "ext $ext" } "code --install-extension $ext"
  }
}

function Install-Claude {
  if (-not (Has claude)) {
    Info 'installing Claude Code'
    Invoke-Step { Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression } 'irm claude.ai/install.ps1 | iex'
    Update-Path
  }
  if (-not (Has jq)) { throw 'jq is required (winget install jqlang.jq)' }
  $C = "$Dotfiles\claude"
  $profiles = @(Join-Path $HOME '.claude') + @(Get-ChildItem $HOME -Directory -Filter '.claude-*' -ErrorAction SilentlyContinue | ForEach-Object FullName)
  foreach ($dir in $profiles) {
    Info "profile $dir"
    $dst = Join-Path $dir 'settings.json'
    Invoke-Step {
      New-Item -ItemType Directory -Force $dir | Out-Null
      if (-not (Test-Path $dst) -or -not (Get-Content $dst -Raw)) { '{}' | Set-Content $dst -Encoding utf8 }
      $merged = jq -s -f "$C\merge.jq" $dst "$C\settings.json"
      if ($LASTEXITCODE -eq 0) {
        New-Item -ItemType Directory -Force $Backup | Out-Null
        Copy-Item $dst (Join-Path $Backup "$(Split-Path $dir -Leaf)-settings.json")
        [IO.File]::WriteAllLines($dst, $merged)   # UTF-8 without BOM
        Ok "merged $dst"
      } else { Warn "could not merge $dst" }
    } "merge settings -> $dst"
    Link-File "$C\CLAUDE.md"            "$dir\CLAUDE.md"
    Link-File "$C\statusline.sh"        "$dir\statusline.sh"
    Link-File "$C\hooks\guard-bash.sh"  "$dir\hooks\guard-bash.sh"
    Link-File "$C\hooks\notify.sh"      "$dir\hooks\notify.sh"
    $env:CLAUDE_CONFIG_DIR = $dir
    Invoke-Step { claude plugin marketplace add anthropics/claude-plugins-official 2>$null | Out-Null } 'add marketplace'
    foreach ($p in Read-List "$C\plugins.txt") {
      Invoke-Step { claude plugin install "$p@claude-plugins-official" 2>$null | Out-Null; Ok "plugin $p" } "plugin $p"
    }
    Remove-Item Env:\CLAUDE_CONFIG_DIR
  }
  if (Has npm) { Invoke-Step { npm install -g --silent typescript typescript-language-server pyright } 'npm i -g LSP servers' }
}

function Install-Orca {
  $exe = Join-Path $env:LOCALAPPDATA 'Programs\Orca\Orca.exe'
  if (Test-Path $exe) { Ok 'Orca already installed'; return }
  $headers = @{}; if ($env:GITHUB_TOKEN) { $headers.Authorization = "Bearer $env:GITHUB_TOKEN" }
  $rel = Invoke-RestMethod -Headers $headers https://api.github.com/repos/stablyai/orca/releases/latest
  $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64|x86_64|amd64' }
  $asset = $rel.assets | Where-Object { $_.name -match '\.exe$' -and $_.name -notmatch 'blockmap' } |
    Sort-Object { if ($_.name -match $arch) { 0 } else { 1 } } | Select-Object -First 1
  if (-not $asset) { Warn 'no Windows asset in latest Orca release'; return }
  $tmp = Join-Path $env:TEMP $asset.name
  Invoke-Step { Invoke-WebRequest $asset.browser_download_url -OutFile $tmp; Start-Process $tmp -ArgumentList '/S' -Wait; Ok 'Orca installed' } "install $($asset.name)"
}

function Install-Secrets {
  if (-not (Has bw)) { Invoke-Step { winget install --id Bitwarden.CLI -e --silent --accept-package-agreements --accept-source-agreements | Out-Null } 'winget install Bitwarden.CLI'; Update-Path }
  [Environment]::SetEnvironmentVariable('DOTFILES', $Dotfiles, 'User'); $env:DOTFILES = $Dotfiles
  Info 'next: bwx login   (EU account: bwx login --eu)'
}

function Install-Remote {
  if (-not (Has tailscale)) { Invoke-Step { winget install --id Tailscale.Tailscale -e --silent --accept-package-agreements --accept-source-agreements | Out-Null } 'winget install Tailscale'; Update-Path }
  New-Item -ItemType Directory -Force "$HOME\.ssh\config.d" | Out-Null
  Info 'next: sign in to Tailscale (tray icon), then: remote setup   (home PC: .\install.ps1 -Modules remote-host)'
}

# Make this Windows PC reachable over SSH (run PowerShell as Administrator).
function Install-RemoteHost {
  $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
  if (-not $admin) { throw 'remote-host needs an elevated PowerShell (Run as Administrator)' }
  Invoke-Step {
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0 | Out-Null
    Set-Service sshd -StartupType Automatic; Start-Service sshd
    # default SSH shell: PowerShell 7 if present
    $pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
    if ($pwsh) { New-ItemProperty -Path 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -Value $pwsh -PropertyType String -Force | Out-Null }
    # admins: use ~/.ssh/authorized_keys like every other OS (not ProgramData\ssh\administrators_authorized_keys)
    $cfg = "$env:ProgramData\ssh\sshd_config"
    (Get-Content $cfg) -replace '^(Match Group administrators)', '#$1' -replace '^(\s+AuthorizedKeysFile __PROGRAMDATA__)', '#$1' | Set-Content $cfg
    Restart-Service sshd
    # keep awake on AC power
    powercfg /change standby-timeout-ac 0; powercfg /change hibernate-timeout-ac 0
    Ok 'OpenSSH server on, sleep disabled on AC. Remote Desktop: Settings > System > Remote Desktop (Pro editions)'
  } 'enable OpenSSH server + disable sleep'
}

function Install-WSL {
  Invoke-Step { wsl --install -d Ubuntu } 'wsl --install -d Ubuntu'
  Info 'after reboot, open Ubuntu and run:  bash -c "$(curl -fsSL https://raw.githubusercontent.com/ncd/dotfiles/master/install.sh)"'
}

$map = @{
  packages = ${function:Install-Packages}; shell = ${function:Install-Shell}; git = ${function:Install-Git}
  runtimes = ${function:Install-Runtimes}; vscode = ${function:Install-VSCode}; claude = ${function:Install-Claude}
  secrets = ${function:Install-Secrets}; remote = ${function:Install-Remote}; 'remote-host' = ${function:Install-RemoteHost}; orca = ${function:Install-Orca}; wsl = ${function:Install-WSL}
}
Info "dotfiles: $Dotfiles"
if ($DryRun) { Warn 'dry-run mode: nothing will be changed' }
foreach ($m in $Modules) {
  if (-not $map.ContainsKey($m)) { throw "unknown module $m (valid: $($map.Keys -join ', '))" }
  Info "module: $m"
  & $map[$m]
}
Ok 'done. Restart the terminal to load the new profile.'
