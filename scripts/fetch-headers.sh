#!/usr/bin/env bash
# Copy the Pi's kernel headers to .pi-headers/ so VS Code can offer code completion
# for <linux/...> includes. Run again after a kernel update on the Pi (uname -r changes).
set -euo pipefail

PI_HOST="${PI_HOST:-pie}"
LOCAL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$LOCAL_DIR/.pi-headers"

KVER="$(ssh "$PI_HOST" 'uname -r')"                   # e.g. 6.18.65+rpt-rpi-v6
BUILD="$(ssh "$PI_HOST" "readlink -f /lib/modules/$KVER/build")"
COMMON="$(ssh "$PI_HOST" "sed -n 's/^include \(.*\)\/Makefile$/\1/p' $BUILD/Makefile")"
[[ -n "$COMMON" ]] || { echo "could not find the common headers folder" >&2; exit 1; }

echo "kernel:  $KVER"
echo "headers: $BUILD"
echo "         $COMMON"

mkdir -p "$DEST/common/arch/arm" "$DEST/v6/arch/arm"
# The common folder holds the real headers; the v6 folder holds the generated ones
# (config, autoconf.h) for this exact kernel build.
rsync -az --delete "$PI_HOST:$COMMON/include/"          "$DEST/common/include/"
rsync -az --delete "$PI_HOST:$COMMON/arch/arm/include/" "$DEST/common/arch/arm/include/"
rsync -az --delete "$PI_HOST:$BUILD/include/"           "$DEST/v6/include/"
rsync -az --delete "$PI_HOST:$BUILD/arch/arm/include/"  "$DEST/v6/arch/arm/include/"

echo "$KVER" > "$DEST/KERNEL_VERSION"
echo "done: $(du -sh "$DEST" | cut -f1) in .pi-headers/ (restart VS Code's C/C++ IntelliSense if it was open)"
