#!/usr/bin/env bash
# Build the TL-WPA8630P v2.0 (EU) image with the official OpenWrt ImageBuilder.
# Usage: scripts/build.sh [OPENWRT_VERSION]   (default: latest stable)
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT=$PWD
PROFILE=tplink_tl-wpa8630p-v2.0-eu
VERSION=${1:-$(scripts/latest-version.sh)}
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+(-rc[0-9]+)?$ ]] || {
	echo "Invalid OpenWrt version: $VERSION" >&2
	exit 1
}

NAME=openwrt-imagebuilder-$VERSION-ath79-tiny.Linux-x86_64
URL=https://downloads.openwrt.org/releases/$VERSION/targets/ath79/tiny
IB=$ROOT/build/$NAME
OUT=$ROOT/out

mkdir -p build/dl
curl -fsSL --retry 3 "$URL/sha256sums" -o build/dl/sha256sums
if ! (cd build/dl && grep " \*$NAME.tar.zst\$" sha256sums | sha256sum -c --quiet) 2>/dev/null; then
	curl -fsSL --retry 3 "$URL/$NAME.tar.zst" -o "build/dl/$NAME.tar.zst"
	(cd build/dl && grep " \*$NAME.tar.zst\$" sha256sums | sha256sum -c)
fi

rm -rf "$IB" "$OUT"
tar --zstd -xf "build/dl/$NAME.tar.zst" -C build
for p in patches/*.patch; do
	patch -d "$IB" -p1 --no-backup-if-mismatch <"$p"
done

# The device is marked "DEFAULT := n" upstream, so its metadata ships in the
# ImageBuilder but its name is left out of the list of selectable profiles.
make -C "$IB" .profiles.mk >/dev/null
grep -q "^DEVICE_${PROFILE}_NAME:=" "$IB/.profiles.mk"
sed -i "/^DEVICE_${PROFILE}_NAME:=/i PROFILE_NAMES += DEVICE_$PROFILE" "$IB/.profiles.mk"

PACKAGES=$(sed 's/#.*//' packages.txt | xargs)
make -C "$IB" image PROFILE="$PROFILE" BIN_DIR="$OUT" FILES="$ROOT/files" PACKAGES="$PACKAGES"

test -f "$IB"/build_dir/target-*/root-ath79/lib/preinit/81_ath10k_board_bin
# make succeeds even when the image is too big and was dropped
test -f "$OUT"/*-squashfs-factory.bin
python3 scripts/verify.py "$OUT"/*-squashfs-sysupgrade.bin
