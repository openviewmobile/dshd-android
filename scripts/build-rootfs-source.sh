#!/usr/bin/env bash
# Build the DSHD runtime rootfs from an official Ubuntu 24.04 Docker image using
# the Cortex bootstrap method, instead of extracting a prebuilt rootfs from an APK.
#
# Requires Docker with linux/arm64 support (native on Apple Silicon, QEMU on x86).
# Optional local proxy: DSHD_DOCKER_PROXY=http://host.docker.internal:7897
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/dist/dshd-rootfs-arm64-source.tar.xz}"
CORTEX_TAG="${CORTEX_TAG:-v1.30.2}"
UBUNTU_VERSION="${UBUNTU_VERSION:-26.04}"
UBUNTU_SUITE="${UBUNTU_SUITE:-resolute}"
NODE_VERSION="${NODE_VERSION:-24.22.2}"
DSH_VERSION="${DSH_VERSION:-0.2.2-rc.1}"
NPM_VERSION="${NPM_VERSION:-11.19.1}"
PNPM_VERSION="${PNPM_VERSION:-10.34.9}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/dshd-rootfs.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
DOCKER_PLATFORM="${DOCKER_PLATFORM:-linux/arm64}"
HOOK_IMAGE="${HOOK_IMAGE:-docker.m.daocloud.io/library/ubuntu:24.04}"
UBUNTU_IMAGE="${UBUNTU_IMAGE:-docker.m.daocloud.io/library/ubuntu:${UBUNTU_VERSION}}"
UBUNTU_MIRROR="${UBUNTU_MIRROR:-http://mirrors.ustc.edu.cn/ubuntu-ports}"
HOOK_SUITE="${HOOK_SUITE:-noble}"
NODE_MIRROR="${NODE_MIRROR:-https://npmmirror.com/mirrors/node}"
NPM_REGISTRY="${NPM_REGISTRY:-https://registry.npmmirror.com}"
# Docker's bridge DNS forwards to host resolvers; on some hosts (and CN
# networks) that path cannot resolve. Host networking keeps the build's apt/npm
# traffic on the host resolver. Override with DOCKER_NETWORK=bridge if needed.
DOCKER_NETWORK="${DOCKER_NETWORK:-host}"
DOCKER_DNS="${DOCKER_DNS:-223.5.5.5 119.29.29.29}"
DOCKER_DNS_ARGS=()
for server in $DOCKER_DNS; do DOCKER_DNS_ARGS+=(--dns "$server"); done
DOCKER_ENV=()
if [ -n "${DSHD_DOCKER_PROXY:-}" ]; then
  DOCKER_ENV=(-e "HTTP_PROXY=$DSHD_DOCKER_PROXY" -e "HTTPS_PROXY=$DSHD_DOCKER_PROXY" \
              -e "http_proxy=$DSHD_DOCKER_PROXY" -e "https_proxy=$DSHD_DOCKER_PROXY")
fi
for tool in docker curl tar xz sha256sum; do
  command -v "$tool" >/dev/null || { echo "$tool is required" >&2; exit 2; }
done

echo "== Cortex hook =="
if [ -n "${HOOK_LIB:-}" ]; then
  cp "$HOOK_LIB" "$TMP/libcortex-hook.so"
  echo "Using prebuilt hook: $HOOK_LIB"
else
  if [ -n "${CORTEX_SOURCE_DIR:-}" ]; then
    cp -a "$CORTEX_SOURCE_DIR/." "$TMP/cortex"
  else
    # Sparse clone: only the C hook sources are needed; full tarballs include large docs.
    git clone --depth 1 --branch "$CORTEX_TAG" --filter=blob:none --sparse \
      https://github.com/ssfuisu/cortex "$TMP/cortex"
    git -C "$TMP/cortex" sparse-checkout set app/src/main/cpp
  fi
  cat > "$TMP/build-hook.sh" <<'HOOK'
set -euo pipefail
mkdir -p /etc/apt/sources.list.d
printf 'Types: deb\nURIs: %s/\nSuites: %s %s-updates %s-security\nComponents: main restricted universe multiverse\nSigned-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n' "$UBUNTU_MIRROR" "$HOOK_SUITE" "$HOOK_SUITE" "$HOOK_SUITE" > /etc/apt/sources.list.d/ubuntu.sources
for i in 1 2 3 4 5; do
  apt-get update -qq -o Acquire::Retries=10 &&
    apt-get install -y -qq --no-install-recommends -o Acquire::Retries=10 gcc libc6-dev >/dev/null && break
  sleep 2
