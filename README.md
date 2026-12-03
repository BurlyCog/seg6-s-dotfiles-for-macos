# Folio macOS installer

These scripts install only the two Folio Dotdrop entries:

- `d_folio` -> `~/.config/quickshell/folio`
- `d_folio_platform_macos` -> `~/.config/quickshell/folio/platform`

They do not install the launchd agent, AeroSpace configuration, Karabiner configuration,
fonts, or other application dotfiles.

## Requirements

- macOS
- Dotdrop available as `dotdrop` on PATH
- Repository layout containing `dotfiles/config.yaml`,
  `dotfiles/common/quickshell/folio/`, and
  `dotfiles/macos/quickshell/folio-platform-m05/`

## Install

Place `install-folio-macos.sh` and `uninstall-folio-macos.sh` in the repository root,
then run:

```bash
chmod +x install-folio-macos.sh uninstall-folio-macos.sh
./install-folio-macos.sh
```

The installer previews the two Dotdrop entries, asks for confirmation, and backs up
the entire existing `~/.config/quickshell/folio` directory before changing it.

The backup is stored at:

```text
~/.local/state/folio-macos-dotdrop/
```

If the Folio directory did not exist before installation, uninstall removes the
installed directory instead of restoring one.

## Uninstall / rollback

```bash
./uninstall-folio-macos.sh
```

Uninstall removes the current Folio directory and restores the pre-install copy.
Changes made to Folio after installation are discarded by this exact rollback.

Keep the state directory until you are certain you no longer need rollback.
Do not delete it manually before uninstalling.

## Notes

- Quickshell does not need to be running during installation or uninstallation.
- The scripts do not modify the repository's Dotdrop configuration.
- The scripts do not install or remove the Folio launchd agent.
- The optional `python-magic` warning from Dotdrop does not itself prevent installation.
