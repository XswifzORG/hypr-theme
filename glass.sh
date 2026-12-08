#!/bin/bash
# glass.sh - ธีมกระจกเบลอ: ขอบหน้าต่างสีดำ + หน้าต่าง/แถบล่างเป็นกระจกฝ้า + วอลเปเปอร์ลายผ้าไหมเดิม
# ใช้: curl -sL https://raw.githubusercontent.com/XswifzORG/hypr-theme/main/glass.sh -o glass.sh && bash glass.sh
# รันซ้ำได้ ไม่ซ้อนกัน  (ใช้กับเครื่องที่รัน d.sh มาแล้ว / config แบบ Lua ของ Hyprland)
set -e

REPO=https://raw.githubusercontent.com/XswifzORG/hypr-theme/main
C=~/.config
HL=$C/hypr/hyprland.lua
B=$C/theme-backup-glass-$(date +%Y%m%d-%H%M%S)
ALPHA=0.72      # ความโปร่งของ terminal (0.0 โปร่งสุด - 1.0 ทึบ)
BAR_ALPHA=0.50  # ความโปร่งของแถบล่าง

echo "==> ติดตั้งแพ็กเกจ (ต้องใส่รหัสผ่าน sudo)"
if ! sudo pacman -S --needed --noconfirm waybar foot swaybg curl; then
  echo "ติดตั้งไม่สำเร็จ ลอง sudo pacman -Syu แล้วรัน bash glass.sh ใหม่"
  exit 1
fi

echo "==> สำรองไฟล์เดิมไว้ที่ $B"
mkdir -p "$B/hypr" "$B/Pictures" "$C/hypr" "$C/waybar" "$C/foot" ~/Pictures
cp -r "$C/waybar" "$B/" 2>/dev/null || true
cp -r "$C/foot" "$B/" 2>/dev/null || true
cp "$HL" "$B/hypr/" 2>/dev/null || true
cp ~/Pictures/wall.jpg "$B/Pictures/" 2>/dev/null || true
cat > "$B/restore.sh" <<EOR
#!/bin/bash
[ -d "$B/waybar" ] && cp -r "$B/waybar/." "$C/waybar/"
[ -d "$B/foot" ] && cp -r "$B/foot/." "$C/foot/"
[ -f "$B/hypr/hyprland.lua" ] && cp "$B/hypr/hyprland.lua" "$HL"
[ -f "$B/Pictures/wall.jpg" ] && cp "$B/Pictures/wall.jpg" ~/Pictures/wall.jpg
hyprctl reload >/dev/null 2>&1 || true
pkill waybar || true
pkill swaybg || true
(setsid waybar >/dev/null 2>&1 &)
(setsid swaybg -i ~/Pictures/wall.jpg -m fill >/dev/null 2>&1 &)
echo "กู้คืนเรียบร้อย"
EOR

echo "==> ตั้งวอลเปเปอร์ลายผ้าไหมเดิม"
# ภาพเดิมฝังอยู่ใน w.sh (base64) ดึงมาถอดรหัสเป็น wall.jpg
if curl -fsSL "$REPO/w.sh" | awk '/^base64 -d/{f=1;next} /^EOF/{f=0} f' | base64 -d > /tmp/glass-wall.jpg 2>/dev/null && [ -s /tmp/glass-wall.jpg ]; then
  mv /tmp/glass-wall.jpg ~/Pictures/wall.jpg
else
  echo "คำเตือน: โหลดวอลเปเปอร์ไม่ได้ ใช้ภาพเดิมที่มีอยู่"
fi

echo "==> ทำแถบล่างเป็นกระจกเบลอ (waybar)"
WS=$C/waybar/style.css
touch "$WS"
sed -i '/^\/\* >>> glass.sh \*\//,/^\/\* <<< glass.sh \*\//d' "$WS"
cat >> "$WS" <<EOF
/* >>> glass.sh */
window#waybar { background: rgba(20, 18, 26, $BAR_ALPHA); }
#custom-search { background: rgba(255, 255, 255, 0.10); }
#custom-search:hover { background: rgba(255, 255, 255, 0.18); }
/* <<< glass.sh */
EOF

