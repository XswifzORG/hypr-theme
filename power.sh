#!/bin/bash
# power.sh - เมนูปิดเครื่องสวยๆ (fuzzel) + หน้าจอล็อก (hyprlock) + ปุ่มเปิด/ปิดบน waybar
# ใช้: curl -sL https://raw.githubusercontent.com/XswifzORG/hypr-theme/main/power.sh -o power.sh && bash power.sh
# รันซ้ำได้ ไม่ซ้อนกัน  (ใช้กับเครื่องที่รัน d.sh / glass.sh มาแล้ว / config แบบ Lua ของ Hyprland)
#   Super+M  เปิดเมนูปิดเครื่อง (แทนการออกจาก Hyprland ทันที)
#   Super+L  ล็อกหน้าจอ (ถ้าปุ่มนี้ยังว่าง)
set -e

C=~/.config
HL=$C/hypr/hyprland.lua
PM=$C/hypr/powermenu.sh
LK=$C/hypr/hyprlock.conf
FC=$C/fuzzel/powermenu.ini
WC=$C/waybar/config.jsonc
WS=$C/waybar/style.css
B=$C/theme-backup-power-$(date +%Y%m%d-%H%M%S)

if [ "$(id -u)" = 0 ]; then
  echo "อย่ารันด้วย sudo/root ครับ ให้รันแบบผู้ใช้ปกติ: bash power.sh (สคริปต์จะขอรหัสผ่านเองตอนติดตั้งแพ็กเกจ)"
  exit 1
fi

echo "==> ติดตั้งแพ็กเกจ hyprlock fuzzel (ต้องใส่รหัสผ่าน sudo)"
if ! sudo pacman -S --needed --noconfirm hyprlock fuzzel; then
  echo "ติดตั้งไม่สำเร็จ ลอง sudo pacman -Syu แล้วรัน bash power.sh ใหม่"
  exit 1
fi

# ---------------------------------------------------------------- สำรองไฟล์
echo "==> สำรองไฟล์เดิมไว้ที่ $B"
mkdir -p "$B/hypr" "$B/fuzzel" "$B/waybar" "$C/hypr" "$C/fuzzel" "$C/waybar"
for f in "$HL" "$PM" "$LK"; do [ -f "$f" ] && cp "$f" "$B/hypr/"; done
[ -f "$FC" ] && cp "$FC" "$B/fuzzel/"
for f in "$WC" "$WS"; do [ -f "$f" ] && cp "$f" "$B/waybar/"; done
for f in hyprland.lua powermenu.sh hyprlock.conf; do
  [ -f "$B/hypr/$f" ] || touch "$B/hypr/$f.absent"
done
[ -f "$B/fuzzel/powermenu.ini" ] || touch "$B/fuzzel/powermenu.ini.absent"
for f in config.jsonc style.css; do
  [ -f "$B/waybar/$f" ] || touch "$B/waybar/$f.absent"
done

cat > "$B/restore.sh" <<EOR
#!/bin/bash
# กู้คืนไฟล์ก่อนติดตั้ง power.sh (สำรองเมื่อ $(date '+%Y-%m-%d %H:%M'))
C="$C"
B="$B"
r() { # r <ไฟล์สำรอง> <ปลายทาง>
  if [ -f "\$B/\$1" ]; then mkdir -p "\$(dirname "\$2")"; cp "\$B/\$1" "\$2"
  elif [ -f "\$B/\$1.absent" ]; then rm -f "\$2"; fi
}
r hypr/hyprland.lua   "\$C/hypr/hyprland.lua"
r hypr/powermenu.sh   "\$C/hypr/powermenu.sh"
r hypr/hyprlock.conf  "\$C/hypr/hyprlock.conf"
r fuzzel/powermenu.ini "\$C/fuzzel/powermenu.ini"
r waybar/config.jsonc "\$C/waybar/config.jsonc"
r waybar/style.css    "\$C/waybar/style.css"
rmdir "\$C/fuzzel" 2>/dev/null || true
hyprctl reload >/dev/null 2>&1 || true
pkill -x waybar || true
sleep 0.3
(setsid waybar >/dev/null 2>&1 &)
echo "กู้คืนเรียบร้อย (กลับเป็นเหมือนก่อนติดตั้งเมนูปิดเครื่อง)"
EOR
chmod +x "$B/restore.sh"

