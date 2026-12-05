#!/usr/bin/env bash
set -Eeuo pipefail

# Run from anywhere; the Dotdrop config is resolved relative to this script.
REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="$REPO_ROOT/dotfiles/config.yaml"

TARGET="$HOME/.config/quickshell/folio"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/folio-macos-dotdrop"
BACKUP="$STATE_DIR/original-folio"
ORIGINAL_MARKER="$STATE_DIR/original-state"

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

command -v dotdrop >/dev/null 2>&1 || die "Dotdrop is not installed."
[[ -f "$CONFIG" ]] || die "Cannot find $CONFIG. Put this script in the repository root."
[[ -d "$REPO_ROOT/dotfiles/common/quickshell/folio" ]] || die "Shared Folio source is missing."
[[ -d "$REPO_ROOT/dotfiles/macos/quickshell/folio-platform-m05" ]] || die "macOS m05 platform source is missing."
[[ ! -e "$STATE_DIR" ]] || die "A Folio install backup already exists at $STATE_DIR. Run uninstall-folio-macos.sh first, or inspect that backup before proceeding."

DOTDROP_ARGS=(-c "$CONFIG" -p macos f_folio_page_macos d_folio d_folio_platform_macos)

printf '\nPreview: only these Dotdrop entries will be installed:\n'
printf '  d_folio\n  d_folio_platform_macos\n\n'
dotdrop install "${DOTDROP_ARGS[@]}" --dry --showdiff

printf '\nThis manages only: %s\n' "$TARGET"
printf 'It does not install the launchd agent, AeroSpace config, Karabiner config, fonts, or other applications.\n'
read -r -p "Proceed with Folio installation? [y/N] " answer
[[ "$answer" == [yY] || "$answer" == [yY][eE][sS] ]] || { echo "Cancelled; nothing changed."; exit 0; }

mkdir -p "$STATE_DIR"
if [[ -e "$TARGET" || -L "$TARGET" ]]; then
    printf 'present\n' > "$ORIGINAL_MARKER"
    cp -a "$TARGET" "$BACKUP"
else
    printf 'absent\n' > "$ORIGINAL_MARKER"
fi

restore_original() {
    rm -rf "$TARGET"
    if [[ "$(cat "$ORIGINAL_MARKER")" == "present" ]]; then
        mkdir -p "$(dirname "$TARGET")"
        cp -a "$BACKUP" "$TARGET"
    fi
}

on_signal() {
    echo "\nInterrupted. Restoring the pre-install Folio configuration..." >&2
    restore_original
    echo "Original configuration restored. Backup metadata remains at: $STATE_DIR" >&2
    exit 130
}
trap on_signal INT TERM

if dotdrop install "${DOTDROP_ARGS[@]}" --showdiff --no-prompt; then
    trap - INT TERM
    touch "$STATE_DIR/installed"
    printf '\nFolio installed successfully.\n'
    printf 'Rollback snapshot: %s\n' "$STATE_DIR"
    printf 'To restore the exact previous Folio directory, run:\n'
    printf '  %q/uninstall-folio-macos.sh\n' "$REPO_ROOT"
else
    status=$?
    echo "Dotdrop installation failed. Restoring the original Folio directory..." >&2
    restore_original
    trap - INT TERM
    echo "Original configuration restored. Snapshot retained at: $STATE_DIR" >&2
    exit "$status"
fi
