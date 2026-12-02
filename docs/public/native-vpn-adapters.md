# Native VPN clients

Gale can run OpenConnect (Cisco AnyConnect), sstp-client (SSTP), and strongSwan (IKEv2) separately from Xray/sing-box. These are native client adapters, not conversions of these protocols into VLESS.

1. Open **Core Manager → Native VPN adapters → Install adapter** for the protocol you need. Installation uses the router's signed OpenWrt feeds and matching kernel modules. It does not flash firmware, replace your core or start a connection. A healthy existing local VPN may be used for package downloads when the direct CDN route is unavailable.
2. Open **Servers → Import servers → Connection details** and choose the protocol. Enter the server and account information. Use your provider's manual connection account, which may differ from its website login.
3. IKEv2 supports EAP-MSCHAPv2 username/password with server certificate validation, or PSK authentication. Enter the identities required by your provider. SSTP uses MSCHAPv2 over TLS. AnyConnect supports non-interactive password authentication and an optional authentication group.
4. Choose **Manual** mode and connect. Gale validates configuration/dependencies, starts the client, checks HTTPS, then verifies UDP before enabling LAN routing. Use the existing active-connection UDP check for diagnostics. A short inactive-server benchmark is not available for these clients.
5. Disconnect through Gale to stop the client and restore normal routing.

## Isolation and recovery

Each client runs in its own network namespace. A sing-box SOCKS bridge exposes it to the existing LAN routing system. Its default route, PPP hooks, IKE policies, virtual IPs and DNS remain outside the host network namespace. The native namespace has a blackhole default and an output allowlist; it cannot send general traffic through its underlay if the VPN disappears. Only the pinned IPv4 server endpoint, the private local bridge and the VPN interface are reachable.

The host receives temporary veth links, endpoint-only NAT and narrowly scoped forwarding rules. Normal disconnection removes them. After an unclean process exit, the next start removes leftovers while holding the same adapter slot lock. No UCI network/firewall/DNS configuration is rewritten. A firewall reload can invalidate a native connection; reconnect to rebuild its temporary forwarding rules. Local SSH and LuCI remain on the host network.

Native clients use private RAM runtime files. Passwords and PSKs are not command-line arguments. Normal catalog/status responses do not return credentials. Private backups still contain credentials and are not encrypted.

## Explicit limits

- **Manual mode, IPv4 TCP/UDP only** in this adapter release. Automatic candidate probing, Failover and Load Balance remain available for the existing proxy/core protocols; they do not yet include these native clients.
- AnyConnect uses CSTP over TLS (`--no-dtls`). UDP applications pass through the TLS tunnel; DTLS transport is not enabled.
- Public IPv6 remains blocked when using a native adapter. This is not IPv6 tunneling support.
- Interactive MFA/OTP prompts, SAML/browser login, smartcards and client-certificate authentication are not implemented. A provider requiring one of these cannot use the simple password form.
- Server TLS certificates are verified. `allowInsecure` for a proxy/core profile does not disable native-client certificate verification. Supply the correct CA and server name instead.
- Installing packages or accepting a configuration is not proof of a successful provider handshake. Each provider/account must be tested separately; the UI reports connection success only after actual health checks.
- The adapter reserves `198.18.77.0/28` for isolated private bridges. A conflicting router route prevents startup.
- Kernel/package incompatibilities are reported without bypassing signatures or forcing kernel modules. OpenWrt sstp-client 1.0.20 duplicates PPP's `chap-secrets`; its package installation uses a targeted overwrite for that client package while preserving/restoring the existing PPP secret file.

## Upstream references

- [OpenConnect command-line reference](https://www.infradead.org/openconnect/manual.html)
- [sstp-client project](https://gitlab.com/sstp-project/sstp-client)
- [strongSwan route-based VPNs](https://docs.strongswan.org/docs/latest/features/routeBasedVpn.html)
- [strongSwan swanctl credentials](https://docs.strongswan.org/docs/latest/swanctl/swanctlDir.html)

## Deleting a subscription

Use **Subscriptions → Settings → Delete subscription**. The private source URL, cached source body and refresh schedule are removed. Saved profiles are kept as standalone entries by default. You can also delete profiles belonging exclusively to that source. Shared/provider-owned profiles are retained; deleting an active profile or active pool member is rejected before any source/profile changes are saved. An in-flight refresh cannot recreate a deleted source.

## Verification matrix

| Adapter | Native client checked | Actual evidence | Remaining evidence |
|---|---|---|---|
| IKEv2 | strongSwan 6.0.7 | Isolated PSK and EAP-MSCHAPv2 handshakes, TCP payload and SOCKS UDP/DNS | Your provider/account and LAN acceptance |
| SSTP | sstp-client 1.0.20 + pppd 2.5.2 | SoftEther 4.38: MSCHAPv2 handshake, TCP, HTTPS, UDP/DNS, wrong-password rejection, untrusted-CA and wrong-hostname rejection, plaintext-underlay blocking, termination and successful reconnect | Your provider/account and LAN acceptance; interactive MFA/client certificates excluded |
| AnyConnect | OpenConnect 9.12 | ocserv 1.3.0: password handshake, TCP, HTTPS, UDP/DNS over CSTP/TLS, wrong-password/CA/hostname rejection, plaintext-underlay blocking, termination and successful reconnect | Your provider/account and LAN acceptance; DTLS/MFA/client certificates excluded |

These results do not claim support for every VPN authentication method or every server. No local lab endpoints or test credentials are shipped as user profiles.

SSTP's OpenWrt client did not reliably enforce the certificate hostname in the lab. Gale now enforces chain and DNS/IP identity verification on the actual OpenSSL connection, including implicit SSL_read/write handshakes, with a process-local ARM musl guard. A separate preflight is not used as a substitute for verification. The guard ships with source, checksums and a [build recipe](../../router/native/README.md).

SSTP compatibility fixes: the PPP plugin is made visible at the path expected by pppd using a private mount namespace; the host plugin directory is untouched. PPP authenticates the client using MSCHAPv2, while TLS verifies the server. It must not request reverse PPP authentication from the VPN server.

## Acceptance completed — 2026-12-02

Both SSTP and AnyConnect passed five sequential cases on the supported Google WiFi/OpenWrt ARMv7 device: wrong password, unknown CA, wrong certificate hostname, valid connection plus controlled adapter termination, and a fresh successful connection after termination. Positive cases verified tunneled HTTP, trusted HTTPS and SOCKS UDP/DNS responses. A direct HTTP attempt on the isolated underlay timed out; after stopping the adapter its SOCKS port refused connections instead of falling back to direct traffic.

Each case compared the original VPN profile and start timestamp, main default routes, and network/firewall/wireless/DHCP configuration hashes. They remained unchanged and the original VPN health check stayed successful. No reboot, network reload or firewall reload was used. Native test servers and dummy accounts were confined to isolated namespaces; no test profiles were added to the user's catalog.

The completed scope now carries **Lab verified** rather than **Experimental** in Core Manager. This verifies the implementations above, not every commercial provider or unsupported authentication flow. Full LAN switching to these lab profiles was deliberately excluded to preserve the user's live connection.

AnyConnect peer note: the tested OpenConnect 9.12 client completed with ocserv 1.3.0. The initially tested ARM ocserv 1.4.1 package rejected the HTTP exchange before authentication; that server build is not included in the verified interoperability claim.
