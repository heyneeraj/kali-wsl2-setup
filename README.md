# WSL Kali Setup

A beginner-friendly, repeatable setup project for **Kali Linux on Windows Subsystem for Linux 2 (WSL 2)**.

This repository automates base package updates, installs a curated set of command-line utilities, and adds useful shell aliases. It is intended for personal labs, CTFs, and authorized security testing.

## Features

- Checks that the script is running inside Kali/WSL
- Updates and upgrades APT packages
- Installs common CLI, networking, development, and security tools
- Adds optional Zsh configuration
- Creates a backup before changing `.bashrc`
- Keeps tool installation modular

## Requirements

- Windows 10 (version 2004+) or Windows 11
- WSL 2 enabled
- Kali Linux installed from the Microsoft Store or imported manually
- Internet connection

## 1. Install WSL 2 and Kali

Run PowerShell as Administrator:

```powershell
wsl --install
wsl --set-default-version 2
wsl --install -d kali-linux
```

If Kali is already installed, check its WSL version:

```powershell
wsl --list --verbose
```

If needed:

```powershell
wsl --set-version kali-linux 2
```

Launch Kali and create your Linux username/password.

## 2. Clone this repository inside Kali

```bash
sudo apt update
sudo apt install -y git
git clone https://github.com/YOUR_USERNAME/wsl-kali-setup.git
cd wsl-kali-setup
```

Replace `YOUR_USERNAME` with your GitHub username.

## 3. Run the setup

```bash
chmod +x scripts/*.sh
./scripts/setup.sh
```

Install optional Zsh configuration:

```bash
./scripts/setup-zsh.sh
```

Restart the Kali terminal after setup.

## Installed tools

The default setup includes:

- Essentials: `git`, `curl`, `wget`, `vim`, `nano`, `jq`, `unzip`, `htop`
- Networking: `iproute2`, `iputils-ping`, `dnsutils`, `net-tools`, `traceroute`, `whois`
- Development: `python3`, `python3-pip`, `python3-venv`, `golang`, `nodejs`, `npm`
- Security utilities: `nmap`, `tcpdump`, `netcat-openbsd`, `whatweb`, `sqlmap`, `nikto`

Some packages may not be available in every Kali repository snapshot. If APT reports a package unavailable, remove it from `scripts/packages.txt` and rerun the installer.

## Project structure

```text
wsl-kali-setup/
├── README.md
├── LICENSE
├── .gitignore
└── scripts/
    ├── setup.sh
    ├── setup-zsh.sh
    └── packages.txt
```

## Useful WSL commands

Run from PowerShell:

```powershell
wsl --list --verbose
wsl -d kali-linux
wsl --shutdown
wsl --update
```

Export a backup:

```powershell
wsl --export kali-linux kali-backup.tar
```

Import a backup (choose a destination folder first):

```powershell
wsl --import kali-lab C:\WSL\Kali-Lab kali-backup.tar
```

## Troubleshooting

**`wsl --list --verbose` shows version 1**

```powershell
wsl --set-version kali-linux 2
```

**APT package not found**

```bash
sudo apt update
apt-cache search PACKAGE_NAME
```

Remove unavailable package names from `scripts/packages.txt`.

**DNS or network issue**

From PowerShell:

```powershell
wsl --shutdown
```

Then reopen Kali. If the issue continues, check Windows VPN, firewall, and WSL networking configuration.

## Responsible use

These tools are for systems you own or have explicit permission to assess, including isolated labs and CTF environments. Do not scan or test third-party systems without authorization.

## License

MIT. See [LICENSE](LICENSE).
