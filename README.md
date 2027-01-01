# gsh_desktop

> **In development.** Expect changes to the programs, options and variables.

A Linux desktop environment scripted with gsh, for X11. The login screen offers two desktops: **gsh desktop**, made
only of these programs (its own window manager, panel, menu, desktop icons, settings daemon, screensaver,
notifications, password box) and its own session manager, desksession, and **MATE**, MATE's own desktop as it
was, on mate-session, with none of them. Each starts only its own programs: the gsh desktop's name is `GSH`
(`XDG_CURRENT_DESKTOP`), and every startup entry says which desktops it is for (OnlyShowIn), so install.sh changes
nothing of MATE's. MATE's settings (theme, keys, mouse, screens) are shared by the two.

Needs [gsh](https://github.com/justlostintime/gsh) 1.8.5 (revision 24 or later) with the shmmem library,
Gambas 3.22 or later with gb.gtk3, gb.desktop, gb.desktop.x11 and gb.dbus, libxcb, xrandr (x11-xserver-utils), and
an X11 session (Wayland is refused). The compositor is picom (`sudo apt install picom mesa-utils`).

Three ways to install:

- **A Debian package, for every user of the computer:** `sudo apt install gsh-desktop`, from gsh's
  [PPA](https://github.com/justlostintime/ppa), with everything it needs: gsh from the same PPA and Gambas 3.22 from
  the openSUSE build service (`home:gambas:master`; Ubuntu's own 3.19 is too old), so add those two package sources
  first (see the [wiki](https://github.com/justlostintime/gsh_desktop/wiki/Installation)). The same package is
  attached to each [release](https://github.com/justlostintime/gsh_desktop/releases); `./build-deb.sh` builds it from
  the source (`gsh-desktop_<version>_all.deb`, the version is in the file `VERSION`, now 0.1.8.40). Tested on a fresh
  Linux Mint 22.3 MATE, on Linux Mint 27, Ubuntu 26.04 and Debian 13.
- **A Fedora package, for every user of the computer:** `sudo dnf install gsh-desktop`, from the same PPA's Fedora
  repository, with Gambas from the openSUSE build service here too (the two sources are in the
  [wiki](https://github.com/justlostintime/gsh_desktop/wiki/Installation)). Tested on Fedora 44.
- **For yourself only:** `./install.sh` (into `~/.local`), `./install.sh --uninstall` removes it. It first checks that
  what the desktop needs (the file `DEPENDS`: gsh, Gambas 3.22 or later...) is installed, and offers to install what
  is missing with `sudo apt install`; without gsh's PPA and the openSUSE Gambas source it names them and stops. The login screen's
  choice needs root: install.sh prints the two `sudo` commands (the session file, and the gsh logo as its icon on
  Linux Mint's login screen).

Then log out and choose "gsh desktop". Use one way, not both: a copy in `~/.local/bin` comes first in your PATH.

> ⚠️ **The first login takes longer: please be patient.** Gambas compiles the desktop's shared library and every
> part once, about half a minute (40 s in a 2-processor VM; longer on a slow computer). The gsh logo shows within a
> moment of the login, then the start-up screen: a note that this is the first start, and an icon for each part that
> lights up as the part comes to life. Nothing has crashed: leave it alone until the panel appears. Later logins take a few seconds; after an
> upgrade the changed parts compile again.

Documentation: the [wiki](https://github.com/justlostintime/gsh_desktop/wiki).

## Parts

- `bin/deskd` - the desktop daemon. It watches the X11 desktop (windows, the active window, workspaces and the
  light/dark theme), publishes the state as variables in the desktop's segment and runs handler scripts in
  `~/.gshdesktop/handlers/` when something happens. `deskd [-v] [segment]` runs it, `deskd -q [segment]` stops it,
  `deskd -p [segment]` prints what it publishes. It refuses a Wayland session. It also keeps the desktop running:
  when desksettings, deskpolkit, desknotify, deskicons, deskpanel, deskmenu, desklaunch, deskscreen or desktoys ends without being stopped (its pid file is still there, its
  process gone: a crash or a kill), deskd starts it again with the session's environment, at most three times in a
  minute, then gives up with a notification until the program is started again (`Keep/Programs` in
  `config/desktop.conf` lists them). Each restart is in `deskd.log`, with what the program printed as it died. The
  panel does the same for deskd. And it takes the power keys (mate-power-manager's job in MATE): the
  power button opens a box asking what to do (Shut Down, Restart, Suspend, Log Out, Cancel; `deskmenu --power`),
  the suspend and hibernate keys do `Power/SuspendKey` / `Power/HibernateKey` (suspend, hibernate, ask, nothing; at
  first what MATE did); the lid stays logind's. deskscreen locks the screen before any sleep.
- `bin/desksettings` - the settings daemon, in place of mate-settings-daemon (which runs only in the MATE session).
  Not done, none in use here: the accessibility
  keys (sticky, slow, bounce, mouse, toggle keys), typing break, the smartcard removal action, the event sound
  refresh, the magnifier, screen reader and on-screen keyboard keys. Its plugins are gsh
  scripts (`share/desksettings/`, installed to `~/.local/share/gsh-desktop/desksettings/`; your own or your copy in
  `~/.gshdesktop/plugins/` comes first) that gb.scripter compiles and loads into desksettings' process; each has
  `Start(Host)` and `Stop()`, and `Host` gives it the log (`~/.gshdesktop/desksettings.log`), its settings and
  notifications. `Plugins/Active` in `config/desksettings.conf` lists them. A plugin that ends the process as it
  starts is left out the next time. `desksettings -l` lists them, `-r` starts it again (every plugin compiled afresh),
  `-q` stops it, `--run <plugin> <method>` calls a plugin's method without starting it. The first plugin,
  `xsettings`, is the XSETTINGS manager: the theme, icons, fonts, font smoothing, DPI and cursor every GTK program
  reads, from MATE's own settings (the same values mate-settings-daemon published), following their changes, and
  the Xft and Xcursor X resources; it waits while another manager holds the selection. `desksettings --run xsettings Dump` shows what the running manager publishes. The `display` plugin keeps the
  screen layout: whatever sets a layout (gsh Settings' Displays page, arandr, xrandr) while the same screens stay connected, it is
  saved for them (`~/.gshdesktop/config/display/`, one xrandr script for each set of screens, known by connector
  and EDID), and set again at login (the screens asked themselves, so it is set before the desktop draws) and when
  screens are plugged in or out; while MATE's xrandr plugin is on it only saves. `desksettings --run display Current` and `Saved` show the layout now and the saved ones. The `keyboard`
  plugin sets what MATE's Keyboard preferences hold, from the same settings: key repeat, click, bell, the XKB layouts,
  model and options (none set: the system's, `/etc/default/keyboard`), following their changes and set again when a
  keyboard is plugged in or out; Num Lock is saved when its key changes it and set again at the next login.
  `desksettings --run keyboard Current` and `Preview` compare the server's state with what it would set. The
  `mouse` plugin sets MATE's mouse and touchpad settings on each device's libinput properties (`xinput`): left-handed,
  speed, acceleration profile, middle button emulation; for touchpads also on or off, tapping, natural scrolling,
  scroll method, disable while typing (untested: no touchpad here); following their changes and set again when a
  device is plugged in; `--run mouse Current` and `Preview` compare. The `shortcuts` plugin runs your own keyboard
  shortcuts, the custom ones made in MATE's Keyboard Shortcuts window (dconf `/org/mate/desktop/keybindings/`): each
  key grabbed on the whole screen, its command run in your home folder, changes taking effect at once;
  `--run shortcuts List` shows them. The `media-keys` plugin does the keyboard's special keys, from MATE's media-keys
  settings: volume up, down and mute (`pactl`, a notification with the level), microphone mute, play, pause, stop,
  next and previous to the music or video player (MPRIS: the one playing, else the one used last), the calculator,
  mail, web, home, search and media keys starting your default programs, Ctrl+Alt+L to lock, Ctrl+Alt+Delete for the
  Power box, eject, the touchpad key, the radio keys (airplane mode, Wi-Fi, Bluetooth, mobile broadband, by
  rfkill); `--run media-keys List`, `Players`, `Press <key>`. The `xrdb` plugin gives old
  X programs (xterm, xcalc, Motif, Athena, Tk, Emacs) a theme's colours through the X resources: MATE's templates
  (`/etc/xrdb/*.ad`), then your `~/.config/mate/xrdb/*.ad`, `~/.Xresources` and `~/.Xdefaults`, merged with xrdb;
  the colours follow the desktop's colour mode (dark, light, your GTK theme) or the theme named in `xrdb/Theme` of
  `config/desksettings.conf`, and are merged again when either or a file changes; `--run xrdb Colours`, `Preview`.
  The `clipboard` plugin is the clipboard manager: what you copied stays when the program closes (a program that
  closes asks it to save every format, large ones included; the text of each copy is kept too, for programs that
  close without asking, but not a password manager's secret); `--run clipboard Status`. The `housekeeping` plugin
  warns when a disk is nearly full (MATE's settings: under 5 % and under 2 GB free; each disk read by its own `df`,
  so a hung network share holds up nothing else; buttons Examine, Empty Trash, Ignore) and trims
  `~/.cache/thumbnails` hourly (older than 180 days, then over 512 MB); `--run housekeeping Disks`, `Thumbnails`.
  The `automount` plugin mounts drives when they are plugged in (USB sticks, SD cards, external disks: every
  partition that can be mounted, not those udisks2 marks to be ignored) through udisks2, each announced for 30 s
  with Open and Eject (Eject unmounts every partition of the drive, then powers it off); the drives already plugged
  in at login are mounted without a notification. A drive that cannot be mounted is announced with the reason, for
  two minutes or until OK is clicked. One
  that the system wants the user asked about first (ext4 and xfs on Linux Mint 27) is announced with a Mount
  button. Each may also be opened in the default file manager. Its own settings, set in the gsh Settings window: `automount/Mount`, `Open`, `AtLogin`, `AtLoginOpen`;
  `--run automount Drives` lists what it would mount.
  Started 1 s after login.
- `bin/deskcolors` - the colours of a GTK theme as GTK draws them (`GTK_THEME=Adwaita:dark deskcolors`), one
  `NAME #rrggbb` line each, with the names of the X resources templates; the xrdb plugin uses it.
- `bin/deskprefs` - the gsh Settings window: a list of pages, each change taking effect at once, the gsh logo faint
  over the whole window. Opened by Settings at the bottom of the menu, gsh Settings under Preferences, or
  `deskprefs --page NAME` (also turns an open window to that page); `deskprefs --check NAME...` compiles pages and
  prints their errors. Each page is a script of its own (`share/deskprefs/<name>-page`, installed in
  `~/.local/share/gsh-desktop/deskprefs`; a page in `~/.gshdesktop/prefs` comes first), compiled with gb.scripter
  when first shown; a page that fails says why on itself (and in `deskprefs.log`) and the others work. The pages:
  - Drives: mount drives when plugged in (and open them in the default file manager), mount those plugged in at
    login (and open them): the automount plugin's settings.
  - Appearance: the colour mode, the programs' theme, window frames, icons, pointer and its size, the fonts and
    their smoothing, hinting and DPI, the desktop background: for all screens or one (a picture of its own), the
    picture (None: a colour, a picture, Choose a picture...), how it is placed (a first picture stretched), the
    background colour when there is no picture. Colours are chosen in a pop-up with a light frame.
  - Windows: the number of workspaces, the title bar's double click, the key for moving windows with the mouse.
  - Mouse and Touchpad: left-handed, speed, acceleration, middle click, double click, drag threshold; the touchpad
    section only when there is one.
  - Keyboard: repeat (delay, rate, a box to try it), click, bell, Num Lock at login, the layouts (add, remove,
    order), the key that switches them, the model.
  - Shortcuts: the window manager's keys (only the actions deskwm does), the media keys, and your own shortcuts
    (name, command, keys; add, change, remove). Click one and press the new keys: Escape keeps the old ones,
    Backspace turns it off, keys another shortcut had are taken from it.
  - Sound: the output and input device, volume, mute, a test sound, event sounds and their theme.
  - Default Programs: web, mail, folders, text, pictures, music, videos, PDF, terminal.
  - Startup Programs: a tick box for each startup entry the gsh desktop would start (unticked: in
    desksession's `Session/Skip`); a click on a name opens its menu: Allow/Disable, Edit (name, command, comment,
    start delay, phase, restart, wait for it, start condition, installed program, only in / not in desktops, with
    help on each field; saved as your copy in `~/.config/autostart`), Undo My Changes, Remove (your own entry is
    deleted, a system one is marked hidden). Entries for other desktops or with their program missing are shown
    greyed at the end, still editable. Show hidden entries lists the removed and turned off ones too; a click on one
    offers Restore. Add a Program... opens the same window: Select... picks an installed program
    (filter, icons) or any file (Browse Files..., from /usr/bin).
  - Panel: its screen, side, size, background, the clock's format (with seconds if wanted).
  - Menu: its height, width, the programs' width, icon size, the hover delay; which session buttons show.
  - Desktop Icons: the icon size, what dropping files does.
  - Desktop Toys: install or remove each toy, and its settings in a window of its own.
  - Notifications: the corner, how long a message stays, a test message.
  - Screensaver: what it shows (nothing, black, the clock, a slideshow of a folder), after how long, the displays
    off, not over full screen windows, the lock on idle and before sleep, Preview, Lock Now.
  - Power: what the suspend and hibernate keys do (the power button always asks).
  - Displays: the screens to scale, dragged into place (they snap to each other's edges); for the screen picked: on
    or off, resolution, refresh rate, rotation, mirror, primary, exact position. Apply sets the layout with xrandr
    and asks to keep it: with no answer in 15 s the layout before comes back. Identify shows each screen's name on
    it. desksettings' display plugin remembers what it sets. (Formerly the program deskdisplay.)
  - System: the desktop's log level (off, problems only, everything), the size at which a log is archived and how
    long archives are kept, the low disk space warning, the thumbnail cache.
  - Troubleshooting: the desktop's parts (running or not, for how long, their memory, installed or your own copy in
    `~/.local/bin`; Restart or Start), the logs and the archived ones (the newest lines, a filter, Copy, Clear), the
    versions, the files (each one's version stamp, whether it was edited or changed since it was installed, your own
    copies; Check against the package compares every installed file with the signed package fetched again), and Save
    a report: all of it in one text file on the desktop, for a bug report.

  Version stamps: `build-deb.sh` and `install.sh` copy each program, page and plugin through `stamp.sh`, which adds
  one comment line, `' gsh-desktop-stamp: deskwm 2026-12-15 1d78185 sha256:...`: the date and commit of the file's
  last change in git and a checksum of the rest. No release number: a file that did not change is the same in every
  release.

  File headers follow Gambas's help comments: the first comment line is the summary, `'' name: what it is.` (one
  sentence: gsh_assets shows it), then `'''` lines explain it in full, usage and settings included; the copyright
  and licence lines stay plain `'` comments. A new program, page or plugin starts the same way.

  Pages write MATE's own settings (gsettings) or the desktop's config files at each change; the program concerned
  reads them again at once: deskpanel, deskicons and deskscreen on SIGUSR2 (the panel restarts only when its place,
  size or background changed), deskd, desknotify and desksettings when the file's date changed, deskmenu each time
  it opens.
- `bin/deskwin` - window actions, straight through X11 (deskd does not have to run):
  `list`, `activate`, `close`, `minimize|maximize|fullscreen|sticky|shade <window> [on|off|toggle]`,
  `move <window> x y [w h]`, `resize <window> w h`, `send <window> <workspace>`, `workspace [n]`,
  `workspaces [n]`, `showdesktop [on|off|toggle]`. `<window>` is `active`, an id (`0x03e00007`) or a piece of the
  title; a piece that matches several windows is an error listing them. Exit code 1 for an error, 2 for a wrong
  command line.
- `bin/desklist` - the window list: the windows deskd publishes, by workspace, the active one highlighted. A click
  brings a window to the front; a right click offers minimize/restore, maximize, move to another workspace, close,
  and the colour mode. It waits for deskd when deskd is not running. It does not start at login (the panel has
  the same actions); the panel's window list button opens it.
  `desklist -m dark|light|system` sets the colour mode from the command line.
- The colour mode, `deskmode` in the desktop's segment, saved in its image by deskd: `dark` (the default, whatever
  the MATE theme is), `light`, or `system` (the desktop theme as it is). desklist runs with
  `GTK_THEME=Adwaita:dark` or `Adwaita`, so its menus and scroll bars follow too; when the mode changes it starts
  again in the same process with the new colours (GTK reads `GTK_THEME` only when it starts).
  In system mode another theme starts the programs again in the same way; in dark and light mode they do not use the
  theme. Another icon theme (Settings, Appearance) is taken over in every mode, without a start: deskd publishes its
  name (`deskicontheme`), the panel, desktop icons, menu, launcher and notifications read their icons again.
- `bin/desklaunch` - the launcher: type part of a program's name, Enter starts it; a line that is no program runs
  as a command. Up/Down choose, Escape closes, a right click pins a program to the top or adds it to the desktop. With nothing typed it shows
  the pinned programs, then the most used, then all. It searches the applications MATE's menu shows, with icons from
  your icon theme, and starts them with `gio launch`, in the environment it was started with, not its colours.
  It stays in the background: `desklaunch --hidden` starts it at login, `desklaunch` shows it (the shortcut),
  `desklaunch -q` stops it. `desklaunch --pin <id>` / `--unpin <id>` pins or unpins a program (the running launcher
  is asked, through a request file and SIGUSR2). Drag the bar at its top to move it; it opens there next time (back in the middle of
  the active screen when that place is off every screen). Its own settings, the place, the pinned programs and
  the use counts, are in `~/.gshdesktop/config/desklaunch.conf` (gb.settings), so they last without deskd.
- `bin/desksoftware` - Desktop Software, opened from the applications menu, just above Settings: the optional apps (the
  packages whose name starts with `gsh-app-`, and nothing else), each with its description and Install, Update, Open or
  Remove. **Check for New** asks the package sources. The list needs no password; changing something does (the password
  box, deskpolkit). It uses apt, so an app comes with all it needs. Remove also puts the app's icons on your
  desktop in the trash: every `.desktop` file there that starts one of its commands. `desksoftware -q` closes it. The menu's row says how many
  apps have a newer version: Desktop Software (1 update).
- `bin/deskmenu` - the applications menu, opened by the panel's gsh logo: a dark window with a search box (a
  regular expression over names, descriptions, keywords and commands), MATE's categories (All Programs first) and
  the session buttons (lock, switch user, log out, suspend, restart, shut down, asked first where they end the
  session); the category under the pointer opens its programs in a window beside it. A click starts a program, a
  right click offers Start, Add to Desktop, Pin to Panel (or Unpin; the launcher keeps the pins) and Edit Menu
  Entry (MATE's launcher editor; a system entry is copied to `~/.local/share/applications` first). Its own windows, not a Gambas Menu, which cannot tell a right click
  from a left one. It waits in the background (`deskmenu --hidden`, at login); the panel writes the logo's place to
  `$XDG_RUNTIME_DIR/deskmenu-<segment>.request` and sends SIGUSR1. `deskmenu` opens it at the pointer,
  `deskmenu -q` stops it. Settings, a row above the session buttons, opens the gsh Settings window. A right click on
  the panel's logo (or on the session buttons, or `deskmenu --settings`) opens its Menu page: the menu's height (at
  least) and width, the programs window's width, the icon size, how long the pointer rests on a category before it
  opens, which session buttons show; in `config/deskmenu.conf` (`Menu/...`, `Session/...`), shown at the next open.
- `bin/deskscreen` - the screensaver: after the idle time (MATE's session idle delay until set) it shows, on every
  screen above everything, nothing, a black screen, a dim clock that moves, or a slideshow of a folder of pictures; a
  key or the mouse ends it. Locking (on idle if set, `deskscreen --lock`, the menu's Lock, and before every sleep,
  whatever starts it: it holds the sleep with a logind delay lock until the lock is up) is the login screen's
  (LightDM's lock, `dm-tool lock`): the login screen comes up on a console of its own, so nothing of the session (the
  compositor, a window that opens) can show over it. Without LightDM it is xsecurelock's (`sudo apt install
  xsecurelock`), started apart from deskscreen, so the screen stays locked even if deskscreen ends; the desktop's
  compositor rests meanwhile (`bin/deskcompositor`), it could draw over xsecurelock. It serves `org.freedesktop.ScreenSaver` and `org.mate.ScreenSaver` on D-Bus (Lock, Inhibit,
  GetActive...) in place of mate-screensaver (which runs only in the MATE session); it waits while a program inhibits idle or a window is full
  screen. `deskscreen --settings` (the panel's right click, or Screensaver under Preferences in the menu) opens the
  gsh Settings window's Screensaver page. `config/deskscreen.conf`.
- `bin/deskpanel` - the panel: a dark bar along the bottom of a screen (or another side) with the gsh logo (`share/icons/gsh-desktop.svg`,
  installed as the icon `gsh-desktop`) that opens the applications menu (deskmenu), the launcher button, a show desktop button, a window list button (opens desklist), the pinned programs,
  a button for each window on the current workspace (click: to the front, or minimize when in front; right click:
  minimize/restore, maximize, move to another workspace, close), the workspaces, a network button (NetworkManager through `nmcli`: the icon shows wired, Wi-Fi signal, limited or
  offline; a click opens every device by kind, wired, Wi-Fi with its switch and networks, mobile broadband, Bluetooth,
  VPN, other programs' devices shown only, with Connect/Disconnect, a password box for a new Wi-Fi network (and for a
  saved one whose password changed), Airplane mode (every radio off), the Networking switch and Reset Network,
  Network Settings; a notification when
  a connection comes up or goes down; while NetworkManager says the internet is not there, it is asked to look again
  every 30 s and the panel looks itself too (curl, not tied to one device), its answer winning, so two ports on one
  network no longer show "no internet" while it works: it replaces nm-applet, which runs only in the MATE session), a sound button (the default output's volume: a click opens a slider with mute
  and the outputs to choose from, the wheel louder or softer, a middle click mutes, Sound Settings opens the gsh
  Settings window's Sound page; the level is kept and set again after a login or a lock, where the login screen's own
  sound service had set 40 %; `pactl`, PipeWire or PulseAudio), the system tray (the XApp status icons from D-Bus, the KDE and Ayatana icons of Qt, KDE, Electron and Gambas programs, for which the panel is the watcher itself and makes the menus, and the
  old X11 tray, taken over from any other tray; it never waits for an icon's program: one that hangs cannot stop the panel) and a clock. At login it puts the pointer in the middle of its screen, the primary one (3 s after it starts, checked a second later and done again if something moved it, one line in `deskpanel.log` saying where it went). When the screens change (a layout set after it started, a screen plugged in, cables swapped) it looks again once they have held for 10 seconds: other places or sizes, or its own screen now another one, and it places itself again (a Problem line in `deskpanel.log`); the same screens in another order (as after a monitor woke up) only have which one is which read again. A sleeping monitor that drops off and comes back every few seconds no longer moves it. A dock window: on every workspace, above the
  others, and maximized windows stay clear of it. `deskpanel -q` stops it. A right click on an empty part: its
  screen, position (top, bottom, left, right: only sides at the desktop's edge), size, background (colour mode,
  system theme or a colour), the desktop's colour mode (dark, light, system), the screensaver's settings and
  Displays (the gsh Settings window's pages). Settings in `config/deskpanel.conf`: `Panel/Screen` (a connector such as `HDMI-A-1`, made the system's primary screen; default the primary one), `Panel/Position`
  ("bottom"), `Panel/Height` (32), `Panel/Background` (-1), `Clock/Format` ("ddd d mmm  hh:nn").
- `bin/desknotify` - the notification pop-ups: it owns the session D-Bus name `org.freedesktop.Notifications`
  (spec 1.2: actions, body markup, replacing and closing, the NotificationClosed and ActionInvoked signals), so
  notify-send, libnotify and every program's notifications show as pop-ups in the top right corner of the primary
  screen, in the desktop's colour mode, newest nearest the corner, at most 6. A click runs the notification's
  default action and closes it, a button runs its action, a right click only closes it. It closes after its time
  (the program's, else `Notify/Timeout`, 6000 ms); a critical one (red edge) stays until clicked; the pointer over
  it holds it. It never takes the keyboard focus. A flood (more than 5 from one program with the same title
  within 10 s) shares one pop-up with their count and the latest text, changed at every 100th and 1 s after they stop.
  Its startup entry starts it 1 s into the login, before any
  notification, so it holds the name (deskd's keeper starts it again if it crashes); `desknotify -q` stops it. While the
  session runs D-Bus starts desknotify, never MATE's daemon, when a notification comes and nothing shows them
  (desksession sees to it, in `$XDG_RUNTIME_DIR/dbus-1/services`), and desknotify stops MATE's if it runs. When
  another daemon has the name it says which and ends. Settings in
  `config/desknotify.conf`: `Notify/Timeout` (6000), `Notify/Corner` (`top-right`, `top-left`, `bottom-right`,
  `bottom-left`).
- `bin/deskpolkit` - the password box (a polkit authentication agent), in place of MATE's: when a program needs the
  administrator (updates, Synaptic, `pkexec`, a printer, a disk), polkit asks it to check who is at the keyboard. A
  dark box, as tall as what it shows, on the screen the pointer is on: polkit's message, the program and the action,
  who may answer (a choice when there are several administrators), the password. It never checks the password
  itself: polkit's own helper (`polkit-agent-helper-1`) gets the request's cookie and the password, through polkit's
  socket where it has one (polkit 127, Linux Mint 27), else through a pipe; it asks PAM and tells polkit. The
  password is never logged or kept. A wrong one asks again; a helper that cannot work says why, once; Cancel,
  Escape or closing refuses; a request polkit withdraws (the program asking ended) closes the box; several requests
  are shown one after the other; when polkit restarts it registers again. Its connection to the system bus is
  libdbus-1 by Extern: polkit waits while the box is open, and gb.dbus can answer a call only inside its handler
  (and serves objects on the system bus only after taking a name, which users may not). `deskpolkit -q` stops it;
  `deskpolkit --process PID` is the agent of that one process only, for tests. When another agent has the session
  it says so and ends. Log: `~/.gshdesktop/deskpolkit.log` (each request's action and program, how it ended).
- `bin/desktoys` - the desktop toys: small things that live on the desktop, just above its icons and below every
  window, on every workspace, Show Desktop too. The Desktop Toys page of gsh Settings installs and removes them; each has
  its settings in a small window of its own (Settings there, or in its
  menu); drag one to move it, a right click has Settings and Remove. With none installed desktoys does not run.
  - `clock` - hands or digits, seconds, date, 12 or 24 hours, dark or light, its plate as see-through as you like.
  - `shrimp` - the logo's shrimp swims along the bottom or all over the desktop, blows bubbles and shoots away backwards
    from the pointer; after three flights it is tired for five seconds and can be caught (its menu, dragging). It can make bubble noises too (off at first).
    A slider sets its speed: the slower, the less work for the processor.
    When its screen goes off it swims on another, and goes home once that screen is back (not with Swim across all
    screens). It rests while nobody can see it: the screens off or locked, or windows over its whole screen.
  - `system-monitor` - round dials to go with the clock: processor, memory, network and disks, each of which can be
    left out; the numbers come from `/proc`, nothing is written to a disk.
  - `temperatures-and-drives` - round dials of how hot the processor and the graphics card are, and one for each drive:
    how full it is, how much is free and, if it tells, how hot; orange, then red, when it is too much. Drives can be
    left out by name; Celsius or Fahrenheit.
  - `network-info` - a round dial for each network connection: name, address, router, speed, data in and out (since
    the computer started, or now); with Wi-Fi the ring is the signal. NetworkManager is asked, nothing is sent out.
  - `shared-memory` - a round dial of how full the memories are that programs share: the desktop's (shmmem), the toys'
    and any other namespace, and gsh's (sharedmem) while a gsh session runs. A click opens a window with a tab for
    each, which come and go with them: its variables with type and value, kept up to date, and a search. It only
    shows them. `shared-memory-reader`, a program beside it, watches them and is told
    of every change: it is not counted as a user and keeps no memory alive. The button
    Blocks shows every block of a shmmem memory with its tag and the variable it belongs to, also lists and arrays
    that no variable has. The switch Watching closes them all. It needs gsh 1.8.5-35
    or later.
  - `calendar` - the month, today marked, just its text or on a round plate whose ring is how far the month has
    come; arrows show other months, a click on the month's name (or a minute without a click) this one again; the
    week begins as in your language, or on the day you choose.
  - `music-player` - finds and plays your music: the magnifying glass opens a search for songs, artists and albums;
    click one to play it, or Shuffle. It looks in your Music folder or in as many folders as you choose; the list of
    songs is kept (`~/.cache/gsh-desktop/music-index`), so only new songs are read. A round dial shows the song,
    artist, time and cover, with buttons for previous, play or pause, and next; a click on the ring goes to that part.
    The keyboard's media keys work. The covers are those in the songs or beside them; nothing is fetched. It shows and steers other players too (MPRIS); only one plays at a time.
  - `weather` - the weather of a town you type in its settings: sky, temperature, the day's lowest and highest; a click
    shows the next four days. Weather data by [Open-Meteo.com](https://open-meteo.com/) (CC BY 4.0, free, no account).
    Nothing is sent before you set a town; then the service learns your computer's address and the town.
  - `sticky-notes` - a pad on the desktop: a click on it gives a new note. Click a note to write on it, drag it, change
    its size by its corner. `# ` makes a line a title, `## ` a smaller one, `**words**` bold. A right click has its
    colour, Print, Email, Help and Delete Note (to the Trash). Each note is a text file in `~/.gshdesktop/notes`.
  - `gambas-farm` - programs from the [Gambas software farm](https://gambasfarm.org): the dial shows the newest one and
    how many of yours have a newer version (asked every 6 hours). A click opens a window to search (names, descriptions,
    makers and their user names) or go through them by kind, My Programs for those you published, read about them, install (the source is checked and compiled here, in your own folders, those the Gambas
    editor uses too), run, update and remove them, or only download the source. An account is only needed to vote (and finds your own programs); its
    password is kept in the desktop's keyring. Anybody can publish there: install what you trust.

  A toy is a gsh script, `share/desktoys/<name>-toy` (installed to `gsh-desktop/desktoys`; your own go in
  `~/.gshdesktop/toys/`), compiled and loaded by gb.scripter; its header lists its settings (`' toy-option:` lines),
  so the Settings page shows them without running it. How to write one is in desktoys' header; `desktoys --check NAME`
  compiles one, `-l` lists them, `-r` starts it again. Each toy is a process of its own, so none can stop
  another: desktoys starts them and watches a number each counts up once a second in the toys' own shared
  memory, the segment `<segment>toys` (`desktoycount_<toy>`; `desktoyplace_<toy>` is where it is; `deskmode`, the colour
  mode, desktoys copies from the desktop's). A toy never opens the desktop's segment, desktoys has the toys' as a
  namespace of it, so a broken toy can only trouble the toys. One that crashes, or whose number stands still for 10
  seconds, is started again, and left out after 4 times in 2 minutes; a toy with an error is taken off the desktop; their settings are in `config/desktoys.conf`, problems in `desktoys.log`. The see-through parts need the
  compositor (picom).
- `bin/deskicons` - the desktop: one window under all others across every screen, with the background (MATE's
  background settings: colour, picture and how it is placed; or the gsh logo, 3 inches wide (measured from the
  monitor's own size) in the middle of each screen on the background colour: `Picture/Default="gsh"`, which
  deskicons writes at a user's first login (when `config/deskicons.conf` does not exist yet), so a new user sees the
  logo; any screen can have a picture of its own, by its
  connector: `Picture/<connector>` (a file, `gsh`: the logo, or `none`: the colour) and `Placed/<connector>` (default stretched) in
  `config/deskicons.conf`, set on gsh Settings' Appearance page) and an icon for each file of your Desktop folder,
  plus Computer, Home, Network and Trash. It replaces caja's desktop (turned off in MATE's settings,
  `show-desktop-icons`). Icons sit on a grid and never under a panel: the space docks reserve is kept free, and an icon that
  ends up there (a panel moved, a screen gone) moves to the nearest free place. A click selects (Ctrl adds), a
  drag on empty space selects a rectangle, a double click or Enter opens, a drag moves the icons (onto Trash: to
  the trash; onto a folder: into it; onto another program's window: the files are dropped there, and that program
  copies, moves or links them); Delete, F2 (rename) and Ctrl+A work. Files dropped from other programs (caja...)
  are moved or copied there, as the right click menu's Drop Files Action says (`Drop/Action`, move by default),
  or by the keys held: Ctrl copies, Shift moves, Ctrl+Shift links; onto Trash or a folder the same way. A file dropped where one of that name is already: a box
  offers Keep Both (the new one as `name (2)`), Replace (the old one goes to the trash) or Skip. Right click on an icon: open, edit launcher (MATE's launcher editor, in the colour mode), rename,
  move to trash, empty trash; on empty space: new folder, new document, new launcher, the Desktop folder, a terminal there,
  arrange by name, icon size (small, normal, large, extra large; Ctrl+wheel on the desktop too), Change the
  Background and Displays (the gsh Settings window's Appearance and Displays pages). Places, size and the drop action in `config/deskicons.conf`; the first time it takes caja's.
  `deskicons -q` stops it.
- `bin/deskwm` - the window manager, in place of marco: pure Xlib, Xft and Xrandr. It frames each window (title bar
  with minimize, maximize and close, borders to size it by), moves and sizes them (the title bar or the borders;
  Alt+drag anywhere moves, Alt+right drag sizes), focuses on click, keeps dialogs above their windows, the panel on top
  and the desktop window at the bottom; minimize, maximize, fullscreen, workspaces, any number of screens (followed as
  they are plugged in or out), and the standard hints (EWMH, ICCCM) the panel and programs use. A window dragged to
  the top edge of a screen is maximized there, to the left or right edge it takes that half; an outline shows where
  it goes while it is dragged, and dragging it away gives it its own size back. A panel on that edge counts as the
  edge: the outline shows as soon as the pointer reaches it. A dragged window may go under a panel but never out of
  reach: its title bar stays below a top panel and above a bottom one, and at least 64 pixels of it stay out from
  under a left or right panel. Keys are marco's own settings
  (`org.mate.Marco`), followed as they change: Alt+Tab with icons, Alt+Space or a right click on the title bar for
  the window menu (only what applies), Alt+F7/Alt+F8 move and size by the arrows, Alt+F4, and the rest of marco's
  list; Alt+F1 opens deskmenu, Alt+F2 desklaunch. Not done: shading, renaming a workspace. Started by the session
  manager (desksession, or mate-session) as the session's window manager, it registers with it (so the session does
  not wait for it) and lets logging out go on. A window that becomes a dock after it was shown (the panel sets its
  type and strip just after) is taken again as one. A new window goes where it asked to be (a dialog too), else over
  the window it belongs to (a dialog), else in the middle of the screen with the pointer. A minimized window, or one on
  another workspace, is unmapped as ICCCM says, and on a restore it is shown before it is told it is no longer
  minimized, as marco does (Qt programs follow their state from that). `deskwm --replace` takes over from the window manager running (marco or another deskwm: the old one gives
  every window back and ends), `deskwm -q` stops it. The title bar's look is the window theme's (marco's theme setting, the Appearance page's
  Window frames), followed as it changes: its colours (the GTK theme's `wm_bg`, `wm_title`...), the button pictures
  its metacity frame styles draw (active and inactive, normal and maximized, under the pointer and pressed; else its
  xfwm4 pictures), the title centred when the theme centres it, its line along the top. What a theme lacks follows
  the colour mode, with buttons drawn as lines. Log: `~/.gshdesktop/deskwm.log`
  (every key used, every window taken and let go, errors with the event that caused them).
- `bin/deskgo` - the login screen's command for "gsh desktop" (a shell script): it starts desksplash, then becomes
  desksession. It also corrects the name of the session where the login screen calls an X11 session wayland (Fedora).
- `share/desksplash` - the first picture at login (the gsh logo, "Starting the gsh desktop"), within a moment: gsh
  needs some seconds to compile its own parts the first time, before any gsh script runs. A small Gambas program in
  plain Xlib and Xft, compiled at install time for the Gambas installed there (the package's postinst into
  `/usr/share/gsh-desktop/desksplash.gambas`, install.sh into `~/.local/share/gsh-desktop`; both need
  gambas3-dev-tools) and run by gbr3. It makes the X name `_NET_SUPPORTED` and keeps its connection, so the GTK
  programs after it can start on the fresh X server. Before it shows anything it sets the screen layout the display
  plugin saved for the screens connected (while the screen is still black), so the start-up screen does not change
  size in front of the user. deskstart ends it once its own screen is up; it also ends by
  itself when the panel is up, after 5 minutes, or on a click.
- `bin/desksession` - the gsh desktop's session manager, in place of mate-session (the login screen's "gsh desktop").
  It starts deskstart first and the rest once deskstart says the shared library is ready (or ends, or after 5
  minutes; it waits longer while deskstart shows that the desktop cannot start). Before that it makes the X name `_NET_SUPPORTED` (on a fresh X server gb.gtk3 reads it before any window
  manager has made it, and GTK ends the program on the X error). Then it starts the session's programs in
  mate-session's phases: Initialization (the keyring...), WindowManager (it waits until the window manager has registered, at most 10 s), Panel, Desktop, Application. The programs are the
  startup entries for the desktop name `GSH` (`~/.config/autostart` first, then `/etc/xdg/autostart`; OnlyShowIn and
  NotShowIn, Hidden, TryExec, AutostartCondition), less those in `Session/Skip` (`config/desksession.conf`, default
  `nm-applet.desktop,picom.desktop`: nm-applet's entry is for every desktop but KDE and GNOME, and the panel's network
  button does its work; picom's own entry is for every desktop, and `gsh-compositor.desktop` starts picom with the
  desktop's options; the Startup Programs page of gsh Settings ticks them on and off), and the required components (`Session/Required`: the window manager entry below); each in the home folder, with its
  delay and `DESKTOP_AUTOSTART_ID`; one marked AutoRestart is started again when it ends (3 times a minute at most).
  On the session D-Bus it is `org.gnome.SessionManager`: programs register (the window manager, the polkit
  agent, accessibility), hold the logout back or the idle (Inhibit: mintupdate while it checks, a video player;
  deskscreen asks IsInhibited), set variables for later programs (Setenv), and ask
  for the end (Logout, RequestShutdown, RequestReboot; Logout 0, Shutdown and Reboot show deskmenu's Power box).
  At the end it asks the registered programs and tells them (QueryEndSession, EndSession), honours a refusal or a
  logout inhibitor (a notification names them and can end anyway), stops them, sends SIGTERM to every program it
  started, and ends: the login screen comes back (after a shutdown or restart logind is asked for it). Not done: the
  old X session protocol (XSMP), saving the session, the Presence interface, suspend inhibitors. The keyring's
  answer when started (`SSH_AUTH_SOCK=...`) is read and set for the programs after it, so the SSH agent is known
  also when the keyring still runs from the last login. Qt programs are told to take the GTK theme
  (`QT_QPA_PLATFORMTHEME=gtk3`: they do so by themselves only in desktops they know). Log:
  `~/.gshdesktop/desksession.log`.
- `bin/deskstart` - the start-up screen, started by desksession before any other part. It compiles the shared library
  the parts use (Gambas's JIT, once: about half a minute at a first login, a moment later on), so the parts do not
  all compile it at once, then tells desksession to go on. Over the primary screen (dark, the gsh logo): a spinner
  while the library compiles, with a note at a first start that it can take a few minutes, then a row of icons, one
  per part, grey until the part's pid file appears, then bright. It ends desksplash once it is shown, and follows a
  change of the screens' size (the saved layout is set at login). The desktop forms behind it: it names its window
  in the root's `_GSH_STARTSCREEN`, and deskwm keeps that window above every window it stacks (the desktop, the panel,
  new frames); it also puts itself on top again every 50 ms. It closes when all are up; a click hides it (the
  desktop still starts); after 10 minutes it gives up and a notification names the parts missing. Shown only when
  the start takes more than a second. When the shared library cannot be loaded, or every part ends with an error, the
  screen stays and says "The gsh desktop cannot start", with the reason, what to do, and the buttons Try Again (T;
  only for the library) and Back to the Login Screen (L); desksession waits as long. `deskstart --demo` shows the
  start-up screen without starting anything, `--demo-failed` the one that says it cannot start. Problems only:
  `~/.gshdesktop/deskstart.log`. The compile options cannot be lowered to save time: they are part of the cached
  file's name, so the parts would compile it again.
- `bin/gsh_assets` - the parts of the gsh desktop, from an icon in the panel's tray (the gsh logo with an orange
  dot). A click opens a list of the desktop's programs, gsh Settings' pages, desksettings' plugins and the desktop toys, each with its
  version (the date and commit of its stamp), the file in use (the installed one, or your copy) and what it is (its
  `''` summary line). A double click opens the file in an editor (Gambas
  colours, dark in the dark mode): **Save local copy** (Ctrl+S) saves your copy where it is found first, a program
  in `~/.local/bin` (before `/usr/bin` in the PATH), a page in `~/.gshdesktop/prefs`, a plugin in
  `~/.gshdesktop/plugins`, a toy in `~/.gshdesktop/toys`; the installed files are never changed (with install.sh the programs are in
  `~/.local/bin` themselves, so saving a program there replaces it). **Check** compiles the text as it is and lists
  the compiler's messages (a double click goes to the line). A right click on a part: Edit, Check (in its editor),
  Restart (a running program; for a toy on the desktop **Restart the toys**: all of them start again), Revert to distribution version (when you have your own copy), and Help (when the file has help
  comments: its `''` summary and `'''` text in a window). **Revert to distribution version** deletes your copy (asks first, and offers to save it elsewhere first, by default in `~/.gshdesktop/saved`).
  **Restart it** stops a running program and starts it again with the file now in use. Closing with changes asks:
  save and close, close without saving, or cancel. The icon's menu: show the list, start with the desktop or not,
  quit. `gsh_assets --show` opens the list, `gsh_assets -q` stops it.
- **Optional apps** are packages of their own, named `gsh-app-<name>`, in the same PPA. Each one follows these names:
  package `gsh-app-<name>`, command `gsh_<name>`, menu entry `gsh-<name>.desktop`, settings
  `~/.gshdesktop/config/gsh_<name>.conf`. The desktop's package recommends some of them: apt installs those with it, and
  they can be removed without removing the desktop.
  - `gsh-app-playground` - Gambas Playground: browse, change and run 108 small Gambas programs, most of them by Charlie
    Ogier (its source: github.com/justlostintime/gambas-playground-examples). When it is installed, the menu of a right
    click on the desktop has it, and deskicons puts its icon on the desktop once for each user; deleted, it stays away.
- `share/xsessions/gshdesktop.desktop` - the "gsh desktop" choice at the login screen (it starts desksession;
  its desktop name `GSH`),
  installed by root to `/usr/share/xsessions`; `share/icons/gsh-desktop.svg` is its icon there, installed to
  `/usr/share/slick-greeter/badges/gshdesktop.svg`.
- `share/applications/gsh-window-manager.desktop` - the window manager (deskwm), desksession's required component.
- `share/gsh-gnome-keyring-secrets.desktop`, `-ssh`, `-pkcs11`, `gsh-onboard.desktop`, `gsh-orca.desktop` - what the
  gsh desktop needs of the programs the system starts for other desktops only: the keyring (passwords, SSH keys,
  certificates), the on-screen keyboard and the screen reader (these two when turned on in the accessibility
  settings). Each is the gsh desktop's own startup entry (OnlyShowIn=GSH) running the same program as the system's.
- `share/gambas-icons.sh` - makes Gambas's eight icon sets (gambas, gambas-dark...) from `gb.form.stock` into
  `/usr/share/icons` when the package is installed; removing the package removes them. When the icon set of the
  settings is not installed (Debian, Ubuntu), desksession takes gambas-dark, or gambas in light mode, at login.
- `bin/deskcompositor` - runs the compositor (a shell script, started by `share/gsh-compositor.desktop`): picom, the
  maintained successor of compton (which MATE runs through Linux Mint's window manager launcher),
  `picom --backend glx --vsync`: windows and videos drawn without tearing. When OpenGL is drawn in software (a virtual
  machine, no graphics driver) it runs `picom --backend xrender`: picom on software OpenGL made the whole desktop slow
  and left windows unpainted. While xsecurelock locks the screen picom rests, and starts again after the unlocking.
  Without a config file it adds no shadows or fading, as MATE's compton; `~/.config/picom.conf` can.
  Started again if it crashes.
- `share/xdg-desktop-portal/gsh-portals.conf` - which portals answer for the desktop name `GSH` (file dialogs,
  settings, secrets): the same as MATE's. Installed to `~/.config/xdg-desktop-portal`.
- Every startup entry of ours below says `OnlyShowIn=GSH`: it starts in the gsh desktop only.
- `share/gsh-deskpolkit.desktop` - starts the password box at login, after 1 s.
- `share/gsh-deskicons.desktop` - starts the desktop at login, after 3 s.
- `share/gsh-deskpanel.desktop` - starts the panel at login, after 4 s.
- `share/gsh-desklaunch.desktop` - starts the launcher hidden at login, after 5 s.
- `share/gsh-desknotify.desktop` - starts the notification pop-ups at login, after 1 s.
- `share/gsh-assets.desktop` - starts gsh_assets' icon at login, after 6 s.
- `share/gsh-deskd.desktop` - the autostart entry: deskd starts at login, 2 s after the session, once the window
  manager runs.
- `install.sh` - copies `bin/*` to `~/.local/bin`, the autostart entries to `~/.config/autostart`, the session
  component to `~/.local/share/applications` and the
  portal settings to `~/.config/xdg-desktop-portal`. It changes nothing of MATE's: MATE's own programs (settings
  daemon, screensaver, power manager, volume and network icons, password box) say they are for MATE only, so they
  never start in the gsh desktop. `install.sh --uninstall` stops the programs and removes the files, and prints the
  `sudo rm` for the login screen's files. The installed programs are copies: install again after a change.
- `build-rpm.sh [version]` - builds the package for Fedora, `gsh-desktop-<version>-1.noarch.rpm` (needs `rpmbuild`:
  `sudo apt install rpm`). It runs `build-deb.sh` and takes the files and installation steps out of that package, so
  both hold the same; the packages it needs are in `DEPENDS-fedora`. It also sets `XorgEnable=true` in
  `/etc/gdm/custom.conf`: without it Fedora's login screen does not offer X11 desktops.
- `build-deb.sh [version]` - builds the Debian package `gsh-desktop_<version>_all.deb` (the version: the argument,
  else the file `VERSION`), into this folder, or into `../Distribution/gsh_desktop` when there is a folder
  `../Distribution` beside the project: the programs in `/usr/bin`, gsh Settings' pages and desksettings' plugins in
  `/usr/share/gsh-desktop`, the startup entries in `/etc/xdg/autostart` (each `OnlyShowIn=GSH`), the menu entries,
  the login screen's choice and its gsh logo, the icon and the portal settings. It depends on gsh (1.8.5-27 or later,
  its PPA), Gambas 3.22 or later and the components the desktop uses, the tools it runs (xrandr, xinput, dconf,
  gsettings, pactl, nmcli, udisksctl, glxinfo, picom, xsecurelock...) and MATE's settings schemas (the desktop keeps
  its settings in MATE's keys: mate-desktop-common, marco-common, mate-settings-daemon-common,
  mate-control-center-common), not MATE itself.

## Files

Everything the desktop keeps is in `~/.gshdesktop`:

- `<user>desk.image` - the saved desktop segment, such as the colour mode
- `config/` - the settings, one gb.settings file for each program:
  - `desktop.conf` - the desktop's: the colour mode. deskd loads it into the segment (`deskmode`) when it starts
    and saves each change a program makes there. `Log/Level`: how much every program logs (below).
  - `desklaunch.conf` - the launcher's: where it opens, pinned programs, use counts
  - `deskpanel.conf` - the panel's: screen, position, size, background, clock, session items
  - `deskicons.conf` - the desktop's: where each icon is
  - `desknotify.conf` - the notification pop-ups': time shown, corner
  Support scripts keep their settings here too, as `config/<script>.conf`: read with a default
  (`hConf["Group/Key", default]`), so a missing file or key just gives the default. What other programs may use is
  also put into the desktop segment: the settings file keeps it, the segment shares it (`deskmode`,
  `desklaunchpinned`, `desklaunchcounts`).
- `handlers/` - your event scripts, see deskd
- `deskd.log` - deskd's log: start, stop, failures and handler errors, with `-v` the events too. Started at
  login, all of deskd's output goes there. Over 1 MB it is moved to `deskd.log.1` when deskd starts.
  `deskd -l` prints its path.
- `deskwm.log`, `desksession.log`, `desksettings.log` (its plugins too), `deskpolkit.log`, `deskpanel.log`,
  `deskstart.log` (problems only) - the other programs' logs.

One switch for every log, `Log/Level` in `config/desktop.conf`, read again when the file changes (no restart):

```
[Log]
Level="errors"
```

- `off` - nothing is written; deskd's own output (and Gambas's messages when a program dies) goes nowhere.
- `errors` (the default) - only problems: errors, failures, crashes, the keeper's restarts.
- `all` - everything: each window taken, each key used, each program started, each screen change. For finding a
  problem; it writes a lot.

Logs are kept small by desksettings' housekeeping plugin, every hour: a log over `Log/MaxSize` MB (default 1) is
copied, compressed, into `~/.gshdesktop/logs-archive` (`deskwm-2026-12-15-130000.log.gz`) and emptied; archives
older than `Log/KeepDays` days (default 7) are deleted. 0 is no limit. Both are on the System page.

The pid files of the running programs are in `$XDG_RUNTIME_DIR`, which is emptied at logout.

## The desktop segment

- The desktop has its own shmmem segment, `<user>desk`, apart from gsh's sharedmem segment, and its own image,
  `~/.gshdesktop/<user>desk.image`. gsh is not changed: desktop programs use the shmmem library through their own `Use` line.
- deskd makes the segment (8 MB, 2000 variables) and loads the image when the segment does not exist yet. When it
  ends it frees its own variables (deskwindows, deskactive, deskactivetitle, deskworkspace, deskworkspaces,
  desktheme, deskthemename, deskthemecolours, deskicontheme, deskevent, deskpid) and saves the image, so
  only what other desktop programs keep there lasts. The last program to leave removes the segment.
- A desktop program written as a Gambas script reads it like this:

  ```
  #!/usr/bin/env -S gsh -u --
  Class Shm
  Class ShmMem
  Use "westwood.shmmem:2.4"

  Public Sub Main()
    If Not Exist("/dev/shm/" & User.Name & "desk_Data") Then Return   ' deskd is not running
    Shm.Begin(User.Name & "desk", 0, 0, "", True)                       ' attach only
    Print Shm["deskactivetitle"], Shm["desktheme"]
    Shm.End(False)
  End
  ```

  Check that the segment exists before attaching: attaching to a missing segment crashes the Gambas JIT
  ("Stack mismatch in JIT function") instead of raising an error that Try can catch.
- Desktop programs are Gambas programs with a `Main` and their own `Use` libraries: their line is
  `#!/usr/bin/env -S gsh -u --`. `gsh -u` opens no gsh segment at all. `gsh -S` is for gsh command line scripts
  (the `$name` syntax): it gives them a private copy of gsh's sharedmem segment, never saved, so it fits a deskd
  handler written as a gsh script that wants scratch variables of its own, not a desktop program; it does not see
  the desktop's shmmem segment.

## Design

- Dark mode is required throughout.
- X11 only. Two sessions at login: ours on desksession, and MATE's untouched on mate-session. Next toward a desktop
  that installs without MATE: its own settings schemas.

## Status

- deskd works on its own shmmem segment: events, `-p`, and the image keeping other programs' variables are tested.
- deskwin: every action tested on a test window; `showdesktop` not tried on the live desktop.
- desklist: dark and light tested in a test segment, the mode is kept in the image; the right click menu tried by the user; items that do not apply are hidden.
- deskd scans for title changes at most twice a second (a terminal's busy spinner changes its title many times a second), and writes a variable only when its value changed.
- Autostart: install and uninstall tested in a scratch folder, the entry validates; what deskd does when the X server
  ends at logout is not tested yet.
- desknotify: tested with notify-send and direct D-Bus calls: plain, markup, actions, critical, replace, close by
  the program (reason 3), expiry (reason 1), focus kept by the window in use, started by D-Bus; clicks on the
  pop-ups and their buttons tried by the user.
- deskicons: runs on the live desktop (4 screens, the panel at the bottom), caja's places taken over; the clicks
  and menus are not yet tried by the user.
- deskwm: in daily use as the gsh desktop's window manager (4 screens); the theme's title bars (vimix-dark-amethyst:
  its circles, colours, centred title) tried in Xephyr and confirmed by the user on the desktop; frames, mouse, Alt+Tab, the window menu,
  edge snapping, `--replace` and every key set in marco's settings here (27, including Alt+F1/F2, the screenshots,
  the workspace keys and Ctrl+Alt+Tab round the panel and the desktop) tried by the user.
- Two sessions: logging in to each tested; the gsh desktop starts in about 5 s (deskwm registers with
  desksession), with only our programs. Under the name `GSH` (2026-12-13) the login was faster still: MATE's six
  programs no longer start.
- desksession: tested on a private D-Bus (phases, entry filtering, delays, restarts, registration, inhibitors taken,
  released and dropped with their program, logout asked, told and stopped, a refusal, a forced logout); the gsh
  desktop's session manager since 2026-12-13, logins and logouts from the menu by the user (everything up in 5 s,
  no mate-session). Restart, Shut Down (the menu's) and the power button's box (Cancel) under desksession tried in
  the VM.
- deskpolkit: tested as the agent of one test process (polkit's call received, a password accepted, a withdrawn
  request closing the box, Cancel refusing, `-q`), then as the session's agent from a login: Synaptic's password
  asked and accepted; a wrong password, then the right one, tried in the VM.
- automount: the stick in use here mounted at a restart (no notification) and when plugged in (opened, the
  notification's Eject unmounted and powered it off). gsh Settings: the Drives page tried by the user; a change
  there reaches the running plugin (Open ticked, the stick plugged in: it opened). Every page opened on the live
  desktop and checked against the settings before and after (opening a page changes nothing); the Shortcuts
  page's key capture, the menu's Settings row, the per-screen background and the colour pop-up tried by the user.
- gsh_assets: the icon, the list and the editor (opening, changing, closing with and without saving, the dark
  colours) tried by the user.
- The panel no longer lists itself (deskwm keeps a dock's state when it takes it again; deskd leaves docks and the
  desktop out of the window list): confirmed by the user.
- The gsh logo background at a first login: seen at a first login in a fresh Linux Mint 22.3 VM.
- The lock (LightDM's login screen): tried in the VM (the menu's Lock; a window opened while locked stayed hidden;
  the idle lock; locked before a suspend) and on the real desktop (a suspend).
- The start-up screen: seen at a first login in the VM (caches emptied): the library compiled in 26 s, all parts up
  33 s after the login (before: over 2 minutes of blank screen, 8 parts compiling the library at once).
- desksplash (0.1.7 package in the VM, caches emptied): the logo within a moment of the login (before: 10 s of black
  screen while gsh compiled itself), then the start-up screen, all parts up 40 s after the login.
- Packaged by `build-deb.sh` (separate from the gsh package); installed and run in a Linux Mint 22.3 MATE VM.


## License

Copyright (C) 2026 Brian G

gsh_desktop is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License
as published by the Free Software Foundation, either version 2 of the License, or (at your option) any later
version. It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied
warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the [GNU General Public License](LICENSE).
