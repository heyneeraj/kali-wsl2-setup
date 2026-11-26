#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -eq 0 ]]; then
  SUDO=""
else
  SUDO="sudo"
fi

$SUDO apt-get update
$SUDO apt-get install -y zsh
if ! command -v zsh >/dev/null 2>&1; then
  echo "[!] Zsh installation failed."
  exit 1
fi

echo "[✓] Zsh installed."
echo "To use it for this session, run: zsh"
echo "To set it as your default shell, run: chsh -s \"$(command -v zsh)\""
echo "Log out of Kali and reopen the terminal for the default-shell change."
