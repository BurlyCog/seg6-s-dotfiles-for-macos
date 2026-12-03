#!/usr/bin/env bash
set -Eeuo pipefail

TARGET="$HOME/.config/quickshell/folio"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/folio-macos-dotdrop"
BACKUP="$STATE_DIR/original-folio"
ORIGINAL_MARKER="$STATE_DIR/original-state"

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

[[ -d "$STATE_DIR" && -f "$ORIGINAL_MARKER" ]] || die "No Folio installation backup found at $STATE_DIR."
original_state="$(cat "$ORIGINAL_MARKER")"
[[ "$original_state" == "present" || "$original_state" == "absent" ]] || die "Backup marker is invalid."
if [[ "$original_state" == "present" ]]; then
    [[ -e "$BACKUP" || -L "$BACKUP" ]] || die "Original Folio backup is missing: $BACKUP"
fi

printf 'This will remove the current Folio directory:\n  %s\n' "$TARGET"
if [[ "$original_state" == "present" ]]; then
    printf 'and restore the exact pre-install copy from:\n  %s\n' "$BACKUP"
else
    printf 'The directory did not exist before installation, so it will be removed.\n'
fi
printf '\nAny changes made to Folio since installation will be discarded.\n'
read -r -p "Continue with complete Folio rollback? [y/N] " answer
[[ "$answer" == [yY] || "$answer" == [yY][eE][sS] ]] || { echo "Cancelled; nothing changed."; exit 0; }

rm -rf "$TARGET"
if [[ "$original_state" == "present" ]]; then
    mkdir -p "$(dirname "$TARGET")"
    cp -a "$BACKUP" "$TARGET"
fi

rm -rf "$STATE_DIR"
printf '\nFolio rollback complete. The pre-install state has been restored.\n'
