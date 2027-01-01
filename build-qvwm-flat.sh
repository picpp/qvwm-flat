#!/bin/bash
# Builds the Tiny Core Linux extension qvwm-flat.tcz: the window manager
# qvwm 1.1.12 with a patch that adds a flat look, rounded window corners,
# smooth text and colours that fit a light and a dark theme.
#
# Run on a Linux host with Docker, in the folder that holds this file,
# qvwm-flat.patch and the folder themes:
#
#   docker run --rm -v "$PWD":/work -w /work ubuntu:24.04 bash build-qvwm-flat.sh
#
# Result, in the same folder:
#   qvwm-flat.tcz           the extension
#   qvwm-flat.tcz.dep       the extensions it needs
#   qvwm-flat.tcz.md5.txt   its checksum
#
# The extension takes the place of Tiny Core's own qvwm extension; load one
# of the two, not both. It installs the same files in the same places, plus
# the themes flat-light and flat-dark and the font Selawik.
#
# The source is the copy of qvwm kept at github.com/asveikau/qvwm, which is
# version 1.1.12 with the fixes of Ivan Kurmanov and changes for current
# compilers. qvwm is licensed under the GNU General Public License, version
# 2 or later, and so are the patch and the extension built here.
#
# Selawik is Microsoft's open font with the letter widths of Segoe UI, the
# font of Windows. It is fetched from github.com/microsoft/Selawik and is
# under the SIL Open Font License 1.1; the licence text goes into the
# extension next to the font files.
#
# The program is built on Ubuntu 24.04 and runs against Tiny Core's newer
# system libraries. It is linked for Tiny Core's loader path, so it does not
# start on the Ubuntu system that built it. See README.md for what was tested.

set -euo pipefail