echo "==> ทำ terminal (foot) ให้โปร่งเห็นเบลอ"
FI=$C/foot/foot.ini
touch "$FI"
sed -i '/^alpha=/d; /^alpha-mode=/d' "$FI"
if grep -q '^\[colors-dark\]' "$FI"; then
  sed -i "/^\[colors-dark\]/a alpha=$ALPHA" "$FI"
elif grep -q '^\[colors\]' "$FI"; then
  sed -i "/^\[colors\]/a alpha=$ALPHA" "$FI"
else
  printf '\n[colors-dark]\nalpha=%s\n' "$ALPHA" >> "$FI"
fi

echo "==> ตั้งค่า Hyprland (ขอบดำ + เบลอ + กฎเกม)"
touch "$HL"
# ลบบล็อกเดิมของ glass.sh และของ d.sh (ขอบขาว) ออก แล้วใส่บล็อกใหม่แทน
sed -i '/^-- >>> glass.sh theme/,/^-- <<< glass.sh theme/d; /^-- >>> d.sh theme/,/^-- <<< d.sh theme/d' "$HL"
[ -n "$(tail -c1 "$HL")" ] && echo >> "$HL"
cat >> "$HL" <<'EOF'
-- >>> glass.sh theme
hl.config({ general = { gaps_in = 4, gaps_out = 10, border_size = 2, col = { active_border = "rgba(000000ff)", inactive_border = "rgba(16151cff)" } } })
hl.config({ decoration = { rounding = 12, blur = { enabled = true, size = 6, passes = 2, new_optimizations = true, xray = true, noise = 0.01, vibrancy = 0.17 } } })
hl.layer_rule({ name = "glass-waybar", match = { namespace = "waybar" }, blur = true, ignore_alpha = 0.3 })
hl.window_rule({ name = "glass-thunar", match = { class = "^[Tt]hunar$" }, opacity = "0.88 override 0.82 override 1.0 override" })
hl.window_rule({ name = "glass-games-opaque", match = { class = "^(steam_app_.*|gamescope.*|.*[Ss]ober.*|.*[Rr]oblox.*)$" }, no_blur = true, opaque = true })
hl.window_rule({ name = "glass-fullscreen-opaque", match = { fullscreen = true }, no_blur = true, opaque = true })
-- <<< glass.sh theme
EOF
# เริ่ม swaybg ตอนเปิด Hyprland ถ้ายังไม่มี
if ! grep -q swaybg "$HL"; then
  cat >> "$HL" <<EOF
-- >>> glass.sh theme
hl.on("hyprland.start", function() hl.exec_cmd("swaybg -i $HOME/Pictures/wall.jpg -m fill") end)
-- <<< glass.sh theme
EOF
fi

echo "==> รีโหลด"
hyprctl reload >/dev/null 2>&1 || echo "คำเตือน: hyprctl reload ไม่สำเร็จ ลองรันใน Hyprland"
sleep 1
ERR=$(hyprctl configerrors 2>/dev/null || true)
if [ -n "$ERR" ] && ! echo "$ERR" | grep -qi '^no errors'; then
  echo "พบ error ใน config Hyprland:"
  echo "$ERR"
  echo "ถ้าหน้าตาเพี้ยน กู้คืนด้วย: bash $B/restore.sh"
  echo "แล้วส่งข้อความ error ด้านบนมาให้ผมได้เลย"
fi
pkill waybar || true
pkill swaybg || true
sleep 0.5
(setsid waybar >/dev/null 2>&1 &)
(setsid swaybg -i ~/Pictures/wall.jpg -m fill >/dev/null 2>&1 &)
sleep 1
pgrep -x waybar >/dev/null || echo "คำเตือน: waybar ไม่ขึ้น ลองรัน waybar เพื่อดู error หรือกู้คืนด้วย bash $B/restore.sh"

echo
echo "เสร็จแล้ว! ธีมกระจกเบลอถูกติดตั้งเรียบร้อย"
echo "ลองเปิด terminal (Super+Q) จะเห็นพื้นหลังโปร่งเบลอ ส่วนเกม/เต็มจอจะทึบไม่เบลอ"
echo "ปรับความโปร่ง terminal: แก้ ALPHA ในสคริปต์ แล้วรันใหม่"
echo "สำรองไฟล์เดิมไว้ที่ $B"
echo "ถ้าอยากกลับของเดิม พิมพ์: bash $B/restore.sh"
