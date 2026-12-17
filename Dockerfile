ARG CADDY_VERSION=2.11.9
# Digest of caddy:${CADDY_VERSION}-builder (bundles Go 1.27.5, 2026-12-08 build);
# rotate together with CADDY_VERSION, see README "Base image provenance".
ARG CADDY_BUILDER_DIGEST=sha256:409a9e515de42fb07fda78ac23b0c37f75d6a039858c399cad3de5c1c97eeeeb

FROM caddy:${CADDY_VERSION}-builder@${CADDY_BUILDER_DIGEST} AS builder

RUN xcaddy build

FROM alpine:3.22@sha256:49340b346798875b5592e5d420241f2f9cfba5f47e62ebb1446a1b34734e898f

# The pinned Alpine point release still ships packages older than the
# 3.22 security archive (openssl, busybox, musl, zlib), so upgrade what the
# base and the list below install. One layer: add and upgrade share the index.
RUN apk add --no-cache \
    ca-certificates \
    curl \
    e2fsprogs \
    libcap \
    cryptsetup \
    tzdata \
    wget \
    && apk upgrade --no-cache

COPY --from=builder /usr/bin/caddy /usr/bin/caddy
COPY enclava-wait-exec /usr/local/bin/enclava-wait-exec

RUN setcap cap_net_bind_service=+ep /usr/bin/caddy \
    && chmod 0755 /usr/local/bin/enclava-wait-exec \
    && addgroup -S caddy \
    && adduser -S -D -H -h /var/lib/caddy -s /sbin/nologin -G caddy caddy \
    && mkdir -p /config/caddy /data/caddy /var/lib/caddy \
    && chown -R caddy:caddy /config /data /var/lib/caddy

EXPOSE 80 443 443/udp

CMD ["caddy", "run", "--config", "/etc/caddy/Caddyfile"]
