---
name: linux-desktop-essentials
description: The small Linux desktop-integration details coding agents forget — icons in alt-tab/taskbar/app menu/tray/notifications, Wayland app_id and StartupWMClass identity matching, desktop entries, fonts and antialiasing, system theme, tray and notifications, window behaviour, MIME/file integration, XDG dirs, autostart/systemd/polkit/portals, accessibility, packaging, and a verification gate. Use whenever building, fixing, packaging, or polishing a Linux GUI app (Qt, GTK, Tauri, Electron, Flutter) or when an app shows a generic icon, wrong name, duplicate taskbar entry, blurry text, or does not appear in the app menu.
license: MIT
---

# Linux Desktop Essentials Agents Forget

A Linux GUI app is not done when the window opens from a terminal. It is done
when a stranger finds it in the app menu, launches it from there, and sees the
right icon and name in the taskbar/dock, alt-tab, overview, tray, and
notifications — in light and dark theme, at 100% and fractional scaling, on
Wayland and X11. This skill is the checklist for that last mile. It
complements a general product standard (real features, onboarding, settings);
it covers only desktop integration.

## Pick one identity and use it everywhere

Decide these once, write them in the repo README, and never let them drift:

- **App ID**: reverse-DNS, e.g. `io.github.you.myapp` or `com.example.MyApp`.
- **Desktop file**: `<app-id>.desktop` — basename equals the app ID exactly.
- **Icon name**: the app ID (or a short name used consistently). `Icon=` in the
  desktop file is this name with **no extension and no path**, so the icon
  theme lookup finds the right size. An absolute path works but breaks theme
  inheritance, scaling, and symbolic variants.
- **Window identity**: the running window must claim the same ID, or the shell
  cannot match window → desktop entry and falls back to a generic icon, a
  second taskbar entry, or the binary name in alt-tab.
  - Wayland: the surface `app_id` must equal the desktop file basename
    (without `.desktop`).
  - X11: `WM_CLASS` must match `StartupWMClass=` in the desktop file.
  - Qt6: `QGuiApplication::setDesktopFileName("<app-id>")` before creating
    windows; also `setApplicationName`, `setApplicationDisplayName`,
    `setOrganizationName/Domain`, `setApplicationVersion`.
  - GTK4: `GtkApplication` with `application_id="<app-id>"`; that sets both
    the Wayland app_id and D-Bus name. Also `g_set_prgname("<app-id>")` for
    non-GApplication paths.
  - Tauri: `identifier` in `tauri.conf.json` is the app ID; the bundler
    generates the desktop file and icon set from it — verify the generated
    file instead of assuming.
  - Electron: `app.setName()` before `ready`, and electron-builder
    `linux.syncDesktopName: true` (or explicit `desktopName`) so WM_CLASS,
    desktop file, and icon line up.
- **Single instance**: a second launch (app menu click, file open) raises the
  existing window and forwards the file/URL; it does not spawn a duplicate
  process with its own taskbar entry. GTK `GApplication` does this by
  default; Qt needs `QLockFile`/local-socket forwarding or KDBusService;
  Tauri/Electron have single-instance plugins/modules — enable one.

## Icons: one master, every surface

- Keep **one master SVG** in the repo as the source of truth. Generate PNGs
  from it (rsvg-convert, Inkscape CLI, ImageMagick) at 16, 22, 24, 32, 48,
  64, 128, 256, 512 px. Never hand-edit a generated PNG; regenerate.
- Install into the hicolor theme (user install shown; system install uses
  `/usr/share/...` instead of `~/.local/share/...`):
  - `~/.local/share/icons/hicolor/scalable/apps/<icon>.svg`
  - `~/.local/share/icons/hicolor/<size>x<size>/apps/<icon>.png` per size
  - `~/.local/share/icons/hicolor/symbolic/apps/<icon>-symbolic.svg` —
    monochrome silhouette for tray, notifications, and header bars; the
    shell recolours it for light/dark. A full-colour tray icon that ignores
    the panel theme looks broken on one of the two.
  - `/usr/share/pixmaps/<icon>.png` is a legacy fallback only; it has no
    sizes and no theme lookup. Do not rely on it alone.
- Set the window icon in code too (Qt `setWindowIcon` from an embedded
  resource, GTK icon theme name, Tauri/Electron window icon). The desktop
  file icon covers the launcher; the window icon covers alt-tab and dialogs
  when the shell does not resolve the desktop entry, and dev builds run
  outside an install.
