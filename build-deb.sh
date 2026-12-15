#!/bin/bash
# Build the gsh desktop's Debian package: gsh-desktop_<version>_all.deb in this folder.
#
#   ./build-deb.sh [version]     the version: the argument, else the file VERSION
#
# The package installs for every user of the computer (install.sh installs for you alone, in ~/.local):
#   bin/*                        -> /usr/bin
#   share/deskprefs/*            -> /usr/share/gsh-desktop/deskprefs: the gsh Settings window's pages
#   share/desksplash             -> /usr/share/gsh-desktop/desksplash (the source), compiled by postinst into
#                                   desksplash.gambas for the Gambas installed there: the first picture at login
#   share/desksettings/*         -> /usr/share/gsh-desktop/desksettings: desksettings' plugins
#   share/*.desktop              -> /etc/xdg/autostart: the startup entries, each OnlyShowIn=GSH (the gsh desktop only)
#   share/applications/*.desktop -> /usr/share/applications: menu entries, the window manager component
#   share/xsessions/*.desktop    -> /usr/share/xsessions: the "gsh desktop" choice at the login screen
#   share/icons/gsh-desktop.svg  -> /usr/share/icons/hicolor/scalable/apps, and the login screen's badge
#   share/xdg-desktop-portal/*   -> /usr/share/xdg-desktop-portal: the portals for the desktop name GSH
# It needs gsh from its PPA (which brings gb.scripter and shmmem) and Gambas 3.22 or later (the openSUSE build
# service's home:gambas packages; Ubuntu's own 3.19 is too old).
#
# Copyright (C) 2026 Brian G
# This file is part of gsh_desktop. It is free software: you can redistribute it and/or modify it under the terms
# of the GNU General Public License as published by the Free Software Foundation, version 2 or (at your option) any
# later version. It is distributed WITHOUT ANY WARRANTY; see the GNU General Public License in the file LICENSE.
# SPDX-License-Identifier: GPL-2.0-or-later

set -e
cd "$(dirname "$0")"
VERSION="${1:-$(cat VERSION 2>/dev/null)}"
[ -n "$VERSION" ] || { echo "build-deb.sh: no version (give one, or put it in the file VERSION)" >&2; exit 2; }
NAME=gsh-desktop
DEB="${NAME}_${VERSION}_all.deb"
ROOT=$(mktemp -d "${TMPDIR:-/tmp}/gsh-desktop-deb.XXXXXX")
trap 'rm -rf "$ROOT"' EXIT
chmod 755 "$ROOT"                                       # (mktemp makes it private; dpkg would copy that)

BIN=/usr/bin
install -d "$ROOT/DEBIAN" "$ROOT$BIN" "$ROOT/usr/share/gsh-desktop/deskprefs" "$ROOT/usr/share/gsh-desktop/desksettings" \
    "$ROOT/etc/xdg/autostart" "$ROOT/usr/share/applications" "$ROOT/usr/share/xsessions" \
    "$ROOT/usr/share/icons/hicolor/scalable/apps" "$ROOT/usr/share/slick-greeter/badges" \
    "$ROOT/usr/share/xdg-desktop-portal" "$ROOT/usr/share/doc/$NAME"

