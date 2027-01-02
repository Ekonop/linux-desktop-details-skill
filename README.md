# linux-desktop-essentials-skill

![Type](https://img.shields.io/badge/type-Agent%20Skill-0284c7?style=flat-square) ![Platform](https://img.shields.io/badge/platform-Linux%20Desktop%20(Wayland)-1f2937?style=flat-square) ![Standards](https://img.shields.io/badge/specs-freedesktop.org-0f766e?style=flat-square)


<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/architecture-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/architecture-light.svg" />
    <img src="docs/assets/architecture-dark.svg" width="900" alt="Agent skill ensuring coding agents get icons, Wayland app_id identity, .desktop entries, fonts, themes, and verification right on Linux desktops." />
  </picture>
  <br />
  <sub>Generated from <a href="diagrams/architecture.motion"><code>diagrams/architecture.motion</code></a> using <a href="https://github.com/Ekonop/readme-motion">readme-motion</a>.</sub>
</p>

An agent skill covering the small Linux desktop-integration details coding
agents reliably forget: the icon in alt-tab and the taskbar, the app-menu
entry, Wayland `app_id` / `StartupWMClass` identity matching, fonts and
antialiasing, system light/dark theme, tray and notifications, window
behaviour, MIME and file integration, XDG directories, autostart / systemd /
polkit / portals, accessibility, packaging, and a verification gate to run
before calling a Linux GUI app done.

It exists because of a recurring pattern: an agent builds a working app,
launches it from a terminal, and reports done — while the app menu has no
entry, alt-tab shows a generic icon, the tray icon is invisible in dark
mode, and the font falls back to something ugly on any machine that is not
the build machine. The window opening is not the finish line; a stranger
finding the app in the menu and seeing the right icon and name on every
surface is.

## What's inside

- [`skills/linux-desktop-essentials/SKILL.md`](skills/linux-desktop-essentials/SKILL.md) — the skill itself. One identity used everywhere,
  icons on every surface, desktop-entry correctness, fonts/scaling, theme,
  tray/notifications, window behaviour, file and system integration,
  accessibility, packaging, common failure modes with causes, and a
  13-point verification gate. Covers Qt6, GTK4, Tauri, and Electron where
  they differ; KDE and GNOME; Wayland and X11.
- [`skills/linux-desktop-essentials/scripts/check-desktop-integration.sh`](skills/linux-desktop-essentials/scripts/check-desktop-integration.sh)
  — checks a `.desktop` file and its icon installation (validation, identity
  keys, `Exec` resolvability, icon sizes present in the hicolor theme) and
  reports errors vs warnings.
- [`skills/linux-desktop-essentials/templates/example.desktop`](skills/linux-desktop-essentials/templates/example.desktop) — a commented,
  valid desktop entry to copy and adapt.
- [`install.sh`](install.sh) — installs the skill into agent skill
  directories (idempotent).

## Install

```sh
# Cross-agent installers (Claude Code, Codex, Cursor, Copilot, ...):
npx skills add Ekonop/linux-desktop-essentials-skill
gh skill install Ekonop/linux-desktop-essentials-skill linux-desktop-essentials

# Claude Code plugin marketplace:
#   /plugin marketplace add Ekonop/linux-desktop-essentials-skill
#   /plugin install linux-desktop-essentials@linux-desktop-essentials-skill

# Or clone and use the installer:
git clone https://github.com/Ekonop/linux-desktop-essentials-skill.git
cd linux-desktop-essentials-skill
./install.sh            # auto-detect: installs where agent dirs exist
./install.sh --all      # Claude Code, Codex, and Muse locations
./install.sh --claude   # ~/.claude/skills/linux-desktop-essentials
./install.sh --codex    # ~/.codex/skills/linux-desktop-essentials
./install.sh --muse     # ~/workspace/custom-skills/linux_desktop_essentials
./install.sh --dest DIR # anywhere else (skill lands in DIR/linux-desktop-essentials)
```

Re-running `install.sh` updates the installed copy in place. For any other
agent harness, copy `SKILL.md` (plus `scripts/` and `templates/`) into
whatever directory it loads skills or instructions from — the skill is plain
Markdown with standard `name`/`description` frontmatter and no dependencies.

## Use

The skill triggers on building, fixing, packaging, or polishing a Linux GUI
app, and on symptoms like a generic alt-tab icon, a missing app-menu entry,
duplicate taskbar entries, blurry text, or an invisible tray icon. You can
also invoke it explicitly, e.g. "use the linux-desktop-essentials skill and run
its verification gate on this app".

Check an installed app directly:

```sh
skills/linux-desktop-essentials/scripts/check-desktop-integration.sh ~/.local/share/applications/io.github.you.myapp.desktop
```

## Companion skill

This skill covers desktop integration only. Pair it with a product-standard
skill (real features instead of stubs, onboarding, wired settings, honest
verification) for the rest of "done".

## Licence

MIT — see [LICENSE](LICENSE).
