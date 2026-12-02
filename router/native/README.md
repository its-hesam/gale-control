# Building the SSTP certificate guard

`sstp-verify-host.so` is a small ARMv7 hard-float musl library for the supported OpenWrt target. Its MIT-licensed source is shipped alongside it. The release packager verifies both source and binary SHA-256 values from `sstp-verify-host.json` and the ARM ELF header before packaging.

Use the matching OpenWrt SDK/toolchain, or OpenWrt GCC 14.3.0-r7 in an isolated build root. No compiler is needed on users' routers. Run the compiler with the flags recorded in the JSON file:

```sh
arm-openwrt-linux-muslgnueabi-gcc \
  -shared -fPIC -Os -std=c11 -Wall -Wextra -Werror -fno-ident \
  -fstack-protector-strong -D_FORTIFY_SOURCE=2 \
  -march=armv7-a -mfloat-abi=hard -mfpu=neon-vfpv4 \
  -Wl,--build-id=none,-z,relro,-z,now,-z,noexecstack,-s \
  sstp-verify-host.c -o sstp-verify-host.so
```

Regenerate both SHA-256 fields after rebuilding. Musl provides `dlsym` in libc, so no separate libdl is needed. A different toolchain can produce a different binary hash.

Gale loads this library only in its SSTP process using `LD_PRELOAD`; it never changes the system loader configuration. It configures OpenSSL's certificate chain and hostname/IP verification before SSL object use, including implicit handshakes via SSL_read/write. It does not terminate TLS or alter SSTP certificate crypto-binding. Missing identity or OpenSSL APIs fail closed. Native SSTP does not honor proxy-profile allowInsecure.

Before shipping any rebuild, repeat real positive and negative SSTP handshakes (valid CA/name, wrong CA, wrong name, wrong password), TCP/HTTPS and UDP/DNS payloads, and termination/recovery tests in an isolated namespace. Source/binary hash checks alone do not prove TLS behavior.