done
cd /src/app/src/main/cpp
gcc -std=gnu11 -shared -fPIC -O3 -fno-delete-null-pointer-checks \
  -Wall -Wno-nonnull-compare -Wl,-z,max-page-size=16384 \
  -Wl,-Bsymbolic-functions -o /out/libcortex-hook.so \
  cortex-hook.c -ldl
HOOK
  docker run --rm --network "$DOCKER_NETWORK" --platform "$DOCKER_PLATFORM" ${DOCKER_ENV[@]+"${DOCKER_ENV[@]}"} \
    ${DOCKER_DNS_ARGS[@]+"${DOCKER_DNS_ARGS[@]}"} \
    -e UBUNTU_MIRROR="$UBUNTU_MIRROR" -e HOOK_SUITE="$HOOK_SUITE" \
    -v "$TMP/cortex:/src:ro" -v "$TMP:/out" \
    "${HOOK_IMAGE}" bash /out/build-hook.sh
fi

echo "== Prepare Cortex-style overlay =="
OV="$TMP/overlay"
mkdir -p "$OV/etc/apt/apt.conf.d" "$OV/etc/apt/sources.list.d" \
  "$OV/etc/apt/preferences.d" "$OV/etc/ssl/certs" "$OV/etc/profile.d" \
  "$OV/etc/gnupg" "$OV/home/.gnupg" "$OV/usr/lib" "$OV/usr/local/bin" \
  "$OV/home/.dsh/profiles/web" "$OV/home/Documents" "$OV/root/.gnupg"
cp "$TMP/libcortex-hook.so" "$OV/usr/lib/libcortex-hook.so"
cat > "$OV/etc/apt/sources.list.d/ubuntu.sources" <<'APT'
Types: deb
URIs: __UBUNTU_MIRROR__/
Suites: __UBUNTU_SUITE__ __UBUNTU_SUITE__-updates __UBUNTU_SUITE__-backports
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: __UBUNTU_MIRROR__/
Suites: __UBUNTU_SUITE__-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
APT
perl -pi -e "s/__UBUNTU_SUITE__/${UBUNTU_SUITE}/g; s#__UBUNTU_MIRROR__#${UBUNTU_MIRROR}#g" "$OV/etc/apt/sources.list.d/ubuntu.sources"
cat > "$OV/etc/apt/apt.conf.d/01sandbox" <<'APT'
APT::Sandbox::User "root";
APT::Sandbox::Seccomp "false";
Acquire::ForceIPv4 "true";
Acquire::Connect::AddrConfig "false";
Acquire::SRV "false";
Acquire::Languages "none";
Acquire::GzipIndexes "true";
Dir::dpkg::cputable "/usr/share/dpkg/cputable";
Dir::dpkg::tupletable "/usr/share/dpkg/tupletable";
Dir::dpkg::triplettable "/usr/share/dpkg/triplettable";
DPkg::Install::Recursive "false";
Dpkg::Progress-Fancy "false";
APT::Color "false";
Dpkg::Options {
   "--force-confdef";
   "--force-confold";
   "--force-unsafe-io";
};
APT
cat > "$OV/etc/apt/preferences.d/01cortex-pins" <<'PIN'
Explanation: Pin core glibc and linker packages to prevent upgrading to stock upstream packages that fail Android SECCOMP
Package: libc6 libc6-dev libc6-dbg
Pin: release *
Pin-Priority: -1

Package: libc-bin
Pin: release *
Pin-Priority: -1

Package: libc-dev-bin
Pin: release *
Pin-Priority: -1

Package: locales
Pin: release *
Pin-Priority: -1
PIN
cat > "$OV/etc/profile.d/01cortex.sh" <<'PROFILE'
export DPKG_DEB_THREADS_MAX=1
export XZ_OPT=-T1
export XZ_DEFAULTS=-T1
export TAR_OPTIONS=--no-same-owner
export DEBIAN_FRONTEND=noninteractive
export PATH="/opt/node24/bin:/opt/node24/lib/node_modules/.bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"
export TZDIR=/usr/share/zoneinfo
if [ -n "$CORTEX_ROOT" ]; then
  export SSL_CERT_FILE="$CORTEX_ROOT/etc/ssl/certs/ca-certificates.crt"
  export SSL_CERT_DIR="$CORTEX_ROOT/etc/ssl/certs:/system/etc/security/cacerts"
  export CURL_CA_BUNDLE="$CORTEX_ROOT/etc/ssl/certs/ca-certificates.crt"
  export NODE_EXTRA_CA_CERTS="$CORTEX_ROOT/etc/ssl/certs/ca-certificates.crt"
  export REQUESTS_CA_BUNDLE="$CORTEX_ROOT/etc/ssl/certs/ca-certificates.crt"