- Use the same artwork in: app menu, taskbar/dock, alt-tab, overview,
  tray, notification icon, about dialog, in-app header/onboarding, installer,
  README/repo social image. When the logo changes, grep the repo and the
  install locations for the old files and remove them — a stale icon on one
  surface is the most common "did you even update it?" bug.
- Design for 16 px: bold silhouette, no fine detail, no text. Check the
  16/22/24 renders explicitly; a beautiful 512 px icon can be mud at tray
  size. Leave padding inside the canvas (~8–12%) so it does not look larger
  than neighbouring icons.
- After installing or changing icons, refresh caches or the old icon keeps
  showing: `gtk-update-icon-cache -f -t ~/.local/share/icons/hicolor`,
  `update-desktop-database ~/.local/share/applications`, and on KDE
  `kbuildsycoca6 --noincremental`. Touching the icon directory also helps.
  Note: a running app keeps its old window icon until restarted.

## Desktop entry correctness

Install to `~/.local/share/applications/<app-id>.desktop` (user) or
`/usr/share/applications/` (system). Minimum correct content:

```ini
[Desktop Entry]
Type=Application
Name=My App
GenericName=Activity Monitor
Comment=One plain sentence about what it does
Exec=myapp %U
Icon=io.github.you.myapp
Terminal=false
Categories=System;Monitor;
Keywords=monitor;activity;watch;
StartupWMClass=io.github.you.myapp
StartupNotify=true
```

- `Name` is what app menu, alt-tab, and notifications show. `GenericName`
  and `Comment` feed search; `Keywords` (semicolon list, trailing `;`) makes
  the app findable by words not in its name — KRunner and GNOME search use
  them. An app that only launches from a terminal is not installed.
- `Categories` must be registered values (`Utility`, `Development`,
  `System`, `Network`, `Office`, `Graphics`, `AudioVideo`, `Game`, …) or
  the app lands in "Lost & Found"/nowhere in some menus.
- `Exec`: absolute path or a name on `PATH`; field codes `%f/%F` (files),
  `%u/%U` (URLs), `%i` (icon), `%c` (name), `%k` (desktop file path). Quote
  arguments with spaces. No shell syntax (`&&`, pipes, `~`) — wrap in
  `sh -c '...'` only if truly needed. `TryExec=` hides the entry when the
  binary is missing. `Path=` sets working directory; do not depend on it.
- `Terminal=false` for GUI apps; `true` only for console tools.
- `NoDisplay=true` hides from menus but keeps file associations;
  `Hidden=true` deletes the entry (used to mask a system entry in the user
  dir). Know which one you mean. `OnlyShowIn=KDE;`/`NotShowIn=` for
  DE-specific entries.
- Right-click actions on the launcher:
  `Actions=new-window;` plus a `[Desktop Action new-window]` group with its
  own `Name` and `Exec`. KDE and GNOME both show these.
- `DBusActivatable=true` only if you also install
  `share/dbus-1/services/<app-id>.service` and the app actually handles
  D-Bus activation; otherwise launches silently fail.
- File/URL handling: `MimeType=image/png;x-scheme-handler/myapp;` (trailing
  semicolon) plus matching `%F`/`%U` in `Exec`. See file integration below.
- Validate: `desktop-file-validate <file>` must be silent. Then
  `update-desktop-database` on the applications dir, `kbuildsycoca6` on KDE.
- Ship AppStream metainfo (`share/metainfo/<app-id>.metainfo.xml`) if the
  app should appear properly in GNOME Software/Discover: name, summary,
  description, screenshots, licence, release history. Software centres show
  a bare, icon-less entry without it.

## Fonts, antialiasing, scaling

- Never assume your font exists on the user's machine. Either use the system
  UI font (the respectful default — KDE and GNOME users set theirs on
  purpose) or bundle an OFL font (e.g. Inter) and load it explicitly:
  Qt `QFontDatabase::addApplicationFont`, GTK `@font-face`/fontconfig, web
  `@font-face` in Tauri/Electron. An installer-fetched font must land in
  `~/.local/share/fonts/` + `fc-cache -f`, and the app must still look right
  if the fetch failed.
- Always set a fallback chain (`Inter, "Noto Sans", "DejaVu Sans", sans-serif`)
  and a real monospace for code/logs (`"JetBrains Mono", "DejaVu Sans Mono",
  monospace`). Missing glyphs (arrows, emoji, ₹, box-drawing) rendering as
  tofu boxes is a font bug, not a content bug — test with them.
