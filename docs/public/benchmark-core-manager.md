# Optional tests and Core Manager

## Testing is optional

The separate Benchmark page has been removed. In **Servers**, use **Test** on an individual profile when you want a recorded HTTPS measurement. **Connect** does native configuration validation automatically; a prior benchmark, an enabled toggle or a fresh latency result is not required for a manual connection. Live health and network verification still determine whether the panel reports a successful network connection.

The list shows the latest recorded HTTPS result and timestamp. VPN Manager shows the same measurements beside primary/candidate choices, including the two members used for Load Balance. Unknown/failed tests are shown explicitly. Old measurements are not a guarantee of current reachability. Automatic best/failover keep their existing bounded health checks, hysteresis and failure handling.

## Core Manager

- **Check & prepare latest** resolves the latest official stable GitHub release asynchronously, downloads it and checks the official asset SHA-256 digest. No version typing is needed. It does not activate the binary.
- **Prepare OpenVPN engine** stages the adapter's separately verified sing-box 1.14.4 feature binary without switching the primary core. Feature-specific versions remain separate from the latest stable main engine.
- Current, previous and prepared releases are shown independently. OpenWrt-packaged versions remain available.
- Activation is a reviewed operation. Live upgrades use the existing configuration/connection checks and recovery transaction; offline activation/rollback keep their existing disconnection rules.
- Manual version entry, native fixture tests and system package inventory are under Advanced disclosures.

Archive hashes are checked against official GitHub asset digests. Independent publisher signatures are not verified. A fixture/schema pass does not prove a provider connection, and downloading a latest release does not establish compatibility with every upstream option.

Application updates belong in **Settings**, separately from core updates. See the [workflow redesign](workflow-redesign.md) and [import guide](importing-servers.md).
