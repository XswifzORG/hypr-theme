#!/bin/bash
# d.sh - Minimal floating-bar desktop for Hyprland (waybar + foot + fuzzel + mako + fastfetch)
# ใช้: curl -sL https://raw.githubusercontent.com/XswifzORG/hypr-theme/main/d.sh -o d.sh && bash d.sh
set -e

BAR_H=34   # ความสูงแถบ (px) แก้ได้ แล้วรันสคริปต์ใหม่
C=~/.config
B=$C/theme-backup-$(date +%Y%m%d-%H%M%S)

echo "==> ติดตั้งแพ็กเกจ (ต้องใส่รหัสผ่าน sudo)"
if ! sudo pacman -S --needed --noconfirm waybar ttf-jetbrains-mono-nerd fastfetch nwg-look foot thunar; then
  echo "ติดตั้งไม่สำเร็จ ลอง sudo pacman -Syu แล้วรัน bash d.sh ใหม่"
  exit 1
fi
fc-cache -f >/dev/null 2>&1 || true

echo "==> สำรองไฟล์เดิมไว้ที่ $B"
mkdir -p "$B/hypr" "$C/waybar" "$C/foot" "$C/fuzzel" "$C/mako" "$C/fastfetch" "$C/hypr"
for f in waybar foot fuzzel mako fastfetch; do cp -r "$C/$f" "$B/" 2>/dev/null || true; done
cp "$C/hypr/hyprland.lua" "$B/hypr/" 2>/dev/null || true
cat > "$B/restore.sh" <<EOR
#!/bin/bash
for f in waybar foot fuzzel mako fastfetch; do
  [ -d "$B/\$f" ] && cp -r "$B/\$f/." "$C/\$f/"
done
[ -f "$B/hypr/hyprland.lua" ] && cp "$B/hypr/hyprland.lua" "$C/hypr/hyprland.lua"
hyprctl reload >/dev/null 2>&1 || true
pkill waybar || true
(setsid waybar >/dev/null 2>&1 &)
echo "กู้คืนเรียบร้อย"
EOR

echo "==> เขียนไฟล์ waybar"
base64 -d > "$C/waybar/logo.png" <<'EOF'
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
EOF

cat > "$C/waybar/gpu.sh" <<'EOF'
#!/bin/sh
for f in /sys/class/drm/card*/device/gpu_busy_percent; do
  [ -r "$f" ] && { cat "$f"; exit 0; }
done
echo 0
EOF
chmod +x "$C/waybar/gpu.sh"