for p in bin/*; do install -m 755 "$p" "$ROOT$BIN/"; done
for p in share/deskprefs/*; do install -m 644 "$p" "$ROOT/usr/share/gsh-desktop/deskprefs/"; done
for p in share/desksettings/*; do install -m 644 "$p" "$ROOT/usr/share/gsh-desktop/desksettings/"; done
install -d "$ROOT/usr/share/gsh-desktop/desksplash/.src"
install -m 644 share/desksplash/.project "$ROOT/usr/share/gsh-desktop/desksplash/"
install -m 644 share/desksplash/.src/* "$ROOT/usr/share/gsh-desktop/desksplash/.src/"
for e in share/*.desktop; do sed "s#@BINDIR@#$BIN#g" "$e" > "$ROOT/etc/xdg/autostart/$(basename "$e")"; done
for a in share/applications/*.desktop; do sed "s#@BINDIR@#$BIN#g" "$a" > "$ROOT/usr/share/applications/$(basename "$a")"; done
for x in share/xsessions/*.desktop; do
    install -m 644 "$x" "$ROOT/usr/share/xsessions/"
    install -m 644 share/icons/gsh-desktop.svg "$ROOT/usr/share/slick-greeter/badges/$(basename "$x" .desktop).svg"
done
install -m 644 share/icons/gsh-desktop.svg "$ROOT/usr/share/icons/hicolor/scalable/apps/gsh-desktop.svg"
for p in share/xdg-desktop-portal/*; do install -m 644 "$p" "$ROOT/usr/share/xdg-desktop-portal/"; done
install -m 644 README.md "$ROOT/usr/share/doc/$NAME/README.md"
cat > "$ROOT/usr/share/doc/$NAME/copyright" <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: gsh_desktop
Source: https://github.com/justlostintime/gsh_desktop

Files: *
Copyright: 2026 Brian G
License: GPL-2.0-or-later
 On Debian systems the full text of the GNU General Public License version 2 is in
 /usr/share/common-licenses/GPL-2.
EOF
chmod 644 "$ROOT"/etc/xdg/autostart/* "$ROOT"/usr/share/applications/* "$ROOT/usr/share/doc/$NAME/copyright"

GAMBAS="gambas3-runtime (>= 3.22)"
GAMBAS="$GAMBAS, gambas3-dev-tools (>= 3.22)"                # gbc3, gba3: postinst compiles desksplash
for c in gtk3 form form-editor desktop desktop-x11 settings dbus signal image image-io xml util-web inotify pcre highlight; do
    GAMBAS="$GAMBAS, gambas3-gb-$c (>= 3.22)"
done
cat > "$ROOT/DEBIAN/control" <<EOF
Package: $NAME
Version: $VERSION
Architecture: all
Maintainer: Brian G <https://github.com/justlostintime>
Section: x11
Priority: optional
Homepage: https://github.com/justlostintime/gsh_desktop
Installed-Size: $(du -sk "$ROOT/usr" "$ROOT/etc" | awk '{s += $1} END {print s}')
Depends: gsh (>= 1.8.5), $GAMBAS, x11-xserver-utils, xinput, mesa-utils, dconf-cli, libglib2.0-bin, pulseaudio-utils,
 network-manager, udisks2, polkitd, util-linux, curl, systemd, picom, xsecurelock, libx11-6, libxft2, libxrandr2, libxcursor1,
 libxss1, libdbus-1-3, mate-desktop-common, marco-common, mate-settings-daemon-common, mate-control-center-common
Description: the gsh desktop: an X11 desktop written as gsh scripts
 A whole desktop for X11, written in Gambas and run by gsh: its own session manager, window manager, panel,
 applications menu, launcher, desktop icons, notifications, screensaver and lock, settings daemon, password box and
 settings window. It is chosen as "gsh desktop" at the login screen; MATE stays as it is. MATE's settings schemas
 hold its settings.
EOF
cat > "$ROOT/DEBIAN/postinst" <<'END'
#!/bin/sh
set -e
if [ "$1" = "configure" ] && command -v gtk-update-icon-cache > /dev/null; then
    gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true
fi
if [ "$1" = "configure" ]; then                         # the first picture at login, compiled for this Gambas
    D=/usr/share/gsh-desktop
    T=$(mktemp -d)
    cp -r $D/desksplash "$T/desksplash"
    if gbc3 -a "$T/desksplash" > /dev/null 2>&1 && gba3 -o $D/desksplash.gambas "$T/desksplash" > /dev/null 2>&1; then
        chmod 644 $D/desksplash.gambas
    else
        echo "gsh-desktop: desksplash (the first picture at login) did not compile; the desktop starts without it" >&2
    fi
    rm -rf "$T"
fi
END
cat > "$ROOT/DEBIAN/postrm" <<'END'
#!/bin/sh
set -e
if [ "$1" = "remove" ] || [ "$1" = "purge" ]; then
    rm -f /usr/share/gsh-desktop/desksplash.gambas
    if command -v gtk-update-icon-cache > /dev/null; then
        gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true
    fi
fi
END
chmod 755 "$ROOT/DEBIAN/postinst" "$ROOT/DEBIAN/postrm"

fakeroot dpkg-deb --build -Zxz "$ROOT" "$DEB" > /dev/null
echo "built $DEB"
