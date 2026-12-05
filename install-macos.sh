#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="$REPO_ROOT/dotfiles/config.yaml"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/seg6-dotfiles"
BACKUPS="$STATE_DIR/backups"
MODE="${1:-}"

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"; }
confirm() {
    local answer
    read -r -p "$1 [y/N] " answer
    [[ "$answer" == [yY] || "$answer" == [yY][eE][sS] ]]
}

[[ "$(uname -s)" == Darwin ]] || die "This installer supports macOS only."
[[ "$MODE" == full || "$MODE" == folio ]] || die "Usage: $0 {full|folio}"
[[ -f "$CONFIG" ]] || die "Missing Dotdrop config: $CONFIG"
[[ ! -e "$STATE_DIR" ]] || die "An installation state already exists at $STATE_DIR. Run ./uninstall-macos.sh first or inspect it."

if [[ "$MODE" == full ]]; then
    need git
    if ! command -v brew >/dev/null 2>&1; then
        for prefix in /opt/homebrew /usr/local; do
            [[ -x "$prefix/bin/brew" ]] && export PATH="$prefix/bin:$prefix/sbin:$PATH"
        done
    fi
    need brew

    printf '\nInstalling the full Homebrew bundle...\n'
    brew bundle --file="$REPO_ROOT/packages/Brewfile"

    need dotdrop
    brew list --cask aerospace >/dev/null 2>&1 || die "AeroSpace is not installed. Check the Brewfile and retry."
else
    need dotdrop
fi

DOTDROP_ARGS=(-c "$CONFIG" -p macos)
if [[ "$MODE" == folio ]]; then
    DOTDROP_ARGS+=(d_folio d_folio_platform_macos f_folio_page_macos)
fi

printf '\nDotdrop preview (%s mode):\n' "$MODE"
dotdrop install "${DOTDROP_ARGS[@]}" --dry --showdiff

confirm "Apply the $MODE configuration?" || { printf 'Cancelled; no configuration was changed.\n'; exit 0; }

umask 077
mkdir -p "$BACKUPS"
printf '%s\n' "$MODE" > "$STATE_DIR/installation-mode"
printf '%s\n' "$REPO_ROOT" > "$STATE_DIR/repository-root"
printf '%s\n' macos > "$STATE_DIR/installed-profile"

# Dotdrop's own backup database is authoritative for managed files. In
# particular, backup: true restores replaced files when dotdrop uninstall runs.
# It does not own Homebrew packages or the system preferences below.

if [[ "$MODE" == full ]]; then
    mkdir -p "$BACKUPS/defaults" "$BACKUPS/go-tools"
    domains=(
        NSGlobalDomain
        com.apple.finder
        com.apple.dock
        com.apple.WindowManager
        com.apple.screencapture
        com.apple.AppleMultitouchTrackpad
        com.apple.driver.AppleBluetoothMultitouch.trackpad
        com.apple.symbolichotkeys
    )
    for domain in "${domains[@]}"; do
        if defaults export "$domain" "$BACKUPS/defaults/$domain.plist" >/dev/null 2>&1; then
            : > "$BACKUPS/defaults/$domain.present"
        fi
    done
    if defaults -currentHost export NSGlobalDomain "$BACKUPS/defaults/NSGlobalDomain-currentHost.plist" >/dev/null 2>&1; then
        : > "$BACKUPS/defaults/NSGlobalDomain-currentHost.present"
    fi
    if [[ -d "$HOME/Pictures/Screenshots" ]]; then
        : > "$BACKUPS/screenshots-directory-existed"
    fi

    : > "$STATE_DIR/dotdrop-applied"
    if ! dotdrop install "${DOTDROP_ARGS[@]}" --showdiff --no-prompt; then
        die "Dotdrop installation failed. State and Dotdrop backups were retained for inspection; run the uninstaller to roll back partial changes."
    fi

    if confirm "Apply the repository's macOS system defaults?"; then
        "$REPO_ROOT/tools/macos-defaults"
        : > "$STATE_DIR/system-defaults-applied"
    fi

    # Preserve pre-existing binaries before replacing them with repository builds.
    for tool in theme ws; do
        target="$HOME/.local/bin/$tool"
        if [[ -e "$target" || -L "$target" ]]; then
            cp -p "$target" "$BACKUPS/go-tools/$tool"
            : > "$BACKUPS/go-tools/$tool.present"
        fi
    done
    mkdir -p "$HOME/.local/bin"
    for tool in theme ws; do
        temporary="$(mktemp "$HOME/.local/bin/.$tool.XXXXXX")"
        if ! (cd "$REPO_ROOT/tools/cli" && go build -trimpath -o "$temporary" "./cmd/$tool"); then
            rm -f "$temporary"
            die "Failed to build Go utility: $tool"
        fi
        chmod 755 "$temporary"
        mv -f "$temporary" "$HOME/.local/bin/$tool"
    done

    # Install only plugins declared by the checked-in fish_plugins file.
    # Record the existing plugin set so uninstall removes only additions.
    if command -v fish >/dev/null 2>&1; then
        fish -lc 'functions -q fisher; and fisher list' > "$BACKUPS/fish-plugins-before.txt" 2>/dev/null || : > "$BACKUPS/fish-plugins-before.txt"
        fish -lc 'functions -q fisher; or begin; curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/4.4.8/functions/fisher.fish | source; fisher install jorgebucaran/fisher@4.4.8; end; fisher update'
    fi
else
    : > "$STATE_DIR/dotdrop-applied"
    if ! dotdrop install "${DOTDROP_ARGS[@]}" --showdiff --no-prompt; then
        die "Folio installation failed. Dotdrop backups and state were retained for inspection; run the uninstaller to roll back partial changes."
    fi
fi

: > "$STATE_DIR/installed"
printf '\n%s installation complete.\n' "$MODE"
printf 'State: %s\n' "$STATE_DIR"
printf 'Quickshell itself is not installed by this repository. Install it separately from the QS repository.\n'
