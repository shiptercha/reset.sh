#!/usr/bin/env bash
set -e

echo "==> 1. Возврат стандартной оболочки bash..."
sudo chsh -s /bin/bash "$USER"

echo "==> 2. Защита базовых пакетов (сеть, драйверы, git)..."
sudo apt-mark manual \
  network-manager wpasupplicant \
  firmware-amd-graphics amd64-microcode firmware-atheros \
  sudo git curl wget bash

echo "==> 3. Отключение greetd (чтобы грузиться в чистый TTY)..."
sudo systemctl disable greetd 2>/dev/null || true

echo "==> 4. Удаление Wayland-окружения, терминала и утилит..."
sudo apt purge -y \
  waybar fuzzel wofi mako-notifier swaybg swayidle swaylock \
  wl-clipboard grim slurp \
  greetd tuigreet \
  kitty zsh zsh-syntax-highlighting fastfetch btop bat yazi \
  2>/dev/null || true

echo "==> 5. Удаление собранных вручную бинарников Niri и конфигов greetd..."
sudo rm -rf \
  /usr/local/bin/niri \
  /usr/local/bin/niri-session \
  /usr/local/bin/xwayland-satellite \
  /usr/share/wayland-sessions/niri.desktop \
  /usr/local/lib/systemd/user/niri* \
  /etc/greetd

echo "==> 6. Очистка зависимостей и кэша apt..."
sudo apt autoremove --purge -y
sudo apt clean

echo "==> 7. Удаление пользовательских конфигов, кэша и Rust..."
rm -rf \
  "$HOME/.config" \
  "$HOME/.cache" \
  "$HOME/.local" \
  "$HOME/.zshrc" \
  "$HOME/.zsh_history" \
  "$HOME/.cargo" \
  "$HOME/.rustup" \
  "$HOME/niri-src"

echo "=========================================="
echo "СБРОС ЗАВЕРШЁН! Перезагрузись: sudo reboot"
echo "=========================================="
