# PowerShell profile — dot-sourced from $PROFILE by install.ps1.
# Machine-specific settings & secrets: ~/.profile.local.ps1 (not tracked).

$env:EDITOR = if (Get-Command code -ErrorAction SilentlyContinue) { 'code --wait' } else { 'vim' }
$env:Path = "$HOME\.local\bin;$env:Path"
$env:FZF_DEFAULT_OPTS = '--height 50% --layout=reverse --border'
if (Get-Command fd -ErrorAction SilentlyContinue) { $env:FZF_DEFAULT_COMMAND = 'fd --type f --hidden --follow --exclude .git' }

# Readline: history search with arrows, prediction from history
if (Get-Module -ListAvailable PSReadLine) {
  Set-PSReadLineOption -EditMode Windows -HistoryNoDuplicates -PredictionSource History -BellStyle None
  Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
  Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
  Set-PSReadLineKeyHandler -Key Tab       -Function MenuComplete
}
if (Get-Module -ListAvailable PSFzf) {
  Import-Module PSFzf
  Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
}

# Tools
if (Get-Command zoxide -ErrorAction SilentlyContinue) { Invoke-Expression (& { (zoxide init powershell | Out-String) }) }
if (Get-Command mise   -ErrorAction SilentlyContinue) { mise activate pwsh | Out-String | Invoke-Expression }

# Aliases / functions (mirrors zsh aliases)
Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
if (Get-Command eza -ErrorAction SilentlyContinue) {
  function ls { eza --group-directories-first @args }
  function ll { eza -l --git --group-directories-first @args }
  function la { eza -la --git --group-directories-first @args }
  function lt { eza --tree --level=2 @args }
} else { function ls { Get-ChildItem @args }; function ll { Get-ChildItem @args } }
function .. { Set-Location .. }
function c  { code . }
function g  { git @args }
function gs { git status -sb @args }
function gd { git diff @args }
function gl { git log --oneline --graph --decorate -20 @args }
function cc  { claude @args }
function ccc { claude --continue @args }
function ccr { claude --resume @args }
function mkcd($d) { New-Item -ItemType Directory -Force $d | Out-Null; Set-Location $d }
function which($c) { (Get-Command $c).Source }
function dotfiles {
  $dir = if ($env:DOTFILES) { $env:DOTFILES } else { "$HOME\.dotfiles" }
  switch ($args[0]) {
    { $_ -in $null, 'cd' } { Set-Location $dir; break }
    'update'  { git -C $dir pull --ff-only; & "$dir\install.ps1" -Modules shell, git, claude, secrets; break }
    'upgrade' { winget upgrade --all --silent; if (Get-Command mise -EA 0) { mise upgrade -y }; claude update; break }
    'install' { & "$dir\install.ps1" -Modules ($args | Select-Object -Skip 1); break }
    'edit'    { code $dir; break }
    default   { & (Join-Path $env:ProgramFiles 'Git\bin\bash.exe') "$dir/bin/dotfiles" @args }   # help, doctor, guide
  }
}
function port($p) { Get-NetTCPConnection -LocalPort $p -State Listen -EA 0 | ForEach-Object { Get-Process -Id $_.OwningProcess } }
function killport($p) { port $p | Stop-Process -Confirm }

# Bitwarden wrapper (bin/bwx is bash; Git for Windows provides bash.exe)
function bwx {
  $dir = if ($env:DOTFILES) { $env:DOTFILES } else { "$HOME\.dotfiles" }
  $bash = Join-Path $env:ProgramFiles 'Git\bin\bash.exe'
  if (-not (Test-Path $bash)) { Write-Error 'Git Bash not found (winget install Git.Git)'; return }
  if ($args.Count -gt 0 -and $args[0] -eq 'load') {
    $rest = @($args | Select-Object -Skip 1)
    $out = & $bash "$dir/bin/bwx" env @rest --pwsh
    if ($LASTEXITCODE -eq 0) { $out | Invoke-Expression; Write-Host "✓ loaded $(@($out).Count) vars" -ForegroundColor Green }
  } else { & $bash "$dir/bin/bwx" @args }
}

# side-by-side Orca instances (bin/orca-profile, via Git Bash)
function orca-profile {
  $dir = if ($env:DOTFILES) { $env:DOTFILES } else { "$HOME\.dotfiles" }
  & (Join-Path $env:ProgramFiles 'Git\bin\bash.exe') "$dir/bin/orca-profile" @args
}

# remote access helper (bin/remote, via Git Bash)
function remote {
  $dir = if ($env:DOTFILES) { $env:DOTFILES } else { "$HOME\.dotfiles" }
  & (Join-Path $env:ProgramFiles 'Git\bin\bash.exe') "$dir/bin/remote" @args
}

$local = Join-Path $HOME '.profile.local.ps1'
if (Test-Path $local) { . $local }

if (Get-Command starship -ErrorAction SilentlyContinue) { Invoke-Expression (&starship init powershell) }