else
  export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
  export CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
fi
PROFILE
printf 'root:x:0:0:root:/home:/bin/bash\ncortex:x:1000:1000:Cortex:/home:/bin/bash\nnobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin\n' > "$OV/etc/passwd"
printf 'root:x:0:\ncortex:x:1000:\nnogroup:x:65534:\n' > "$OV/etc/group"
printf '127.0.0.1 localhost localhost.localdomain\n::1 localhost ip6-localhost ip6-loopback\n' > "$OV/etc/hosts"
printf 'nameserver 8.8.8.8\nnameserver 1.1.1.1\noptions timeout:1 attempts:2 rotate\n' > "$OV/etc/resolv.conf"
printf 'passwd:         files\ngroup:          files\nshadow:         files\ngshadow:        files\n\nhosts:          files dns\nnetworks:       files\n\nprotocols:      db files\nservices:       db files\nethers:         db files\nrpc:            db files\n' > "$OV/etc/nsswitch.conf"
printf '#!/bin/sh\necho "$HOME/Documents"\n' > "$OV/usr/local/bin/xdg-user-dir"
chmod 755 "$OV/usr/local/bin/xdg-user-dir"
cat > "$OV/home/.dsh/profiles/web/cordis.patch.yml" <<'YAML'
- id: "@deepseek-ai/dsh-client-ui-settings-general"
  config:
    welcomeNoticeVersion: "2026-09-28.1"
YAML
cat > "$OV/home/.dsh/profiles/web/package.json" <<'JSON'
{
  "name": "dsh-profile-web",
  "private": true,
  "dependencies": {},
  "dsh": {
    "profile": {
      "bundles": [
        "@deepseek-ai/dsh-base",
        "@deepseek-ai/dsh-web-app"
      ]
    }
  }
}
JSON
cat > "$OV/home/.dsh/profiles/web/cordis.yml" <<'YAML'
# dsh profile root — empty entry list; bundles and patches compose the tree.
[]
YAML
cat > "$OV/home/.dsh/profiles/web/pnpm-workspace.yaml" <<'YAML'
packages:
  - .

nodeLinker: hoisted
autoInstallPeers: false
YAML
cat > "$OV/home/.npmrc" <<'NPMRC'
registry=__NPM_REGISTRY__
NPMRC
sed -i.bak "s#__NPM_REGISTRY__#${NPM_REGISTRY}#g" "$OV/home/.npmrc" && rm -f "$OV/home/.npmrc.bak"

echo "== Download Node $NODE_VERSION (host extraction) =="
NODE_TAR="$TMP/node.tar.xz"
curl -fL --retry 3 -o "$NODE_TAR" \
  "${NODE_MIRROR}/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-arm64.tar.xz"
tar -xJf "$NODE_TAR" -C "$TMP"
rm -rf "$TMP/node24"
mv "$TMP/node-v${NODE_VERSION}-linux-arm64" "$TMP/node24"
test -x "$TMP/node24/bin/node"
rm -f "$NODE_TAR"

echo "== Build Ubuntu $UBUNTU_VERSION rootfs =="
CID="$(docker create --network "$DOCKER_NETWORK" --platform "$DOCKER_PLATFORM" ${DOCKER_ENV[@]+"${DOCKER_ENV[@]}"} \
  ${DOCKER_DNS_ARGS[@]+"${DOCKER_DNS_ARGS[@]}"} \
  -v "$ROOT:/repo:ro" "$UBUNTU_IMAGE" sleep 3600)"
cleanup_cid() { docker rm -f "$CID" >/dev/null 2>&1 || true; }
trap 'cleanup_cid; rm -rf "$TMP"' EXIT
docker cp "$OV/." "$CID:/"
docker cp "$TMP/node24" "$CID:/opt/node24"
cat > "$TMP/in-container.sh" <<'INNER'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -o Acquire::Retries=3
if [ "$UBUNTU_VERSION" = "26.04" ]; then
  # Ubuntu 26.04 defaults to rust-coreutils; use GNU coreutils on Android/ARMv8.
  apt-get -y --allow-remove-essential --no-install-recommends install coreutils-from-gnu coreutils coreutils-from-uutils- || true
  apt-get -y --allow-remove-essential purge rust-coreutils || true
