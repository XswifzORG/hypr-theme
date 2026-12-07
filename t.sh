#!/bin/bash
# Gray KDE Breeze-like theme for Hyprland + waybar + foot + fuzzel + mako
set -e
B=~/.config/theme-backup-$(date +%s)
mkdir -p "$B" ~/.config/waybar ~/.config/foot ~/.config/fuzzel ~/.config/mako ~/.config/gtk-3.0
for f in waybar foot fuzzel mako gtk-3.0; do cp -r ~/.config/$f "$B/" 2>/dev/null || true; done
cp ~/.config/hypr/hyprland.lua "$B/" 2>/dev/null || true

cat > ~/.config/waybar/config.jsonc <<'EOF'
{
  "layer": "top",
  "position": "bottom",
  "height": 40,
  "margin-left": 8,
  "margin-right": 8,
  "margin-bottom": 6,
  "spacing": 6,
  "modules-left": ["custom/launcher", "hyprland/workspaces", "wlr/taskbar"],
  "modules-center": [],
  "modules-right": ["tray", "pulseaudio", "network", "battery", "clock"],
  "custom/launcher": { "format": "\uf303", "on-click": "fuzzel", "tooltip": false },
  "hyprland/workspaces": { "format": "{id}" },
  "wlr/taskbar": { "format": "{icon}", "icon-size": 20, "on-click": "activate", "on-click-middle": "close", "tooltip-format": "{title}" },
  "tray": { "spacing": 8 },
  "pulseaudio": { "format": "{icon} {volume}%", "format-muted": "\udb81\udf5f", "format-icons": { "default": ["\udb81\udd7f", "\udb81\udd80", "\udb81\udd7e"] }, "on-click": "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
  "network": { "format-wifi": "\udb82\udd28 {essid}", "format-disconnected": "\udb82\udd2d", "tooltip-format": "{signalStrength}%" },
  "battery": { "format": "{icon} {capacity}%", "format-charging": "\udb80\udc84 {capacity}%", "format-icons": ["\udb80\udc7a", "\udb80\udc7c", "\udb80\udc7e", "\udb80\udc80", "\udb80\udc79"], "states": { "warning": 25, "critical": 10 } },
  "clock": { "format": "{:%H:%M}", "format-alt": "{:%a %d %b %Y}", "tooltip-format": "{:%A %d %B %Y}" }
}
EOF

cat > ~/.config/waybar/style.css <<'EOF'
* { font-family: "Noto Sans", "JetBrainsMono Nerd Font"; font-size: 13px; border: none; min-height: 0; }
window#waybar { background: rgba(35, 37, 40, 0.94); border-radius: 14px; color: #e6e6e6; }
tooltip { background: #2a2c30; border-radius: 10px; }
#custom-launcher { font-family: "JetBrainsMono Nerd Font"; font-size: 18px; padding: 0 14px 0 14px; color: #e6e6e6; }
#workspaces button { padding: 0 10px; margin: 5px 2px; border-radius: 10px; color: #9a9da3; background: transparent; }
#workspaces button.active { background: #4a4e54; color: #ffffff; }
#workspaces button:hover { background: #3a3d42; }
#taskbar button { padding: 0 8px; margin: 5px 2px; border-radius: 10px; background: transparent; }
#taskbar button.active { background: #4a4e54; }
#taskbar button:hover { background: #3a3d42; }
#tray, #pulseaudio, #network, #battery, #clock { padding: 0 12px; margin: 5px 0; border-radius: 10px; background: #2f3236; color: #e6e6e6; }
#clock { margin-right: 6px; font-weight: bold; }
#battery.warning:not(.charging) { color: #e5c07b; }
#battery.critical:not(.charging) { color: #e06c75; }
EOF

cat > ~/.config/foot/foot.ini <<'EOF'
[main]
font=JetBrainsMono Nerd Font:size=10
pad=10x10

[colors-dark]
background=232527
foreground=e6e6e6
regular0=232627
regular1=ed1515
regular2=11d116
regular3=f67400
regular4=1d99f3
regular5=9b59b6
regular6=1abc9c
regular7=fcfcfc
bright0=7f8c8d
bright1=c0392b
bright2=1cdc9a
bright3=fdbc4b
bright4=3daee9
bright5=8e44ad
bright6=16a085
bright7=ffffff
EOF

cat > ~/.config/fuzzel/fuzzel.ini <<'EOF'
[main]
font=Noto Sans:size=12
width=40
lines=10
horizontal-pad=16
vertical-pad=12
inner-pad=8

[colors]
background=2a2c30f2
text=dcdcdcff
prompt=9a9da3ff
input=ffffffff
match=ffffffff
selection=4a4e54ff
selection-text=ffffffff
selection-match=ffffffff
border=4a4e54ff

[border]
width=1
radius=12
EOF

cat > ~/.config/mako/config <<'EOF'
font=Noto Sans 11
background-color=#2a2c30
text-color=#e6e6e6
border-color=#4a4e54
border-size=1
border-radius=12
padding=12
default-timeout=5000
EOF

cat > ~/.config/gtk-3.0/settings.ini <<'EOF'
[Settings]
gtk-theme-name=Adwaita-dark
gtk-application-prefer-dark-theme=1
gtk-font-name=Noto Sans 10
EOF

cat >> ~/.config/hypr/hyprland.lua <<'EOF'
-- gray KDE-like theme
hl.config({ general = { gaps_in = 4, gaps_out = 8, border_size = 2, col = { active_border = "rgba(8a8f96ff)", inactive_border = "rgba(3a3d42ff)" } } })
hl.config({ decoration = { rounding = 12 } })
hl.config({ misc = { force_default_wallpaper = 0, background_color = 0xff2b2d31 } })
EOF

pkill waybar || true
pkill mako || true
hyprctl reload >/dev/null || true
(waybar >/dev/null 2>&1 &)
(mako >/dev/null 2>&1 &)
echo "เสร็จแล้ว! สำรองไฟล์เดิมไว้ที่ $B"
