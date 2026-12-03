
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Scope {
    GlobalShortcut {
        name: "folioAsk"
        description: "Open general ask"
        triggerDescription: "Cmd + Space"
        onPressed: ShellState.ask("anything")
    }

    GlobalShortcut {
        name: "folioClipboard"
        description: "Open clipboard"
        triggerDescription: "Alt + Shift + V"
        onPressed: ShellState.ask("clipboard")
    }

    GlobalShortcut {
        name: "folioNext"
        description: "Next workspace"
        triggerDescription: "Alt + `"
        onPressed: ShellState.show("next")
    }

    GlobalShortcut {
        name: "folioPrev"
        description: "Previous workspace"
        triggerDescription: "Alt + Shift + `"
        onPressed: ShellState.show("prev")
    }

    GlobalShortcut {
        name: "folioKeys"
        description: "Toggle key hints"
        triggerDescription: "Alt + /"
        onPressed: {
            ShellState.asking = false;
            ShellState.keys = !ShellState.keys;
        }
    }

    GlobalShortcut {
        name: "folioLock"
        description: "Lock Folio overlay"
        triggerDescription: "Alt + Escape"
        onPressed: {
            ShellState.asking = false;
            ShellState.locked = true;
        }
    }
}
