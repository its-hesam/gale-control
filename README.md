<div align="center">

# 🌊 Gale Control
### Your network. Your VPNs. One clear control center.

**One server catalog · Automatic configuration checks · Live network status**

![OpenWrt](https://img.shields.io/badge/OpenWrt-25.12-00B5E2?style=flat-square)
![Preact](https://img.shields.io/badge/Preact-TypeScript-7865FF?style=flat-square)
![ARMv7](https://img.shields.io/badge/Tested-ARMv7-36B882?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)

[🚀 Install](#-easy-install) · [📖 How to use](#-everyday-use) · [🔌 Protocols](#-protocols-and-evidence) · [فارسی](README.fa.md)

</div>

### One dashboard for the essentials

| 🔌 Connect | 🧭 Route | 📈 Verify | 🛟 Recover |
|:--|:--|:--|:--|
| Import and connect from one catalog | Choose device, band and group policies | Read real status and optional HTTPS results | Preview backups and recover supported changes |

**Everyday workflow: Import → Connect → Monitor.** Configuration checks are automatic; a benchmark is optional.

## ✨ What's new in 0.5.1

- **SSTP and AnyConnect lab acceptance completed:** real password handshakes, TCP/HTTPS, UDP/DNS, invalid certificate/name/password rejection and adapter termination/reconnection passed without switching the router's active VPN.
- **SSTP fixes:** private PPP plugin/default isolation and strict certificate hostname verification on the actual TLS connection. [Tested scope and limits](docs/public/native-vpn-adapters.md).

### Also included from 0.5.0

- **Native VPN adapters:** optional OpenConnect/AnyConnect, SSTP and strongSwan/IKEv2 clients, installed from Core Manager and isolated from the host network. Current scope is Manual mode and IPv4; [authentication and testing limits](docs/public/native-vpn-adapters.md) apply.
- **Delete subscriptions:** remove a private URL and its schedule, optionally delete exclusive inactive profiles, and retain shared servers.

### Also included from 0.4.1

- **🗂️ One main server catalog:** subscription/provider filters, rename, configuration editing and bulk deletion. A compact summary remains on the dashboard.
- **⚡ Connect without a benchmark:** native configuration checks happen automatically; live HTTPS and LAN checks confirm the result. The separate Benchmark page has been removed. Per-server testing is optional.
- **📥 A complete Add servers dialog:** paste with automatic format detection, batch file import, and manual connection details.
- **🔐 OpenVPN options:** service username/password, server host/port override, and editing credentials after import. Explicit service credentials take precedence over inline authentication.
- **🧭 One-click provider fetch:** scan and import suitable server lists into the same catalog.
- **📊 Visible measurements:** last HTTPS latency and its timestamp appear in connection candidate selection, including Load Balance.
- **📦 Automatic core discovery:** check and prepare the latest official stable engine without entering a version. The OpenVPN feature engine has its own prepare button. Activation remains a separate recoverable operation.
- **📱 Cleaner desktop and mobile layouts:** server cards on small screens, dark/light themes, clear progress and live connection status.

![Add servers and OpenVPN options](docs/assets/import-dialog.png)

*UI preview uses isolated example data. The installed dashboard reads live router data; it does not display demo statistics.*

## 🚀 Easy install

The guided installer currently targets **Google WiFi / ARMv7 (`arm_cortex-a7_neon-vfpv4`), official OpenWrt 25.12.x, fw4/nftables, `br-lan`, and LAN `192.168.10.1/24`**. OpenWrt 25.12.6 is among the field-tested releases. Other architectures/layouts are not supported by this installer. At least 256 MiB free overlay is required; 512 MB class RAM is recommended.

On your **computer**, install Node.js 22.12+ (or a compatible newer release), npm, Git, OpenSSH and tar. Then run:

```sh
git clone https://github.com/its-hesam/gale-control.git
cd gale-control
npm ci
npm run install:router -- --host root@192.168.10.1 --install-deps --password
```

Enter the router password at the masked prompt, never as a command argument. Verify the router SSH fingerprint when requested. Key/agent login is also supported: omit `--password`; use `--batch` for unattended key-only operation.

Open **http://192.168.10.1/gale/** and sign in with the existing OpenWrt root account. LuCI remains at `/cgi-bin/luci/`.

A read-only compatibility check is available:

```sh
npm run check:router -- --host root@192.168.10.1
```

The installer checks real dependencies and storage, builds locally, stages checksummed files and verifies the activated panel. Dependency downloads use a temporary process-local IPv4 downloader; no global IPv6 or firewall setting is changed. Live output and elapsed time are shown.

Installing the application on supported firmware does not itself enable VPN routing or reboot/flash the router. Stable OpenWrt 24.10.x on a supported device can be offered a **separately confirmed firmware migration** with a local configuration backup. Firmware migration does reboot and has no guaranteed automatic firmware rollback. See the [complete installation/recovery guide](docs/public/installation.md).

## 📖 Everyday use

### 1. Add your servers

Choose **Servers → Import servers**. The Add servers dialog offers:

| Method | Use it for |
|---|---|
| **Paste text** | VLESS/VMess/Trojan and other links, Base64 subscriptions, Clash YAML/JSON, core JSON, WireGuard text or OpenVPN text. Detection is a hint; the router validates the actual input. |
| **Import files** | Up to 10 `.conf`, `.ovpn`, `.txt`, `.json`, `.yaml` or `.yml` files per batch, at most 1 MiB per file. Archives and executable scripts are not imported. |
| **Connection details** | Enter IKEv2/IPsec, SSTP or Cisco AnyConnect/OpenConnect server/account details. Install its native client from Core Manager; use Manual mode and live connection health checks. |

Use **Subscriptions** for an HTTPS subscription URL and custom User-Agent. Use **Providers → Get / update servers** for public repositories or official provider file catalogs. All resulting profiles appear in Servers, filtered by subscription or source. Provider fetches are bounded to five suitable lists and 200 profiles per list per run; public servers are untrusted and never connected automatically. Account-only providers may require an official export; automatic account WireGuard generation is not implemented.

### 2. WireGuard and OpenVPN

- **WireGuard:** paste the full `[Interface]` / `[Peer]` configuration or upload `.conf`. Keep private keys private. Parsing supports multiple peers, subject to the adapter and core limits below.
- **OpenVPN:** paste a complete client configuration or upload `.ovpn`. Required CA, client certificate/key and control-channel material must be embedded in the configuration; external local file paths and unsafe scripts are rejected.
- Add the provider's **manual-service username and password** if needed. Leave both blank to retain file authentication. Explicit credentials override inline `auth-user-pass`.
- **Server override / Override port** replace the configuration's remote targets while keeping certificate-name verification intact. Leave blank to use the file. An override may be incompatible with the server certificate or provider; it does not disable TLS checks.
- After importing OpenVPN, use **Core Manager → Prepare OpenVPN engine** if its managed feature engine is missing. Preparing this separate binary does not switch the active engine.
- Existing OpenVPN entries can be changed through **Servers → Edit**. Leave credential fields blank to keep stored values. Disconnect the affected server before changing credentials, remote targets or configuration.

### 3. Connect

Press **Connect** on a server. Manual native validation, approval toggles and a prior benchmark are not required. Watch the live result above the catalog. **Connected · Wi-Fi & LAN** means the VPN and network routing were verified; a running process alone is not reported as a successful connection.

For **lowest latency, failover or two-server load balancing**, open VPN Manager and choose the primary and candidate servers. Recorded latencies include timestamps. Load balancing distributes separate connections; it does not combine the speed of one download.

Join the router's own LAN/Wi-Fi to use its tunnel. Being connected to an upstream modem's Wi-Fi bypasses this router. **Disconnect** restores ordinary network routing and disables the forwarding guard as described in the panel.

### 4. Organize and maintain

- Filter Servers by subscription/provider, search names or addresses, and rename entries without losing source membership.
- Select multiple rows to delete in one action. Active pool members are protected; disconnect them first. A later source refresh may re-import deleted source entries.
- In **Edit**, change the display name, TLS policy where supported, OpenVPN settings, or replace a single full configuration. Stored passwords are not returned by the catalog API.
- Use **Core Manager** for latest stable downloads, staged/current/previous versions and recoverable activation. Advanced version entry remains available for compatibility releases.
- **Settings** handles application updates from this repository. **Smart Routing** handles device/band policies and optional Iran GeoIP direct routing. Root SSH and LuCI remain available.

## 🔌 Protocols and evidence

Configuration acceptance and real traffic are different checks. These are implementation paths and recorded evidence, not a promise that every provider/option/version works.

| Protocol / format | Implementation | Evidence / limit |
|---|---|---|
| VLESS, VMess | Xray / sing-box adapters | Real provider HTTPS and LAN traffic on tested combinations; XHTTP, gRPC and REALITY depend on transport/core compatibility |
| WireGuard | sing-box userspace endpoint | Single-peer provider HTTPS/UDP and encrypted two-peer fixtures; adapter supports up to 16 peers |
| OpenVPN | separately managed sing-box 1.14.4 endpoint | Configuration adapter, auth/override and native checks implemented; real provider acceptance remains incomplete |
| Trojan / Shadowsocks | Xray / sing-box | Native configuration validation; no blanket provider acceptance claim |
| Hysteria2 / TUIC / AnyTLS | sing-box | Native fixtures; provider handshakes not verified for every protocol |
| SOCKS / HTTP / HTTPS | core adapters | Controlled proxy-chain tests; provider-dependent |
| Native JSON / Clash | bounded same-core graphs | Import, graph validation and controlled chain tests; not every upstream option is mapped |
| **IKEv2 / SSTP / Cisco AnyConnect** | **Isolated native adapters · Manual IPv4** | Optional signed OpenWrt clients. Authentication limits and provider-specific validation apply; [scope/evidence](docs/public/native-vpn-adapters.md). |
| L2TP | no connection adapter | Provider files may be archived; no connection support claim |

Historical acceptance used Xray 26.9.30, sing-box 1.14.4 and Xray 25.12.8 compatibility paths. Newer Xray versions may remove old options such as `allowInsecure`; an adapter may select sing-box or require a compatibility executable. Downloading a newer engine does not prove that every configuration works. Core binaries are downloaded from official releases and are not redistributed in the source repository.

## 🛡️ Network and recovery features

Live CPU/RAM/WAN telemetry, HTTPS/UDP checks, per-device rules, Wi-Fi band policies, Iran destination GeoIP, independent auto-connect/failover/balancing modes, forwarding protection, hardware LEDs, redacted diagnostics and signed Gale backups are available. IPv6 requires a compatible provider and routing policy; otherwise public IPv6 may remain blocked.

Backups and the router catalog contain secrets. Full backups are signed **but not encrypted**. Keep configuration files, subscription links, account passwords and recovery keys private. They are not bundled in this repository.

## 🔄 Update an existing installation

From the same checkout; do not clone repeatedly into nested folders:

```sh
git pull --ff-only
npm ci
npm run install:router -- --host root@192.168.10.1 --password
```

Add `--install-deps` if prerequisites are missing. Reopen the panel with **Ctrl+F5** and sign in again if the RPC session was refreshed. The publisher preserves the previous application release for recovery; firmware recovery is separate.

## 🆚 Gale vs PassWall2

**Both manage OpenWrt proxy/VPN traffic. The difference is the workflow.**
[PassWall2](https://github.com/Openwrt-Passwall/openwrt-passwall2) is an established LuCI-based proxy manager with broad engine and OpenWrt package coverage. Gale is a younger, focused alternative built around an independent dashboard, observable connection state and explicit recovery steps.

| What matters to you | 🌊 Gale Control | 🧩 PassWall2 |
|:--|:--|:--|
| **Everyday interface** | Standalone app-style dashboard with dark/light themes | Integrated LuCI application |
| **Phone experience** | Responsive server cards and floating glass bottom navigation | LuCI-based interface; mobile experience depends on LuCI/theme |
| **How you start** | Guided source installer with strict platform/LAN preflight | OpenWrt `.ipk` / `.apk` packages and feeds |
| **Device coverage** | **Currently limited** to the documented Google WiFi ARMv7 setup | Established wider OpenWrt packaging ecosystem; verify device dependencies |
| **Proxy engines** | Version-managed Xray and sing-box adapters | Xray, sing-box and other optional engines/packages |
| **Subscriptions** | Scheduled refresh, import, normalization, deduplication and validation | Subscription URL import and node management |
| **Node checks** | Measured HTTPS-latency selection and bounded connection tests | Built-in node latency/connectivity testing |
| **Automatic failover** | Confirmed-failure switching with a hold period | Automatic failover is supported |
| **Load balancing** | Two-member connection distribution tested; **not bonding** | Multi-node traffic load balancing is supported |
| **Routing controls** | Device IP exceptions, all-LAN modes, and documented independent Wi-Fi band controls | Per-device, domain/IP and geo-based routing controls |
| **Monitoring focus** | Live router counters, connection history and redacted diagnostics; unknown values stay unknown | Proxy status/logs and LuCI management tools |
| **Application updates** | Versioned app release deployment and rollback workflow; core staging/rollback | Package/feed-based updates; behavior varies by installed components |
| **Recovery approach** | Gale backup preview, signed (unencrypted) backups, client confirmation and app rollback | OpenWrt/LuCI and package-management recovery tools; consult upstream guidance |
| **Best fit** | A visual, focused control center on a **confirmed compatible** setup | A mature, LuCI-integrated proxy solution across more installation scenarios |

### Which one should you choose?

**Choose Gale if** you want a visually focused dashboard, a phone-friendly daily workflow, explicit measurement states, and a documented Gale recovery path — **and** your router matches the currently supported installer requirements.

**Choose PassWall2 if** you need a more established LuCI integration, broader package/device availability, or an existing deployment that already works well for you.

> **Fair comparison:** Gale has not been benchmarked head-to-head against PassWall2. This table does **not** claim superior speed, RAM use, security, connection stability or universal protocol support. PassWall2's capabilities are based on its [official project README](https://github.com/Openwrt-Passwall/openwrt-passwall2); Gale's descriptions reflect the bounded implementation/testing evidence documented below.

> **Switching from PassWall2?** Back up your existing configuration first. Keep only **one transparent routing manager active** at a time. Gale does not uninstall PassWall2 or automatically assume control of its rules.

## 🧪 Development and guides

```sh
npm ci
npm test
npm run build
```

Stage a build with `node scripts/publish-release.mjs --skip-build`; run `node scripts/check-router-workflows.mjs root@192.168.10.1` for the staged synthetic catalog/import tests. They do not connect a test VPN or change live routes.

[Installation & recovery](docs/public/installation.md) · [Import guide](docs/public/importing-servers.md) · [Connection/core workflow](docs/public/benchmark-core-manager.md) · [Providers](docs/public/providers.md) · [Smart Routing](docs/public/smart-routing.md) · [Security](SECURITY.md) · [License](LICENSE)
