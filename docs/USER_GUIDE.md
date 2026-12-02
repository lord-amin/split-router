# SplitRoute User Guide

> **Language:** **English** | [فارسی (راهنمای کامل کاربری)](USER_GUIDE.fa.md)

**SplitRoute** is a native Linux split-tunneling, per-destination routing, split-DNS, and `nftables` firewall control center. It manages Linux kernel routes cleanly without altering your VPN client configuration.

---

## Table of Contents

1. [System Requirements](#1-system-requirements)
2. [Installation](#2-installation)
3. [First-Time Setup](#3-first-time-setup)
4. [Practical How-To Guides](#4-practical-how-to-guides)
5. [Screen-by-Screen Reference](#5-screen-by-screen-reference)
6. [Command-Line & Diagnostics Reference](#6-command-line--diagnostics-reference)
7. [Configuration & Runtime File Paths](#7-configuration--runtime-file-paths)
8. [Troubleshooting & Uninstallation](#8-troubleshooting--uninstallation)

---

## 1. System Requirements

Tested on **Ubuntu 24.04 LTS** and compatible with modern `systemd`-based Linux distributions:

- **Python** `3.10+` with GTK4 & Libadwaita bindings (`python3-gi`, `python3-cairo`, `gir1.2-gtk-4.0`, `gir1.2-adw-1`)
- **System networking utilities**: `iproute2` (`ip`, `ss`), `nftables` (`nft`), `network-manager` (`nmcli`), `systemd-resolved` (`resolvectl`), `pkexec` / `policykit-1`, `traceroute`, `libcap2-bin`
- **Go** `1.22+` *(only needed if building from source; not needed when installing `.deb` or `.run`)*

---

## 2. Installation

### Option A: Single-File Linux Installer (`.run`) — Recommended for End Users

No Go compiler or `git` required. Missing `apt` runtime packages are installed automatically:

```bash
chmod +x splitroute-1.0.0-linux-amd64.run
./splitroute-1.0.0-linux-amd64.run
```

Extra options supported by the `.run` installer:
- `./splitroute-1.0.0-linux-amd64.run --check` — Verify embedded package integrity
- `./splitroute-1.0.0-linux-amd64.run --extract ./out` — Extract the underlying `.deb` package
- `./splitroute-1.0.0-linux-amd64.run --uninstall` — Remove SplitRoute cleanly

### Option B: Debian / Ubuntu Package (`.deb`)

Double-click the `.deb` in your file manager, or install via terminal:

```bash
sudo apt install ./splitroute_1.0.0_amd64.deb
```

Both Option A and Option B install:
- App files under `/opt/splitroute`
- Launcher command `/usr/bin/splitroute` and desktop entry **SplitRoute**
- Privileged helper `/usr/local/libexec/splitroute-helper`
- Socket-pinned probe `/usr/local/libexec/splitroute-probe` (with `cap_net_raw=ep`)

### Option C: Build & Install from Source

```bash
sudo apt update && sudo apt install -y \
  golang-go python3-gi python3-cairo gir1.2-gtk-4.0 gir1.2-adw-1 \
  iproute2 nftables network-manager policykit-1 traceroute libcap2-bin

git clone https://github.com/lord-amin/split-router.git
cd split-router

# Build Go binaries and verify GTK4/Libadwaita
./scripts/build.sh

# Install user desktop launcher (~/.local/share/applications/splitroute.desktop)
./scripts/install.sh

# Optional: also install /usr/local/libexec binaries now
./scripts/install.sh --system

# Launch SplitRoute
./scripts/run.sh
```

> **Note:** When installed via `./scripts/install.sh`, the desktop shortcut executes `./scripts/run.sh` inside the cloned folder, so keep that folder in place. To build standalone `.deb` and `.run` packages yourself, run `./scripts/package.sh`.

---

## 3. First-Time Setup

When you first open **SplitRoute** (or from the top-right menu → **Setup Assistant…** / **Persistence › Setup Assistant**):

1. **Install the background service & probe** — Click **Install…** and enter your password once in the PolicyKit prompt. This installs `/usr/local/libexec/splitroute-helper`, `/usr/local/libexec/splitroute-probe` (`cap_net_raw=ep`), and enables `splitroute-helper.service`.
2. **Open the app at login** *(optional)* — Autostarts the GUI; routing works even when the GUI is closed as long as `splitroute-helper.service` is active.
3. **Show the system tray icon** *(optional)* — Keeps SplitRoute accessible from your top bar / system tray when closing the window.
4. **Import existing static routes** *(if detected)* — Converts existing manual routes into managed SplitRoute rules.

---

## 4. Practical How-To Guides

### A. Bypass a Full-Tunnel VPN for Internal Company Domains & Servers

**Goal:** Keep your full-tunnel VPN (`ppp0`, `tun0`, `wg0`, etc.) active for normal internet traffic, while sending internal domains and IP addresses straight through your LAN/Wi-Fi router.

1. Open **Routing Rules** in the sidebar and click **New Rule**.
2. Under **General**:
   - Set **Name** (e.g. `Company Internal`).
   - Turn **Enabled** ON.
   - Turn **Persistent (restored after reboot)** ON so routes re-apply automatically after reboots and VPN reconnects.
3. Under **Destinations**, enter one IPv4 address, CIDR subnet, or domain per line:
   ```text
   talk.tiddev.com
   ci.tiddev.com
   portal.tiddev.com
   fin.tiddev.com
   192.168.100.67
   192.168.100.52
   192.168.100.105
   ```
   *(Tip: If your entire internal subnet such as `192.168.100.0/24` should bypass the VPN, you can enter that CIDR directly instead of individual IPs.)*
4. Under **Send traffic via**:
   - Select **Interface's router**.
   - Choose your physical LAN/Wi-Fi interface (e.g., `enp3s0` / `Ethernet` or `wlp4s0` / `Wi-Fi`) — **not** the VPN tunnel (`ppp0`).
5. Click **Resolve domains now** to preview the exact `ip route replace ...` commands.
6. Click **Save & Apply** and authorize the PolicyKit prompt.

### B. Ensure Internal Company DNS Resolves While VPN Is Active

If internal domains only resolve via your company's internal DNS servers (for example `192.168.100.2` and `192.168.100.3`):

1. Include those DNS server IPs (or their subnet, e.g. `192.168.100.0/24`) in your bypass **Routing Rule** above so DNS queries reach them outside the VPN tunnel.
2. Open **DNS** in the sidebar → **Per-domain resolvers** → click **Add**.
   - **Domain**: `tiddev.com` *(covers `tiddev.com` and all subdomains like `portal.tiddev.com`)*
   - **Name servers**: `192.168.100.2 192.168.100.3`
   - Turn **Enabled** ON, click **Save**, then click **Apply**.
3. Open **Path Check** and enter `portal.tiddev.com` or `192.168.100.67` to verify traffic exits via Ethernet/Wi-Fi instead of the VPN tunnel.

### C. Protect Traffic with the Kill Switch

1. Open **Kill Switch** in the sidebar.
2. Choose a mode:
   - **Block selected services**: Only blocks specific destinations (for example Telegram's preset CIDR list or custom lists) outside allowed paths.
   - **Block everything except allowed**: Full kill switch — only allows traffic out of your chosen VPN tunnel(s), LAN/RFC1918 ranges (if enabled), and detected/learned VPN server peer endpoints (`xray`, `sing-box`, `v2ray`, `openvpn`, `wireguard`, etc.).
3. Click **Preview nftables Rules** to inspect the exact `table inet splitroute` ruleset before applying, then click **Apply**.

---

## 5. Screen-by-Screen Reference

### Overview Section
- **Dashboard**: Displays Local IP, Public IPv4/IPv6 with Geo/ASN metadata, default **Internet Egress**, **Routing Rules** summary, per-adapter public IP checks (**My public IP by path**), **Managed routes**, and live active interfaces with throughput counters.
- **Connections**: Live socket monitor (`ss -tunap`) mapping processes to remote IPs, ports, and egress interfaces. Flags connections leaving outside the full-tunnel VPN and provides quick actions to create a rule or block an address.
- **Traffic**: Per-interface Rx/Tx historical charts across **15m**, **1h**, **24h**, and **7d** windows.
- **Speed Test**: Multi-stream Cloudflare / LibreSpeed download & upload benchmarks with a 270° logarithmic dial, sparkline, idle ping/jitter, loaded latency (bufferbloat rating), and interface pinning (`SO_BINDTODEVICE` via `splitroute-probe`).

### Routing Section
- **Routing Rules**: Create, edit, duplicate, search, toggle, delete, and apply routing rules. Supports **Interface's router** (tracks DHCP gateway changes), **Directly on interface** (for PPP/VPN tunnels), and **Specific gateway**. Displays **PendingBanner** until changes are applied. Also supports **Leave routes in place when removed** for sensitive routes shared with VPN clients.
- **Profiles**: Group rules and kill switch state (`Leave as configured`, `Force on`, `Force off`) into named profiles. Profiles can be switched manually or auto-matched by current router IP/MAC fingerprint.
- **Kill Switch**: Isolated `table inet splitroute` firewall preventing leaks when a VPN disconnects. Includes **Block selected services** and **Block everything except allowed** modes, VPN peer auto-learning, and live `nftables` preview.
- **Block List**: Blocks IPs, IPv4/IPv6 CIDRs, or domains across every interface (including VPN tunnels) using `nftables` + `systemd-resolved` + `/etc/hosts`.
- **Routing Table**: Live view of IPv4 and IPv6 kernel routing tables (`ip -j route`) with ownership badges (`SplitRoute`, system, VPN), flag explanations, one-off route add/delete, and **Import Static Routes**.
- **Path Check**: End-to-end diagnostic for any IP or domain showing DNS lookup results, `ip route get` decision, matched SplitRoute rule, kill switch/block list verdict, TCP 443 latency, and live `traceroute`.
- **DNS**: Runs a **DNS leak test** (`bash.ws`), audits active `resolvectl` name servers (flagging non-private resolvers reached outside the tunnel), and manages **Per-domain resolvers** backed by `srdns*` dummy links.

### System Section
- **Network Adapters**: Detailed interface inspection (IPv4/IPv6, MAC, gateway, DNS, MTU, 64-bit counters), custom display aliases, Up/Down toggle, Wi-Fi radio toggle, DHCP renewal, custom DNS/MTU editing, and **Flush DNS Cache**.
- **Automation**: Event-driven triggers running inside `splitroute-helper.service` on Netlink changes:
  - Events: `Full-tunnel VPN disconnects`, `Full-tunnel VPN connects`, `An interface goes down`, `An interface comes up`, `Internet traffic switches interface`, `Joined a different network`
  - Actions: send desktop notification, re-learn VPN servers, force kill switch On/Off/Auto, or switch/clear a Profile.
- **Persistence**: Manages `splitroute-helper.service` (`Enable/Disable`, reconciliation **Interval (s)** from `15` to `3600`, **Run Now**, **Update Service**), startup login autostart, system tray toggle, explanation of persistent vs. until-reboot storage, and live helper log viewer (`/var/log/splitroute.log`).
- **Backup & Restore**: Export/import complete JSON configuration bundles (replace or merge rules, optionally restore adapter aliases and settings), inspect automatic snapshots, or reset configuration to defaults.
- **Activity Log**: Chronological log of all actions, applies, and diagnostics from the current session.
- **About**: Version information, architecture summary, and project links.

### Header Bar, Menu & Tray
- **Apply / Applied** button: Turns active whenever draft workspace changes differ from live applied state; triggers a single `pkexec` batch apply.
- **Refresh** button (`Ctrl+R`): Immediately re-scans interfaces, routes, sockets, DNS, and helper status.
- **App Menu (`≡`)**: `New Routing Rule`, `Flush DNS Cache`, `Setup Assistant…`, `Settings…` (refresh interval, `Show system interfaces`, `Hide link-local kernel entries`, public IP Geo provider `ipinfo.io`/`ipwho.is`, daily update check, file paths), `Quit SplitRoute`.
- **System Tray**: Displays live status/icon (`Icon`, `Country flag`, `Flag + IP`, or `↓/↑ Speed` in tray preferences), quick popup summary, and keeps running in the background when the main window is closed.

---

## 6. Command-Line & Diagnostics Reference

```bash
# Launch GUI (when installed via .deb / .run)
splitroute

# Launch GUI (from source checkout)
./scripts/run.sh

# Non-destructive self-test (prints interfaces, DNS, path check, nft preview, public IP)
splitroute --selftest          # or: ./scripts/run.sh --selftest

# Dry-run route plan against a helper rules JSON file (no root required)
/usr/local/libexec/splitroute-helper plan /etc/splitroute/rules.json

# Helper subcommands (root required except plan & version)
splitroute-helper version
sudo splitroute-helper apply --trigger manual
sudo splitroute-helper detect-vpn
sudo splitroute-helper killswitch-off
sudo splitroute-helper remove-all

# Speed test & probe worker (uses SO_BINDTODEVICE when cap_net_raw=ep is set)
/usr/local/libexec/splitroute-probe public-ip --interface enp3s0
/usr/local/libexec/splitroute-probe ping --interface enp3s0 --url https://speed.cloudflare.com/__down?bytes=0
```

---

## 7. Configuration & Runtime File Paths

| Path | Owner | Purpose |
|---|---|---|
| `~/.config/splitroute/workspace.json` | User | Draft rules, profiles, triggers, kill switch, block list, aliases, settings |
| `~/.config/splitroute/ui_prefs.json` | User | Tray & UI preferences |
| `~/.local/share/splitroute/Backups/` | User | Saved & automatic JSON backups |
| `~/.local/share/splitroute/traffic-history.json` | User | Historical adapter throughput samples |
| `~/.local/share/splitroute/speedtests.json` | User | Speed test history |
| `/etc/splitroute/rules.json` | `root` | Persistent routing rules applied at boot |
| `/etc/splitroute/killswitch.json` | `root` | Applied kill switch, block list, and automation config |
| `/etc/splitroute/dns-cache.json` | `root` | Last resolved domain → IPv4 cache for fast boot recovery |
| `/etc/splitroute/learned-vpn-servers.json` | `root` | Auto-learned VPN peer endpoints for kill switch allowlisting |
| `/etc/systemd/system/splitroute-helper.service` | `root` | Systemd background service unit |
| `/run/splitroute/` | `root` | `tmpfs` directory (`session-rules.json` cleared on reboot, `status.json`, `events.json`, `killswitch.nft`) |
| `/var/log/splitroute.log` | `root` | Helper & daemon execution log |

---

## 8. Troubleshooting & Uninstallation

### Common Issues

1. **A domain rule shows `waiting` or fails to resolve**
   - Click **Resolve domains now** inside the rule editor or check **Path Check**.
   - If the domain belongs to an internal network, ensure your internal DNS server IP is reachable outside the VPN tunnel and configured under **DNS › Per-domain resolvers**.
2. **Per-interface speed test or per-path Public IP fails without password prompt**
   - Verify capability on `splitroute-probe`:
     ```bash
     getcap /usr/local/libexec/splitroute-probe
     ```
     Expected output includes `cap_net_raw=ep`. If missing, re-apply via **Persistence** or run:
     ```bash
     sudo setcap cap_net_raw=ep /usr/local/libexec/splitroute-probe
     ```
3. **Routes disappear after VPN reconnects or system reboot**
   - Verify the rule's **Persistent (restored after reboot)** switch is ON, and ensure **Background route service** is enabled in **Persistence**.
4. **Resetting everything cleanly**
   - Inside **Persistence** or **Backup & Restore**, use **Reset to Default** / remove service, or run `sudo splitroute-helper remove-all`.

### Uninstallation

- **If installed via `.deb` or `.run`:**
  ```bash
  sudo apt remove splitroute
  # Or completely purge /etc/splitroute, /run/splitroute and systemd unit:
  sudo apt purge splitroute
  ```
- **If installed from source:**
  1. Disable and remove routes/service inside **Persistence** (or run `sudo /usr/local/libexec/splitroute-helper remove-all`).
  2. Remove `/usr/local/libexec/splitroute-helper`, `/usr/local/libexec/splitroute-probe`, and `~/.local/share/applications/splitroute.desktop`.
