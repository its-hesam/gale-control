/* SPDX-License-Identifier: MIT
 * Process-local OpenSSL identity enforcement for OpenWrt sstpc 1.0.20.
 * Loaded only into Gale's SSTP client, never into system services.
 * No TLS is terminated or proxied: verification applies to the actual
 * SSTP handshake and its certificate/crypto-binding.
 */
#define _GNU_SOURCE
#include <arpa/inet.h>
#include <dlfcn.h>
#include <errno.h>
#include <stddef.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>

typedef struct ssl_st SSL;
typedef struct X509_VERIFY_PARAM_st X509_VERIFY_PARAM;
typedef struct x509_store_ctx_st X509_STORE_CTX;
typedef int (*verify_callback)(int, X509_STORE_CTX *);
typedef int (*handshake_fn)(SSL *);

static int strict_verify(int valid, X509_STORE_CTX *context)
{
    (void)context;
    if (!valid) fputs("Gale SSTP TLS certificate verification failed\n", stderr);
    return valid;
}

static int enforce_identity(SSL *ssl)
{
    const char *host = getenv("GALE_SSTP_VERIFY_HOST");
    unsigned char address[16];
    size_t length = host ? strnlen(host, 254) : 0;
    if (!length || length > 253) return 0;
    for (size_t i = 0; i < length; i++) {
        unsigned char c = (unsigned char)host[i];
        if (!((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
              (c >= '0' && c <= '9') || c == '.' || c == '-' || c == ':'))
            return 0;
    }
    X509_VERIFY_PARAM *(*get_param)(SSL *) =
        (X509_VERIFY_PARAM *(*)(SSL *))dlsym(RTLD_NEXT, "SSL_get0_param");
    int (*set_host)(X509_VERIFY_PARAM *, const char *, size_t) =
        (int (*)(X509_VERIFY_PARAM *, const char *, size_t))dlsym(RTLD_NEXT, "X509_VERIFY_PARAM_set1_host");
    int (*set_ip)(X509_VERIFY_PARAM *, const char *) =
        (int (*)(X509_VERIFY_PARAM *, const char *))dlsym(RTLD_NEXT, "X509_VERIFY_PARAM_set1_ip_asc");
    void (*set_flags)(X509_VERIFY_PARAM *, unsigned int) =
        (void (*)(X509_VERIFY_PARAM *, unsigned int))dlsym(RTLD_NEXT, "X509_VERIFY_PARAM_set_hostflags");
    void (*set_verify)(SSL *, int, verify_callback) =
        (void (*)(SSL *, int, verify_callback))dlsym(RTLD_NEXT, "SSL_set_verify");
    if (!get_param || !set_host || !set_ip || !set_flags || !set_verify) return 0;
    X509_VERIFY_PARAM *param = get_param(ssl);
    if (!param) return 0;
    /* X509_CHECK_FLAG_NO_PARTIAL_WILDCARDS. Full-label SAN wildcards remain valid. */
    set_flags(param, 4);
    if (inet_pton(AF_INET, host, address) == 1 || inet_pton(AF_INET6, host, address) == 1) {
        if (!set_host(param, NULL, 0) || !set_ip(param, host)) return 0;
    } else if (!set_host(param, host, length)) return 0;
    /* SSL_VERIFY_PEER, with a diagnostic callback that never overrides verification failure. */
    set_verify(ssl, 1, strict_verify);
    return 1;
}

static int verified_handshake(SSL *ssl, const char *symbol)
{
    handshake_fn next = (handshake_fn)dlsym(RTLD_NEXT, symbol);
    if (!next || !enforce_identity(ssl)) {
        errno = EPROTO;
        return -1;
    }
    return next(ssl);
}

int SSL_connect(SSL *ssl) { return verified_handshake(ssl, "SSL_connect"); }
int SSL_do_handshake(SSL *ssl) { return verified_handshake(ssl, "SSL_do_handshake"); }

/* sstpc uses SSL_read/write's implicit handshake, not SSL_connect. Configure
 * every newly created SSL before it can exchange any application data. */
SSL *SSL_new(void *context)
{
    SSL *(*next)(void *) = (SSL *(*)(void *))dlsym(RTLD_NEXT, "SSL_new");
    void (*release)(SSL *) = (void (*)(SSL *))dlsym(RTLD_NEXT, "SSL_free");
    if (!next || !release) { errno = EPROTO; return NULL; }
    SSL *ssl = next(context);
    if (ssl && !enforce_identity(ssl)) {
        release(ssl);
        errno = EPROTO;
        return NULL;
    }
    return ssl;
}
