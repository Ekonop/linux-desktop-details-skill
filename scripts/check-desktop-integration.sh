#!/usr/bin/env bash
# Check a .desktop file and its icon installation for the integration
# mistakes agents usually ship: invalid entry, identity mismatch keys
# missing, Icon= with a path/extension, unresolvable Exec, missing icon
# sizes. Errors exit 1; warnings exit 0.
#
# Usage: check-desktop-integration.sh <app-id>.desktop [icon-search-root...]
# Icon roots default to ~/.local/share/icons and /usr/share/icons.
set -uo pipefail

errors=0
warnings=0
err()  { echo "ERROR: $*"; errors=$((errors + 1)); }
warn() { echo "warn:  $*"; warnings=$((warnings + 1)); }
ok()   { echo "ok:    $*"; }

desktop="${1:-}"
if [ -z "$desktop" ] || [ ! -f "$desktop" ]; then
    echo "usage: $0 <app-id>.desktop [icon-search-root...]" >&2
    exit 2
fi
shift
icon_roots=("$@")
[ ${#icon_roots[@]} -eq 0 ] && icon_roots=("$HOME/.local/share/icons" /usr/share/icons)

base="$(basename "$desktop" .desktop)"
get() { sed -n "s/^$1=//p" "$desktop" | head -n1; }

# 1. Spec validation
if command -v desktop-file-validate >/dev/null 2>&1; then
    out="$(desktop-file-validate "$desktop" 2>&1)"
    if [ -z "$out" ]; then
        ok "desktop-file-validate clean"
    elif printf '%s\n' "$out" | grep -q ': error:'; then
        err "desktop-file-validate: $(printf '%s\n' "$out" | grep ': error:' | head -n3)"
    else
        warn "desktop-file-validate: $(printf '%s\n' "$out" | head -n2)"
    fi
else
    warn "desktop-file-validate not installed; skipping spec validation"
fi

# 2. Required identity/display keys
for key in Type Name Exec Icon Categories; do
    [ -n "$(get "$key")" ] || err "missing $key= (app menu entry will be broken or absent)"
done
[ "$(get Type)" = "Application" ] || warn "Type is not Application"
[ -n "$(get Comment)" ] || warn "no Comment= (search results and tooltips look bare)"
[ -n "$(get Keywords)" ] || warn "no Keywords= (app is only findable by its exact name)"
[ "$(get Terminal)" = "true" ] && warn "Terminal=true for a GUI app opens a console window"
[ "$(get NoDisplay)" = "true" ] && warn "NoDisplay=true hides the app from menus/search"
[ "$(get Hidden)" = "true" ] && err "Hidden=true deletes this entry from menus entirely"

# 3. Identity matching: basename vs StartupWMClass
wmclass="$(get StartupWMClass)"
if [ -z "$wmclass" ]; then
    warn "no StartupWMClass= (X11 alt-tab/taskbar may show a generic icon; set it to '$base' and match Wayland app_id in code)"
elif [ "$wmclass" != "$base" ]; then
    warn "StartupWMClass='$wmclass' != desktop basename '$base' (only correct if the window really claims that class)"
else
    ok "StartupWMClass matches desktop basename ($base)"
fi
if [ "$(get DBusActivatable)" = "true" ]; then
    svc=""
    for d in "$HOME/.local/share/dbus-1/services" /usr/share/dbus-1/services; do
        [ -f "$d/$base.service" ] && svc="$d/$base.service"
    done
    [ -n "$svc" ] && ok "DBusActivatable with service file $svc" \
        || err "DBusActivatable=true but no $base.service in dbus-1/services; launches will silently fail"
fi

# 4. Exec resolvability (first token, honouring quotes crudely)
exec_line="$(get Exec)"
bin="${exec_line%% *}"
bin="${bin%\"}"; bin="${bin#\"}"
case "$bin" in
    /*) [ -x "$bin" ] && ok "Exec binary exists: $bin" || err "Exec binary not executable: $bin" ;;
    "") err "Exec is empty" ;;
    *)  command -v "$bin" >/dev/null 2>&1 && ok "Exec binary on PATH: $bin" \
            || err "Exec binary '$bin' not found on PATH (menu launch will fail)" ;;
esac
case "$exec_line" in
    *'&&'*|*'|'*|*';'*) warn "Exec contains shell syntax; desktop entries are not shell commands" ;;
esac

# 5. Icon: theme name, and sizes actually installed
icon="$(get Icon)"
case "$icon" in
    */*) err "Icon= is a path ('$icon'); use the theme name so size/theme lookup works" ;;
    *.png|*.svg|*.xpm) err "Icon= has an extension ('$icon'); use the bare theme name" ;;
esac
if [ -n "$icon" ]; then
    found=""
    for root in "${icon_roots[@]}"; do
        for size in scalable 512x512 256x256 128x128 64x64 48x48 32x32 24x24 22x22 16x16; do
            for ext in svg png; do
                f="$root/hicolor/$size/apps/$icon.$ext"
                [ -f "$f" ] && found="$found $size"
            done
        done
    done
    if [ -z "$found" ]; then
        err "icon '$icon' not found in hicolor under: ${icon_roots[*]} (generic icon everywhere)"
    else
        ok "icon '$icon' installed at sizes:$found"
        case "$found" in *scalable*|*512x512*|*256x256*) : ;;
            *) warn "no scalable/large icon; dock and overview will upscale a small PNG and look blurry" ;;
        esac
        case "$found" in *scalable*|*16x16*|*22x22*|*24x24*) : ;;
            *) warn "no small (16-24px) or scalable icon; tray/taskbar rendering may be muddy" ;;
        esac
    fi
    symbolic=""
    for root in "${icon_roots[@]}"; do
        for f in "$root"/*/symbolic/apps/"$icon-symbolic.svg"; do
            [ -f "$f" ] && symbolic="$f"
        done
    done
    [ -n "$symbolic" ] && ok "symbolic icon present ($icon-symbolic.svg)" \
        || warn "no $icon-symbolic.svg; tray/notifications will use the full-colour icon in both panel themes"
fi

echo "---"
echo "$errors error(s), $warnings warning(s) for $desktop"
[ "$errors" -eq 0 ]
