from pathlib import Path
import zipfile, textwrap, os

root = Path("/mnt/data/kali-wsl2-setup")
files = {
"README.md": r"""# Kali Linux WSL2 Security Environment

A practical, modular bootstrap repository for building a Kali Linux environment on **WSL2** for authorized VAPT, security research, CTFs, and bug-bounty work.

> Review scripts before running them. Tool availability can change with Kali repositories and upstream releases.

## Features

- WSL2 installation and verification guidance
- Kali base packages and common VAPT tools
- ProjectDiscovery Go tools (`subfinder`, `httpx`, `nuclei`, `naabu`)
- Isolated Python virtual environment
- Shell aliases and useful environment defaults
- Optional GUI application setup through WSLg
- WSL networking, backup/restore, and troubleshooting guides

## Repository layout

```text
.
├── README.md
├── LICENSE
├── .gitignore
├── Makefile
├── scripts/
│   ├── install-base.sh
│   ├── install-vapt-tools.sh
│   ├── install-go-tools.sh
│   ├── setup-python.sh
│   ├── configure-shell.sh
│   └── install-all.sh
├── config/
│   ├── aliases.sh
│   └── wslconfig.example
├── docs/
│   ├── installation.md
│   ├── tools.md
│   ├── networking.md
│   ├── gui-setup.md
│   ├── backup-restore.md
│   └── troubleshooting.md
└── .github/
    └── workflows/
        └── shellcheck.yml
```

## Quick start

### 1. Install WSL2 and Kali

Open **PowerShell as Administrator**:

```powershell
wsl --install
# Restart Windows if prompted
wsl --update
wsl --install -d kali-linux
wsl --set-default-version 2
wsl --set-default kali-linux
wsl -l -v
```

Confirm that `kali-linux` shows version `2`. See [docs/installation.md](docs/installation.md).

### 2. Clone this repository inside Kali

```bash
sudo apt update
sudo apt install -y git
git clone https://github.com/heyneeraj/kali-wsl2-setup.git
cd kali-wsl2-setup
```

### 3. Run the installer

```bash
chmod +x scripts/*.sh
./scripts/install-all.sh
```

Or install components individually:

```bash
./scripts/install-base.sh
./scripts/install-vapt-tools.sh
./scripts/install-go-tools.sh
./scripts/setup-python.sh
./scripts/configure-shell.sh
```

The scripts use `sudo` when required. The Python setup creates `~/venvs/security`.

## Included tools

| Area | Tools |
|---|---|
| Network discovery | Nmap, Masscan, Netcat, tcpdump |
| Web testing | SQLMap, Nikto, WhatWeb, Wapiti, FFUF, Gobuster |
| Reconnaissance | Subfinder, httpx, Nuclei, Naabu |
| Password auditing | John the Ripper, Hashcat, Hydra |
| Development | Git, Python, pipx, Go, jq |

Burp Suite, Metasploit Framework, Wireshark, and other larger or licensing-sensitive tools are documented as optional installs rather than forced by the main bootstrap.

## Important WSL2 limitations

WSL2 is excellent for CLI workflows, scripting, web testing, and many network tasks. It is **not a full replacement for bare-metal Kali**:

- USB Wi-Fi monitor mode and packet injection need compatible hardware and USB/IP configuration; they are not guaranteed.
- Some raw-packet, interface, VPN, and bridged-network workflows behave differently from native Linux.
- For wireless assessments, hardware labs, or kernel-level testing, use a dedicated Kali machine or VM where appropriate.
- WSLg GUI support requires a supported Windows/WSL installation.

## Safety

Use these tools only against systems you own or have explicit written authorization to assess. Do not run broad scans against public targets without permission. Keep API keys and credentials out of Git; use environment variables or local ignored files.

## Maintenance

Update Kali packages:

```bash
sudo apt update && sudo apt full-upgrade -y
```

Update Go tools by rerunning `scripts/install-go-tools.sh`.

## Author

**Neeraj Rajeev**  
GitHub: [@heyneeraj](https://github.com/heyneeraj)

## License

MIT. See [LICENSE](LICENSE).
""",
"scripts/install-base.sh": r"""#!/usr/bin/env bash
set -Eeuo pipefail

if ! grep -qi kali /etc/os-release; then
  echo "[!] This script is intended for Kali Linux." >&2
  exit 1
fi

sudo apt update
sudo apt install -y \
  ca-certificates curl wget git vim nano unzip zip tar tree jq \
  build-essential python3 python3-pip python3-venv pipx \
  golang-go ruby perl whois dnsutils netcat-openbsd \
  iproute2 iputils-ping traceroute net-tools

echo "[+] Base packages installed."
""",
"scripts/install-vapt-tools.sh": r"""#!/usr/bin/env bash
set -Eeuo pipefail

if ! grep -qi kali /etc/os-release; then
  echo "[!] This script is intended for Kali Linux." >&2
  exit 1
fi

sudo apt update
sudo apt install -y \
  nmap masscan tcpdump netcat-openbsd \
  sqlmap nikto whatweb wapiti ffuf gobuster \
  john hashcat hydra \
  aircrack-ng

echo "[+] Available VAPT packages installed."
echo "[i] Some packages may be unavailable in a particular repository snapshot."
echo "[i] Burp Suite, Metasploit, and Wireshark are intentionally not forced here."
""",
"scripts/install-go-tools.sh": r"""#!/usr/bin/env bash
set -Eeuo pipefail

if ! command -v go >/dev/null 2>&1; then
  echo "[!] Go is not installed. Run scripts/install-base.sh first." >&2
  exit 1
fi

mkdir -p "$HOME/go/bin"
export GOPATH="${GOPATH:-$HOME/go}"
export PATH="$PATH:$GOPATH/bin"

go install github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
go install github.com/projectdiscovery/httpx/cmd/httpx@latest
go install github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest
go install github.com/projectdiscovery/naabu/v2/cmd/naabu@latest

echo "[+] Go tools installed in $GOPATH/bin"
echo "[i] Ensure '$GOPATH/bin' is in PATH. Run scripts/configure-shell.sh to add it."
""",
"scripts/setup-python.sh": r"""#!/usr/bin/env bash
set -Eeuo pipefail

VENV_DIR="${HOME}/venvs/security"
mkdir -p "${HOME}/venvs"

python3 -m venv "$VENV_DIR"
# shellcheck disable=SC1091
source "$VENV_DIR/bin/activate"
python -m pip install --upgrade pip setuptools wheel
python -m pip install \
  requests beautifulsoup4 dnspython \
  scapy impacket paramiko flask fastapi uvicorn rich httpx

echo "[+] Python environment created: $VENV_DIR"
echo "[i] Activate with: source ~/venvs/security/bin/activate"
""",
"scripts/configure-shell.sh": r"""#!/usr/bin/env bash
set -Eeuo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASHRC="$HOME/.bashrc"
MARKER="# >>> kali-wsl2-setup >>>"

if ! grep -Fq "$MARKER" "$BASHRC" 2>/dev/null; then
  {
    printf '\n%s\n' "$MARKER"
    printf 'export GOPATH="${GOPATH:-$HOME/go}"\n'
    printf 'export PATH="$PATH:$HOME/go/bin:$HOME/.local/bin"\n'
    printf 'if [ -f "%s/config/aliases.sh" ]; then source "%s/config/aliases.sh"; fi\n' "$REPO_DIR" "$REPO_DIR"
    printf '# <<< kali-wsl2-setup <<<\n'
  } >> "$BASHRC"
fi

echo "[+] Shell configuration added to $BASHRC"
echo "[i] Run: source ~/.bashrc"
""",
"scripts/install-all.sh": r"""#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for script in \
  install-base.sh \
  install-vapt-tools.sh \
  install-go-tools.sh \
  setup-python.sh \
  configure-shell.sh
do
  echo
  echo "========== $script =========="
  bash "$SCRIPT_DIR/$script"
done

echo
echo "[+] Kali WSL2 bootstrap completed."
echo "[i] Open a new shell or run: source ~/.bashrc"
""",
"config/aliases.sh": r"""# Helpful aliases for the Kali WSL2 environment.
alias ll='ls -alF'
alias la='ls -A'
alias ..='cd ..'
alias update-kali='sudo apt update && sudo apt full-upgrade -y'
alias myip='ip -brief address'
alias ports='ss -tulpen'
alias serve-here='python3 -m http.server 8000'
alias activate-security='source ~/venvs/security/bin/activate'
""",
"config/wslconfig.example": r"""# Copy this file to %UserProfile%\\.wslconfig on Windows.
# Adjust memory and processors to suit your machine.
[wsl2]
memory=8GB
processors=4
swap=4GB
localhostForwarding=true
""",
"docs/installation.md": r"""# Installation

## Windows prerequisites

1. Install current Windows updates.
2. Open PowerShell as Administrator.
3. Run:

```powershell
wsl --install
```

4. Restart if requested.
5. Install Kali:

```powershell
wsl --update
wsl --install -d kali-linux
wsl --set-default-version 2
wsl --set-default kali-linux
wsl -l -v
```

Complete the first-launch UNIX username/password prompt.

## Bootstrap repository

Inside Kali:

```bash
sudo apt update
sudo apt install -y git
git clone https://github.com/heyneeraj/kali-wsl2-setup.git
cd kali-wsl2-setup
chmod +x scripts/*.sh
./scripts/install-all.sh
```

## Verify

```bash
cat /etc/os-release
whoami
go version
python3 --version
nmap --version
subfinder -version
httpx -version
nuclei -version
```

If a package is unavailable, check the Kali repository configuration and install that component separately.
""",
"docs/tools.md": r"""# Tool reference

## Installed by scripts

- **Nmap / Masscan:** network and port discovery.
- **SQLMap:** SQL injection testing in authorized environments.
- **Nikto / WhatWeb / Wapiti:** web-server and application assessment.
- **FFUF / Gobuster:** content and virtual-host discovery.
- **John / Hashcat / Hydra:** password auditing.
- **Subfinder:** passive subdomain discovery.
- **httpx:** HTTP service probing.
- **Nuclei:** template-based vulnerability checks.
- **Naabu:** port scanning.

## Optional packages

Install selectively, after reviewing package source and licensing:

```bash
sudo apt update
sudo apt install burpsuite metasploit-framework wireshark
```

Package names and availability may vary by Kali repository snapshot.

## Go tools

The Go installer uses upstream `go install ...@latest`. For repeatable team builds, pin reviewed versions rather than using `latest`.

## Authorization

Only test systems within a documented scope. Confirm permitted domains, IP ranges, request rates, test windows, and prohibited techniques before scanning.
""",
"docs/networking.md": r"""# WSL2 networking notes

Useful commands inside Kali:

```bash
ip -brief address
ip route
cat /etc/resolv.conf
ss -tulpen
ping -c 3 1.1.1.1
```

Access Windows drives under `/mnt`, for example:

```bash
cd /mnt/c/Users/<WINDOWS_USERNAME>/Downloads
```

Open the current directory in Windows Explorer:

```bash
explorer.exe .
```

WSL2 normally runs behind a virtual network. The Kali address can change after WSL restarts. Do not assume the WSL address is the same as the Windows host address.

For advanced VPN, inbound service, mirrored networking, or USB/IP configuration, consult current Microsoft WSL documentation. Network behavior depends on Windows and WSL versions.
""",
"docs/gui-setup.md": r"""# GUI applications with WSLg

On supported Windows 11 and updated WSL installations, Linux GUI applications can run through WSLg without installing a full desktop environment.

From PowerShell:

```powershell
wsl --update
wsl --shutdown
```

Inside Kali:

```bash
sudo apt update
sudo apt install -y mousepad thunar x11-apps
mousepad
```

If the application does not launch, verify WSLg support and update Windows/WSL. A full XFCE desktop over a separate remote-desktop server is a different setup and is not installed by this repository.
""",
"docs/backup-restore.md": r"""# Backup and restore

Run these commands in **PowerShell**, not inside Kali.

## Export

```powershell
wsl --shutdown
wsl --export kali-linux "$env:USERPROFILE\\kali-linux-backup.tar"
```

Store the backup somewhere secure. It may contain source code, browser data, credentials, SSH keys, and other private files.

## Import

Choose a destination folder that does not already contain the distribution:

```powershell
mkdir "$env:USERPROFILE\\WSL\\Kali-Imported"
wsl --import Kali-Imported "$env:USERPROFILE\\WSL\\Kali-Imported" "$env:USERPROFILE\\kali-linux-backup.tar" --version 2
```

The imported distribution may start as root. Set a default user through Kali's supported configuration or `/etc/wsl.conf`, then restart the distribution. Verify the user before continuing.
""",
"docs/troubleshooting.md": r"""# Troubleshooting

## `wsl --list --verbose` shows version 1

In PowerShell:

```powershell
wsl --set-version kali-linux 2
wsl --update
```

## Kali has no internet

Inside Kali:

```bash
ip route
cat /etc/resolv.conf
```

Then from PowerShell:

```powershell
wsl --shutdown
```

Restart Kali. Check Windows VPN, firewall, proxy, and DNS configuration if the issue persists.

## `command not found` for Go tools

```bash
echo "$PATH"
ls -la ~/go/bin
source ~/.bashrc
```

## Python pip reports externally-managed-environment

Use the virtual environment created by:

```bash
./scripts/setup-python.sh
source ~/venvs/security/bin/activate
```

Do not bypass Kali's externally-managed Python protection with system-wide pip installs.

## GUI app does not open

Update WSL from PowerShell and confirm that the Windows version supports WSLg:

```powershell
wsl --update
wsl --shutdown
```

## Wireless adapter not visible

WSL2 does not automatically expose a Wi-Fi adapter as a native Linux wireless interface. Use compatible USB/IP passthrough where supported, or a dedicated Kali VM/machine for wireless lab work.
""",
".gitignore": r"""# Python
__pycache__/
*.py[cod]
.venv/
venv/
.env

# Recon outputs and potentially sensitive assessment data
results/
reports/private/
*.nmap
*.gnmap
*.xml
*.jsonl
*.log

# Local configuration and secrets
.env.*
api-keys.yaml
*.pem
*.key
id_rsa
id_ed25519

# Editors / OS
.vscode/
.idea/
.DS_Store
Thumbs.db
""",
"Makefile": r"""SHELL := /usr/bin/env bash

.PHONY: all base vapt go python shell

all:
	./scripts/install-all.sh

base:
	./scripts/install-base.sh

vapt:
	./scripts/install-vapt-tools.sh

go:
	./scripts/install-go-tools.sh

python:
	./scripts/setup-python.sh

shell:
	./scripts/configure-shell.sh
""",
"LICENSE": r"""MIT License

Copyright (c) 2026 Neeraj Rajeev

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
""",
".github/workflows/shellcheck.yml": r"""name: ShellCheck

on:
  push:
  pull_request:

jobs:
  shellcheck:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install ShellCheck
        run: sudo apt-get update && sudo apt-get install -y shellcheck
      - name: Lint shell scripts
        run: shellcheck scripts/*.sh
"""
}

for rel, content in files.items():
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content.rstrip() + "\n", encoding="utf-8")

for p in (root / "scripts").glob("*.sh"):
    p.chmod(0o755)

zip_path = Path("/mnt/data/kali-wsl2-setup.zip")
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
    for p in root.rglob("*"):
        if p.is_file():
            z.write(p, p.relative_to(root.parent))

print(f"Created {len(files)} repository files.")
print(f"ZIP: {zip_path}")
print(f"Folder: {root}")
