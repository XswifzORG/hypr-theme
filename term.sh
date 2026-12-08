#!/bin/bash
# term.sh - terminal ใหม่: zsh + เดาคำสั่ง (ตัวหนังสือสีเทา) + สีคำสั่ง + ไอคอนไฟล์ (eza) + prompt starship ม่วงน้ำเงิน
# ใช้: curl -sL https://raw.githubusercontent.com/XswifzORG/hypr-theme/main/term.sh -o term.sh && bash term.sh
# รันซ้ำได้ ไม่ซ้อนกัน
set -e

if [ "$(id -u)" -eq 0 ]; then
  echo "อย่ารันด้วย sudo ครับ ให้รันแบบผู้ใช้ปกติ: bash term.sh"
  exit 1
fi

ME=$(id -un)
C=~/.config
B=$C/theme-backup-term

SUDO=sudo
[ -n "$TERM_SH_NOSUDO" ] && SUDO=""   # สำหรับทดสอบเท่านั้น
SKIP_CHSH=${TERM_SH_SKIP_CHSH:-}

echo "==> ติดตั้งแพ็กเกจ (ต้องใส่รหัสผ่าน sudo)"
PKGS="zsh zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search starship eza bat zoxide"
if command -v pacman >/dev/null 2>&1; then
  if ! $SUDO pacman -S --needed --noconfirm $PKGS; then
    echo "ติดตั้งไม่สำเร็จ ลอง sudo pacman -Syu แล้วรัน bash term.sh ใหม่"
    exit 1
  fi
else
  echo "คำเตือน: ไม่เจอ pacman (ไม่ใช่ Arch?) ข้ามการติดตั้งแพ็กเกจ"
fi

echo "==> สำรองไฟล์เดิมไว้ที่ $B (ครั้งแรกครั้งเดียว)"
mkdir -p "$B"
if [ ! -f "$B/.done" ]; then
  for f in .zshrc .bashrc .zprofile .profile .bash_profile; do
    if [ -e "$HOME/$f" ]; then cp -p "$HOME/$f" "$B/$f"; else touch "$B/none$f"; fi
  done
  if [ -e "$C/starship.toml" ]; then cp -p "$C/starship.toml" "$B/starship.toml"; else touch "$B/none-starship.toml"; fi
  # shell เดิมที่ตั้งไว้ในระบบ
  OLDSHELL=$(getent passwd "$ME" 2>/dev/null | cut -d: -f7)
  [ -z "$OLDSHELL" ] && OLDSHELL=/bin/bash
  echo "$OLDSHELL" > "$B/old-shell"
  touch "$B/.done"
fi
OLDSHELL=$(cat "$B/old-shell" 2>/dev/null || echo /bin/bash)

cat > "$B/restore.sh" <<EOR
#!/bin/bash
# กู้คืน terminal แบบเดิม (bash) - สร้างโดย term.sh
B="$B"
for f in .zshrc .bashrc .zprofile .profile .bash_profile; do
  if [ -f "\$B/\$f" ]; then cp -p "\$B/\$f" "\$HOME/\$f"
  elif [ -f "\$B/none\$f" ]; then rm -f "\$HOME/\$f"; fi
done
if [ -f "\$B/starship.toml" ]; then mkdir -p "$C"; cp -p "\$B/starship.toml" "$C/starship.toml"
elif [ -f "\$B/none-starship.toml" ]; then rm -f "$C/starship.toml"; fi
FI="$C/foot/foot.ini"
if [ -f "\$B/foot.ini" ]; then mkdir -p "$C/foot"; cp -p "\$B/foot.ini" "\$FI"
elif [ -f "\$B/none-foot.ini" ]; then rm -f "\$FI"
elif [ -f "\$FI" ]; then sed -i '/^# >>> term.sh$/,/^# <<< term.sh$/d' "\$FI"; fi
echo "คืนไฟล์ตั้งค่าแล้ว"
echo "กำลังเปลี่ยน shell กลับเป็น bash (ใส่รหัสผ่านถ้าถาม)"
if command -v chsh >/dev/null 2>&1; then
  sudo chsh -s /bin/bash "$ME" || chsh -s /bin/bash || echo "เปลี่ยนไม่ได้ ลองพิมพ์: sudo chsh -s /bin/bash $ME"
