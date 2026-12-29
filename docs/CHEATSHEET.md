# Cheat sheet  ·  `dotfiles help <mục>` để xem 1 mục  ·  `dotfiles guide` để đọc hướng dẫn đầy đủ

## dotfiles — chỉ cần nhớ lệnh này
| Lệnh | Làm gì |
|---|---|
| `dotfiles help [mục]` | bảng này (vd: `dotfiles help git`) |
| `dotfiles guide` | hướng dẫn đầy đủ |
| `dotfiles doctor` | kiểm tra máy: thiếu tool, link hỏng, chưa login… |
| `dotfiles update` | kéo config mới từ GitHub + áp dụng (nhanh, an toàn) |
| `dotfiles upgrade` | nâng cấp mọi tool: brew/apt, mise, claude, VS Code ext |
| `dotfiles onboard <cty>` / `offboard` | thêm / gỡ công ty (xem `dotfiles help công ty`) |
| `dotfiles install <module>` | cài lại 1 phần: `shell git runtimes secrets remote vscode claude orca k8s vim` |
| `dotfiles theme` / `dotfiles theme <tên>` | xem / đổi theme màu (prompt, fzf, bat, iTerm): catppuccin-mocha, catppuccin-latte, tokyo-night, nord, gruvbox-dark, rose-pine |
| `dotfiles theme apply` | tạo lại file theme (sau khi sửa `starship.toml` hoặc file trong `themes/`) |
| `dotfiles edit` / `dotfiles cd` | mở repo trong editor / nhảy vào repo |
| `src` | nạp lại shell sau khi sửa config |

## công ty — profile personal có sẵn khi cài, công ty thì onboard
| Lệnh | Làm gì |
|---|---|
| `dotfiles onboard <cty>` | vào công ty mới: thư mục, git email, Claude, Bitwarden, **Orca riêng + VS Code profile (tự tạo)** |
| `dotfiles profiles` | personal + các công ty đã onboard |
| `dotfiles offboard <cty>` | nghỉ việc: xoá sạch mọi thứ của công ty khỏi máy |

## shell — di chuyển & tìm kiếm
| Lệnh | Làm gì |
|---|---|
| `z <từ>` | nhảy tới thư mục hay dùng (vd: `z dotf`) |
| `zi` | chọn thư mục bằng fzf |
| `→` / `Ctrl-E` | nhận gợi ý chữ xám (từ history); `Ctrl-→` nhận từng từ |
| `Ctrl-R` | tìm lệnh cũ (fzf) |
| `Ctrl-T` / `Alt-C` | chèn đường dẫn file / cd vào thư mục (fzf) |
| `Tab` | gợi ý có preview (fzf-tab), `,` `.` đổi nhóm |
| `↑` `↓` | tìm lệnh cũ bắt đầu bằng phần đã gõ |
| `fo` | tìm file → mở trong editor |
| `rg <chữ>` / `fd <tên>` | tìm nội dung / tìm file |
| `ll` `la` `lt` | liệt kê (có git status) / cả file ẩn / dạng cây |
| `mkcd <dir>` | tạo thư mục rồi cd vào |
| `extract <file>` | giải nén mọi định dạng |
| `port <n>` / `killport <n>` | ai đang chiếm port / kill nó |
| `serve [port]` | web server tĩnh cho thư mục hiện tại |
| `c` | mở thư mục hiện tại trong VS Code |

## git
| Lệnh | Làm gì |
|---|---|
| `gs` `gd` `gl` | status / diff / log dạng cây |
| `ga` `gc` `gp` `gpl` | add / commit / push / pull --rebase |
| `gsw <br>` / `fbr` | chuyển branch / chọn branch bằng fzf |
| `gnew <br>` | tạo branch mới + push lên origin |
| `gundo` | huỷ commit cuối, giữ nguyên thay đổi |
| `gclean` | xoá các branch local đã merge |
| `git wip` | commit nhanh mọi thứ với message "wip" |
| `git amend` | gộp thay đổi vào commit trước (giữ message) |
| `git difftool` / `git mergetool` | xem diff / giải conflict trong VS Code |

## claude — Claude Code
| Lệnh | Làm gì |
|---|---|
| `cc` / `ccc` / `ccr` | mở Claude / tiếp tục phiên trước / chọn phiên cũ |
| `claude` trong thư mục công ty | tự dùng tài khoản công ty (sau `dotfiles onboard`) |
| `claude-<cty>` | gọi Claude công ty từ bất kỳ đâu |
| `orca` | mở đúng app Orca: trong thư mục công ty → Orca công ty, chỗ khác → Orca cá nhân |
| `orca open --new-window <repo>` | mở 1 project trong cửa sổ Orca mới |
| `orca status` | Orca có đang chạy không |
| `orca-profile <cty> [lệnh orca…]` | chỉ rõ instance khi đứng ở chỗ khác, vd `orca-profile acme open --new-window api` |
| `orca-profile` | liệt kê các instance |
| `claude-personal` | Claude personal (là mặc định ngoài thư mục công ty) |
| `chrome-profile use <email\|tên>` | login trên trình duyệt (`/login`, `gh auth login`…) mở ở Chrome profile này, vd đổi tài khoản khi hết quota |
| `chrome-profile` / `list` | chọn bằng fzf / xem profile đang chọn (●) |
| `chrome-profile open` | mở link login trong clipboard bằng profile đã chọn (dùng cho `/login` của Claude, vì nó bỏ qua `$BROWSER`) |
| `/usage` `/cost` `/context` | xem hạn mức / chi phí / context (trong Claude) |
| `/plugin` | duyệt & cài plugin |
| `/commit` `/commit-push-pr` | commit / tạo PR (plugin commit-commands) |
| `/memory` | sửa CLAUDE.md |
| `Shift+Tab` | đổi chế độ quyền (default → accept edits → plan) |
| `Esc Esc` | quay lại tin nhắn trước |
| `CLAUDE_NOTIFY=0 claude` | tắt thông báo desktop cho phiên này |

