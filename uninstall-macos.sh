#!/usr/bin/env bash
set -Eeuo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/seg6-dotfiles"
BACKUPS="$STATE_DIR/backups"

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
confirm() {
    local answer
    read -r -p "$1 [y/N] " answer
    [[ "$answer" == [yY] || "$answer" == [yY][eE][sS] ]]
}

[[ "$(uname -s)" == Darwin ]] || die "This uninstaller supports macOS only."
[[ -d "$STATE_DIR" && -f "$STATE_DIR/installation-mode" && -f "$STATE_DIR/installed-profile" && -f "$STATE_DIR/dotdrop-applied" ]] || die "No Seg6 Dotfiles installation state found."
MODE="$(cat "$STATE_DIR/installation-mode")"
PROFILE="$(cat "$STATE_DIR/installed-profile")"
REPO_ROOT="$(cat "$STATE_DIR/repository-root")"
[[ "$MODE" == full || "$MODE" == folio ]] || die "Invalid installation mode in state."
[[ "$PROFILE" == macos ]] || die "Unsupported installed profile: $PROFILE"
[[ -f "$REPO_ROOT/dotfiles/config.yaml" ]] || die "Original repository/config not found at $REPO_ROOT."
command -v dotdrop >/dev/null 2>&1 || die "Dotdrop is required to restore the managed files."

DOTDROP_ARGS=(-c "$REPO_ROOT/dotfiles/config.yaml" -p "$PROFILE")
if [[ "$MODE" == folio ]]; then
    # Uninstall nested targets before their parent directory. Dotdrop processes
    # explicit keys in order; removing d_folio first makes the still-managed
    # platform directory appear as a special/unmanaged entry.
    DOTDROP_ARGS+=(d_folio_platform_macos f_folio_page_macos d_folio)
fi

printf '\nDotdrop uninstall preview (%s mode):\n' "$MODE"
dotdrop uninstall "${DOTDROP_ARGS[@]}" --dry
confirm "Restore the pre-install configuration?" || { printf 'Cancelled; nothing was changed.\n'; exit 0; }

dotdrop uninstall "${DOTDROP_ARGS[@]}" --force

if [[ "$MODE" == full ]]; then
    if [[ -f "$STATE_DIR/system-defaults-applied" ]]; then
        for plist in "$BACKUPS"/defaults/*.plist; do
            [[ -f "$plist" ]] || continue
            domain="$(basename "$plist" .plist)"
            if [[ "$domain" == NSGlobalDomain-currentHost ]]; then
                defaults -currentHost import NSGlobalDomain "$plist"
            else
                defaults import "$domain" "$plist"
            fi
        done
        if [[ ! -f "$BACKUPS/screenshots-directory-existed" ]]; then
            rmdir "$HOME/Pictures/Screenshots" 2>/dev/null || true
        fi
    fi

    # Restore binaries that existed before this installation; otherwise remove
    # only the binaries this installer created.
    for tool in theme ws; do
        target="$HOME/.local/bin/$tool"
        if [[ -f "$BACKUPS/go-tools/$tool.present" ]]; then
            cp -pP "$BACKUPS/go-tools/$tool" "$target"
        else
            rm -f "$target"
        fi
    done

    # Remove only Fisher plugins added by this installation. Existing plugins
    # are left untouched.
    if command -v fish >/dev/null 2>&1 && [[ -f "$BACKUPS/fish-plugins-before.txt" ]]; then
        fish -lc '
            set -l before (cat "$argv[1]")
            for plugin in (fisher list)
                if not contains -- "$plugin" $before
                    fisher remove "$plugin"
                end
            end
        ' "$BACKUPS/fish-plugins-before.txt" || printf 'Warning: could not fully restore Fish plugins.\n' >&2
    fi
fi

rm -rf "$STATE_DIR"
printf '\n%s configuration uninstalled and tracked changes restored.\n' "$MODE"
printf 'Homebrew packages and applications are intentionally left installed.\n'
