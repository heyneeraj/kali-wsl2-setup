#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_FILE="$ROOT_DIR/scripts/packages.txt"

if [[ ! -r /etc/os-release ]]; then
  echo "[!] Cannot identify this Linux distribution."
  exit 1
fi

. /etc/os-release
if [[ "${ID:-}" != "kali" ]]; then
  echo "[!] This setup is intended for Kali Linux. Detected: ${PRETTY_NAME:-unknown}"
  exit 1
fi

if ! grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
  echo "[i] WSL signature not detected. Continuing because this may be a compatible Kali environment."
fi

if [[ "$EUID" -eq 0 ]]; then
  SUDO=""
else
  SUDO="sudo"
fi

if [[ ! -f "$PACKAGE_FILE" ]]; then
  echo "[!] Missing package list: $PACKAGE_FILE"
  exit 1
fi

mapfile -t PACKAGES < <(grep -Ev '^[[:space:]]*(#|$)' "$PACKAGE_FILE")

echo "[+] Updating APT package indexes..."
$SUDO apt-get update

echo "[+] Upgrading installed packages..."
$SUDO apt-get upgrade -y

echo "[+] Installing ${#PACKAGES[@]} packages..."
$SUDO apt-get install -y "${PACKAGES[@]}"

BASHRC="$HOME/.bashrc"
if [[ -f "$BASHRC" ]]; then
  cp "$BASHRC" "$BASHRC.backup.$(date +%Y%m%d-%H%M%S)"
fi

MARKER="# >>> wsl-kali-setup aliases >>>"
if ! grep -Fq "$MARKER" "$BASHRC" 2>/dev/null; then
  cat >> "$BASHRC" <<'ALIASES'

# >>> wsl-kali-setup aliases >>>
alias ll='ls -lah'
alias update='sudo apt update && sudo apt full-upgrade -y'
alias myip='ip -brief address'
alias ports='ss -tulpen'
# <<< wsl-kali-setup aliases <<<
ALIASES
fi

echo
echo "[✓] Setup complete. Restart your Kali terminal or run: source ~/.bashrc"