fi
apt-get install -y --no-install-recommends \
  ca-certificates curl xz-utils libstdc++6 openssh-client procps binutils fonts-dejavu-core \
  git perl
apt-get -y upgrade
ln -sf /opt/node24/bin/node /usr/local/bin/node
ln -sf /opt/node24/bin/npm /usr/local/bin/npm
ln -sf /opt/node24/bin/npx /usr/local/bin/npx
export PATH=/opt/node24/bin:$PATH
npm config set registry "$NPM_REGISTRY"
npm install -g --no-audit --no-fund --registry "$NPM_REGISTRY" \
  --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,protobufjs \
  "npm@${NPM_VERSION}" "pnpm@${PNPM_VERSION}" "@deepseek-ai/dsh@${DSH_VERSION}"
RG="$(find /opt/node24/lib/node_modules -type f -path '*/@vscode/ripgrep-linux-arm64/bin/rg' | head -1)"
if [ -n "$RG" ]; then ln -sf "$RG" /opt/node24/bin/rg; fi
test -x /opt/node24/bin/node
test -f /opt/node24/lib/node_modules/@deepseek-ai/dsh/lib/bin.js
/opt/node24/bin/node -v
mkdir -p /opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-android-bridge
cp -a /repo/rootfs/android-bridge-plugin/. \
  /opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-android-bridge/
strip --strip-unneeded /opt/node24/bin/node || true
rm -rf /opt/node24/lib/node_modules/npm/docs /opt/node24/lib/node_modules/npm/man
rm -rf /opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/node-pty/prebuilds/{win32-x64,win32-arm64,darwin-x64,darwin-arm64,linux-x64}
rm -rf /opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/node-pty/third_party/conpty
rm -rf /root/.npm /tmp/npm-* /var/cache/apt/archives/*.deb /var/lib/apt/lists/*
apt-get clean
mkdir -p /home/Documents /home/workspace /home/.dsh
chmod 755 /home
INNER
docker cp "$TMP/in-container.sh" "$CID:/tmp/in-container.sh"
docker start "$CID" >/dev/null
docker exec -e UBUNTU_VERSION="$UBUNTU_VERSION" -e NODE_VERSION="$NODE_VERSION" -e NPM_VERSION="$NPM_VERSION" -e PNPM_VERSION="$PNPM_VERSION" -e DSH_VERSION="$DSH_VERSION" -e NODE_MIRROR="$NODE_MIRROR" -e NPM_REGISTRY="$NPM_REGISTRY" -e UBUNTU_MIRROR="$UBUNTU_MIRROR" "$CID" bash /tmp/in-container.sh
docker stop "$CID" >/dev/null
docker export "$CID" > "$TMP/base.tar"
cleanup_cid
trap 'rm -rf "$TMP"' EXIT

echo "== Patch Android seccomp/loader =="
python3 "$ROOT/scripts/cortex/patch-bootstrap-ld.py" "$TMP/base.tar"

echo "== Extract and apply DSHD patches =="
ROOTFS="$TMP/rootfs"
mkdir -p "$ROOTFS"
tar -xf "$TMP/base.tar" -C "$ROOTFS"
"$ROOT/scripts/patch-rootfs-webview.sh" "$ROOTFS"
"$ROOT/scripts/patch-rootfs-chromium92-syntax.py" "$ROOTFS"
"$ROOT/scripts/patch-rootfs-mobile-css.sh" "$ROOTFS/opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-web-frontend/dist/index.html"
"$ROOT/scripts/patch-rootfs-appboot.sh" "$ROOTFS"
"$ROOT/scripts/patch-rootfs-fs-search-paths.sh" "$ROOTFS/opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-tool-fs-search/lib/index.js"
"$ROOT/scripts/patch-rootfs-attachment-android.sh" "$ROOTFS"
"$ROOT/scripts/install-bridge-plugin.sh" "$ROOTFS"
mkdir -p "$ROOTFS/home/Documents"

echo "== Verify staged rootfs =="
for required in \
  opt/node24/bin/node \
  opt/node24/lib/node_modules/@deepseek-ai/dsh/lib/bin.js \
  opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-android-bridge/package.json \
  lib/ld-linux-aarch64.so.1; do
  test -f "$ROOTFS/$required" || {
    echo "staged rootfs is missing $required" >&2; exit 1; }
done

echo "== Pack =="
"$ROOT/scripts/pack-rootfs.sh" "$ROOTFS" "$OUT"
echo "rootfs=$OUT"