# ---------------------------------------------------------------- เมนูปิดเครื่อง
echo "==> สร้างเมนูปิดเครื่อง (fuzzel)"
cat > "$FC" <<'EOF'
# powermenu.ini - หน้าตาเมนูปิดเครื่อง (โทนกระจกมืด ขอบดำ)  สร้างโดย power.sh
[main]
font=JetBrainsMono Nerd Font:size=15
namespace=powermenu
layer=overlay
anchor=center
width=24
lines=5
minimal-lines=yes
hide-prompt=yes
horizontal-pad=26
vertical-pad=20
inner-pad=0
line-height=34

[colors]
background=14121ae0
text=e8e6f0ff
message=e8e6f0ff
prompt=a8a6b5ff
placeholder=a8a6b5ff
input=ffffffff
match=c98cffff
selection=b266ff55
selection-text=ffffffff
selection-match=ffffffff
border=000000ff

[border]
width=2
radius=18
selection-radius=12
EOF
# fuzzel รุ่นเก่ากว่า 1.13 ไม่รู้จัก namespace -> ตัดออก (layer rule ด้านล่างจับ "launcher" ด้วยอยู่แล้ว)
if command -v fuzzel >/dev/null 2>&1; then
  FCHK=$(fuzzel --check-config --config "$FC" 2>&1 || true)
  if echo "$FCHK" | grep -q "namespace.*not a valid option"; then
    sed -i '/^namespace=powermenu$/d' "$FC"
    FCHK=$(fuzzel --check-config --config "$FC" 2>&1 || true)
  fi
  if echo "$FCHK" | grep -q "not a valid option"; then
    echo "คำเตือน: fuzzel ในเครื่องเก่าไปหน่อย อาจไม่รู้จักบางตัวเลือก:"
    echo "$FCHK" | grep "not a valid option"
  fi
fi

cat > "$PM" <<'EOF'
#!/bin/bash
# powermenu.sh - เมนูปิดเครื่อง (fuzzel)  สร้างโดย power.sh
# ใช้: powermenu.sh          เปิดเมนู
#      powermenu.sh lock     ล็อกหน้าจอเลย
CONF="$HOME/.config/fuzzel/powermenu.ini"

# กันเปิดเมนูซ้อนกัน (เช่น กด Super+M รัวๆ)
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/powermenu.lock"
flock -n 9 || exit 0

menu() { # menu <จำนวนบรรทัด> ; รายการทาง stdin -> พิมพ์ลำดับที่เลือก (เริ่ม 0) ; ยกเลิก = ว่าง
  fuzzel --dmenu --index --config "$CONF" --lines="$1" 2>/dev/null
}

lock_screen() {
  pgrep -x hyprlock >/dev/null && return 0
  exec hyprlock
}

logout_now() {
  if command -v hyprshutdown >/dev/null 2>&1; then hyprshutdown
  else hyprctl dispatch 'hl.dsp.exit()'; fi
}

suspend_now() {
  # ล็อกจอก่อนพักเครื่อง ตื่นมาจะได้ต้องใส่รหัสผ่าน
  if ! pgrep -x hyprlock >/dev/null; then
    hyprlock >/dev/null 2>&1 &
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
      pgrep -x hyprlock >/dev/null && break
      sleep 0.1
    done
    sleep 0.5
  fi
  systemctl suspend
}

confirm() { # confirm <ข้อความถาม> -> 0 ถ้ายืนยัน
  local c
  c=$(printf '%s\n%s\n' "   󰄬   ใช่ ยืนยัน$1" "   󰅖   ไม่ กลับไปเมนู" | menu 2)
  [ "$c" = "0" ]
}

