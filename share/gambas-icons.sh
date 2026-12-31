#!/bin/sh
# gambas-icons.sh: makes the icon sets of Gambas (gambas, gambas-glass, gambas-mono, gambas-thin, each also -dark) from
# its component gb.form.stock into /usr/share/icons, for every user. The package runs it as root when it is installed.
# Gambas itself makes them only in the home folder of the user who runs it: here an empty folder in memory lies over
# root's meanwhile, seen by this script alone. A set made from this Gambas already, or not made by us, is left alone.
#
# Copyright (C) 2026 Brian G - part of gsh_desktop, GNU General Public License version 2 or later, see LICENSE
# SPDX-License-Identifier: GPL-2.0-or-later
STOCK=/usr/lib/gambas3/gb.form.stock.gambas
[ -r "$STOCK" ] || STOCK=/usr/lib64/gambas3/gb.form.stock.gambas   # Fedora
ICONS=/usr/share/icons
MARK=.made-by-gsh-desktop

[ -r "$STOCK" ] || { echo "gambas-icons: no $STOCK" >&2; exit 1; }
if [ "$1" != "--inside" ]; then exec unshare -m "$0" --inside; fi
mount -t tmpfs -o mode=700 tmpfs /root || exit 1
export HOME=/root
bad=0
for set in gambas gambas-dark gambas-glass gambas-glass-dark \
    gambas-mono gambas-mono-dark gambas-thin gambas-thin-dark; do
    if [ -e "$ICONS/$set" ] && [ ! -e "$ICONS/$set/$MARK" ]; then continue; fi
    if [ "$ICONS/$set/$MARK" -nt "$STOCK" ]; then continue; fi
    made=/root/.local/share/icons/$set
    if nice "$STOCK" "$set" > /dev/null 2>&1 && [ -s "$made/index.theme" ]; then
        rm -rf "$ICONS/$set.new"
        cp -r "$made" "$ICONS/$set.new" && chmod -R u=rwX,go=rX "$ICONS/$set.new" && : > "$ICONS/$set.new/$MARK" \
            && rm -rf "$ICONS/$set" && mv "$ICONS/$set.new" "$ICONS/$set" || bad=1
        if command -v gtk-update-icon-cache > /dev/null; then gtk-update-icon-cache -q -f -i "$ICONS/$set" || true; fi
    else
        bad=1
    fi
    rm -rf "$made"
done
exit $bad
