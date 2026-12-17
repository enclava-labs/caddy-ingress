# caddy-ingress

Tenant ingress image for Enclava confidential workloads.

This image is the Caddy sidecar used by CAP-generated tenant pods. It includes:

- Caddy without DNS-provider plugins. Tenant ACME is TLS-ALPN-01 only.
- `cryptsetup` and `e2fsprogs`, retained for compatibility with older
  secure-PV bootstrap paths.
- `curl` and `wget`, used by health/resource fetch paths.
- `/usr/local/bin/enclava-wait-exec`, the wait helper CAP uses before
  starting Caddy against encrypted tenant state.

Published image:

```text
ghcr.io/enclava-labs/caddy-ingress
```

The Kubernetes command is supplied by CAP. In production the container runs
Caddy through CAP's wait-exec/mounter contract so Caddy's ACME state lives on
the encrypted `tls-state` volume.

## Base Image Provenance

The builder stage is pinned by digest so its build is reproducible and its
bundled Go toolchain is fixed. The runtime stage's base is digest-pinned too,
while its packages, the CA store included, track the 3.22 security archive at
build time:

- `caddy:${CADDY_VERSION}-builder` via `CADDY_BUILDER_DIGEST`
  (`sha256:409a9e515de42fb07fda78ac23b0c37f75d6a039858c399cad3de5c1c97eeeeb`
  for 2.11.9, bundles Go 1.27.5). `xcaddy build` compiles from the Caddy
  2.11.9 source tag inside that image.
- `alpine:3.22` runtime stage
  (`sha256:49340b346798875b5592e5d420241f2f9cfba5f47e62ebb1446a1b34734e898f`,
  3.22.8). The stage runs `apk upgrade --no-cache` after its `apk add`, so the
  image carries the 3.22 security archive of build day, not only the base
  release.

When rotating `CADDY_VERSION`, resolve the new builder digest and update
`CADDY_BUILDER_DIGEST` in the same change:

```sh
docker pull "caddy:${CADDY_VERSION}-builder"
docker image inspect --format '{{index .RepoDigests 0}}' "caddy:${CADDY_VERSION}-builder"
```

## Local Smoke Test

```sh
./scripts/smoke.sh
```

The smoke test verifies that the image builds, the Cloudflare DNS module is
absent, required tools exist, and a TLS-ALPN-only Caddyfile validates.