[ "$1" = "lock" ] && lock_screen

while :; do
  sel=$(printf '%s\n' \
    "   󰌾   ล็อกหน้าจอ" \
    "   󰍃   ออกจากระบบ" \
    "   󰤄   พักเครื่อง" \
    "   󰜉   รีสตาร์ต" \
    "   󰐥   ปิดเครื่อง" | menu 5)
  [ -z "$sel" ] && exit 0   # กด Esc = ปิดเมนู
  case "$sel" in
    0) lock_screen; exit 0 ;;
    1) confirm "ออกจากระบบ" && { logout_now; exit 0; } ;;
    2) suspend_now; exit 0 ;;
    3) confirm "รีสตาร์ต" && { systemctl reboot; exit 0; } ;;
    4) confirm "ปิดเครื่อง" && { systemctl poweroff; exit 0; } ;;
    *) exit 0 ;;
  esac
done
EOF
chmod +x "$PM"

# ---------------------------------------------------------------- หน้าจอล็อก
echo "==> ตั้งค่าหน้าจอล็อก (hyprlock)"
WALL='screenshot'
[ -f "$HOME/Pictures/wall.jpg" ] && WALL='~/Pictures/wall.jpg'
cat > "$LK" <<EOF
# hyprlock.conf - หน้าจอล็อกโทนกระจกมืด  สร้างโดย power.sh
\$font = JetBrainsMono Nerd Font

general {
    hide_cursor = true
    ignore_empty_input = true
}

animations {
    enabled = true
}

background {
    monitor =
    path = $WALL
    blur_passes = 3
    blur_size = 8
    brightness = 0.55
    vibrancy = 0.15
}

# นาฬิกาตัวใหญ่
label {
    monitor =
    text = \$TIME
    color = rgba(255, 255, 255, 0.95)
    font_size = 110
    font_family = \$font
    shadow_passes = 2
    shadow_size = 4
    position = 0, 140
    halign = center
    valign = center
}

# วันที่
label {
    monitor =
    text = cmd[update:60000] date +"%A  %d %B %Y"
    color = rgba(232, 230, 240, 0.85)
    font_size = 20
    font_family = \$font
    shadow_passes = 2
    shadow_size = 3
    position = 0, 40
    halign = center
    valign = center
}

# ช่องใส่รหัสผ่าน
input-field {
    monitor =
    size = 280, 52
    outline_thickness = 2
    rounding = 16
    inner_color = rgba(20, 18, 26, 0.65)
    outer_color = rgba(0, 0, 0, 1) rgba(178, 102, 255, 0.9) 45deg
    check_color = rgba(122, 162, 255, 0.95) rgba(178, 102, 255, 0.95) 120deg
    fail_color = rgba(255, 107, 129, 0.9) rgba(255, 80, 80, 0.9) 40deg
    font_color = rgba(255, 255, 255, 0.95)
    font_family = \$font
    placeholder_text = <i>ใส่รหัสผ่าน...</i>
    fail_text = <i>\$FAIL</i>
    fade_on_empty = false
    dots_spacing = 0.3
    position = 0, -80
    halign = center
    valign = center
}
EOF

# ---------------------------------------------------------------- ปุ่มเปิด/ปิดบน waybar
echo "==> เพิ่มปุ่มเปิด/ปิดที่มุมขวาของแถบล่าง (waybar)"
if [ -f "$WC" ]; then
python3 - "$WC" "$PM" <<'PYEOF' || echo "คำเตือน: แก้ waybar config ไม่สำเร็จ ข้ามปุ่มบนแถบไป (อย่างอื่นยังใช้ได้)"
import json, re, sys
path, pm = sys.argv[1], sys.argv[2]
src = open(path, encoding="utf-8").read()