fi
echo "เสร็จแล้ว ออกจากระบบแล้วเข้าใหม่ (log out/in) เพื่อกลับไปใช้ bash"
EOR
chmod +x "$B/restore.sh"

echo "==> ย้ายประวัติคำสั่งจาก bash ไป zsh"
if [ -f ~/.bash_history ] && [ ! -f "$B/.history-imported" ]; then
  # ข้ามบรรทัดเวลาแบบ #1234567890 ของ bash
  grep -v '^#[0-9]\{9,\}$' ~/.bash_history >> ~/.zsh_history 2>/dev/null || true
  touch "$B/.history-imported"
  echo "ย้ายประวัติแล้ว"
fi

echo "==> เขียน ~/.zshrc"
mkdir -p "$C" ~/.cache
cat > ~/.zshrc <<'EOF'
# >>> term.sh zshrc (สร้างโดย term.sh - รัน term.sh ใหม่จะเขียนทับไฟล์นี้)
# ---------- ประวัติคำสั่ง ----------
HISTFILE=~/.zsh_history
HISTSIZE=20000
SAVEHIST=20000
setopt APPEND_HISTORY SHARE_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS
setopt INTERACTIVE_COMMENTS

# ---------- ตัวเลือก ----------
setopt AUTO_CD            # พิมพ์ชื่อโฟลเดอร์แล้ว Enter = เข้าโฟลเดอร์นั้น
setopt NO_BEEP

# ---------- เติมคำด้วย Tab (ไม่สนตัวพิมพ์เล็ก/ใหญ่ + เมนูเลือก) ----------
autoload -Uz compinit
# ใช้ cache ถ้าไม่เก่าเกิน 24 ชม. (เปิดเร็วขึ้น) ไม่งั้นสร้างใหม่
_zdump=${ZDOTDIR:-$HOME}/.zcompdump
if [[ -s $_zdump && -z $(find "$_zdump" -mmin +1440 2>/dev/null) ]]; then
  compinit -C -d "$_zdump"
else
  compinit -d "$_zdump"