- Respect system font size and scaling; do not hardcode pixel font sizes.
  Use point sizes / relative units so 125% and 150% fractional scaling and
  large-text accessibility settings work.
- Antialiasing: Qt — `QPainter::Antialiasing`,
  `QPainter::TextAntialiasing`, `QPainter::SmoothPixmapTransform` on custom
  painting; `QFont::PreferAntialias` in font strategy. GTK and web views
  inherit fontconfig — do not override hinting/antialias settings the user
  chose. Blurry or jagged text in a custom-painted widget is usually a
  missing render hint, not the font.
- High-DPI: Qt6 handles it by default; set
  `Qt::HighDpiScaleFactorRoundingPolicy::PassThrough` for fractional scales
  instead of rounding to 200%. Ship `@2x`/larger icon assets and let the
  toolkit scale pixmaps smoothly; a 48 px PNG stretched to a 96 px dock slot
  is visibly soft. Test at 100%, 125%, 150%, 200%.

## Theme integration

- Follow the system light/dark preference, live: read
  `org.freedesktop.portal.Settings` `color-scheme` (0 = no preference,
  1 = dark, 2 = light) and `accent-color`, and react to changes while
  running. Qt: palette/`QStyleHints::colorScheme` change events. GTK4:
  `AdwStyleManager` (libadwaita) or `gtk-application-prefer-dark-theme`.
  Tauri/Electron: `prefers-color-scheme` media query.
- Do not hardcode a palette that only works in one mode, and do not ship the
  generic blue-gradient "AI slop" look. Derive surfaces from the system
  palette or define both variants deliberately. Check contrast in both.
- KDE (Breeze) and GNOME (Adwaita) differ in widget metrics, icon style, and
  where settings live. Qt apps on GNOME need a platform theme
  (qt6ct/Kvantum/`QT_QPA_PLATFORMTHEME`) to not look alien; do not force
  `GTK_THEME` or a Qt style from inside the app — that fights the user.
- Icon theme inheritance: your icon in `hicolor` is the fallback every theme
  inherits from, which is why it belongs there and not in a theme-specific
  folder. Symbolic icons get recoloured by the theme; full-colour ones do
  not, so design accordingly.

## Tray and notifications

- Modern tray = StatusNotifierItem (SNI) over D-Bus. KDE supports it
  natively; GNOME needs the AppIndicator extension, so **the app must remain
  fully usable with no tray at all** — never hide the only window into a
  tray that may not exist. Qt `QSystemTrayIcon` uses SNI on KDE.
- Tray icon: symbolic/monochrome variant, legible at 16–22 px, with distinct
  states if it conveys status (and a tooltip that says the state in words,
  not colour alone). Expect overflow/"hidden icons" — first-run should say
  where the icon went.
- Tray menu: open/show, the one or two actions users actually want, Quit.
  Left-click toggles the window; middle-click and scroll are optional extras,
  never the only path. Close-to-tray is a setting, off or asked about on
  first close, with a visible way to really quit.
- Notifications via `org.freedesktop.Notifications` (libnotify, Qt via
  portal/KNotification, Tauri/Electron notification APIs): pass the app icon
  name, a summary a human can scan, actions only if they work when the app
  is closed, `urgency` honestly (critical is for data loss, not updates),
  and `replace_id` to update instead of stacking duplicates. Respect
  do-not-disturb; batch or summarise instead of notifying per event.
  Notification grouping/icon come from the desktop entry — another reason
  identity matching matters.

## Window behaviour

- Remember size, position, and state (maximized, sidebar width, last tab)
  across restarts: Qt `saveGeometry/restoreGeometry` + `saveState`, GTK
  GSettings. Validate restored position against current monitors — a window
  restored onto a disconnected display is "the app won't open".
- Multi-monitor and fractional scaling: test moving between displays with
  different scales; custom-painted content must repaint at the new scale,
  not stretch.
- Wayland limits to design around, not fight: no global window positioning,
  no guaranteed always-on-top, no global shortcuts except via the
  GlobalShortcuts portal, clipboard access tied to focus (use the toolkit,
  not `xclip`/`wl-copy` hacks), screenshots/screen capture via portal only.
  X11-only tricks (`wmctrl`, `xdotool`, X grabs) silently do nothing on
  Wayland — check `XDG_SESSION_TYPE` and degrade with a message.
