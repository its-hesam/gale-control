# Server and connection workflow redesign (0.4.0)

## Daily workflow

- Servers is the primary catalog. The dashboard retains only a compact summary. The separate Benchmark page is removed from navigation.
- Filter servers by subscription/provider, search, import by text or file, rename a server, change its TLS policy or replace its full configuration, and delete selected servers in one operation. Active pool members cannot be deleted or have their connection settings replaced. Renaming is allowed.
- Connection performs native configuration validation automatically. A benchmark, enabled flag or fresh latency result is not required for a manual connection. Live HTTPS and LAN verification still report actual connection success.
- Optional per-server HTTPS tests remain in Servers. Last measurements and their timestamps appear in group selection. Switching modes does not pretend an unmeasured server has a ping.
- Providers has a single fetch/update action that scans and chooses suitable lists. A run selects at most five lists, each capped at 200 profiles, to respect router memory. Account-only providers still require official exports; account automation is not falsely claimed.
- Core Manager checks the official stable release and downloads/verifies it without a typed version. Applying a prepared core is a separate reviewed action with the existing recovery path. Manual version entry and engine self-tests remain under Advanced.

## API changes

- gale-profiles.edit: id, name, optional TLS mode and replacement configuration (or upload token). Stable catalog IDs and source memberships remain intact. Replacement fingerprints and display names survive backup/restore.
- gale-profiles.remove: a JSON string of selected IDs. The entire selection is validated before removal; source/provider memberships are cleaned.
- gale-connection.connect: selected configurations are natively validated before the normal connection worker is queued. No benchmark prerequisite was added. Existing health checks and network recovery remain.
- gale-providers.refresh: omitting files requests automatic catalog selection. Explicit file selection is still supported.
- gale-cores.stage: empty or omitted version resolves the latest official stable release in the asynchronous worker. No active binary is switched by a check/download.

## Validation

Run npm test and npm run build locally. Stage with node scripts/publish-release.mjs --skip-build; this compiles the router modules without changing the active release. Then run node scripts/check-router-workflows.mjs root@192.168.10.1 for catalog mutation and backup tests using synthetic in-memory records. It reads the active ID only to check deletion protection; it does not edit the live catalog, routes or connection. Browser interaction tests use isolated API fixtures; their results do not claim real provider connectivity.
