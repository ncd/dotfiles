# dotfiles

One command to set up a new dev machine on **macOS, Linux (Debian/Ubuntu, Fedora, Arch), WSL and Windows**:
zsh + starship, modern CLI tools, git, mise runtimes, VS Code, Claude Code and Orca.

Day to day: `dotfiles help` (cheat sheet) · `dotfiles doctor` · `dotfiles update` ·
`dotfiles onboard <company>` (work profile) · `dotfiles theme <name>` (colors). Handbook: [docs/GUIDE.md](docs/GUIDE.md) (Vietnamese).

## Quick start

macOS / Linux / WSL:

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/ncd/dotfiles/master/install.sh)"
# or
git clone https://github.com/ncd/dotfiles ~/.dotfiles && ~/.dotfiles/install.sh
```

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/ncd/dotfiles/master/install.ps1 | iex
# prefer Linux tooling? also: .\install.ps1 -Modules wsl
```

Everything is idempotent — rerun any time. Replaced files are moved to `~/.dotfiles-backup/<timestamp>/`.

```sh
./install.sh --list            # show modules
./install.sh claude vscode     # run some modules
./install.sh --dry-run         # print actions only
./install.sh --yes             # non-interactive (CI)
```

## Modules

| module     | default | what it does |
|------------|:-------:|--------------|
| `packages` | ✓ | Homebrew + `packages/Brewfile` (macOS), apt/dnf/pacman lists (Linux), `windows/winget.txt` |
| `shell`    | ✓ | zsh config (no framework), fzf-tab / autosuggestions / fast-syntax-highlighting, starship prompt, login shell |
| `git`      | ✓ | shared `~/.config/git/config` + ignore, delta pager, identity prompt (stored in `~/.gitconfig`) |
| `runtimes` | ✓ | [mise](https://mise.jdx.dev): node LTS, python, uv (replaces nvm/pyenv) |
| `secrets`  | ✓ | Bitwarden CLI + `bwx` (passwords, project secrets → `.env`/yaml, separate work account) |
| `remote`   | ✓ | Tailscale + `remote` (SSH / VS Code / Claude on your home machine) |
| `vscode`   | ✓ | install VS Code, link settings/keybindings, install `vscode/extensions.txt` |
| `claude`   | ✓ | Claude Code CLI, merged settings, global `CLAUDE.md`, statusline, safety hooks, plugins, LSP servers |
| `orca`     | ✓ | [Orca](https://github.com/stablyai/orca) desktop app from the latest GitHub release |
| `k8s`      | ✓ | kubectl, kubectx, helm, k9s + `extras/k8s.zsh` helpers (`start_port_forward`) |
| `vim`      |   | vimrc + vim-plug (terminal fallback editor) |

## Layout

```
install.sh / install.ps1     entry points
lib/common.sh                logging, OS/pkg detection, link_file (backup + symlink)
scripts/<module>.sh          one file per module
packages/                    Brewfile, apt.txt, dnf.txt, pacman.txt
themes/                      color themes for prompt / fzf / bat / iTerm2 (`dotfiles theme <name>`)
home/                        files linked into $HOME (.zshrc, .config/{zsh,git,mise,starship.toml})
vscode/                      settings.json, keybindings.json, extensions.txt
claude/                      settings.json, merge.jq, CLAUDE.md, statusline.sh, hooks/, plugins.txt, bin/claude-profile
windows/                     PowerShell profile + winget list
```

## Machine-local overrides (never committed)

| file | purpose |
|------|---------|
| `~/.zshrc.local` | secrets, work env vars, `KUBECONFIG`, extra PATH |
| `~/.profile.local.ps1` | same for PowerShell |
| `~/.gitconfig` | name/email, signing key, credential helpers (overrides `~/.config/git/config`) |
| `~/.config/mise/config.toml` | per-machine tool versions (`mise use -g ...`) |
| `<claude-dir>/profile.env` | per-profile Claude env (API gateway, model) |

## Claude Code

`./install.sh claude` manages `~/.claude` and every existing `~/.claude-*` profile
(override with `CLAUDE_PROFILES="..."`):

- **settings.json is merged, not overwritten** (`claude/merge.jq`): your keys and hooks added by
  other tools (Orca, IDEs) stay; arrays are unioned; hooks marked `# dotfiles` are replaced on
  each run; an existing foreign `statusLine` is kept unless `FORCE_STATUSLINE=1`.
- **permissions**: read-only git/gh/search and test/lint commands allowed; `git push`, `rm -rf`,
  `kubectl apply/delete` ask; `sudo` and reading `.env`, keys, `~/.ssh`, `~/.kube`… denied.
- **hooks**: `guard-bash.sh` blocks catastrophic commands (rm -rf ~, force-push to main, mkfs)
  and forces a prompt for `curl | sh`, any force push, destructive SQL — even in auto mode.
  `notify.sh` sends a desktop notification when Claude needs you or finishes
  (`CLAUDE_NOTIFY=0` / `CLAUDE_NOTIFY_ON_STOP=0` to silence).
- **statusline**: model · dir · branch(*dirty) · context % · +/- lines · cost.
- **CLAUDE.md**: global working rules (language, git, security). Edit `claude/CLAUDE.md`.
- **plugins** (`claude/plugins.txt`) from `anthropics/claude-plugins-official`, plus
  `typescript-language-server` and `pyright` for the LSP plugins.
- **work accounts**: personal uses the standard `~/.claude`. `dotfiles onboard <company>` adds a company profile
  (`~/.claude-<company>`, `claude-<company>` shim, auto-selected inside the company folder) together with
  git identity, Bitwarden vault, a separate Orca instance and a VS Code profile (own extensions); `dotfiles offboard <company>` removes it all.

## Docs

- **[docs/GUIDE.md](docs/GUIDE.md)** — full handbook (Vietnamese): new machine, daily use, secrets, remote access, maintenance, troubleshooting. `dotfiles guide`
- **[docs/CHEATSHEET.md](docs/CHEATSHEET.md)** — every shortcut on one page. `dotfiles help [section]`

## Everyday

```sh
dotfiles help       # cheat sheet          dotfiles doctor   # health check
dotfiles update     # pull + re-apply      dotfiles upgrade  # upgrade all tools
bwx                 # pick a password      bwx inject        # render .env / yaml from *.tpl
remote              # shell on home PC     remote code       # VS Code on home PC
dotfiles edit       # open repo in $EDITOR
z <dir> / zi        # jump to directories (zoxide)
fo / fbr            # fuzzy open file / switch branch
cc / ccc / ccr      # claude / --continue / --resume
```