- Minimise, maximise, fullscreen, and close must do what the platform
  buttons promise. If close means "keep running in tray", say so the first
  time and make Quit obvious. Confirm before discarding unsaved work;
  autosave/restore beats a dialog.
- Startup feedback: `StartupNotify=true` plus actually mapping a window (or
  a splash for slow starts) so the launcher spinner stops. A 5-second silent
  start reads as a failed launch and users click again — single-instance
  handling makes the second click harmless.

## File and system integration

- XDG directories, always: config `~/.config/<app>`, data
  `~/.local/share/<app>`, cache `~/.cache/<app>`, state
  `~/.local/state/<app>`, runtime `$XDG_RUNTIME_DIR`. Qt `QStandardPaths`,
  GTK `g_get_user_*_dir`. Never write config to the cwd, the install dir, or
  the home root. Honour `XDG_*_HOME` overrides (tests and Flatpak depend on
  it).
- MIME types you own: install `share/mime/packages/<app>.xml`, run
  `update-mime-database ~/.local/share/mime`, declare `MimeType=` in the
  desktop file. Becoming the *default* handler is the user's choice
  (`xdg-mime default`), never silently steal associations on install.
- URI schemes: `x-scheme-handler/<scheme>` in `MimeType=` with `%U` in
  `Exec`; parse and validate the URL like untrusted input.
- Drag and drop: accept `text/uri-list` file drops (and offer them when
  dragging out), show a drop highlight, handle multiple files and
  directories. Copy/paste of files uses the same URI list format.
- Recent files, trash, open-with: use `GtkRecentManager`/portal where
  available; delete means trash (`gio trash`, portal Trash) with undo, not
  `rm`. "Open containing folder" via `org.freedesktop.FileManager1`
  `ShowItems`. Thumbnailers live in `share/thumbnailers/*.thumbnailer` if
  you provide previews.
- Autostart: `~/.config/autostart/<app-id>.desktop` (a copy/variant of the
  desktop entry, often with `--minimized`), created only when the user turns
  the setting on, removed when off. `X-GNOME-Autostart-Delay` if you must
  wait for the session. A systemd user service
  (`~/.config/systemd/user/<app>.service`, `systemctl --user enable`) suits
  daemons; a GUI that needs the session usually wants autostart, not a unit
  that starts before the display exists. Timers over cron for user jobs.
- Privilege: never run the GUI as root and never shell out to `sudo` from a
  GUI. Use polkit: an action file in `share/polkit-1/actions/` and a small
  privileged helper via `pkexec`/D-Bus, so the user gets the system auth
  dialog. Secrets go in the Secret Service keyring (libsecret, QtKeychain),
  not plaintext config.
- Portals (`xdg-desktop-portal`) are the supported path for file chooser,
  screenshot, screen cast, global shortcuts, inhibit-sleep, notification,
  and settings — and the only path inside Flatpak. Use toolkit dialogs so
  the portal chooser appears; a hand-rolled file picker is a red flag.

## Accessibility and input

- Full keyboard operation: logical tab order, visible focus ring (do not
  remove outlines for aesthetics), mnemonics/access keys on menus and
  dialogs, `Esc` closes dialogs, standard shortcuts (`Ctrl+Q`, `Ctrl+,` or
  `Ctrl+P` conventions per platform, `F1`/`?` for shortcut help). A
  shortcuts dialog or `?` overlay makes them discoverable.
- Screen readers: set accessible name/description on icon-only buttons and
  custom widgets (Qt `accessibleName`, GTK accessible labels); AT-SPI picks
  them up. Status conveyed by colour alone also needs text/icon shape.
- Text input must survive IME (fcitx5/ibus), dead keys, compose sequences,
  and emoji pickers — test typing, not just ASCII. Primary selection
  (middle-click paste) is separate from the clipboard on Linux; do not
  clobber either unexpectedly, and copy should put both plain text and rich
  formats when relevant.
- Respect reduced-motion and large-text settings where the toolkit exposes
  them; animations must not block input or ignore the setting.

## Packaging and install

- `install.sh` (or the package) is idempotent: running it twice changes
  nothing the second time, it works with `PREFIX`/`DESTDIR` for packagers,
  installs binary + desktop file + all icon sizes + metainfo + fonts, runs
  the cache refreshes, and prints where things went. Provide an uninstall
  path that removes exactly what was installed (and says what user data it
  left behind). User install (`~/.local`) needs no root; never `sudo` into
  a home directory.
