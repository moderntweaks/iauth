#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu

DIR="$(cd "$(dirname "$0")" && pwd)"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
SDK_VER="$(xcrun --sdk iphoneos --show-sdk-version)"
SDK_MAJOR="${SDK_VER%%.*}"
if [ -z "${IOS_MIN_VER:-}" ]; then
  if [ "$SDK_MAJOR" -ge 27 ] 2>/dev/null; then
    IOS_MIN_VER="27.0"
  else
    IOS_MIN_VER="${SDK_MAJOR}.0"
  fi
fi
VERSION="$(sed -n 's/^Version:[[:space:]]*//p' "$DIR/DEBIAN/control" | head -n1)"
if [ -z "$VERSION" ]; then
  echo "error: failed to read Version from $DIR/DEBIAN/control" >&2
  exit 1
fi
SCHEME="${SCHEME:-rootless}"
OUT="$DIR/out/$SCHEME"
STAGE="$OUT/stage"
CTRL="$OUT/control"
case "$SCHEME" in
  rootless) PKGROOT=var/jb; ARCH=iphoneos-arm64 ;;
  roothide) PKGROOT=.; ARCH=iphoneos-arm64e ;;
  *) echo "error: SCHEME must be rootless or roothide" >&2; exit 1 ;;
esac
PKGDIR="$STAGE/$PKGROOT"
LIBDIR="$PKGDIR/usr/lib/carryseed-auth"
BINDIR="$PKGDIR/usr/libexec"
DEB="$OUT/dev.carryseed.appleauth_${VERSION}_${ARCH}.deb"

# Ensure MbedTLS + apple-auth static libs are built
"$DIR/build_deps.sh"

rm -rf "$OUT"
mkdir -p "$BINDIR" "$LIBDIR" "$PKGDIR/Library/LaunchDaemons" "$CTRL"

echo "==> Compiling idroid-anisetted (v$VERSION, ios$IOS_MIN_VER)..."
xcrun -sdk iphoneos clang++ \
  -arch arm64e -miphoneos-version-min="$IOS_MIN_VER" -isysroot "$SDK" \
  -std=c++20 -O2 -fobjc-arc -Wall -Wextra \
  -DAPPLE_AUTH_STATIC_DEFINE \
  -DIDROID_PKG_VERSION="\"$VERSION\"" \
  -I"$DIR/build/deps/include" \
  -I"$DIR/deps/apple-auth/include" \
  -framework Foundation \
  "$DIR/src/idroid_anisetted.mm" \
  "$DIR/build/deps/lib/libapple_auth.a" \
  "$DIR/build/deps/lib/libmbedx509.a" \
  "$DIR/build/deps/lib/libmbedcrypto.a" \
  -o "$BINDIR/idroid-anisetted"
codesign -f -s - "$BINDIR/idroid-anisetted"

echo "==> Compiling idroid-nacd (v$VERSION, arm64 non-PAC ios$IOS_MIN_VER for Unicorn ARM64 W^X JIT)..."
xcrun -sdk iphoneos clang++ \
  -target "arm64-apple-ios${IOS_MIN_VER}" -isysroot "$SDK" \
  -std=c++20 -O2 -fobjc-arc -Wall -Wextra \
  -DIDROID_PKG_VERSION="\"$VERSION\"" \
  -I"$DIR/deps/iOSStore/app/src/main/cpp" \
  -isystem "$DIR/build/deps/include" \
  -framework Foundation -lz -lpthread \
  "$DIR/src/idroid_nacd.mm" \
  "$DIR/build/deps/lib/libipa_nac_ios.a" \
  "$DIR/build/deps/lib/libunicorn_arm64.a" \
  -o "$BINDIR/idroid-nacd"
codesign -f -s - "$BINDIR/idroid-nacd"

echo "==> Compiling CarryseedAuth.dylib..."
xcrun -sdk iphoneos clang++ \
  -arch arm64e -miphoneos-version-min="$IOS_MIN_VER" -isysroot "$SDK" \
  -dynamiclib -std=c++20 -O2 -Wall -Wextra \
  -install_name @loader_path/CarryseedAuth.dylib \
  -framework CoreFoundation -framework Security \
  "$DIR/src/tweak_inject.mm" \
  -o "$LIBDIR/CarryseedAuth.dylib"
