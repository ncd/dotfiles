# Sổ tay dotfiles

> Đọc nhanh: `dotfiles help` (bảng lệnh) · Đọc đầy đủ: `dotfiles guide` (file này) · Kiểm tra máy: `dotfiles doctor`
>
> Chỉ cần nhớ **3 lệnh gốc**: `dotfiles`, `bwx`, `remote`. Lệnh nào cũng có `help`.

## Mục lục
1. [Bản đồ: cái gì nằm ở đâu](#1-bản-đồ-cái-gì-nằm-ở-đâu)
2. [Cài máy mới](#2-cài-máy-mới)
3. [Profile: personal và công ty](#3-profile-personal-và-công-ty)
4. [Dùng hằng ngày](#4-dùng-hằng-ngày)
5. [Secret & mật khẩu (Bitwarden)](#5-secret--mật-khẩu-bitwarden)
6. [Truy cập máy ở nhà (remote)](#6-truy-cập-máy-ở-nhà-remote)
7. [Claude Code & Orca](#7-claude-code--orca)
8. [VS Code](#8-vs-code)
9. [Tuỳ biến](#9-tuỳ-biến)
10. [Bảo trì trong 5 năm](#10-bảo-trì-trong-5-năm)
11. [Xử lý sự cố](#11-xử-lý-sự-cố)

---

## 1. Bản đồ: cái gì nằm ở đâu

| Loại dữ liệu | Nằm ở | Đồng bộ giữa các máy bằng |
|---|---|---|
| Config dùng chung (zsh, git, VS Code, Claude…) | repo này (`~/.dotfiles` hoặc nơi bạn clone) | `git push` / `dotfiles update` |
| Mật khẩu, token, secret của dự án | Bitwarden | tự đồng bộ qua cloud (`bwx sync`) |
| Secret công ty | Bitwarden **tài khoản riêng** (profile `work`) | tự đồng bộ, xoá được độc lập |
| Config chỉ của 1 máy | `~/.zshrc.local` (có thể `source` thêm file riêng, vd `~/.zshrc.work`), `~/.gitconfig`, `~/.config/mise/config.toml`, `~/.config/bwx/profiles.conf` | không đồng bộ (cố ý) |
| Lựa chọn của máy: profile, công ty, theme | `~/.config/dotfiles/` (`personal.conf`, `companies.tsv`, `theme/`) | không đồng bộ: chạy lại `dotfiles onboard` / `dotfiles theme` trên máy mới |
| Code dự án | repo của từng dự án | git |

**Quy tắc vàng:** trong repo dotfiles và repo dự án **không bao giờ có secret**. Secret chỉ ở Bitwarden; file thật (`.env`, `config.yaml`) được *sinh ra* từ Bitwarden và nằm trong `.gitignore`.

Cấu trúc repo:

```
install.sh / install.ps1   cài đặt (macOS·Linux·WSL / Windows)
bin/                       lệnh tự viết: dotfiles (+ dotfiles-company, dotfiles-theme), bwx, remote, orca-profile, code-profile, chrome-profile
scripts/<module>.sh        mỗi module 1 file
home/                      file được symlink vào $HOME
claude/  vscode/  windows/ cấu hình theo công cụ
themes/                    theme màu (prompt, fzf, bat, iTerm): `dotfiles theme`
packages/                  danh sách gói (Brewfile, apt, dnf, pacman, winget)
docs/                      GUIDE.md (file này), CHEATSHEET.md
tests/                     test tự động (chạy trên CI mỗi lần push)
```

---

## 2. Cài máy mới

### macOS / Linux / WSL
```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/ncd/dotfiles/master/install.sh)"
```
### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/ncd/dotfiles/master/install.ps1 | iex
```
Muốn môi trường Linux trên Windows: `.\install.ps1 -Modules wsl`, khởi động lại, mở Ubuntu rồi chạy lệnh macOS/Linux ở trên.

Script **chạy lại bao nhiêu lần cũng được**. File cũ bị thay thế được cất vào `~/.dotfiles-backup/<thời-gian>/`.
Muốn xem trước mà không thay đổi gì: `./install.sh --dry-run`.

### Checklist sau khi cài (~10 phút)
| Bước | Lệnh |
|---|---|
| 1. Mở terminal mới | (hoặc `exec zsh`) |
| 2. Kiểm tra | `dotfiles doctor` |
| 3. GitHub | `gh auth login` |
| 4. Mật khẩu | `bwx login` (tài khoản EU: `bwx login --eu`) |
| 5. Công ty (nếu có) | `dotfiles onboard <cty>` (mục 3). Personal đã có sẵn. |
| 6. Claude Code | `claude` → đăng nhập |
| 7. Orca | mở app → đăng nhập |
| 8. Tailscale | mở app → đăng nhập (để dùng `remote`) |
| 9. Secret cho dự án | trong mỗi repo: `bwx inject` |
| 10. iTerm (macOS) | Settings → Profiles → chọn **dotfiles** → Other Actions → **Set as Default** (font Nerd Font + màu theme) |
| 11. Theme (tuỳ chọn) | `dotfiles theme` để xem, `dotfiles theme <tên>` để đổi |

### Module
`./install.sh --list` để xem. Mặc định: `packages shell git runtimes secrets remote vscode claude orca k8s`.
Tuỳ chọn: `vim`. Cài riêng một phần: `dotfiles install claude vscode`.

---

## 3. Profile: personal và công ty

| Profile | Có từ khi nào | Claude | Orca | Bitwarden | Git |
|---|---|---|---|---|---|
| **personal** | **có sẵn khi cài** | `claude-personal` | Orca mở bình thường | vault mặc định | `~/.gitconfig` |
| **<cty>** (vd `acme`) | `dotfiles onboard acme` | `claude-acme` | app **"Orca Acme"** (tự tạo) | vault công ty | email công ty |

Quy tắc chọn profile, giống nhau ở mọi công cụ: **đứng trong thư mục công ty thì dùng profile công ty, ở mọi chỗ khác dùng personal.**
`dotfiles profiles` cho xem tất cả profile.

Profile personal dùng `~/.claude` (flow chuẩn của Claude). Riêng máy nào đã có sẵn `~/.claude-personal` thì giữ thư mục đó. Lựa chọn này ghi trong `~/.config/dotfiles/personal.conf`.

### Vào công ty mới
```sh
dotfiles onboard acme        # "acme" = tên ngắn của công ty
```
Lệnh hỏi 6 bước, bước nào không cần thì Enter để bỏ qua:

| Bước | Tạo ra | Trong `~/Workspace/acme` thì… |
|---|---|---|
| 1. Thư mục | `~/Workspace/acme` | nơi clone mọi repo công ty |
| 2. Git | `~/.config/git/company-acme.gitconfig` | commit dùng email công ty (ngoài thư mục vẫn là email cá nhân) |
| 3. Claude | `~/.claude-acme` + lệnh `claude-acme` | gõ `claude` là tự dùng tài khoản công ty. Kiểu tài khoản: **login** (Claude Team/Enterprise) hoặc **gateway** (URL + token, lưu trong `env` của `~/.claude-acme/settings.json`, quyền 600) |
| 4. Bitwarden | quy tắc trong `~/.config/bwx/profiles.conf` | `bwx`, `bwx inject` tự dùng vault công ty |
| 5. Orca | **tự động**: profile Orca `acme` + app "Orca Acme" (macOS) | cửa sổ Orca riêng, mở sẵn với `CLAUDE_CONFIG_DIR=~/.claude-acme`, nên agent trong đó dùng tài khoản công ty mà không cần chỉnh Settings |
| 6. VS Code | **tự động**: VS Code profile `acme` (chung settings/keybindings, extension riêng) | `code .` mở bằng profile `acme`; extension của công ty cài vào đây, không làm nặng cửa sổ cá nhân |

Sau khi onboard, nếu Claude là kiểu **login**: `cd ~/Workspace/acme && claude`, gõ `/login`, đăng nhập bằng email công ty.
Xem các profile: `dotfiles profiles`. Không muốn tạo Orca / VS Code profile: `--no-orca` / `--no-vscode`. Chạy lại `onboard` để sửa thì an toàn, không bị tạo trùng.

### Nghỉ việc
```sh
dotfiles offboard acme                 # xoá git identity, Claude profile, dữ liệu Bitwarden, Orca của acme
dotfiles offboard acme --delete-code   # xoá luôn thư mục code
```
Đồ cá nhân không bị đụng tới. Tài khoản online (Bitwarden, Claude) của công ty vẫn còn, nên bàn giao hoặc xoá trên web.

### Đổi máy
Cài dotfiles, chạy lại `dotfiles onboard acme`, đăng nhập lại. Secret công ty nằm trong vault Bitwarden công ty nên tự về, không cần export.
Nếu công ty không cho dùng cloud cá nhân: `bwx -p acme backup` trên máy cũ, rồi import thủ công trên máy mới.

> **Máy đang dùng layout cũ** (Claude công ty ở `~/.claude`, cá nhân ở `~/.claude-personal`): khi cài, personal tự nhận `~/.claude-personal`. Onboard công ty với `--claude existing:default` (hoặc chọn "3) existing") để công ty dùng `~/.claude` như hiện tại. Khi offboard, `~/.claude` không bao giờ bị xoá.

### Chuyển một máy đang dùng setup cũ
Máy đã có `~/.zshrc` tự viết, oh-my-zsh/zplug, p10k… thì làm theo thứ tự này (an toàn, có đường lui):
1. **Backup**: copy `~/.zshrc`, `~/.zshrc.local`, `~/.gitconfig`, settings VS Code/Claude ra một thư mục riêng (`chmod 700`, có secret).
2. **Tách phần riêng của máy**: hàm/biến chỉ dùng ở máy này (hàm cho công việc, `JAVA_HOME`, script của vendor…) chuyển vào `~/.zshrc.local`. Nhiều thì để file riêng (vd `~/.zshrc.work`) rồi `source` nó từ `~/.zshrc.local`. Script vendor in banner thì thêm `>/dev/null`.
3. **Cài**: `./install.sh` (file cũ bị thay thế được chuyển vào `~/.dotfiles-backup/<giờ>/`).
4. **Công ty**: `dotfiles onboard <cty> --dir <thư mục code cty>`; Claude công ty đang ở `~/.claude` thì thêm `--claude existing:default`. Có thêm thư mục code công ty khác: thêm `includeIf` trỏ tới `~/.config/git/company-<cty>.gitconfig`.
5. **Dọn đồ cũ** (zplug, `~/zsh-plugin`, p10k, tmux…): *chuyển* vào backup thay vì xoá, dùng vài ngày thấy ổn mới xoá hẳn.
6. Mở tab mới, `dotfiles doctor`, kiểm tra `git config user.email` ở một repo cá nhân và một repo công ty.

Tab terminal đang mở lúc chuyển có thể báo lỗi plugin (file đã bị dời): chỉ cần `exec zsh` hoặc mở tab mới. Nên chạy việc chuyển từ iTerm/Terminal, không phải từ terminal trong Orca.

> ⚠️ Kiểm tra chính sách công ty trước khi để secret công ty trên dịch vụ do bạn tự đăng ký. Nếu công ty có Bitwarden riêng: `bwx -p acme login --server <URL>`. Nếu công ty bắt dùng công cụ khác thì dùng công cụ đó.

---

## 4. Dùng hằng ngày

Bảng đầy đủ: `dotfiles help`. Xem một mục: `dotfiles help git`, `dotfiles help bitwarden`.

Mấy thói quen đáng tập:
- **Di chuyển**: `z <vài chữ>` thay cho `cd đường/dẫn/dài`. Ví dụ `z dotf` → vào repo dotfiles.
- **Tìm lệnh cũ**: `Ctrl-R`, gõ vài chữ.
- **Mở file**: `fo` → chọn → mở trong VS Code.
- **Git**: `gs` (status), `gl` (log), `fbr` (chọn branch), `gundo` (huỷ commit cuối), `gclean` (dọn branch đã merge).
- **Port bị chiếm**: `port 3000`, `killport 3000`.
- **Giải nén**: `extract file.tar.gz` (mọi định dạng).
- **Version node/python theo dự án**: `mise use node@22` (tạo `mise.toml` trong repo, cả team dùng chung được).
- **Claude / Orca theo thư mục**: trong thư mục công ty, `claude` và `orca` tự dùng tài khoản/instance công ty; chỗ khác là personal (mục 7).
- **Đổi màu**: `dotfiles theme <tên>` (mục 9).

### Gợi ý lệnh (git, kubectl, …)

Shell gợi ý theo 4 cách, không cần cài gì thêm:

| Cách | Dùng khi | Ví dụ |
|---|---|---|
| **Chữ xám** (zsh-autosuggestions): gợi ý từ history, không có thì từ completion | gõ lệnh hay lặp lại | gõ `git push` → hiện xám `git push -u origin feat/x`; `→` hoặc `Ctrl-E` nhận hết, `Ctrl-→` nhận từng từ |
| **`↑` / `↓`**: chỉ lướt các lệnh cũ bắt đầu bằng phần đã gõ | nhớ đầu lệnh | gõ `kubectl logs` rồi `↑` |
| **`Ctrl-R`** (fzf): tìm mờ trong toàn bộ history (100k lệnh, dùng chung giữa các tab) | nhớ một đoạn ở giữa | `Ctrl-R` → gõ `port-forward` |
| **`Tab`** (fzf-tab): menu completion có lọc mờ — subcommand, flag, branch, file | không nhớ cú pháp | `git checkout <Tab>` → chọn branch; `,` `.` đổi nhóm |

Gõ lệnh bắt đầu bằng **dấu cách** thì lệnh đó không được lưu vào history (dùng khi lệnh có token/mật khẩu).

**kubectl / helm**: completion của kubectl (tên pod, namespace, resource) nằm trong helper k8s, phải bật một lần trong `~/.zshrc.local`:
```sh
source "$ZCONF/extras/k8s.zsh"   # alias k, kctx, kns, completion kubectl, port-forward
```
Sau đó `k get po <Tab>` gợi ý pod của namespace hiện tại.

---

## 5. Secret & mật khẩu (Bitwarden)

### 5.1 Vì sao là Bitwarden
- Gói **Free** dùng không giới hạn số mật khẩu và số thiết bị, mã nguồn mở, có app cho mọi nền tảng.
- **Premium** (khoảng $10/năm, xem giá hiện tại trên trang Bitwarden) có thêm sinh mã 2FA (`bwx <tên> otp`), file đính kèm và quyền truy cập khẩn cấp. Không bắt buộc.
- `bwx` là lớp vỏ mỏng bọc `bw` (CLI chính thức). Nếu sau này `bwx` hỏng thì lệnh `bw` gốc vẫn dùng được, dữ liệu không bị khoá trong công cụ của mình.

### 5.2 Lần đầu
1. Tạo tài khoản ở bitwarden.com (hoặc bitwarden.eu), **bật 2FA** (Settings → Security → Two-step login).
2. Cài app trên điện thoại và extension trình duyệt (để tự điền khi duyệt web).
3. Trên máy: `bwx login`.
4. Ghi **master password** và **recovery code 2FA** (Settings → Security → Two-step login → View recovery code) ra giấy, cất kỹ. Quên master password thì Bitwarden **không** khôi phục được.

Vault tự mở khoá trong 8 giờ (đổi bằng `BWX_TTL=3600` trong `~/.zshrc.local`). Khoá ngay: `bwx lock`.

### 5.3 Quy ước đặt tên (giữ ổn định thì lệnh mới ngắn)
| Loại | Tên item | Ví dụ |
|---|---|---|
| Đăng nhập web/app | tên dịch vụ | `GitHub`, `AWS prod` |
| Secret cho dự án | `env/<tên repo>` (Secure Note, mỗi biến 1 *custom field*). Đứng trong repo thì **không cần gõ tên** (5.5) | `env/my-app`, `env/my-app-staging` |
| Key/token lẻ | tên rõ nghĩa | `OpenAI API key` |

`bwx` tìm theo tên. Khớp chính xác thì dùng luôn, có nhiều kết quả thì hiện fzf để chọn.

### 5.4 Mật khẩu hằng ngày
```sh
bwx                      # chọn bằng fzf → copy password (clipboard tự xoá sau 30s)
bwx github               # copy password item "GitHub"
bwx github user          # copy username   (otp, url, note, hoặc tên field bất kỳ)
bwx show github          # xem thông tin, không lộ password
bwx gen                  # password ngẫu nhiên 24 ký tự (đã copy)
bwx add "Netflix" me@x.com https://netflix.com    # tạo mới, password tự sinh
```

### 5.5 Secret cho dự án: biến môi trường, `.env`, YAML

**Đứng trong repo thì không cần gõ tên item.** `bwx` tự dùng `env/<tên repo>`. Tên repo lấy từ remote `origin` (vd `git@github.com:me/my-app.git` → `env/my-app`), nên mọi bản clone, worktree hay thư mục con đều dùng chung một item. Repo không có remote thì lấy tên thư mục. Xem tên đang dùng: `bwx project`.

**Lưu secret vào Bitwarden** (1 lần):
```sh
cd ~/Workspace/ncd/my-app
bwx set DB_URL=postgres://... API_KEY=sk-...   # → env/my-app (tạo nếu chưa có, sửa nếu đã có)
bwx import-env .env                            # hoặc nhập cả file .env có sẵn
```

**Cách A: cần biến trong shell**
```sh
bwx load                    # nạp vào shell hiện tại
bwx run -- npm run dev      # chỉ lệnh này thấy secret (an toàn hơn)
```

Vẫn ghi rõ item được: `bwx set env/my-app-staging KEY=…`, `bwx load env/shared env/my-app`, `bwx run env/x -- …`.
- Hai repo khác owner nhưng trùng tên, hoặc muốn tách staging: đặt `BWX_PROJECT=my-app-staging` (vd trong `mise.toml` của repo: `[env] BWX_PROJECT = "my-app-staging"`).
- Chưa có item thì `bwx` báo lỗi và gợi ý `bwx set …`. Nó không bao giờ tự lấy một item tên gần giống.

**Cách B: dự án cần file `.env` / `application.yaml` / `values.yaml`** (khuyên dùng)

Commit **file mẫu** chứa placeholder thay cho secret thật:

`.env.tpl`
```dotenv
DB_URL={{bw:#DB_URL}}               # bỏ trống tên item = item của project (env/<tên repo>)
API_KEY={{bw:#API_KEY}}
LOG_LEVEL=debug                     # giá trị thường giữ nguyên
```
`config/app.tpl.yaml`
```yaml
database:
  url: "{{bw:#DB_URL}}"
  password: "{{bw:Postgres local}}"   # không có #field = lấy password của item
```
Rồi chạy:
```sh
bwx inject            # tìm mọi *.tpl / *.tpl.* → sinh .env, config/app.yaml
```
Thêm vào `.gitignore` của dự án:
```gitignore
.env
config/app.yaml
```
`bwx inject` sẽ cảnh báo nếu file sinh ra chưa nằm trong `.gitignore`. File sinh ra có quyền `600` (chỉ bạn đọc được).
Cú pháp placeholder: `{{bw:<tên item>#<field>}}`; `{{bw:#<field>}}` = item của project. Field có thể là `password` (mặc định), `user`, `url`, `note`, `otp` hoặc tên custom field.
Giá trị YAML nên để trong `"..."`.

Ghi nhanh cả item ra file: `bwx dotenv > .env` (item của project) hoặc `bwx dotenv env/x > .env`.

**Chuyển sang máy khác:** không cần mang file nào theo.
```sh
git clone <repo> && cd <repo> && bwx inject
```
Secret nằm ở Bitwarden, file mẫu nằm trong git, nên máy mới tự sinh lại được. Đổi secret thì chỉ sửa trong Bitwarden (`bwx set …`), sau đó `bwx sync && bwx inject` trên từng máy.

### 5.6 Secret công ty
Secret công ty để ở **một tài khoản Bitwarden riêng** (email công ty). `dotfiles onboard <cty>` tự cấu hình sẵn (mục 3). Sau đó:
```sh
cd ~/Workspace/acme && bwx jira     # trong thư mục công ty, bwx tự dùng vault công ty
bwx -p acme jira                    # đứng ở chỗ khác thì chỉ rõ profile
bwx profiles                        # đang dùng vault nào
```
Hai vault không thấy dữ liệu của nhau. Thứ tự ưu tiên: `-p <cty>` > biến `BWX_PROFILE` > thư mục đang đứng > vault cá nhân.

### 5.7 Dọn secret đang để dạng chữ trong `~/.zshrc.local`
```sh
# 1. đưa phần export secret vào Bitwarden (xem lại /tmp/secrets.env trước, bỏ dòng không phải secret)
grep '^export' ~/.zshrc.local > /tmp/secrets.env && bwx -p acme import-env env/shell /tmp/secrets.env && rm /tmp/secrets.env
# 2. trong ~/.zshrc.local: xoá các dòng secret, thay bằng (nạp khi cần, không nạp lúc mở shell)
alias workenv='bwx -p acme load env/shell'
# 3. đổi (rotate) các secret từng để lộ dạng chữ nếu chúng quan trọng
```

### 5.8 Backup & khôi phục
- **Mỗi quý** chạy `bwx backup` (và `bwx -p <cty> backup` nếu cần). File được mã hoá bằng một mật khẩu riêng do bạn đặt, lưu ở `~/Backups/`. Copy sang ổ ngoài hoặc cloud khác.
- Khôi phục: web vault → Tools → Import data → định dạng "Bitwarden (json)" → nhập mật khẩu file.
- Ghi chú bảo mật: phiên mở khoá được lưu trong thư mục riêng của user (quyền 700) và tự hết hạn. `bwx lock` xoá phiên ngay lập tức.

---

## 6. Truy cập máy ở nhà (remote)

### 6.1 Cách hoạt động
```
laptop ──(Tailscale: mạng riêng mã hoá, xuyên NAT)──► máy ở nhà
   │                                                    │
   └── ssh home / VS Code / Claude ──────────────────► zsh + dotfiles giống hệt
```
- **Tailscale** (gói Personal miễn phí) nối các máy của bạn thành một mạng riêng. Không cần mở port trên router, không lộ máy ra internet.
- **SSH** chuẩn chạy bên trên. Máy ở nhà có alias `home`, nên `ssh home`, VS Code Remote-SSH, `rsync`, `scp`, `git` đều dùng được.
- Máy ở nhà cũng cài bộ dotfiles này, nên vào là có ngay zsh, alias, Claude, mise, `bwx` y như laptop.

### 6.2 Thiết lập máy ở nhà (1 lần)
1. Cài dotfiles (mục 2). Module `remote` cài Tailscale.
2. Mở Tailscale, đăng nhập (**cùng tài khoản** với laptop).
3. Bật SSH và chống ngủ:
   - macOS / Linux: `remote host`
   - Windows: PowerShell **Run as Administrator** → `.\install.ps1 -Modules remote-host`
4. Muốn điều khiển màn hình:
   - macOS: System Settings → General → Sharing → bật **Screen Sharing**
   - Windows (bản Pro): Settings → System → **Remote Desktop**

### 6.3 Thiết lập laptop (1 lần)
```sh
remote setup          # chọn máy ở nhà trong danh sách → tạo SSH key → copy key → thử kết nối
```
Xong thì quay lại máy ở nhà chạy `remote host` thêm lần nữa để **tắt đăng nhập bằng password** (chỉ cho vào bằng key).
Có nhiều máy: `remote setup nas`, `remote setup office-pc`…

### 6.4 Hằng ngày
```sh
remote                        # vào shell máy ở nhà (hoặc: ssh home)
remote code ~/Workspace/app   # VS Code mở thẳng thư mục trên máy ở nhà
remote claude ~/Workspace/app # Claude Code chạy trên máy ở nhà, tiếp tục phiên trước
remote push ./data.zip        # copy lên (rsync, đứt mạng chạy lại sẽ resume)
remote pull ~/Downloads/x.pdf # copy về
remote screen                 # điều khiển màn hình
remote ls                     # máy nào đang online
remote update                 # cập nhật dotfiles trên máy ở nhà
```
Trong Orca: mở terminal rồi `ssh home`. Mọi lệnh chạy trên máy ở nhà.

### 6.5 Lưu ý
- **Máy ngủ là mất kết nối.** `remote host` đã tắt chế độ ngủ khi cắm sạc. Nếu mất điện, cần bật BIOS "Power on after AC loss" (tuỳ máy).
- **Rớt mạng giữa chừng**: lệnh đang chạy trên máy ở nhà sẽ dừng. Với Claude chỉ cần `remote claude` lại, nó tiếp tục phiên cũ (`--continue`). Việc chạy dài (build, train…) thì dùng `nohup lệnh &`.
- Thông báo desktop của Claude chạy trên máy ở nhà sẽ hiện **ở máy ở nhà**, không hiện trên laptop.
- Mất laptop: vào trang admin Tailscale xoá thiết bị đó, rồi xoá dòng key tương ứng trong `~/.ssh/authorized_keys` của máy ở nhà.
- Máy ở nhà là Windows với tài khoản admin: `remote-host` đã chỉnh để key nằm ở `~/.ssh/authorized_keys` như các OS khác.

---

## 7. Claude Code & Orca

`dotfiles install claude` quản lý `~/.claude` và mọi profile `~/.claude-*`:

| Thành phần | File trong repo | Ghi chú |
|---|---|---|
| Settings | `claude/settings.json` | **gộp** vào settings hiện có, không ghi đè. Hooks/statusline của Orca được giữ. |
| Quyền | (trong settings) | cho phép sẵn lệnh đọc; hỏi trước `git push`, `rm -rf`; chặn đọc `.env`, `~/.ssh`… |
| Chặn lệnh nguy hiểm | `claude/hooks/guard-bash.sh` | chặn `rm -rf ~`, force-push main; hỏi trước `curl \| sh` |
| Thông báo | `claude/hooks/notify.sh` | `CLAUDE_NOTIFY=0` để tắt |
| Statusline | `claude/statusline.sh` | trong Orca thì Orca giữ statusline của nó (để hiện usage) |
| Quy tắc chung | `claude/CLAUDE.md` | sửa để đổi cách Claude làm việc |
| Plugin | `claude/plugins.txt` | thêm tên plugin rồi `dotfiles install claude` |

- **Personal** có sẵn: `claude` ở mọi nơi dùng `claude-personal`. **Công ty**: `dotfiles onboard <cty>`. Trong thư mục công ty, `claude` tự dùng `~/.claude-<cty>`. Đứng ở chỗ khác thì gọi thẳng `claude-<cty>`.
- Công cụ bên dưới là `claude-profile <tên>` (chạy Claude với `~/.claude-<tên>`, nạp `profile.env`). Thường không cần gọi trực tiếp.
- **Hai Orca song song (cá nhân + công ty)**, xem mục 7.1 bên dưới.
- **Usage (`/usage`) trong Orca**: hiện ở status bar dưới cùng của Orca (mục `claude`). Muốn statusline của dotfiles thay cho Orca thì chạy `FORCE_STATUSLINE=1 dotfiles install claude`, nhưng Orca sẽ mất số liệu usage.
- **Orca** cập nhật tự động. `dotfiles install orca` chỉ cài khi máy chưa có.

### 7.1 Hai Orca song song: personal và công ty

```
Orca          (Dock, như bình thường)        ──► claude  ──► claude-personal ──► ~/.claude
Orca Acme     (tạo bởi dotfiles onboard)     ──► CLAUDE_CONFIG_DIR=~/.claude-acme ──► tài khoản công ty
```
- Không cần cấu hình gì. "Orca Acme" có sẵn trong Spotlight/Launchpad sau khi onboard.
- **Từ terminal**: dùng CLI của Orca là `orca` (dotfiles đã đưa vào PATH). Lệnh `orca` theo quy tắc thư mục giống `claude`:
  ```sh
  orca                               # mở đúng app: trong ~/Workspace/acme → Orca Acme, chỗ khác → Orca cá nhân
  orca open --new-window api         # mở project "api" trong cửa sổ mới
  orca status                        # đang chạy chưa
  orca-profile acme open --new-window api   # đứng ở chỗ khác mà muốn Orca Acme
  ```
  Nếu Orca công ty chưa chạy, `orca-profile` sẽ mở nó trước (kèm đúng tài khoản Claude) rồi mới chạy lệnh. Trong terminal của chính Orca thì `orca` luôn nhắm vào cửa sổ Orca đó.
- Lần đầu mở "Orca Acme" nên chọn theme khác cho dễ phân biệt.
- Kiểm tra Orca profile nào dùng tài khoản Claude nào: `orca-profile claude-dir acme`.
- Nếu agent trong Orca Acme vẫn dùng sai tài khoản (Orca đổi cách hoạt động sau khi cập nhật): Settings → Agents → Claude command = `~/.local/bin/claude-acme`.

**Lưu ý:** chạy song song dùng cờ chuẩn của Electron `--user-data-dir`. Đây **không phải tính năng chính thức** của Orca. Hai instance dùng chung thư mục hook `~/.orca/agent-hooks` (chỉ là script giống nhau, không xung đột). Sau mỗi lần Orca cập nhật lớn, mở lại để kiểm tra.

Hai cách chính thức của Orca nếu sau này cách trên gặp vấn đề:
1. **Nhiều tài khoản Claude trong một Orca** ("Claude managed accounts", chọn tài khoản cho từng chat): tìm trong Settings của Orca. Phù hợp khi cả hai đều là tài khoản đăng nhập Claude.
2. **Profile của Orca** (bật bằng `ORCA_MULTI_PROFILE_UI=1`, đang ẩn/beta): mỗi profile có settings và projects riêng, nhưng **mỗi lúc chỉ dùng một** (đổi profile thì Orca khởi động lại).

### 7.2 Đăng nhập CLI bằng Chrome profile (đổi tài khoản khi hết quota)

`chrome-profile` quyết định trình duyệt mở login ở Chrome profile nào. Profile terminal và Claude giữ nguyên, chỉ đổi tài khoản mà bạn bấm Authorize. Lựa chọn này dùng chung cho mọi terminal, không phụ thuộc thư mục.

```zsh
chrome-profile list               # các profile Chrome (● = đang chọn)
chrome-profile use acc2@gmail.com # hoặc 1 phần tên/email, vd: chrome-profile use acc2
chrome-profile                    # chọn bằng fzf
gh auth login                     # tool đọc $BROWSER → Chrome tự mở đúng profile acc2
```

Claude Code (`/login`) **không đọc `$BROWSER`**, nó luôn mở trình duyệt mặc định. Vì vậy: chạy `/login`, đóng tab vừa tự mở, copy link mà `/login` hiện ra, chạy `chrome-profile open` (đọc link từ clipboard) ở terminal khác → Authorize trong profile acc2. Nếu `/login` yêu cầu dán code thì dán vào lại Claude.

- zsh đặt `BROWSER=chrome-profile` (không đặt khi đang SSH hoặc khi bạn đã tự đặt `BROWSER`). Các tool đọc `$BROWSER` sẽ tự mở đúng profile: `gh auth login`, `gcloud auth login`, `az login`, `aws sso login`, tool viết bằng Python…
- Các tool khác cũng bỏ qua `$BROWSER` thì làm như trên: copy link login rồi chạy `chrome-profile open` (đọc từ clipboard), hoặc `chrome-profile open <url>`.
- `/login` sẽ **thay** phiên đăng nhập hiện tại. Muốn quay lại tài khoản cũ thì `chrome-profile use <cũ>` rồi `/login` lần nữa.
- Danh sách profile đọc từ `Local State` của Chrome, không cần đăng ký trước. `chrome-profile clear` để quay về profile mặc định của Chrome.
- Xem điều khoản của nhà cung cấp về việc dùng nhiều tài khoản. Đừng dùng tài khoản công ty cho việc cá nhân.

---

## 8. VS Code
- Settings và keybindings là **symlink về repo**. Đổi setting trong giao diện VS Code nghĩa là repo đổi theo, nên nhớ commit.
- Thêm extension: thêm id vào `vscode/extensions.txt` (lấy id bằng `code --list-extensions`), rồi `dotfiles install vscode`.
- Không bật Settings Sync của VS Code (sẽ đá nhau với symlink).
- **Profile theo công ty**: mỗi công ty đã onboard có một VS Code profile cùng tên. Profile này dùng chung settings, keybindings, snippets với profile Default (vẫn là symlink về repo) nhưng có **bộ extension riêng**.
  - `code` là wrapper giống `claude`/`orca`: mở thư mục (hoặc path truyền vào) nằm trong thư mục công ty, kể cả thư mục con, thì thêm `--profile <cty>`. Có flag (`--list-extensions`, `--profile …`) hoặc đang ở terminal của VS Code thì chạy nguyên.
  - VS Code nhớ profile theo folder: mở một lần đúng profile thì lần sau mở từ Recent/Dock vẫn đúng. Profile đang dùng hiện ở biểu tượng bánh răng góc dưới trái.
  - Cài extension trong giao diện → vào profile của cửa sổ đang mở. Muốn có ở mọi profile: chuột phải extension → **Apply Extension to all Profiles**.
  - Extension trong `vscode/extensions.txt` được cài vào Default **và** mọi profile công ty. Extension riêng của công ty chỉ nằm trên máy, máy mới phải cài lại: `code --profile acme --install-extension <id>`.
  - Lệnh tay: `code-profile list`, `code-profile ensure acme ~/Workspace/acme` (tạo lại / gán lại các folder đã mở vào profile), `code-profile remove acme`. Tạo/xoá profile cần **đóng VS Code** (VS Code ghi đè `storage.json` khi đang chạy).
- **RAM**: mọi extension chạy chung một process `Code Helper (Plugin)` (extension host), cộng các language server con. Thấy nặng: `Cmd+Shift+P` → **Developer: Open Process Explorer** (RAM từng process) và **Developer: Show Running Extensions**; chuột phải → *Disable (Workspace)* để thử tắt. Settings sẵn đã bỏ theo dõi `node_modules`, `.venv`, `target`…, XML chạy bản native (không Java), tắt CodeLens của GitLens.
- `$EDITOR` là `code --wait`: `git commit`, `dotfiles edit` đều mở VS Code. Khi SSH vào máy khác thì dùng vim.

---

## 9. Tuỳ biến

| Muốn | Sửa ở đâu | Áp dụng |
|---|---|---|
| Thêm tool CLI | `packages/Brewfile`, `apt.txt`, `dnf.txt`, `pacman.txt`, `windows/winget.txt` | `dotfiles install packages` |
| Thêm alias / hàm | `home/.config/zsh/aliases.zsh`, `functions.zsh` (+ `windows/profile.ps1`) | `src` |
| Thứ chỉ máy này cần | `~/.zshrc.local`, `~/.profile.local.ps1` | `src` |
| Version node/python mặc định | `home/.config/mise/config.toml` | `mise install` |
| Theme màu | `dotfiles theme <tên>` (chỉ máy này, không sửa repo) | tab mới |
| Thêm theme | copy 1 file trong `themes/`, đổi mã màu | `dotfiles theme <tên-mới>` |
| Prompt (bố cục) | `home/.config/starship.toml` | `dotfiles theme apply` |
| Thêm module mới | tạo `scripts/<tên>.sh` (copy một module có sẵn), thêm vào `DEFAULT_MODULES` trong `install.sh` | `dotfiles install <tên>` |

Sửa xong: `git commit && git push`, rồi trên máy khác `dotfiles update`.

### Theme màu
```sh
dotfiles theme                    # danh sách, * = đang dùng
dotfiles theme tokyo-night        # đổi: prompt + fzf + bat + iTerm cùng lúc
```
Có sẵn: `catppuccin-mocha` (mặc định), `catppuccin-latte` (nền sáng), `tokyo-night`, `nord`, `gruvbox-dark`, `rose-pine`.
- Lựa chọn lưu ở `~/.config/dotfiles/theme/` → mỗi máy một theme, repo không đổi.
- iTerm: chọn profile **dotfiles** một lần (Settings → Profiles → Other Actions → Set as Default); sau đó đổi theme là iTerm đổi màu ngay.
- Terminal trong Orca và VS Code dùng theme riêng của app (chỉnh trong Settings của app đó).

---

## 10. Bảo trì trong 5 năm

### Lịch
| Khi nào | Việc | Lệnh |
|---|---|---|
| Hằng tuần (hoặc khi nhớ) | lấy config mới | `dotfiles update` |
| Hằng tháng | nâng cấp tool | `dotfiles upgrade` |
| Hằng quý | backup vault, kiểm tra máy | `bwx backup` · `dotfiles doctor` · `remote doctor` |
| Hằng năm | dọn dẹp: bỏ tool không dùng, đổi mật khẩu quan trọng, xem lại `claude/CLAUDE.md` | |
| Đổi máy | mục 2 + checklist | |
| Đổi công ty | `dotfiles offboard <cũ>` rồi `dotfiles onboard <mới>` | |

### Nguyên tắc để bộ này không mục
1. **Dùng chuẩn chung, lớp bọc mỏng.** `bwx` chỉ gọi `bw`, `remote` chỉ ghi SSH config chuẩn. Nếu một lớp bọc hỏng thì công cụ gốc vẫn chạy.
2. **Mỗi công cụ được nhắc tới ở đúng 1–2 chỗ.** Khi một tool bị khai tử, thay thế ở:

   | Tool | Sửa ở |
   |---|---|
   | gói CLI (eza, bat…) | `packages/*`, `windows/winget.txt`, `aliases.zsh` |
   | starship | `home/.zshrc` (dòng cuối), `starship.toml`, `windows/profile.ps1` |
   | mise | `scripts/runtimes.sh`, `tools.zsh` |
   | Bitwarden | `bin/bwx` (chỉ file này gọi `bw`) |
   | Tailscale | `bin/remote` (`tailscale_bin`), `scripts/remote.sh` |
   | Claude Code | `claude/*`, `scripts/claude.sh` |

3. **Có test.** CI (GitHub Actions) chạy shellcheck, test `bwx`/`remote` trên bash 3.2 (macOS) và bash 5, và thử cài trên Ubuntu/macOS/Fedora/Windows mỗi lần push. CI đỏ thì đừng `dotfiles update` trên máy khác.
4. **Config máy riêng không vào repo** (`*.local`, `profiles.conf`). Repo luôn public-safe.

---

## 11. Xử lý sự cố

| Triệu chứng | Cách xử lý |
|---|---|
| Không biết bắt đầu từ đâu | `dotfiles doctor` |
| Shell lỗi sau khi sửa config | `zsh -f` (shell trống) → sửa file → `src`. Hoặc khôi phục bản cũ từ `~/.dotfiles-backup/` |
| Lệnh mới không tìm thấy | mở terminal mới. Kiểm tra `~/.local/bin` có trong PATH |
| `bwx`: "vault đang khoá" trong script/CI | chạy `bwx unlock` trong terminal trước (phiên dùng chung 8h) |
| `bwx`: không thấy item vừa tạo trên máy khác | `bwx sync` |
| `bwx inject` báo thiếu item | kiểm tra tên bằng `bwx find`; kiểm tra profile bằng `bwx profiles` |
| `remote`: không kết nối được | `remote doctor`. Máy ở nhà có đang ngủ/tắt không? Tailscale bên đó đã đăng nhập chưa (`remote ls` báo offline)? |
| `remote`: hỏi password dù đã setup | `remote setup` lại để copy key |
| Claude không theo settings mới | `dotfiles install claude`, mở phiên Claude mới |
| VS Code mất settings | settings là symlink. Kiểm tra repo còn ở đúng chỗ (`dotfiles cd`) |
| Commit bằng sai email | `dotfiles companies` xem thư mục công ty; `git config user.email` trong repo. Repo nằm ngoài thư mục công ty thì dùng email cá nhân (đúng thiết kế) |
| iTerm: "Dynamic Profiles Error … no such file" | bấm OK; chạy `dotfiles theme apply`. Profile nằm ở `~/Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json` |
| Đổi theme mà màu không đổi | mở tab mới (`exec zsh`); `echo $STARSHIP_CONFIG` phải trỏ vào `~/.config/dotfiles/theme/`. Nền/`ls` không đổi: iTerm chưa dùng profile **dotfiles** |
| Icon trong prompt hiện ô vuông | terminal chưa dùng Nerd Font: chọn profile **dotfiles** (iTerm) hoặc font "JetBrainsMono Nerd Font" trong terminal đang dùng |
| Mở shell thấy banner/thông báo lạ | script trong `~/.zshrc.local` in ra; thêm `>/dev/null` sau dòng `source` đó |
| `z <tên>`: "zoxide: no match found" | zoxide chỉ biết thư mục **đã từng `cd` vào**. `cd` vào một lần, hoặc `zoxide add ~/Workspace/sap`. Xoá đường dẫn cũ: `zoxide remove <path>` |
| `Tab` với `kubectl` không gợi ý gì | chưa bật helper k8s: thêm `source "$ZCONF/extras/k8s.zsh"` vào `~/.zshrc.local`, mở tab mới |
| Terminal lag, prompt chậm, starship báo "Scanning current directory timed out" | thường do **máy quá tải**, không phải config: xem `uptime` (load average ≫ số core) và Activity Monitor/`top` theo % CPU. Đo shell: `time zsh -i -c exit` (bình thường < 0.5s); đo prompt: `starship timings` |
| VS Code repo công ty thiếu extension công ty | cửa sổ đang ở profile Default: mở lại bằng `code .` trong thư mục đó, hoặc bánh răng góc dưới trái → Profiles → chọn `<cty>`. Chưa có profile: đóng VS Code, `code-profile ensure <cty> <thư-mục>` |
| `Code Helper (Plugin)` tốn RAM | đó là extension host: xem mục 8 (Process Explorer) để tìm extension nặng |
| MCP/setting chạy trong terminal nhưng Orca không thấy (profile `default`) | Claude đọc `~/.claude.json` khi **không** có `CLAUDE_CONFIG_DIR`, nhưng đọc `~/.claude/.claude.json` khi biến này = `~/.claude`. Từ bản này profile `default` luôn để trống biến (terminal, Orca, IDE dùng chung `~/.claude.json`). MCP lỡ thêm vào file kia: `claude mcp add-json --scope user <tên> "$(jq -c '.mcpServers["<tên>"]' ~/.claude/.claude.json)"`, rồi mở lại phiên và `/mcp` |
| Orca cá nhân nhưng agent dùng tài khoản Claude công ty | Orca được mở từ Dock/Spotlight (không có `CLAUDE_CONFIG_DIR`) nên Claude dùng `~/.claude`, mà `~/.claude` đang là profile công ty (`existing:default`). Thoát Orca, mở lại bằng `orca` / `orca-profile personal`; cho Dock: `orca-profile app personal` rồi pin **Orca Personal**. Chắc ăn nhất: Orca Settings → Agents → Claude command = `~/.local/bin/claude-personal` |
| `orca` mở sai instance | `orca` theo thư mục hiện tại; chỉ rõ bằng `orca-profile <cty>` hoặc `orca-profile personal` |
| Muốn gỡ một phần | xoá symlink tương ứng trong `$HOME`, khôi phục bản từ `~/.dotfiles-backup/` |