fi
unset _zdump
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{#b48cff}%d%f'
zmodload zsh/complist
bindkey -M menuselect '^[[Z' reverse-menu-complete

# ---------- ปุ่ม ----------
bindkey -e
# Home / End / Delete
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# ---------- สี ----------
autoload -Uz colors && colors

# ---------- alias ----------
if command -v eza >/dev/null 2>&1; then
  alias ls='eza --icons --group-directories-first'
  alias ll='eza -lh --icons --group-directories-first'
  alias la='eza -lah --icons --group-directories-first'
  alias tree='eza --tree --icons --group-directories-first'
  alias lt='eza --tree --level=2 --icons --group-directories-first'
else
  alias ls='ls --color=auto --group-directories-first'
  alias ll='ls -lh --color=auto --group-directories-first'
  alias la='ls -lah --color=auto --group-directories-first'
fi
if command -v bat >/dev/null 2>&1; then
  alias cat='bat --paging=never --style=plain'
elif command -v batcat >/dev/null 2>&1; then
  alias cat='batcat --paging=never --style=plain'
fi
alias grep='grep --color=auto'

# แก้คำที่พิมพ์ผิดบ่อย
alias sl='ls'
alias ks='ls'
alias cd..='cd ..'
alias ..='cd ..'
alias ...='cd ../..'
alias claer='clear'
alias clea='clear'
alias exti='exit'
alias eixt='exit'

# ---------- แก้คำสั่งผิดอัตโนมัติ (ถามก่อนแก้) ----------
# เช่น pcaman -> pacman  จะถามว่า "แก้เป็น pacman ไหม [nyae]?"
setopt CORRECT

# ---------- ปลั๊กอิน ----------
# หาไฟล์ปลั๊กอิน (Arch อยู่ที่ /usr/share/zsh/plugins)
_term_src() { local f; for f in "$@"; do [[ -r $f ]] && { source "$f"; return 0; }; done; return 1; }

# เดาคำสั่งจากประวัติ (ตัวหนังสือสีเทา) กดลูกศรขวาเพื่อรับ
_term_src /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
          /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6c6880'
ZSH_AUTOSUGGEST_STRATEGY=(history)   # เดาจากคำสั่งที่เคยพิมพ์เท่านั้น
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=40

# ลูกศรขึ้น/ลง = ค้นประวัติจากคำที่พิมพ์ไปแล้ว
_term_src /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh \
          /usr/share/zsh-history-substring-search/zsh-history-substring-search.zsh \
          /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.plugin.zsh
if (( ${+widgets[history-substring-search-up]} )); then
  bindkey '^[[A' history-substring-search-up
  bindkey '^[OA' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
  bindkey '^[OB' history-substring-search-down
  HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND='bg=#3a2f55,fg=#ffffff,bold'
  HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND='bg=#5a2030,fg=#ffffff,bold'
fi

# zoxide: กระโดดไปโฟลเดอร์ที่เคยเข้าบ่อย (พิมพ์  z  ชื่อโฟลเดอร์)
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

# prompt starship (ม่วง/น้ำเงิน)
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
else
  PROMPT='%F{#b48cff}%~%f %F{#7aa2ff}❯%f '
fi

# สีคำสั่ง: เขียว = มีคำสั่งนี้, แดง = ไม่เจอคำสั่ง  (ต้องอยู่ท้ายสุด)
_term_src /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
          /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
typeset -gA ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[command]='fg=#7ee0a4'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=#7ee0a4'
ZSH_HIGHLIGHT_STYLES[alias]='fg=#7ee0a4'
ZSH_HIGHLIGHT_STYLES[function]='fg=#7ee0a4'
ZSH_HIGHLIGHT_STYLES[hashed-command]='fg=#7ee0a4'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#ff6b81,bold'
ZSH_HIGHLIGHT_STYLES[path]='fg=#9bbaff,underline'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#ffd479'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#ffd479'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=#b48cff'
ZSH_HIGHLIGHT_STYLES[reserved-word]='fg=#b48cff'

# ---------- fastfetch ตอนเปิด terminal ----------
TERM_SH_FASTFETCH=1
if [[ $TERM_SH_FASTFETCH == 1 && -o interactive && -t 1 ]] && command -v fastfetch >/dev/null 2>&1; then
  fastfetch
fi
# <<< term.sh zshrc
EOF

echo "==> เขียน ~/.config/starship.toml"
cat > "$C/starship.toml" <<'EOF'
# >>> term.sh starship (สร้างโดย term.sh)
"$schema" = 'https://starship.rs/config-schema.json'
add_newline = false
command_timeout = 300
scan_timeout = 20
format = "$directory$git_branch$character"

[directory]
style = "bold #b48cff"
format = "[$path]($style)[$read_only]($read_only_style) "
truncation_length = 3
truncate_to_repo = false
truncation_symbol = "…/"
read_only = " "
read_only_style = "#ff6b81"

[git_branch]
style = "bold #7aa2ff"
symbol = " "
format = "[$symbol$branch]($style) "

[character]
success_symbol = "[❯](bold #7aa2ff)"
error_symbol = "[❯](bold #ff6b81)"
vimcmd_symbol = "[❮](bold #7ee0a4)"
# <<< term.sh starship
EOF

echo "==> ให้ foot เปิด zsh ทันที (ไม่ต้อง log out)"
FI=$C/foot/foot.ini
mkdir -p "$C/foot"
if [ ! -f "$B/.foot-saved" ]; then
  if [ -e "$FI" ]; then cp -p "$FI" "$B/foot.ini"; else touch "$B/none-foot.ini"; fi
  touch "$B/.foot-saved"
fi
touch "$FI"
sed -i '/^# >>> term.sh$/,/^# <<< term.sh$/d' "$FI"
if grep -q '^\[main\]' "$FI"; then
  sed -i '/^\[main\]/a # >>> term.sh\nshell=/usr/bin/zsh\n# <<< term.sh' "$FI"
else
  { printf '[main]\n# >>> term.sh\nshell=/usr/bin/zsh\n# <<< term.sh\n\n'; cat "$FI"; } > "$FI.tmp" && mv "$FI.tmp" "$FI"
fi

echo "==> ตั้ง zsh เป็น shell หลัก"
if [ -x /usr/bin/zsh ]; then
  grep -qx /usr/bin/zsh /etc/shells 2>/dev/null || echo /usr/bin/zsh | $SUDO tee -a /etc/shells >/dev/null
  CUR=$(getent passwd "$ME" 2>/dev/null | cut -d: -f7)
  if [ "$CUR" = "/usr/bin/zsh" ]; then
    echo "เป็น zsh อยู่แล้ว"
  elif [ -n "$SKIP_CHSH" ]; then
    echo "(ข้าม chsh)"
  elif command -v chsh >/dev/null 2>&1; then
    $SUDO chsh -s /usr/bin/zsh "$ME" || chsh -s /usr/bin/zsh \
      || echo "คำเตือน: เปลี่ยน shell ไม่ได้ ลองพิมพ์: sudo chsh -s /usr/bin/zsh $ME"
  fi
else
  echo "คำเตือน: ไม่เจอ /usr/bin/zsh"
fi

echo "==> ตรวจไฟล์"
zsh -n ~/.zshrc && echo "zshrc OK" || echo "คำเตือน: zshrc มีปัญหา กู้คืนด้วย bash $B/restore.sh"
if command -v starship >/dev/null 2>&1; then
  (cd ~ && STARSHIP_CONFIG=$C/starship.toml starship print-config >/dev/null 2>&1) && echo "starship OK" || echo "คำเตือน: starship.toml อาจผิดรูปแบบ"
fi

echo
echo "เสร็จแล้ว! ติดตั้ง terminal แบบใหม่เรียบร้อย"
echo "ปิด terminal แล้วเปิดใหม่ (Super+Q) หรือออกจากระบบแล้วเข้าใหม่ เพื่อใช้ zsh"
echo
echo "วิธีใช้:"
echo "  - พิมพ์ไปเรื่อยๆ จะมีตัวหนังสือสีเทาโผล่มาเดาคำสั่ง กด ลูกศรขวา เพื่อรับ"
echo "  - คำสั่งสีเขียว = มีคำสั่งนี้ / สีแดง = พิมพ์ผิดหรือไม่มีคำสั่งนี้"
echo "  - กด Tab เพื่อเลือกคำเติม อีกทีเพื่อเลื่อนในเมนู"
echo "  - ลูกศรขึ้น/ลง = หาคำสั่งเก่าที่ขึ้นต้นด้วยคำที่พิมพ์"
echo "  - ls ll la tree = แสดงไฟล์พร้อมไอคอน / cat = แสดงไฟล์มีสี (ใช้ \\cat ถ้าอยากได้ cat ธรรมดา)"
echo "  - z ชื่อโฟลเดอร์ = กระโดดไปโฟลเดอร์ที่เคยเข้าบ่อย"
echo
echo "สำรองไฟล์เดิมไว้ที่ $B"
echo "ถ้าอยากกลับไปใช้ bash แบบเดิม พิมพ์: bash $B/restore.sh"
