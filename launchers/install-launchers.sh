#!/bin/sh
# Install app-menu launchers for Ragnarok Online LATAM (game + Setup.exe).
#
# Usage:
#   ./install-launchers.sh [path/to/RO-Latam-Linux]
#   RO_DIR=/path/to/RO-Latam-Linux ./install-launchers.sh
#
# Writes:
#   ~/.local/share/applications/ro-latam.desktop          (the game)
#   ~/.local/share/applications/ro-latam-setup.desktop    (Setup.exe)
#   ~/.local/bin/ro-latam-setup                           (setup runner)
#   ~/.local/share/icons/hicolor/256x256/apps/ro-latam.png (if the game
#   repo has the icon)
set -eu

die() { echo "error: $*" >&2; exit 1; }

# --- locate the game checkout --------------------------------------------
RO_DIR="${1:-${RO_DIR:-}}"
if [ -z "$RO_DIR" ]; then
    for candidate in "$HOME/RO-Latam-Linux" "$HOME/Games/ro-latam" \
                     "$HOME/Games/RO-Latam-Linux" "$HOME/Games/ro-latam-linux"; do
        if [ -f "$candidate/run.sh" ]; then RO_DIR="$candidate"; break; fi
    done
fi
[ -n "$RO_DIR" ] || die "cannot find an RO-Latam-Linux checkout; pass it: ./install-launchers.sh ~/path/to/RO-Latam-Linux"
RO_DIR="$(cd "$RO_DIR" 2>/dev/null && pwd)" || die "not a directory"
[ -f "$RO_DIR/run.sh" ] || die "$RO_DIR/run.sh not found - is that an RO-Latam-Linux checkout?"

# --- detect the extracted GE-Proton build --------------------------------
PROTON="${GE_PROTON_VERSION:-}"
if [ -z "$PROTON" ]; then
    PROTON="$(ls "$RO_DIR" | grep -E '^GE-Proton.*-x86_64$' | sort -V | tail -n 1 | sed 's/-x86_64$//')"
fi
[ -n "$PROTON" ] || die "no GE-Proton*-x86_64 directory in $RO_DIR - run its install.sh first"
[ -x "$RO_DIR/$PROTON-x86_64/files/bin/wine" ] \
    || die "$PROTON is present but its wine binary is missing - re-run the game repo's install.sh"
echo "==> GE-Proton: $PROTON"

# --- pick a terminal ------------------------------------------------------
TERM_BIN=""
for t in "${TERMINAL:-}" kitty foot alacritty ghostty xterm; do
    [ -n "$t" ] || continue
    if command -v "$t" >/dev/null 2>&1; then
        TERM_BIN="$(readlink -f "$(command -v "$t")")"
        break
    fi
done
[ -n "$TERM_BIN" ] || die "no terminal found (looked for \$TERMINAL, kitty, foot, alacritty, ghostty, xterm)"
echo "==> terminal: $TERM_BIN"

# kitty gets a window class + title so the window groups with the menu entry
case "$TERM_BIN" in
    */kitty) GAME_TERM="$TERM_BIN --class ro-latam --title \"Ragnarok Online LATAM\""
             SETUP_TERM="$TERM_BIN --class ro-latam-setup --title RO-LATAM-Setup" ;;
    *)       GAME_TERM="$TERM_BIN"
             SETUP_TERM="$TERM_BIN" ;;
esac

APPS_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/hicolor/256x256/apps"
BIN_DIR="$HOME/.local/bin"
mkdir -p "$APPS_DIR" "$ICON_DIR" "$BIN_DIR"

# --- the game -------------------------------------------------------------
cat > "$APPS_DIR/ro-latam.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Ragnarok Online LATAM
Comment=Ragnarok Online LATAM on Linux via GE-Proton
Exec=$GAME_TERM -e env GE_PROTON_VERSION=$PROTON $RO_DIR/run.sh
Icon=ro-latam
Categories=Game;
Terminal=false
EOF

# --- the setup runner -----------------------------------------------------
cat > "$BIN_DIR/ro-latam-setup" <<EOF
#!/bin/bash
# Launch the RO LATAM client's Setup.exe (patcher/settings) in the same
# GE-Proton prefix run.sh uses.
set -euo pipefail

ROOT="$RO_DIR"
export GE_PROTON_VERSION="$PROTON"
cd "\$ROOT"
TOOLS_DIR="\$ROOT/tools"
BASE="\$ROOT"

source "\$TOOLS_DIR/common.sh"

[[ -x "\$WINE" ]] || fail "GE-Proton wine not found at \$WINE (pass the GE_PROTON_VERSION you installed with)"
[[ -f "\$GAME_DIR/Setup.exe" ]] || fail "Setup.exe not found at \$GAME_DIR/Setup.exe"

setup_wine_env
export WINEDEBUG=-all

exec "\$WINE" "\$GAME_DIR/Setup.exe"
EOF
chmod 755 "$BIN_DIR/ro-latam-setup"

cat > "$APPS_DIR/ro-latam-setup.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Ragnarok Online LATAM Setup
Comment=Patcher and settings for Ragnarok Online LATAM (Setup.exe)
Exec=$SETUP_TERM -e $BIN_DIR/ro-latam-setup
Icon=ro-latam
Categories=Game;
Terminal=false
EOF

# --- icon -----------------------------------------------------------------
if [ -f "$RO_DIR/appimage/ro-latam-linux.png" ]; then
    cp "$RO_DIR/appimage/ro-latam-linux.png" "$ICON_DIR/ro-latam.png"
    echo "==> icon installed"
else
    echo "==> no icon found in the game repo; entries will use the theme default"
fi

chmod 644 "$APPS_DIR/ro-latam.desktop" "$APPS_DIR/ro-latam-setup.desktop"

# --- validate + refresh ---------------------------------------------------
if command -v desktop-file-validate >/dev/null 2>&1; then
    desktop-file-validate "$APPS_DIR/ro-latam.desktop" "$APPS_DIR/ro-latam-setup.desktop"
fi
command -v update-desktop-database >/dev/null 2>&1 \
    && update-desktop-database "$APPS_DIR" 2>/dev/null || true
command -v gtk-update-icon-cache >/dev/null 2>&1 \
    && gtk-update-icon-cache -f "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

echo
echo "Installed:"
echo "  $APPS_DIR/ro-latam.desktop"
echo "  $APPS_DIR/ro-latam-setup.desktop"
echo "  $BIN_DIR/ro-latam-setup"
echo
echo "Both entries should now show up in your app launcher."