- Version consistency: about dialog, `--version`, desktop/metainfo release,
  and package version all say the same thing, from one source in the build.
- AppImage: desktop integration is not automatic — the icon name and desktop
  basename inside must equal the app ID so appimaged/AppImageLauncher can
  register them; include `.DirIcon`. Flatpak: app ID = desktop basename =
  icon name, exported from `share/applications` and `share/icons`, portals
  for everything, no host filesystem assumptions. Snap similar confinement
  rules. Test the packaged artefact, not just the dev build — packaging is
  where icons and identity usually break.
- First run on a fresh `HOME`: no config, no fonts, no caches. Onboarding or
  sane defaults, no crash, no writing outside XDG dirs. This is the build
  every new user actually gets.

## Common failure modes

- **Generic icon in alt-tab/taskbar, correct in app menu** → window identity
  mismatch: Wayland `app_id` or X11 `WM_CLASS` does not equal the desktop
  basename / `StartupWMClass`. Fix identity, not the icon files.
- **Two taskbar entries, one pinned without icon** → same mismatch, or the
  pinned entry points at an old desktop file. Remove stale desktop files.
- **App missing from menu/search** → desktop file not installed, invalid
  (`desktop-file-validate`), `NoDisplay=true`, bad `Categories`, or caches
  not refreshed. Check in that order.
- **Old icon after update** → icon cache or KDE sycoca not refreshed, old
  icon files left in another size/theme dir, or the running app not
  restarted.
- **Blurry icon/text** → only a small PNG installed, fractional scaling
  rounding, missing smooth-pixmap/antialias hints, or a font that fell back
  to a bitmap-ish default.
- **Tray icon invisible on GNOME** → no AppIndicator extension; SNI has
  nowhere to go. The app must still work windowed.
- **Clicking launcher does nothing** → `Exec` path wrong, `DBusActivatable`
  without a service, single-instance lock held by a dead process, or the
  window restored off-screen. Launch from a terminal to see stderr, then fix
  the entry.
- **Notifications show generic icon/no grouping** → notification sent
  without app icon/desktop-entry identity.
- **Works on X11, broken on Wayland** (shortcuts, always-on-top, clipboard,
  screenshots) → X11-only APIs; use portals and degrade gracefully.
- **Settings lost / config in weird places** → writing to cwd or home root
  instead of XDG dirs; breaks under Flatpak and fresh-HOME tests.

## Verification gate (run before saying done)

Do not report a Linux GUI app finished until each line is checked or
explicitly listed as unverified with the reason:

1. `desktop-file-validate` clean; entry installed in the right applications
   dir; caches refreshed (`update-desktop-database`, icon cache,
   `kbuildsycoca6` on KDE).
2. Launch **from the app menu/search** (not a terminal): correct name, icon,
   and comment; findable by a `Keywords` term.
3. Running window: correct icon and name in taskbar/dock, alt-tab, and
   overview; one entry only; pinning it and relaunching reuses the same
   entry; second launch raises the existing window.
4. Tray (if any): symbolic icon legible in light and dark panel, menu works,
   Quit really quits, app still usable with tray unavailable.
5. Notification (if any): right icon, grouping, actions work.
6. Icon renders checked at 16/24/48/512 px; no stale icon on any surface
   (window, dialogs, about, header, README).
7. Fonts as shipped on a machine without your dev fonts; fallback chain and
   monospace verified; tofu test (emoji, arrows, currency) passed;
   antialiasing on custom-painted surfaces.
8. Light and dark theme, switched live while running; accent/system palette
   respected; contrast readable in both.
9. Scaling 100% and one fractional (125/150%); window move across monitors;
   geometry/state restored sanely, including after a monitor disappears.
10. Fresh-`HOME` first run; config/data/cache/state only in XDG dirs;
    autostart/systemd setting on and off actually adds/removes the entry.
11. Keyboard-only pass: tab order, focus visible, shortcuts, `Esc`;
    icon-only controls have accessible names.
12. Packaged artefact (AppImage/Flatpak/package/install script) installed
    and launched the same way, plus uninstall removes what it installed.
13. Screenshot the real desktop surfaces you claim (menu entry, taskbar,
    alt-tab) when a live session is available; if the screen is locked or
    headless, say so and mark those items unverified instead of claiming
    them from an offscreen render.

Report with the delivery: app ID, desktop file and icon locations, which
surfaces were verified live, and which remain unverified.
