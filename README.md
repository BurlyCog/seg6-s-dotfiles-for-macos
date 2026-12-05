# Seg6 Dotfiles

A configuration repository for macOS and Arch Linux. On macOS, it installs application configuration and Folio's Quickshell configuration; it does **not** install, build, sign, or launch Quickshell.

## Overview

The macOS installer provides two installation modes:

- **Full** — application configuration, Folio, platform adapters, fonts, Homebrew packages, macOS defaults (with a separate confirmation), and the repository's Go utilities.
- **Folio** — only Folio's shared configuration, macOS platform adapter, and macOS-specific `Page.qml`. It does not install the full Brewfile or configure Kitty, Fish, AeroSpace, or Karabiner.

Quickshell is a separate project and must be installed separately from the QS repository. Install and manage its runtime, signing, app bundle, and startup service there.

## Screenshots

<!-- Add screenshots here. -->

## Prerequisites

- macOS (Apple Silicon or Intel)
- Git
- Homebrew for full installation
- Dotdrop available as `dotdrop` on PATH
- AeroSpace for the full desktop setup
- Karabiner-Elements for the configured keyboard mappings

The full Homebrew bundle installs the repository's declared command-line tools and applications, including Dotdrop, Fish, Kitty, Helix, tmux, AeroSpace, and Karabiner-Elements. Folio mode requires Dotdrop only.

## macOS setup

### Homebrew

Install Homebrew from [brew.sh](https://brew.sh/). The full installer checks for it and applies `packages/Brewfile`.

### AeroSpace

The full bundle installs AeroSpace. Grant the required macOS Accessibility and other permissions when macOS prompts you. Review AeroSpace's own documentation for current permission requirements.

### Karabiner

The full bundle installs Karabiner-Elements. Approve its macOS background and input-monitoring permissions as prompted, then verify the configured profile in Karabiner-Elements.

### Permissions and system settings

The installer previews Dotdrop changes before applying them. Full mode separately asks before applying `tools/macos-defaults`. That script changes keyboard repeat, trackpad, Finder, Dock, menu bar, Spotlight, and screenshot settings. 
- Review the script before accepting. 
- Disable Transparency in Macos.

## Installation

Run from the repository root:

### Full installation

```bash
chmod +x install-macos.sh uninstall-macos.sh
./install-macos.sh full
```

The full installer checks prerequisites, installs the Homebrew bundle, previews the macOS Dotdrop profile, applies it after confirmation, optionally applies macOS defaults, builds the `theme` and `ws` Go utilities, and updates Fish plugins.

### Folio-only installation

```bash
chmod +x install-macos.sh uninstall-macos.sh
./install-macos.sh folio
```

This applies only:

- `d_folio` — shared Folio configuration
- `d_folio_platform_macos` — macOS platform adapter
- `f_folio_page_macos` — macOS-specific page implementation

The platform adapter supplies macOS implementations for the platform-facing Folio modules. Quickshell itself must already be installed separately.

## Launching Folio

Install and configure Quickshell from the separate QS repository. That project owns the Quickshell app bundle, signing identity, runtime process, and startup service. This repository only supplies Folio's configuration under `~/.config/quickshell/folio`.

## Updating

Update the repository checkout, inspect its changes, then rerun the mode you originally installed:

```bash
git pull --ff-only
./install-macos.sh full
# or
./install-macos.sh folio
```

Do not run the legacy `install` or `bootstrap` entry points on macOS; use `install-macos.sh`.

## Uninstallation

```bash
./uninstall-macos.sh
```

The uninstaller reads the recorded installation mode and profile, previews Dotdrop's uninstall operation, and restores Dotdrop-managed files from Dotdrop's own backups. Full mode also restores the system-defaults domain snapshots and pre-existing Go binaries, and removes Fish plugins added by the installer.

Homebrew packages and applications are intentionally left installed. Removing them automatically could break other software or remove packages that were already present.

Installation state is stored at:

```
~/.local/state/seg6-dotfiles/
├── installation-mode
├── repository-root
├── installed-profile
└── backups/
```

Keep this directory until you are certain you no longer need rollback. Do not delete it manually before uninstalling.

**System-defaults rollback note:** the installer snapshots the affected defaults domains before changing them. Uninstall restores those domain snapshots, so changes made later to keys within those same domains may also be reverted. Review the snapshot and keep any later preference changes you want before uninstalling.

## Troubleshooting

- **Dotdrop not found:** install it with Homebrew (`brew install dotdrop`) or make the existing executable available on PATH.
- **Folio does not appear:** confirm Quickshell is installed and running from the QS repository, and that its config path is `~/.config/quickshell/folio`.
- **AeroSpace or Karabiner permissions:** open macOS System Settings → Privacy & Security and approve the permissions requested by each application.
- **Installer says state already exists:** inspect `~/.local/state/seg6-dotfiles/`; complete the matching uninstall or preserve the state directory before retrying.
- **Dotdrop backup unavailable:** do not delete the state directory or overwrite the Dotdrop work directory. Inspect Dotdrop's backup database and recover it before proceeding.
