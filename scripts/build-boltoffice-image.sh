#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# BoltOffice downstream image build. Based on docker/from-source/build.sh.
# Run only on an isolated Linux build machine with the upstream build
# prerequisites installed. This script does not push images or deploy services.
set -euo pipefail

die() { printf 'BoltOffice: %s\n' "$*" >&2; exit 1; }
[[ $# == 2 ]] || die "Usage: bash scripts/build-boltoffice-image.sh <full-source-commit> <local-image:tag>"
expected="$1"
image="$2"
[[ "$expected" =~ ^[a-f0-9]{40}$ ]] || die "Full, lowercase Git commit SHA required"
[[ "$image" =~ ^[a-z0-9][a-z0-9._/-]*:[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || die "Explicit image tag required"
[[ "$image" != *:latest ]] || die "Use an immutable release-specific tag, not latest"
[[ "$(id -u)" != 0 ]] || die "Run as an unprivileged build user"
for cmd in git docker make gcc g++ python3 lsb_release realpath; do
    command -v "$cmd" >/dev/null || die "Missing build prerequisite: $cmd"
done
root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
[[ "$(git -C "$root" rev-parse HEAD)" == "$expected" ]] || die "Checkout is not at approved source commit"
[[ -z "$(git -C "$root" status --porcelain)" ]] || die "Source checkout must be clean"
host_os="$(lsb_release -si)"
case "$host_os" in Debian|Ubuntu) ;; *) die "Use an isolated Debian or Ubuntu build host";; esac
jobs="${BOLTOFFICE_BUILD_JOBS:-4}"
[[ "$jobs" =~ ^[1-9][0-9]*$ ]] || die "Invalid BOLTOFFICE_BUILD_JOBS"
(( jobs <= 16 )) || die "Maximum 16 concurrent jobs"
docker info >/dev/null || die "Docker unavailable on this isolated builder"

# Never build a mutable branch or download the proprietary branding repository.
# Use a fresh detached worktree, and retain it on failure for diagnosis.
work="$(mktemp -d "${BOLTOFFICE_BUILD_ROOT:-/var/tmp}/boltoffice.XXXXXXXX")"
printf 'Build worktree: %s\n' "$work"
git -C "$root" worktree add --detach "$work/source" "$expected"
src="$work/source"
pkg="$src/docker/from-source/instdir"
[[ ! -e "$pkg" ]] || die "Unexpected existing package staging directory"
mkdir -p "$pkg/opt"
trap 'printf "Build failed; inspect %s (no deployment performed).\n" "$work" >&2' ERR

# Match the upstream engine and online source from the same monorepo commit.
# These are the upstream from-source build options, without a vendor welcome URL.
(
    cd "$src/engine"
    ./autogen.sh --with-distro=CPLinux-LOKit --disable-epm --without-package-format --disable-symbols
    make -j "$jobs"
)
cp -a "$src/engine/instdir" "$pkg/opt/collaboraoffice"
(
    cd "$src"
    ./autogen.sh
    ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var \
        --disable-tests --with-lokit-path="$src/engine/include" \
        --with-lo-path=/opt/collaboraoffice --with-app-name=BoltOffice
    make -j "$jobs"
    make DESTDIR="$pkg" install
)

# Refuse to package a build that would expose the vendor logo or a mismatched
# product name. Retain upstream license and About information.
python3 - "$pkg/etc/coolwsd/coolwsd.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
expected = {
    "user_interface/brandProductName": "BoltOffice",
    "user_interface/logoURL": "none",
    "user_interface/brandProductURL": "https://bolthub.net",
    "welcome/enable": "false",
}
for name, value in expected.items():
    actual = root.findtext(name)
    if actual != value:
        raise SystemExit(f"Branding gate failed for {name}: {actual!r}")
print("Generated configuration branding gates passed")
PY

# Use the upstream distro-specific runtime recipe and preserve its security
# setup. No live service volumes, application data, credentials or host ports.
cd "$src/docker/from-source"
docker build --no-cache --label "org.opencontainers.image.revision=$expected" \
    --label "org.opencontainers.image.source=https://github.com/mastabolt/BoltOffice" \
    --label "org.opencontainers.image.title=BoltOffice" \
    -f "$host_os" -t "$image" .
docker image inspect --format 'Candidate image ID: {{.Id}}' "$image"
printf 'Build candidate only: %s\nSource: %s\nWorktree: %s\n' "$image" "$expected" "$work"
printf '%s\n' 'Required before release: runtime smoke, SBOM/license checks, browser/mobile, save/reopen and permission tests. No deployment performed.'
