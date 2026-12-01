# Add servers: text, files and account details

Open **Servers → Import servers**. No import starts a tunnel or changes routes.

## Paste text and automatic detection

Paste one link per line, a Base64 subscription, Clash YAML/JSON, a native core JSON configuration, a complete WireGuard profile or an OpenVPN client configuration. The live detection badge describes the apparent format without showing decoded credentials. Detection is not a successful handshake or final parser validation; the router checks the actual content when importing.

The Protocol selector can stay on **Auto detect**. Choose **WireGuard** or **OpenVPN** to require that format explicitly; mismatched input is rejected. A display name can be provided for a single profile. Do not apply a single-server name/account/override to a multi-server text subscription.

## File batches

**Import files** accepts up to ten files, each at most 1 MiB: `.conf`, `.ovpn`, `.txt`, `.json`, `.yaml`, `.yml`. Each file is imported separately and gets its own result, including duplicate/rejected counts. A failure in one file does not hide successful imports from the others. Zip archives and executable scripts are not accepted.

WireGuard .conf files and full OpenVPN .ovpn files are detected from content. OpenVPN options shown for a mixed batch apply only to its OpenVPN files. File names are used as display names for single WireGuard/OpenVPN profiles unless an explicit single-file name is supplied.

## OpenVPN credentials and remote override

Use the provider's manual-service credentials, which may differ from the main account login. Both username and password must be supplied together. Leaving both blank uses existing file authentication. Explicit credentials take precedence over inline `auth-user-pass`, and can be supplied even if the configuration omits that directive.

Server override accepts a hostname or IP, without a scheme, path or port. Override port is separate and must be 1–65535. Leaving either blank preserves that part of the original first remote. An override replaces the remote list with one target and preserves its first transport. CA material and `verify-x509-name` are retained; changing the target does not bypass certificate checks. The provider must actually accept that target.

Required CA/certificate/key and control-channel material must be embedded in the OpenVPN configuration. External local paths, scripts, plugins and unsafe management directives are rejected. The separately verified OpenVPN feature engine can be prepared from **Core Manager → Prepare OpenVPN engine**; it need not become the main active engine.

To update an existing entry, use **Servers → Edit → OpenVPN connection settings**. Blank credential/override fields keep stored values. An active server must be disconnected before its account, remote or full configuration changes. Configuration edits invalidate old checks; the next connection validates again. Names, explicit credentials and rewritten remotes survive catalog backup/restore.

## IKEv2/IPsec, SSTP and Cisco AnyConnect/OpenConnect

Choose the protocol in **Connection details** and enter its server, port, account and optional identity/group/server-name or CA information. IKEv2 accepts either EAP username/password details or a pre-shared key. The details are parsed and stored privately in the same catalog.

Install the corresponding native client from **Core Manager → Native VPN adapters**, then connect in **Manual** mode. These clients use isolated namespaces and live connection health checks. Short inactive-server benchmarks are unavailable. Importing a profile does not install packages or change routing, and is not proof of provider compatibility. See [native client authentication, scope and recovery](native-vpn-adapters.md).

Stored account fields are not returned by the normal server catalog API. They are present in private configuration/backup data; backups are not encrypted. Never publish them or include them in issue reports.