codesign -f -s - "$LIBDIR/CarryseedAuth.dylib"

echo "==> Compiling AuthCompat.dylib (v$VERSION)..."
xcrun -sdk iphoneos clang++ \
  -arch arm64e -miphoneos-version-min="$IOS_MIN_VER" -isysroot "$SDK" \
  -dynamiclib -std=c++20 -O2 -fobjc-arc -Wall -Wextra \
  -DIDROID_PKG_VERSION="\"$VERSION\"" \
  -install_name @loader_path/AuthCompat.dylib \
  -framework Foundation -framework Security \
  "$DIR/src/auth_compat.mm" \
  -o "$LIBDIR/AuthCompat.dylib"
codesign -f -s - "$LIBDIR/AuthCompat.dylib"

echo "==> Compiling idroid-auth-selftest..."
xcrun -sdk iphoneos clang \
  -arch arm64e -miphoneos-version-min="$IOS_MIN_VER" -isysroot "$SDK" \
  -fobjc-arc -O2 -Wall -Wextra \
  -framework Foundation \
  "$DIR/src/selftest.m" \
  -o "$BINDIR/idroid-auth-selftest"
codesign -f -s - --entitlements "$DIR/selftest.entitlements" "$BINDIR/idroid-auth-selftest"

# Carryseed expands @JBROOT@ when loading package daemons.
# Keep ElleKit's TweakInject paths unclaimed.
cp "$DIR/pkg/var/jb/Library/LaunchDaemons/"*.plist "$PKGDIR/Library/LaunchDaemons/"
find "$STAGE" -type d -exec chmod 0755 {} +
find "$PKGDIR/Library" -type f -exec chmod 0644 {} +
chmod 0755 \
  "$BINDIR/idroid-anisetted" \
  "$BINDIR/idroid-nacd" \
  "$BINDIR/idroid-auth-selftest" \
  "$LIBDIR/CarryseedAuth.dylib" \
  "$LIBDIR/AuthCompat.dylib"

plutil -lint \
  "$PKGDIR/Library/LaunchDaemons/dev.idroid.ext.anisetted.plist" \
  "$PKGDIR/Library/LaunchDaemons/dev.idroid.ext.nacd.plist"

sed "s/^Architecture:.*/Architecture: $ARCH/" "$DIR/DEBIAN/control" > "$CTRL/control"
chmod 0644 "$CTRL/control"

COPYFILE_DISABLE=1 tar --format=ustar --no-xattrs --uid=0 --gid=0 --uname=root --gname=wheel \
  -czf "$OUT/control.tar.gz" -C "$CTRL" .
COPYFILE_DISABLE=1 tar --format=ustar --no-xattrs --uid=0 --gid=0 --uname=root --gname=wheel \
  -czf "$OUT/data.tar.gz" -C "$STAGE" .

python3 - "$OUT" "$DEB" <<'PY'
import os, sys, time

out_dir, deb_path = sys.argv[1], sys.argv[2]
members = [
    ("debian-binary", b"2.0\n"),
    ("control.tar.gz", open(os.path.join(out_dir, "control.tar.gz"), "rb").read()),
    ("data.tar.gz", open(os.path.join(out_dir, "data.tar.gz"), "rb").read()),
]
now = int(time.time())
with open(deb_path, "wb") as f:
    f.write(b"!<arch>\n")
    for name, data in members:
        assert len(name) <= 16
        hdr = (
            f"{name:<16}"
            f"{now:<12d}"
            f"{0:<6d}"
            f"{0:<6d}"
            f"{'100644':<8}"
            f"{len(data):<10d}"
            "`\n"
        ).encode("ascii")
        assert len(hdr) == 60
        f.write(hdr)
        f.write(data)
        if len(data) % 2 == 1:
            f.write(b"\n")
print("Built:", deb_path, os.path.getsize(deb_path), "bytes")
PY
