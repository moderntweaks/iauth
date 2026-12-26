#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Build and install the Carryseed package on one running device.
set -eu

DIR="$(CDPATH='' cd -- "$(dirname "$0")" && pwd)"
SCHEME="${SCHEME:-rootless}"
DEVICE="${DEVICE:-iPhone Duo}"
BUILD=0
RESTART=1
for arg in "$@"; do
  case "$arg" in
    --build) BUILD=1 ;;
    --no-restart) RESTART=0 ;;
    -h|--help)
      echo "Usage: SCHEME=rootless|roothide DEVICE='iPhone Duo' $0 [--build] [--no-restart]"
      exit 0 ;;
    *) echo "error: unknown option: $arg" >&2; exit 1 ;;
  esac
done
case "$SCHEME" in
  rootless) ARCH=iphoneos-arm64 ;;
  roothide) ARCH=iphoneos-arm64e ;;
  *) echo "error: SCHEME must be rootless or roothide" >&2; exit 1 ;;
esac
if [ "$BUILD" -eq 1 ]; then SCHEME="$SCHEME" "$DIR/build.sh"; fi
VERSION="$(sed -n 's/^Version:[[:space:]]*//p' "$DIR/DEBIAN/control" | head -n1)"
DEB="$DIR/out/$SCHEME/dev.carryseed.appleauth_${VERSION}_${ARCH}.deb"
if [ ! -f "$DEB" ]; then
  echo "error: package not found: $DEB (pass --build)" >&2
  exit 1
fi
command -v carryseed >/dev/null || { echo "error: carryseed command not found" >&2; exit 1; }
carryseed tweak install "file=$DEB" "device=$DEVICE"
if [ "$RESTART" -eq 1 ]; then
  carryseed stop "device=$DEVICE"
  carryseed start "device=$DEVICE"
fi