cat > "$C/waybar/config.jsonc" <<'EOF'
{
  "layer": "top",
  "position": "bottom",
  "height": __H__,
  "margin-left": 12,
  "margin-right": 12,
  "margin-bottom": 12,
  "spacing": 4,
  "modules-left": ["image#logo", "custom/search", "hyprland/workspaces"],
  "modules-center": ["custom/term", "custom/files", "custom/web", "custom/steam", "custom/settings"],
  "modules-right": ["cpu", "memory", "custom/gpu", "network", "pulseaudio", "battery", "clock"],
  "image#logo": { "path": "__HOME__/.config/waybar/logo.png", "size": 26, "tooltip": false, "on-click": "fuzzel" },
  "custom/search": { "format": "Search                  \uf002", "tooltip": false, "on-click": "fuzzel" },
  "hyprland/workspaces": { "format": "{id}", "on-click": "activate", "all-outputs": true, "persistent-workspaces": { "*": 4 } },
  "custom/term": { "format": "\uf120", "tooltip": false, "on-click": "foot" },
  "custom/files": { "format": "\uf07b", "tooltip": false, "on-click": "thunar" },
  "custom/web": { "format": "\uf268", "tooltip": false, "on-click": "chromium" },
  "custom/steam": { "format": "\uf1b6", "tooltip": false, "on-click": "steam" },
  "custom/settings": { "format": "\uf013", "tooltip": false, "on-click": "nwg-look" },
  "cpu": { "format": "CPU {usage}%", "interval": 2, "tooltip": false },
  "memory": { "format": "RAM {used:0.1f}G", "interval": 3, "tooltip": false },
  "custom/gpu": { "exec": "__HOME__/.config/waybar/gpu.sh", "interval": 2, "format": "GPU {}%", "tooltip": false },
  "network": { "format-wifi": "\uf1eb", "format-ethernet": "\uf0ac", "format-disconnected": "\uf071", "tooltip-format-wifi": "{essid} {signalStrength}%", "tooltip-format-ethernet": "{ifname}" },
  "pulseaudio": { "format": "{icon}", "format-muted": "\uf026", "format-icons": { "default": ["\uf027", "\uf028"] }, "scroll-step": 5, "tooltip-format": "{volume}%", "on-click": "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
  "battery": { "format": "{icon}", "format-charging": "\uf0e7", "format-plugged": "\uf1e6", "format-icons": ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"], "tooltip-format": "{capacity}%", "states": { "warning": 25, "critical": 10 } },
  "clock": { "format": "{:%H:%M}", "tooltip-format": "{:%A %d %B %Y}" }
}
EOF
sed -i "s|__HOME__|$HOME|g; s|__H__|$BAR_H|g" "$C/waybar/config.jsonc"

cat > "$C/waybar/style.css" <<'EOF'
* { font-family: "JetBrainsMono Nerd Font"; font-size: 13px; border: none; border-radius: 0; box-shadow: none; text-shadow: none; min-height: 0; }
window#waybar { background: rgba(28, 26, 34, 0.85); border-radius: 18px; color: #f2f1f7; }
tooltip { background: #1c1a22; border-radius: 10px; }
tooltip label { color: #f2f1f7; }
#image { margin: 0 6px 0 4px; }
#custom-search { background: #2f2d39; color: #bdbbca; border-radius: 14px; padding: 0 14px; margin: 4px 8px 4px 4px; }
#custom-search:hover { background: #3d3b48; }
#workspaces button { background: none; background-image: none; color: #a8a6b5; padding: 0 9px; margin: 4px 1px; border-radius: 12px; }
#workspaces button:hover { background: rgba(255, 255, 255, 0.14); color: #ffffff; }
#workspaces button.active { background: #ffffff; color: #1c1a22; font-weight: bold; }
#custom-term, #custom-files, #custom-web, #custom-steam, #custom-settings { color: #ffffff; font-size: 17px; padding: 0 12px; margin: 3px 2px; border-radius: 12px; }
#custom-term:hover, #custom-files:hover, #custom-web:hover, #custom-steam:hover, #custom-settings:hover { background: rgba(255, 255, 255, 0.14); }
#cpu, #memory, #custom-gpu { color: #d4d2de; font-size: 10px; padding: 0 5px; }
#network, #pulseaudio, #battery { color: #ffffff; font-size: 15px; padding: 0 8px; }
#battery.warning:not(.charging) { color: #ffd479; }
#battery.critical:not(.charging) { color: #ff7a7a; }
#clock { color: #ffffff; padding: 0 14px 0 8px; }
EOF

echo "==> เขียนไฟล์ foot / fuzzel / mako"
cat > "$C/foot/foot.ini" <<'EOF'
[main]
font=JetBrainsMono Nerd Font:size=10
pad=12x12

[colors-dark]
background=1b1821
foreground=e8e6f0
regular0=1b1821
regular1=ff6b81
regular2=7ee0a4
regular3=ffd479
regular4=7aa2ff
regular5=b266ff
regular6=6fe0e0
regular7=e8e6f0
bright0=5d5a6b
bright1=ff8fa0
bright2=9af0bb
bright3=ffe29a
bright4=9bbaff
bright5=c98cff
bright6=8ff0f0
bright7=ffffff
EOF

cat > "$C/fuzzel/fuzzel.ini" <<'EOF'
[main]
font=JetBrainsMono Nerd Font:size=12
width=40
lines=10
horizontal-pad=18
vertical-pad=14
inner-pad=8

[colors]
background=1c1a22f2
text=e8e6f0ff
prompt=a8a6b5ff
input=ffffffff
match=b266ffff
selection=3d3b48ff
selection-text=ffffffff
selection-match=c98cffff
border=ffffffff

[border]
width=2
radius=14
EOF

cat > "$C/mako/config" <<'EOF'
font=JetBrainsMono Nerd Font 10
background-color=#1c1a22
text-color=#f2f1f7
border-color=#ffffff
border-size=2
border-radius=12
padding=12
default-timeout=5000
EOF

echo "==> ตั้งค่า fastfetch (โลโก้ A ไล่สีม่วงน้ำเงิน)"
cat > "$C/fastfetch/logo.src" <<'EOF'
                ████
               ██████
              ████████
             ████▀▀████
            █████  █████
           █████    █████
          ████▀      ▀████
         ████▀        ▀████
        ████▀ ▄        ▀████
       ████▀ ▀██▄▄      ▀████
      ████▀    ▀███      ▀████
     ████▀                ▀████
     ▀▀▀▀                  ▀▀▀▀
EOF
# ไล่สี ม่วง (178,102,255) -> น้ำเงิน (40,120,255) ทีละบรรทัด
N=$(wc -l < "$C/fastfetch/logo.src")
: > "$C/fastfetch/logo.ans"
i=0
while IFS= read -r line; do
  d=$(( N > 1 ? N - 1 : 1 ))
  r=$(( 178 + (40 - 178) * i / d ))
  g=$(( 102 + (120 - 102) * i / d ))
  printf '\033[38;2;%d;%d;255m%s\033[0m\n' "$r" "$g" "$line" >> "$C/fastfetch/logo.ans"
  i=$(( i + 1 ))
done < "$C/fastfetch/logo.src"
rm -f "$C/fastfetch/logo.src"
cat > "$C/fastfetch/config.jsonc" <<EOF
{
  "\$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": { "type": "file-raw", "source": "$C/fastfetch/logo.ans", "width": 31, "height": $N, "padding": { "top": 1, "right": 3 } },
  "display": { "separator": "  " },
  "modules": [
    "break", "break", "break", "break", "break",
    { "type": "os", "key": "OS", "keyColor": "38;2;178;102;255" },
    { "type": "wm", "key": "WM", "keyColor": "38;2;178;102;255" },
    { "type": "cpu", "key": "CPU", "keyColor": "38;2;130;110;255", "format": "{1}" },
    { "type": "memory", "key": "Memory", "keyColor": "38;2;40;120;255" }
  ]
}
EOF

echo "==> ตรวจไฟล์ตั้งค่า"
if command -v python3 >/dev/null 2>&1; then
  python3 -m json.tool "$C/waybar/config.jsonc" >/dev/null && echo "waybar config OK" || echo "คำเตือน: waybar config ผิดรูปแบบ"
fi

echo "==> ตั้งค่า Hyprland (ขอบขาว 2px มุมโค้ง 12)"
HL=$C/hypr/hyprland.lua
touch "$HL"
sed -i '/^-- >>> d.sh theme/,/^-- <<< d.sh theme/d' "$HL"
[ -n "$(tail -c1 "$HL")" ] && echo >> "$HL"
cat >> "$HL" <<'EOF'
-- >>> d.sh theme
hl.config({ general = { gaps_in = 4, gaps_out = 10, border_size = 2, col = { active_border = "rgba(ffffffff)", inactive_border = "rgba(3a3a44ff)" } } })
hl.config({ decoration = { rounding = 12 } })
-- <<< d.sh theme
EOF

echo "==> รีโหลด"
hyprctl reload >/dev/null 2>&1 || echo "คำเตือน: hyprctl reload ไม่สำเร็จ ลองรันใน Hyprland"
pkill waybar || true
pkill mako || true
sleep 0.5
(setsid waybar >/dev/null 2>&1 &)
(setsid mako >/dev/null 2>&1 &)
sleep 1
pgrep -x waybar >/dev/null || echo "คำเตือน: waybar ไม่ขึ้น ลองรัน waybar เพื่อดู error หรือกู้คืนด้วย bash $B/restore.sh"

echo
echo "เสร็จแล้ว! ธีมใหม่ถูกติดตั้งเรียบร้อย"
echo "ลองเปิด terminal แล้วพิมพ์ fastfetch เพื่อดูโลโก้"
echo "สำรองไฟล์เดิมไว้ที่ $B"
echo "ถ้าอยากกลับของเดิม พิมพ์: bash $B/restore.sh"