def strip_jsonc(s):
    out, i, n, instr = [], 0, len(s), False
    while i < n:
        ch = s[i]
        if instr:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(s[i + 1]); i += 2; continue
            if ch == '"':
                instr = False
            i += 1; continue
        if ch == '"':
            instr = True; out.append(ch); i += 1; continue
        if s.startswith("//", i):
            j = s.find("\n", i); i = n if j < 0 else j; continue
        if s.startswith("/*", i):
            j = s.find("*/", i + 2); i = n if j < 0 else j + 2; continue
        out.append(ch); i += 1
    s = "".join(out)
    return re.sub(r",(\s*[}\]])", r"\1", s)

clean = strip_jsonc(src)
data = json.loads(clean)
had_comments = clean.strip() != src.strip()
bars = data if isinstance(data, list) else [data]
for bar in bars:
    right = bar.get("modules-right")
    if right is None:
        right = []
    right = [m for m in right if m != "custom/power"] + ["custom/power"]
    bar["modules-right"] = right
    bar["custom/power"] = {
        "format": "\U000f0425",
        "tooltip-format": "เมนูปิดเครื่อง (Super+M)",
        "on-click": pm,
    }

with open(path + ".power.tmp", "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
json.load(open(path + ".power.tmp", encoding="utf-8"))  # ตรวจว่าอ่านกลับได้
import os
os.replace(path + ".power.tmp", path)
if had_comments:
    print("หมายเหตุ: ใน waybar config มีคอมเมนต์/ลูกน้ำเกิน ถูกจัดรูปแบบใหม่ (สำรองไว้แล้ว)")
print("waybar config OK")
PYEOF
else
  echo "ไม่พบ $WC ข้ามปุ่มบนแถบไป (ใช้ Super+M เปิดเมนูได้)"
fi

touch "$WS"
sed -i '/^\/\* >>> power.sh \*\//,/^\/\* <<< power.sh \*\//d' "$WS"
cat >> "$WS" <<'EOF'
/* >>> power.sh */
#custom-power { color: #ff8fa0; font-size: 16px; padding: 0 12px 0 8px; margin: 3px 2px 3px 2px; border-radius: 12px; }
#custom-power:hover { background: rgba(255, 107, 129, 0.28); color: #ffffff; }
/* <<< power.sh */
EOF

# ---------------------------------------------------------------- ปุ่มลัด Hyprland
echo "==> ตั้งปุ่มลัดใน Hyprland (Super+M เปิดเมนู, Super+L ล็อกจอ)"
touch "$HL"
sed -i '/^-- >>> power.sh$/,/^-- <<< power.sh$/d' "$HL"

# ตรวจว่ามีปุ่ม Super+L อยู่แล้วหรือไม่ (นอกบล็อกของ power.sh และไม่นับบรรทัดคอมเมนต์)
LOCK_BIND=1
if python3 - "$HL" <<'PYEOF'
import re, sys
src = open(sys.argv[1], encoding="utf-8").read()
src = re.sub(r"^-- >>> power\.sh$.*?^-- <<< power\.sh$\n?", "", src, flags=re.S | re.M)
for line in src.splitlines():
    if re.match(r"\s*--", line):
        continue
    m = re.search(r"hl\.bind\(\s*(.+?)\s*,\s*(hl\.dsp|function)", line)
    if not m:
        continue
    keys = m.group(1).replace("mainMod", "SUPER").replace('"', "").replace("'", "").replace("..", "+")
    parts = [k.strip().upper() for k in keys.split("+") if k.strip()]
    if parts and parts[-1] == "L" and "SUPER" in parts and not ({"SHIFT", "CTRL", "CONTROL", "ALT"} & set(parts)):
        sys.exit(0)
sys.exit(1)
PYEOF
then
  LOCK_BIND=0
  echo "หมายเหตุ: เจอปุ่ม Super+L ถูกใช้อยู่แล้ว จะไม่เพิ่มปุ่มล็อกจอ (ใช้เมนู Super+M > ล็อกหน้าจอแทนได้)"
fi

# ถ้าไฟล์ไม่ได้ลงท้ายด้วยขึ้นบรรทัดใหม่ ให้เติมก่อน ไม่งั้นบรรทัดมาร์กเกอร์จะไปต่อท้ายบรรทัดเดิม
[ -s "$HL" ] && [ -n "$(tail -c1 "$HL")" ] && echo >> "$HL"
{
cat <<'EOF'
-- >>> power.sh
-- เมนูปิดเครื่อง: ปลดปุ่ม Super+M เดิม (ที่ออกจาก Hyprland ทันที) แล้วให้เปิดเมนูแทน
do
  local pm_mod = "SUPER"
  if type(mainMod) == "string" then pm_mod = mainMod end
  pcall(hl.unbind, pm_mod .. " + M")
  hl.bind(pm_mod .. " + M", hl.dsp.exec_cmd("__PM__"), { description = "เมนูปิดเครื่อง" })
EOF
if [ "$LOCK_BIND" = 1 ]; then
cat <<'EOF'
  hl.bind(pm_mod .. " + L", hl.dsp.exec_cmd("__PM__ lock"), { description = "ล็อกหน้าจอ" })
EOF
fi
cat <<'EOF'
end
hl.layer_rule({ name = "power-menu-blur", match = { namespace = "^(powermenu|launcher)$" }, blur = true, ignore_alpha = 0.2 })
-- <<< power.sh
EOF
} | sed "s|__PM__|$PM|g" >> "$HL"

# ---------------------------------------------------------------- ตรวจสอบ
echo "==> ตรวจไฟล์ตั้งค่า"
if luac_bin=$(command -v luac || command -v luac5.4 || command -v luac5.3); then
  if "$luac_bin" -p "$HL"; then echo "hyprland.lua OK"; else
    echo "hyprland.lua มีปัญหาไวยากรณ์ กู้คืนด้วย: bash $B/restore.sh"; exit 1
  fi
else
  echo "(ไม่มี luac ในเครื่อง ข้ามการตรวจไวยากรณ์ Lua)"
fi
bash -n "$PM" && echo "powermenu.sh OK"

echo "==> รีโหลด"
hyprctl reload >/dev/null 2>&1 || echo "คำเตือน: hyprctl reload ไม่สำเร็จ ลองรันใน Hyprland"
sleep 1
echo "==> ตรวจ error ของ config Hyprland"
ERR=$(hyprctl configerrors 2>/dev/null || true)
if [ -n "$ERR" ] && ! echo "$ERR" | grep -qi '^no errors'; then
  echo "พบ error ใน config Hyprland:"
  echo "$ERR"
  echo "ถ้าหน้าตา/ปุ่มเพี้ยน กู้คืนด้วย: bash $B/restore.sh"
  echo "แล้วส่งข้อความ error ด้านบนมาให้ผมได้เลย"
else
  echo "ไม่มี error"
fi

pkill -x waybar || true
sleep 0.5
(setsid waybar >/dev/null 2>&1 &)
sleep 1
pgrep -x waybar >/dev/null || echo "คำเตือน: waybar ไม่ขึ้น ลองรัน waybar เพื่อดู error หรือกู้คืนด้วย bash $B/restore.sh"

echo
echo "เสร็จแล้ว! ติดตั้งเมนูปิดเครื่องเรียบร้อย"
echo "  Super+M        เปิดเมนูปิดเครื่อง (ล็อกหน้าจอ / ออกจากระบบ / พักเครื่อง / รีสตาร์ต / ปิดเครื่อง)"
[ "$LOCK_BIND" = 1 ] && echo "  Super+L        ล็อกหน้าจอ"
echo "  ปุ่ม 󰐥 ท้ายแถบล่าง  เปิดเมนูปิดเครื่อง"
echo "ในเมนู: ลูกศรขึ้น/ลง เลือก, Enter ตกลง, Esc ปิดเมนู"
echo "ออกจากระบบ / รีสตาร์ต / ปิดเครื่อง จะถามยืนยันอีกครั้งก่อนทำ"
echo "สำรองไฟล์เดิมไว้ที่ $B"
echo "ถ้าอยากกลับของเดิม พิมพ์: bash $B/restore.sh"