REPO=${REPO:-https://github.com/asveikau/qvwm}
COMMIT=${COMMIT:-a0b181ef52deb221c8ea4219755e3279278af3fd}
FONT_ZIP=https://github.com/microsoft/Selawik/releases/download/1.01/Selawik_Release.zip
FONT_ZIP_SHA256=3f62c51e05e3b5a1e6241cf92a371f0be2ea1183aa87b30718bbd40832a8d423
FONT_LICENCE=https://raw.githubusercontent.com/microsoft/Selawik/89362e84731d1f5777fa078fd4d5ebbd339e4378/LICENSE.txt
FONT_LICENCE_SHA256=77b7c2506d4efb22e09c8ccf10159f4956eab3ef7c007fef95de136bcf45300c
# Compiler and linker settings for the smooth text library Xft.
XFT_CFLAGS=${XFT_CFLAGS:--I/usr/include/freetype2}
XFT_LIBS=${XFT_LIBS:--lXft -lfontconfig}
HERE=$PWD

for f in qvwm-flat.patch themes/flat-light.qvwm-theme themes/flat-dark.qvwm-theme; do
  if [ ! -f "$HERE/$f" ]; then echo "Missing: $f (must lie next to this script)"; exit 1; fi
done

# ---------------------------------------------------------------- tools
need() { command -v "$1" > /dev/null 2>&1; }
if ! need g++ && [ -z "${CXX:-}" ] || ! need make || ! need git || ! need patch \
   || ! need mksquashfs || ! need wget || ! need unzip; then
  if need apt-get && [ "$(id -u)" = 0 ]; then
    echo "== Installing build tools"
    apt-get update -q
    apt-get install -y -q --no-install-recommends ca-certificates git patch make g++ \
      wget unzip squashfs-tools libx11-dev libxpm-dev libxext-dev libxss-dev libxft-dev
  else
    echo "Missing tools. Needed: g++, make, git, patch, wget, unzip, mksquashfs and"
    echo "the development files of libX11, libXpm, libXext, libXss and libXft."
    echo "Run this in the Ubuntu container."
    exit 1
  fi
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# ---------------------------------------------------------------- source
echo "== Fetching the qvwm source"
git clone -q "$REPO" "$W/qvwm"
cd "$W/qvwm"
git -c advice.detachedHead=false checkout -q "$COMMIT"
echo "   commit: $(git rev-parse HEAD)"

echo "== Applying the patch"
patch -p1 --no-backup-if-mismatch < "$HERE/qvwm-flat.patch"

echo "== Fetching the font Selawik"
mkdir "$W/font"
wget -q -O "$W/font/selawik.zip" "$FONT_ZIP"
wget -q -O "$W/font/LICENSE.txt" "$FONT_LICENCE"
echo "$FONT_ZIP_SHA256  $W/font/selawik.zip" | sha256sum -c --quiet ||
  { echo "The font archive is not the one this script was written for."; exit 1; }
echo "$FONT_LICENCE_SHA256  $W/font/LICENSE.txt" | sha256sum -c --quiet ||
  { echo "The font licence text is not the one this script was written for."; exit 1; }
unzip -q -j "$W/font/selawik.zip" '*.ttf' -d "$W/font"

# ---------------------------------------------------------------- build
echo "== Building"
CPPFLAGS="-DUSE_XFT $XFT_CFLAGS" LIBS="$XFT_LIBS" \
  ./configure --prefix=/usr/local > "$W/configure.log" 2>&1 ||
  { tail -n 20 "$W/configure.log"; echo "configure failed"; exit 1; }
# Tiny Core keeps the program loader in /lib, not in /lib64 as Ubuntu does.
# Without this setting the program would not start there ("not found").
LOADER=/lib/ld-linux-x86-64.so.2
make -j"$(nproc)" LDFLAGS="-Wl,--dynamic-linker=$LOADER" > "$W/make.log" 2>&1 ||
  { grep -n -E 'error' "$W/make.log" | head -n 20; echo "make failed"; exit 1; }
make install DESTDIR="$W/pkg" > "$W/install.log" 2>&1 ||
  { tail -n 20 "$W/install.log"; echo "make install failed"; exit 1; }

# ---------------------------------------------------------------- package
echo "== Packing the extension"
P=$W/pkg/usr/local
rm -rf "$P/man" "$P/share/man"
strip "$P/bin/qvwm" "$P/bin/qv_deanimate" 2> /dev/null || true
cp "$HERE/themes/flat-light.qvwm-theme" "$HERE/themes/flat-dark.qvwm-theme" "$P/share/qvwm/"
mkdir "$P/share/qvwm/fonts"
cp "$W"/font/*.ttf "$W/font/LICENSE.txt" "$P/share/qvwm/fonts/"
# The patched program must have been built: it knows the new setting.
grep -a -q FlatStyle "$P/bin/qvwm" || { echo "The build does not contain the patch."; exit 1; }
readelf -d "$P/bin/qvwm" | grep -q 'NEEDED.*libXft' ||
  { echo "The program was built without the smooth text library Xft."; exit 1; }
readelf -l "$P/bin/qvwm" | grep -q "interpreter: $LOADER" ||
  { echo "The program was not linked for Tiny Core's loader $LOADER."; exit 1; }
find "$W/pkg" -type d -exec chmod 755 {} +
find "$W/pkg" -type f -exec chmod 644 {} +
chmod 755 "$P/bin/"*

cd "$HERE"
rm -f qvwm-flat.tcz
mksquashfs "$W/pkg" qvwm-flat.tcz -b 4k -no-xattrs -all-root -noappend > "$W/squash.log" 2>&1 ||
  { tail -n 20 "$W/squash.log"; echo "mksquashfs failed"; exit 1; }
printf 'libXss.tcz\nlibXpm.tcz\nlibXft.tcz\n' > qvwm-flat.tcz.dep
md5sum qvwm-flat.tcz > qvwm-flat.tcz.md5.txt
if [ -n "${HOST_UID:-}" ]; then chown "$HOST_UID" qvwm-flat.tcz qvwm-flat.tcz.dep qvwm-flat.tcz.md5.txt; fi

echo "== Result"
ls -l qvwm-flat.tcz qvwm-flat.tcz.dep qvwm-flat.tcz.md5.txt
echo "Libraries the program needs:"
readelf -d "$P/bin/qvwm" 2> /dev/null | sed -n 's/.*NEEDED.*\[\(.*\)\]/   \1/p' || true
