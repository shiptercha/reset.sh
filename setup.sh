#!/usr/bin/env bash
set -e

echo "==> 1. Обновление системы и установка драйверов / базы..."
sudo apt update && sudo apt upgrade -y

sudo apt install -y \
  firmware-amd-graphics amd64-microcode firmware-atheros \
  libgl1-mesa-dri mesa-vulkan-drivers libegl1 libgbm1 \
  network-manager wpasupplicant bluez \
  pipewire pipewire-pulse wireplumber \
  git curl wget unzip build-essential pkg-config sudo

echo "==> 2. Установка Wayland-окружения, терминала и утилит..."
sudo apt install -y \
  waybar fuzzel wofi mako-notifier swaybg swayidle swaylock \
  wl-clipboard grim slurp \
  greetd tuigreet \
  kitty zsh zsh-syntax-highlighting fastfetch btop bat \
  fonts-jetbrains-mono fonts-noto-color-emoji fonts-font-awesome

echo "==> 3. Зависимости для сборки Niri и xwayland-satellite..."
sudo apt install -y \
  gcc clang libudev-dev libgbm-dev libxkbcommon-dev \
  libegl1-mesa-dev libwayland-dev libinput-dev \
  libdbus-1-dev libsystemd-dev libseat-dev libpipewire-0.3-dev \
  libpango1.0-dev libcairo2-dev

echo "==> 4. Установка Rust (rustup)..."
if ! command -v cargo &> /dev/null; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
fi
source "$HOME/.cargo/env"

echo "==> 5. Сборка и установка Niri..."
if [ ! -d "$HOME/niri-src" ]; then
  git clone https://github.com/YaLTeR/niri.git "$HOME/niri-src"
fi
cd "$HOME/niri-src"
git pull
cargo build --release
sudo cp target/release/niri /usr/local/bin/
sudo cp resources/niri-session /usr/local/bin/
sudo mkdir -p /usr/share/wayland-sessions
sudo cp resources/niri.desktop /usr/share/wayland-sessions/
sudo mkdir -p /usr/local/lib/systemd/user
sudo cp resources/niri.service /usr/local/lib/systemd/user/
sudo cp resources/niri-shutdown.target /usr/local/lib/systemd/user/

echo "==> 6. Сборка xwayland-satellite..."
cargo install --locked xwayland-satellite
sudo cp "$HOME/.cargo/bin/xwayland-satellite" /usr/local/bin/

echo "==> 7. Настройка Zsh..."
chsh -s "$(which zsh)"
cat << 'EOF' > "$HOME/.zshrc"
HISTFILE=~/.zsh_history
HISTSIZE=5000
SAVEHIST=5000
setopt share_history

# Промпт
PROMPT='(^･ω･^) %~ '

# Подсветка синтаксиса
if [ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

alias cat='batcat'
EOF

echo "==> 8. Базовые конфиги (Kitty, Niri, Waybar)..."
mkdir -p "$HOME/.config/kitty" "$HOME/.config/niri" "$HOME/.config/waybar"

# Kitty (тёмный полупрозрачный фон)
cat << 'EOF' > "$HOME/.config/kitty/kitty.conf"
font_family      JetBrains Mono
font_size        11.0
background       #11111b
foreground       #cdd6f4
background_opacity 0.85
window_padding_width 10
selection_background #ffffff
selection_foreground #11111b
confirm_os_window_close 0
EOF

# Niri (Mod+D = fuzzel, Mod+Return = kitty, автозапуск waybar и mako)
cat << 'EOF' > "$HOME/.config/niri/config.kdl"
spawn-at-startup "waybar"
spawn-at-startup "mako"
spawn-at-startup "xwayland-satellite"

input {
    keyboard {
        xkb {
            layout "us,ru"
            options "grp:alt_shift_toggle"
        }
    }
    touchpad {
        tap
        natural-scroll
    }
}

layout {
    gaps 8
    focus-ring {
        width 2
        active-color "#cdd6f4"
        inactive-color "#313244"
    }
}

window-rule {
    geometry-corner-radius 10
    clip-to-geometry true
}

binds {
    Mod+Return { spawn "kitty"; }
    Mod+D { spawn "fuzzel"; }
    Mod+Q { close-window; }
    Mod+F { fullscreen-window; }
    Mod+Left  { focus-column-left; }
    Mod+Right { focus-column-right; }
    Mod+Down  { focus-window-down; }
    Mod+Up    { focus-window-up; }
    Mod+Shift+E { quit; }
}
EOF

# Waybar (минималистичная тёмная верхняя панель)
cat << 'EOF' > "$HOME/.config/waybar/config.jsonc"
{
  "layer": "top",
  "position": "top",
  "height": 30,
  "modules-left": ["niri/workspaces"],
  "modules-center": ["clock"],
  "modules-right": ["network", "bluetooth", "pulseaudio", "battery"],
  "clock": { "format": "{:%H:%M  %d.%m}" },
  "network": { "format-wifi": "  {essid}", "format-disconnected": "󰖪  Нет сети" },
  "bluetooth": { "format": " {status}" },
  "pulseaudio": { "format": "  {volume}%", "format-muted": "  Mute" },
  "battery": { "format": "  {capacity}%" }
}
EOF

cat << 'EOF' > "$HOME/.config/waybar/style.css"
* {
  font-family: "JetBrains Mono", "Font Awesome 6 Free", sans-serif;
  font-size: 13px;
  border: none;
}
window#waybar {
  background: rgba(17, 17, 27, 0.8);
  color: #cdd6f4;
}
#clock, #network, #bluetooth, #pulseaudio, #battery {
  padding: 0 10px;
}
EOF

echo "==> 9. Настройка greetd + tuigreet..."
sudo tee /etc/greetd/config.toml > /dev/null << 'EOF'
[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --cmd niri-session"
user = "_greetd"
EOF

echo "==> 10. Включение сервисов..."
sudo systemctl enable NetworkManager
sudo systemctl enable bluetooth
sudo systemctl enable greetd

echo "=========================================="
echo "ГОТОВО! Перезагружайся командой: sudo reboot"
echo "=========================================="