## bitwarden — bwx
| Lệnh | Làm gì |
|---|---|
| `bwx` | chọn item bằng fzf → copy password |
| `bwx <tên>` | copy password (tự xoá clipboard sau 30s) |
| `bwx <tên> user\|otp\|url` | copy username / mã 2FA / url |
| `bwx get <tên> [gì]` | in ra màn hình (dùng trong script) |
| `bwx find <từ>` / `bwx show <tên>` | tìm / xem chi tiết (không lộ password) |
| `bwx gen [len]` / `bwx gen --words` | tạo password / passphrase |
| `bwx add <tên> [user] [url]` | tạo login mới |
| `bwx set KEY=VALUE …` | lưu secret cho repo đang đứng (item `env/<tên repo>`) |
| `bwx import-env .env` | nhập cả file .env vào item của repo |
| `bwx load` | nạp secret của repo vào shell hiện tại |
| `bwx run -- <lệnh>` | chạy lệnh với secret, không để lại trong shell |
| `bwx project` | xem item của repo hiện tại |
| (thêm `env/<tên>` sau lệnh) | dùng item khác: `bwx load env/shared`, `bwx set env/x A=1` |
| `bwx unlock` / `bwx lock` / `bwx sync` | mở khoá (8h) / khoá / đồng bộ |
| `bwx backup` | export mã hoá (làm mỗi quý) |
| `bwx inject` | sinh `.env`, `config.yaml`… từ các file `*.tpl` (placeholder `{{bw:#FIELD}}` = item của repo, `{{bw:item#FIELD}}`) |
| `bwx dotenv > .env` | ghi cả item của repo ra file .env |
| `bwx -p <cty> <lệnh>` | dùng vault công ty (trong thư mục công ty thì tự chọn) |
| `bwx profiles` | đang ở profile nào (tự chọn theo thư mục) |

## remote — truy cập máy ở nhà
| Lệnh | Làm gì |
|---|---|
| `remote host` | (chạy 1 lần TRÊN máy ở nhà) bật SSH, chống ngủ, khoá password |
| `remote setup` | (chạy 1 lần trên laptop) chọn máy, tạo & copy key |
| `remote` / `ssh home` | vào shell máy ở nhà |
| `remote code [thư mục]` | VS Code mở thẳng vào máy ở nhà |
| `remote claude [thư mục]` | Claude Code chạy trên máy ở nhà |
| `remote push <file> [đích]` / `remote pull <file> [local]` | copy lên / về |
| `remote screen` | điều khiển màn hình (Screen Sharing / RDP) |
| `remote ls` / `remote doctor` | máy nào online / kiểm tra kết nối |
| `remote update` | cập nhật dotfiles trên máy ở nhà |

## runtimes — mise (node, python, java…)
| Lệnh | Làm gì |
|---|---|
| `mise use node@22` | dùng node 22 cho dự án hiện tại (ghi `mise.toml`) |
| `mise use -g python@3.13` | đổi version mặc định toàn máy |
| `mise ls` / `mise ls-remote node` | đang dùng gì / có version nào |
| `mise install` | cài đủ version mà dự án yêu cầu |
| `mise run <task>` | chạy task định nghĩa trong `mise.toml` |

## k8s
| Lệnh | Làm gì |
|---|---|
| `source "$ZCONF/extras/k8s.zsh"` | bật helper + completion kubectl (thêm 1 lần vào `~/.zshrc.local`) |
| `k` | kubectl |
| `kctx` / `kns` | đổi cluster / namespace |
| `k9s` | giao diện terminal cho cluster |
| `start_port_forward <svc> <port> <local> [ns]` | port-forward tự kết nối lại |
| `stop_port_forward` | dừng tất cả port-forward ở trên |

## vscode
| Phím | Làm gì |
|---|---|
| `Cmd/Ctrl+P` / `Cmd/Ctrl+Shift+P` | mở file / command palette |
| `` Ctrl+` `` / `` Ctrl+Shift+` `` | bật/tắt terminal / terminal mới |
| `Cmd+Space` (macOS) | gợi ý code |
| `code .` | trong thư mục công ty tự mở bằng profile công ty (extension riêng) |
| `code-profile list` / `ensure <cty> <dir>` | xem / tạo lại VS Code profile công ty (đóng VS Code trước) |
| `Cmd+Shift+P` → Open Process Explorer | xem extension / language server nào tốn RAM |
| `code --wait` | là `$EDITOR`: git commit, `dotfiles edit`… mở trong VS Code |
