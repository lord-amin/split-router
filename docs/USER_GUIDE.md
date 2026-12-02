# SplitRoute Complete User Guide

> **Language:** **English** | [فارسی (راهنمای جامع کاربری)](USER_GUIDE.fa.md)

**SplitRoute** is a native Linux per-destination routing, VPN split-tunneling, per-domain DNS, and isolated `nftables` firewall control center. It manages Linux kernel routing (`ip route`) and firewall policy (`table inet splitroute`) cleanly without modifying your VPN client configuration.

---

## Table of Contents

1. [System Requirements & Architecture](#1-system-requirements--architecture)
2. [Installation & Removal](#2-installation--removal)
3. [First-Time Setup (`Setup Assistant`)](#3-first-time-setup-setup-assistant)
4. [Practical Cookbook & Real-World Examples](#4-practical-cookbook--real-world-examples)
   - [Example 1: Bypass a Full-Tunnel VPN for Internal Company Portals & IPs](#example-1-bypass-a-full-tunnel-vpn-for-internal-company-portals--ips)
   - [Example 2: Route Corporate Domains to Internal DNS (`Per-domain resolvers`)](#example-2-route-corporate-domains-to-internal-dns-per-domain-resolvers)
   - [Example 3: Send Specific Traffic Over a Secondary VPN Tunnel (`Directly on interface`)](#example-3-send-specific-traffic-over-a-secondary-vpn-tunnel-directly-on-interface)
   - [Example 4: Send a Subnet Through a Custom LAN Router (`Specific gateway`)](#example-4-send-a-subnet-through-a-custom-lan-router-specific-gateway)
   - [Example 5: Strict Kill Switch (`Block everything except allowed`)](#example-5-strict-kill-switch-block-everything-except-allowed)
   - [Example 6: Selective Service Kill Switch (e.g., Lock Telegram to VPN)](#example-6-selective-service-kill-switch-eg-lock-telegram-to-vpn)
   - [Example 7: Automatic Network Switching with `Profiles` & `Automation` Triggers](#example-7-automatic-network-switching-with-profiles--automation-triggers)
   - [Example 8: Find and Block a Leaking App via `Connections`, `Block List`, and `Path Check`](#example-8-find-and-block-a-leaking-app-via-connections-block-list-and-path-check)
5. [Rule Editor Fields & Status Badges Reference](#5-rule-editor-fields--status-badges-reference)
6. [Screen-by-Screen Reference](#6-screen-by-screen-reference)
7. [CLI, Dry-Run JSON Planning & Diagnostics](#7-cli-dry-run-json-planning--diagnostics)
8. [File Paths, Maintenance & Troubleshooting](#8-file-paths-maintenance--troubleshooting)

---

## 1. System Requirements & Architecture

### Requirements
Tested on **Ubuntu 24.04 LTS** and compatible with modern `systemd`-based Linux distributions:

- **Python `3.10+`** with GTK4 and Libadwaita bindings (`python3-gi`, `python3-cairo`, `gir1.2-gtk-4.0`, `gir1.2-adw-1`)
- **Standard Linux networking tools:** `iproute2` (`ip`, `ss`), `nftables` (`nft`), `network-manager` (`nmcli`), `systemd-resolved` (`resolvectl`), `pkexec` / `policykit-1`, `traceroute`, `libcap2-bin`
- **Go `1.22+`:** Required only when compiling from source; **not** needed when installing `.deb` or `.run` releases.

### How SplitRoute Works Under the Hood
- **SplitRoute GUI (Unprivileged):** Runs as your normal user, edits draft workspace config in `~/.config/splitroute/workspace.json`, and never mutates system networking until you click **Apply** (or **Save & Apply**).
- **Privileged Helper (`splitroute-helper`):** A root Go binary invoked either on-demand via a single `pkexec` prompt or automatically by `splitroute-helper.service`. It resolves domains, installs `ip route replace ... metric 10` entries, manages `srdns*` dummy links for `systemd-resolved`, and loads atomic `nftables` rules inside `table inet splitroute`.
- **Why SplitRoute Rules Win Over Full-Tunnel VPNs:** Full-tunnel VPNs typically install default catch-all routes (`0.0.0.0/0` or `0.0.0.0/1 + 128.0.0.0/1`). SplitRoute installs more specific `/32` host or CIDR routes with `metric 10`, which always win kernel Longest Prefix Match lookups.
- **Socket-Pinned Probe (`splitroute-probe`):** Granted `cap_net_raw=ep` so it can bind HTTP probes and speed tests to any chosen interface via `SO_BINDTODEVICE` without requiring a password prompt.

---

## 2. Installation & Removal

### Option A: Ubuntu / Debian Package (`.deb`)

Download the latest `.deb` from [GitHub Releases](https://github.com/lord-amin/split-router/releases/latest) and install it:

```bash
wget https://github.com/lord-amin/split-router/releases/download/v1.0.0/splitroute_1.0.0_amd64.deb
sudo apt install ./splitroute_1.0.0_amd64.deb
```

### Option B: Standalone Linux Installer (`.run`)

No `git` or `go` required; installs missing `apt` dependencies automatically:

```bash
chmod +x splitroute-1.0.0-linux-amd64.run
./splitroute-1.0.0-linux-amd64.run
```

Extra `.run` flags:
- `./splitroute-1.0.0-linux-amd64.run --check` — Verify embedded package integrity
- `./splitroute-1.0.0-linux-amd64.run --extract ./out` — Extract the underlying `.deb`
- `./splitroute-1.0.0-linux-amd64.run --uninstall` — Uninstall SplitRoute cleanly

### Option C: Build & Install from Source

```bash
sudo apt update && sudo apt install -y \
  golang-go python3-gi python3-cairo gir1.2-gtk-4.0 gir1.2-adw-1 \
  iproute2 nftables network-manager policykit-1 traceroute libcap2-bin

git clone https://github.com/lord-amin/split-router.git
cd split-router

./scripts/build.sh
./scripts/install.sh
./scripts/install.sh --system   # optional: pre-install /usr/local/libexec binaries
./scripts/run.sh
```

> **Note:** When installed via `./scripts/install.sh`, the desktop shortcut executes `./scripts/run.sh` inside the cloned directory, so keep that directory intact. To build `.deb` and `.run` installers in `dist/`, run `./scripts/package.sh`.

### Uninstallation

- **Installed via `.deb` or `.run`:**
  ```bash
  sudo apt remove splitroute
  # Or purge /etc/splitroute, /run/splitroute, and systemd unit:
  sudo apt purge splitroute
  ```
- **Installed from source:** Use **Persistence** / **Backup & Restore › Reset to Default** (or run `sudo /usr/local/libexec/splitroute-helper remove-all`) and remove `/usr/local/libexec/splitroute-helper`, `/usr/local/libexec/splitroute-probe`, and `~/.local/share/applications/splitroute.desktop`.

---

## 3. First-Time Setup (`Setup Assistant`)

Open from the top-right menu (`≡`) → **Setup Assistant…** (or **Persistence › Setup Assistant**):

1. **Install the background service & probe** — Click **Install…** and authorize once via `pkexec` to install `/usr/local/libexec/splitroute-helper`, `/usr/local/libexec/splitroute-probe` (`cap_net_raw=ep`), and enable `splitroute-helper.service`.
2. **Open the app at login** *(optional)* — Creates `~/.config/autostart/splitroute.desktop`. Routing still works at boot without the GUI open as long as the background service is enabled.
3. **Show the system tray icon** *(optional)* — Keeps SplitRoute running in the system tray when closing the main window.
4. **Import existing static routes** *(if found)* — Converts manually configured routes into managed SplitRoute rules.
5. **Create your first rule** — Quick shortcut to the rule editor.

---

## 4. Practical Cookbook & Real-World Examples

### Example 1: Bypass a Full-Tunnel VPN for Internal Company Portals & IPs

**Scenario:** Your full-tunnel VPN (`ppp0`, `tun0`, or `wg0`) carries all internet traffic, making internal company portals and servers unreachable unless you disconnect the VPN.

1. Open **Routing Rules** in the sidebar and click **New Rule**.
2. Under **General**:
   - **Name:** `Tiddev Internal`
   - **Enabled:** ON
   - **Persistent (restored after reboot):** ON
   - **Notes:** `Direct access to internal portals and servers past VPN`
3. Under **Destinations**, paste one host, CIDR, or domain per line:
   ```text
   talk.tiddev.com
   ci.tiddev.com
   portal.tiddev.com
   fin.tiddev.com
   192.168.100.67
   192.168.100.52
   192.168.100.105
   ```
4. Under **Send traffic via**:
   - Select **Interface's router**.
   - Select your local network adapter (e.g., **Ethernet — `enp3s0`** or **Wi-Fi — `wlp4s0`**) — **not** the VPN tunnel (`ppp0`).
5. Click **Resolve domains now** to inspect the exact kernel commands in **What will run**:
   ```text
   ip route replace 192.168.100.67/32 via 192.168.20.1 dev enp3s0 metric 10
   ip route replace 192.168.100.52/32 via 192.168.20.1 dev enp3s0 metric 10
   ip route replace 192.168.100.105/32 via 192.168.20.1 dev enp3s0 metric 10
   ip route replace <resolved IP>/32 via 192.168.20.1 dev enp3s0 metric 10    # portal.tiddev.com
   ```
6. Click **Save & Apply** and authorize the PolicyKit prompt.
7. Open **Path Check** and test `portal.tiddev.com` (should show Ethernet/Wi-Fi + rule `Tiddev Internal`) and `1.1.1.1` (still goes through VPN).

---

### Example 2: Route Corporate Domains to Internal DNS (`Per-domain resolvers`)

**Scenario:** Internal hosts like `192.168.100.67` work after Example 1, but `portal.tiddev.com` fails to resolve because only internal DNS servers (e.g., `192.168.100.2` and `192.168.100.3`) know internal hostnames.

1. Add `192.168.100.2` and `192.168.100.3` (or `192.168.100.0/24`) to your bypass **Routing Rule** (`Tiddev Internal`) so DNS packets reach those servers outside the VPN.
2. Open **DNS** in the sidebar → **Per-domain resolvers** → click **Add**:
   - **Domain:** `tiddev.com` *(automatically covers `tiddev.com` and all subdomains)*
   - **Name servers:** `192.168.100.2 192.168.100.3`
   - **Enabled:** ON → click **Save**, then click **Apply**.
3. SplitRoute configures a `srdns*` dummy link in `systemd-resolved` with routing domain `~tiddev.com`, keeping public DNS isolated on your VPN while resolving corporate domains locally.
4. Run **DNS leak test** → **Run Test** in the **DNS** view to confirm public queries still stay inside your VPN.

---

### Example 3: Send Specific Traffic Over a Secondary VPN Tunnel (`Directly on interface`)

**Scenario:** You run a WireGuard interface `wg0` alongside your main connection and want only `10.80.0.0/16` and `git.work.internal` sent through `wg0`.

1. Open **Routing Rules** → **New Rule**.
2. Set **Name** = `Work WireGuard`, **Persistent** = ON.
3. Add `10.80.0.0/16` and `git.work.internal` under **Destinations**.
4. Under **Send traffic via**, choose **Directly on interface** and pick `wg0`. *(Always use `Directly on interface` for point-to-point/tunnel interfaces such as `wg0`, `tun0`, or `ppp0` that have no gateway IP.)*
5. Click **Save & Apply** (`ip route replace 10.80.0.0/16 dev wg0 metric 10`).

---

### Example 4: Send a Subnet Through a Custom LAN Router (`Specific gateway`)

**Scenario:** Your default modem is `192.168.20.1`, while a secondary router on the same LAN (`192.168.20.254`) bridges to branch subnet `10.50.0.0/16`.

1. Open **Routing Rules** → **New Rule**.
2. Set **Name** = `Branch Office Router`, **Destinations** = `10.50.0.0/16`.
3. Under **Send traffic via**, choose **Specific gateway** and enter `192.168.20.254`.
4. Click **Save & Apply** (`ip route replace 10.50.0.0/16 via 192.168.20.254 metric 10`).

---

### Example 5: Strict Kill Switch (`Block everything except allowed`)

**Scenario:** If your VPN disconnects unexpectedly, no unencrypted traffic should leak over `enp3s0` or `wlp4s0`, while local LAN devices, your bypass routing rules, and VPN server endpoints remain reachable so the VPN can reconnect.

1. Connect your VPN first.
2. Open **Kill Switch** and choose **Block everything except allowed**.
3. Under **Guarded interfaces**, check only your physical/internet adapters (`enp3s0`, `wlp4s0`) — **never** guard the VPN tunnel itself.
4. Under **Allowed through guarded interfaces**, keep:
   - `Local networks, link-local, multicast`
   - `Destinations of your routing rules` *(so rules from Example 1 keep working!)*
   - `DNS to the system resolvers`
   - `DHCP (keeps Ethernet/Wi-Fi getting an address)`
   - `Learn VPN servers automatically`
5. Click **Detect VPN Servers** to save your active VPN peer IPs, and optionally add extra allowed IPs/CIDRs/domains in **Extra allowed destinations**.
6. Click **Preview nftables Rules** to inspect `table inet splitroute`, toggle the Kill Switch switch ON, and click **Apply**.
7. Need an emergency bypass? Click the red **Turn Off Now** button (or run `sudo /usr/local/libexec/splitroute-helper killswitch-off`).

---

### Example 6: Selective Service Kill Switch (e.g., Lock Telegram to VPN)

**Scenario:** Keep regular internet working when the VPN disconnects, but ensure a specific service (such as Telegram) is blocked on Ethernet/Wi-Fi unless the VPN tunnel is active.

1. Open **Kill Switch** and choose **Block selected services**.
2. Guard `enp3s0` / `wlp4s0` under **Guarded interfaces**.
3. Under **Blocked services**, enable the built-in **Telegram** preset (use **Update from Source** to refresh ranges or **Add Telegram Preset** if deleted), or click **Add List** to define custom service ranges/domains.
4. Enable Kill Switch and click **Apply**.

---

### Example 7: Automatic Network Switching with `Profiles` & `Automation` Triggers

**Profiles (Office vs. Home):**
1. Connect to your office network, open **Profiles** → **New Profile**.
2. Set **Name** = `Office`, **Kill switch** = `Force off`, toggle which **Active rules** belong to this profile, then click **`Add Current Network (<router IP>)`** to fingerprint the office router's IP & MAC. Click **Create** and **Apply**.
3. Repeat for `Home` on your home Wi-Fi. Whenever you join either network, `splitroute-helper` activates that profile automatically.

**Automation Triggers:**
1. Open **Automation** → **New Trigger**.
2. Set **Name** = `VPN dropped alert`, **When** = `Full-tunnel VPN disconnects`.
3. Under **Then**, enable **Send a notification** and **Re-learn VPN servers (for the kill switch)** (and optionally switch profile or kill switch mode).
4. Save and **Apply** — executed by `splitroute-helper.service` within seconds via Netlink events.

---

### Example 8: Find and Block a Leaking App via `Connections`, `Block List`, and `Path Check`

1. Open **Connections** in the sidebar (auto-refreshes every 3 seconds; click **Pause** to freeze the list).
2. Check **Only outside VPN tunnel** or filter by app name / IP / port.
3. Click **Create Rule** on any connection to route it properly, or click **Block** to add it to **Block List** (blocks across *every* interface including the VPN via `nftables` + `systemd-resolved` + `/etc/hosts`).
4. Verify with **Path Check** and **Run Traceroute**.

---

## 5. Rule Editor Fields & Status Badges Reference

### Rule Editor Fields
- **`Name`:** Human-readable rule label (required).
- **`Enabled`:** Keeps rule in your draft workspace without installing kernel routes when OFF.
- **`Persistent (restored after reboot)`:**
  - ON (`Persistent`): Saved in `/etc/splitroute/rules.json`, restored at boot and on network/VPN changes.
  - OFF (`Until reboot`): Saved in `/run/splitroute/session-rules.json` (`tmpfs`), automatically cleared on reboot.
- **`Notes`:** Optional description (searchable in Rules list).
- **`Leave routes in place when removed`:** Prevents removing kernel routes when disabling/deleting the rule (useful for routes shared with VPN daemons).
- **`Destinations`:** IPv4 addresses (`203.0.113.10`), CIDR networks (`10.20.0.0/16`), or domains (`example.com`), separated by newlines, spaces, or commas.
- **`Send traffic via` modes:**
  - `Interface's router`: Automatically tracks the adapter's current DHCP gateway IP.
  - `Directly on interface`: Sends packets directly out `dev <iface>` without a gateway (for PPP/VPN tunnels).
  - `Specific gateway`: Pins routes to a fixed IPv4 next-hop gateway IP.
- **`Resolve domains now`:** Resolves listed domains immediately to preview exact `ip route replace` commands under **What will run**.
- **`Save` vs. `Save & Apply`:** `Save` updates the draft workspace only (flagged in the pending banner); `Save & Apply` immediately commits via `pkexec`.

### Rule Status Badges
- **`applied` (green):** Every expected IP/CIDR route for this rule is currently present in the kernel table.
- **`partial` (orange):** Some routes are installed, others are missing or unresolved.
- **`waiting` (orange):** Target interface/gateway is currently down or DNS failed; the background daemon retries automatically when network state changes.
- **`failed` (red):** Kernel route installation failed (check details under the rule card or in **Activity Log**).
- **`disabled` (gray):** Rule is switched off.

---

## 6. Screen-by-Screen Reference

- **Dashboard:** `Local IP`, `Public IPv4`, `Internet Egress`, `Routing Rules` tiles; Geo/ASN public IPv4/IPv6 card; **My public IP by path** (`splitroute-probe`); **Managed routes**; live active interfaces with throughput counters.
- **Connections:** Live `ss -tunap` monitor for your user processes (root-owned VPN cores/system daemons are omitted by `ss` without root), leak highlighting, filters, **Pause**, quick rule/block actions.
- **Traffic:** Per-adapter Rx/Tx historical charts across **15m**, **1h**, **24h**, and **7d**.
- **Speed Test:** Multi-stream Cloudflare & LibreSpeed benchmark with `Mbps`/`MB/s` selector, 270° logarithmic dial, sparkline, idle ping/jitter, loaded latency, interface selector (`splitroute-probe` `SO_BINDTODEVICE`), and history.
- **Routing Rules:** Full rule CRUD, search, duplicate, path-check shortcut, **Import Static Routes**, and daemon reminder banner.
- **Profiles:** Profile management, rule sets, per-profile kill switch override, and router MAC/IP auto-matching.
- **Kill Switch:** Isolated `table inet splitroute`, `nftables` preview, VPN peer auto-learning, emergency **Turn Off Now**.
- **Block List:** System-wide (including VPN) IP/CIDR/domain blocking via `nftables` + `systemd-resolved` + `/etc/hosts`.
- **Routing Table:** Live IPv4/IPv6 kernel routing table (`ip -j route`), ownership badges, flag legend, **Add One-off Route**, and **Import Static Routes**.
- **Path Check:** DNS resolution timing, `ip route get` verdict, matched rule/kill switch/block list status, TCP 443 latency, and live `traceroute`.
- **DNS:** `bash.ws` leak test, `resolvectl` audit with outside-tunnel leak warnings, and **Per-domain resolvers**.
- **Network Adapters:** Addresses, MAC, gateway, DNS, MTU, 64-bit counters, friendly aliases, interface/Wi-Fi toggles, **Renew DHCP**, MTU/DNS edits, **Flush DNS Cache**.
- **Automation:** Netlink event triggers (`tunnelDown`, `tunnelUp`, `interfaceDown`, `interfaceUp`, `egressChanged`, `networkChanged`) with notification, peer learning, kill switch, and profile actions.
- **Persistence:** `splitroute-helper.service` toggle, reconciliation **Interval (s)** (`15–3600s`), **Run Now**, startup/tray toggles, and live `/var/log/splitroute.log` viewer.
- **Backup & Restore:** Export/import JSON bundles (replace or merge), automatic snapshots after every successful apply, and granular **Reset to Default**.
- **Activity Log & About:** Chronological session log and version/architecture info.
- **Settings & Tray:** Refresh interval (`2/5/10/30s`), system interface & link-local visibility, Geo provider (`ipinfo.io`/`ipwho.is`), daily GitHub Releases update check, and tray display modes (`Icon`, `Country flag`, `Flag + IP`, `↓/↑ Speed`).

---

## 7. CLI, Dry-Run JSON Planning & Diagnostics

### Commands

```bash
# Launch GUI
splitroute                     # or ./scripts/run.sh from source checkout

# Non-destructive self-test (no root required)
splitroute --selftest          # or ./scripts/run.sh --selftest

# Helper CLI
/usr/local/libexec/splitroute-helper version
sudo /usr/local/libexec/splitroute-helper apply --trigger manual
sudo /usr/local/libexec/splitroute-helper detect-vpn
sudo /usr/local/libexec/splitroute-helper killswitch-off
sudo /usr/local/libexec/splitroute-helper remove-all

# Direct interface-pinned probe commands
/usr/local/libexec/splitroute-probe public-ip --interface enp3s0
/usr/local/libexec/splitroute-probe ping --interface enp3s0 --url https://speed.cloudflare.com/__down?bytes=0
```

### Dry-Run Route Planning with `splitroute-helper plan`

Test what routes a rules JSON file will generate without modifying anything:

```bash
cat > /tmp/sample-rules.json <<'EOF'
{
  "version": 1,
  "rules": [
    {
      "id": "tiddev-internal",
      "name": "Tiddev Internal",
      "destinations": [
        "talk.tiddev.com",
        "ci.tiddev.com",
        "portal.tiddev.com",
        "fin.tiddev.com",
        "192.168.100.67",
        "192.168.100.52",
        "192.168.100.105"
      ],
      "via": {
        "kind": "interfaceRouter",
        "interface": "enp3s0"
      },
      "enabled": true,
      "persistent": true,
      "notes": "Company internal hosts outside VPN"
    }
  ]
}
EOF

/usr/local/libexec/splitroute-helper plan /tmp/sample-rules.json
```

---

## 8. File Paths, Maintenance & Troubleshooting

### Key File Paths

| Purpose | Path | Owner |
|---|---|---|
| User draft workspace | `~/.config/splitroute/workspace.json` | User |
| UI & tray preferences | `~/.config/splitroute/ui_prefs.json` | User |
| JSON backups & snapshots | `~/.local/share/splitroute/Backups/` | User |
| Traffic & speed history | `~/.local/share/splitroute/{traffic-history,speedtests}.json` | User |
| Persistent routing rules | `/etc/splitroute/rules.json` | `root` |
| Applied kill switch & automation | `/etc/splitroute/killswitch.json` | `root` |
| Domain DNS cache for boot | `/etc/splitroute/dns-cache.json` | `root` |
| Auto-learned VPN server peers | `/etc/splitroute/learned-vpn-servers.json` | `root` |
| Systemd unit | `/etc/systemd/system/splitroute-helper.service` | `root` |
| Ephemeral runtime (`tmpfs`) | `/run/splitroute/` | `root` |
| Helper & daemon log | `/var/log/splitroute.log` | `root` |

### Common Troubleshooting

1. **Rule stuck in `waiting` or domain fails to resolve:**
   - Click **Resolve domains now** in the Rule Editor or test the domain in **Path Check**.
   - For internal corporate domains, ensure the internal DNS server IPs bypass the VPN and are added under **DNS › Per-domain resolvers** (Example 2).
2. **A public CDN domain still routes through the VPN:**
   - CDN services rotate IPs frequently and browsers with **DNS over HTTPS (DoH)** bypass system DNS. Disable DoH in the browser or add the service's CIDR block, then click **Run Now** in **Persistence**.
3. **Per-interface speed test or per-path Public IP fails:**
   - Verify `cap_net_raw=ep` on `/usr/local/libexec/splitroute-probe`:
     ```bash
     getcap /usr/local/libexec/splitroute-probe
     sudo setcap cap_net_raw=ep /usr/local/libexec/splitroute-probe
     ```
4. **Locked out after enabling Kill Switch:**
   - Click **Turn Off Now** in **Kill Switch**, or run `sudo /usr/local/libexec/splitroute-helper killswitch-off`.
