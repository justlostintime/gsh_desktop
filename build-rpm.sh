#!/bin/bash
# Build the gsh desktop's package for Fedora, gsh-desktop-<version>-1.noarch.rpm: into ../Distribution/gsh_desktop when
# there is a folder ../Distribution beside this one, else into this folder. It runs on Debian and Ubuntu too (apt
# install rpm).
#
#   ./build-rpm.sh [version]     the version: the argument, else the file VERSION
#
# It builds the Debian package first (build-deb.sh) and takes the files and the installation steps out of it: both
# packages hold the same. Its own: the packages it needs (the file DEPENDS-fedora), and the login screen: Fedora's GDM
# offers X11 desktops only with XorgEnable=true in /etc/gdm/custom.conf. The package sets it, unless the file has a
# line of its own for it, and takes it out again when it is removed.
#
# Copyright (C) 2026 Brian G - part of gsh_desktop, GNU General Public License version 2 or later, see LICENSE
# SPDX-License-Identifier: GPL-2.0-or-later

set -e
cd "$(dirname "$0")"
VERSION="${1:-$(cat VERSION 2>/dev/null)}"
[ -n "$VERSION" ] || { echo "build-rpm.sh: no version (give one, or put it in the file VERSION)" >&2; exit 2; }
command -v rpmbuild > /dev/null || { echo "build-rpm.sh: no rpmbuild (sudo apt install rpm)" >&2; exit 1; }
NAME=gsh-desktop
OUT=.
if [ -d ../Distribution ]; then OUT=../Distribution/gsh_desktop; fi
./build-deb.sh "$VERSION"
TOP=$(mktemp -d "${TMPDIR:-/tmp}/gsh-desktop-rpm.XXXXXX")
trap 'rm -rf "$TOP"' EXIT
dpkg-deb -x "$OUT/${NAME}_${VERSION}_all.deb" "$TOP/files"
dpkg-deb -e "$OUT/${NAME}_${VERSION}_all.deb" "$TOP/control"
rm "$TOP/files/usr/share/doc/$NAME/copyright"          # Debian's form of the licence
install -m 644 LICENSE "$TOP/files/usr/share/doc/$NAME/LICENSE"

{
    cat <<EOF
%global __os_install_post %{nil}
%global _binary_payload w6.xzdio
Name: $NAME
Version: $VERSION
Release: 1
Summary: The gsh desktop: an X11 desktop written as gsh scripts
License: GPL-2.0-or-later
URL: https://github.com/justlostintime/gsh_desktop
BuildArch: noarch
AutoReqProv: no
EOF
    sed -n 's/^\([^# ][^ ]*\)\( (\(.*\))\)\{0,1\}$/Requires: \1 \3/p' DEPENDS-fedora
    cat <<EOF

%description
$(dpkg-deb -f "$OUT/${NAME}_${VERSION}_all.deb" Description | sed '1d; s/^ //')

%install
cp -a "$TOP/files/." "%{buildroot}/"

%post
set -- configure
$(sed 1d "$TOP/control/postinst")
G=/etc/gdm/custom.conf                                  # the login screen: X11 desktops too
if [ -f \$G ] && ! grep -q '^[[:space:]]*XorgEnable' \$G; then
    if grep -q '^\[daemon\]' \$G; then
        sed -i 's/^\[daemon\].*/&\n# gsh-desktop: the login screen offers X11 desktops\nXorgEnable=true/' \$G
    else
        printf '\n[daemon]\n# gsh-desktop: the login screen offers X11 desktops\nXorgEnable=true\n' >> \$G
    fi
    if command -v restorecon > /dev/null; then restorecon \$G || true; fi
    echo "gsh-desktop: restart the computer once, then choose \"gsh desktop\" at the login screen"
fi

%postun
if [ "\$1" = 0 ]; then
set -- remove
$(sed 1d "$TOP/control/postrm")
rmdir /usr/share/gsh-desktop 2> /dev/null || true      # rpm left it: the compiled first picture was still in it
G=/etc/gdm/custom.conf
if [ -f \$G ] && grep -q '^# gsh-desktop: the login screen' \$G; then
    sed -i '/^# gsh-desktop: the login screen/,+1d' \$G
    if command -v restorecon > /dev/null; then restorecon \$G || true; fi
fi
fi

%files
%defattr(-,root,root,-)
%dir /usr/share/gsh-desktop
%dir /usr/share/doc/$NAME
EOF
    (cd "$TOP/files" && find usr/share/gsh-desktop -mindepth 1 -type d -printf '%%dir "/%p"\n' && find . -type f -printf '"/%P"\n')
} > "$TOP/$NAME.spec"
rpmbuild -bb --quiet --target noarch --define "_topdir $TOP/rpm" --define "_rpmdir $TOP/out" "$TOP/$NAME.spec"
RPM=$(find "$TOP/out" -name '*.rpm')
cp "$RPM" "$OUT/"
echo "built $OUT/$(basename "$RPM")"
