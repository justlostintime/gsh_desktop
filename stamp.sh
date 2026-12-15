#!/bin/bash
# stamp.sh SOURCE DEST - copy a program, page or plugin of the gsh desktop with its version stamp: one comment line
# (after the #! line, if any) saying when the file last changed in git and that commit, and a checksum of everything
# else in the file:
#
#   ' gsh-desktop-stamp: deskwm 2026-12-15 1d78185 sha256:9f2c...
#
# No release number: a file that did not change has the same stamp (and the same bytes) in every release, so only the
# files that really changed differ between two releases. A copy made of it later keeps the stamp, so the
# Troubleshooting page of gsh Settings (and its report) can say which version a file is and whether it was edited.
# The commit is "unknown" outside a git checkout, and "+edits" is added when the file has changes not yet committed.
# build-deb.sh and install.sh copy through it.
#
# Copyright (C) 2026 Brian G - part of gsh_desktop, GNU General Public License version 2 or later, see LICENSE
# SPDX-License-Identifier: GPL-2.0-or-later
set -e
SRC="$1"; DEST="$2"
[ -f "$SRC" ] && [ -n "$DEST" ] || { echo "stamp.sh SOURCE DEST" >&2; exit 2; }
PATTERN="^[#'] gsh-desktop-stamp: "                    # a stamp already there is replaced, not stamped over
DIR=$(dirname "$SRC")
COMMIT=$(git -C "$DIR" log -1 --format='%cs %h' -- "$(basename "$SRC")" 2>/dev/null || true)
if [ -z "$COMMIT" ]; then
    COMMIT="unknown unknown"
elif ! git -C "$DIR" diff --quiet HEAD -- "$(basename "$SRC")" 2>/dev/null; then
    COMMIT="$COMMIT+edits"
fi
SUM=$(grep -v "$PATTERN" "$SRC" | sha256sum | cut -c1-64)
FIRST=$(head -n 1 "$SRC")
MARK="'"                                                # Gambas: the scripts, pages and plugins
case "$FIRST" in '#!'*gsh*) ;; '#!'*) MARK="#" ;; esac  # a shell script (deskgo)
STAMP="$MARK gsh-desktop-stamp: $(basename "$SRC") $COMMIT sha256:$SUM"
TMP="$DEST.stamp.$$"
case "$FIRST" in
    '#!'*) { echo "$FIRST"; echo "$STAMP"; grep -v "$PATTERN" "$SRC" | tail -n +2; } > "$TMP" ;;
    *) { echo "$STAMP"; grep -v "$PATTERN" "$SRC"; } > "$TMP" ;;
esac
mv -f "$TMP" "$DEST"
