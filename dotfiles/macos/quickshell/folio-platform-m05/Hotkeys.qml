
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Scope {
    GlobalShortcut {
        name: "folioAsk"
        description: "Open general ask"
        triggerDescription: "Cmd + Enter"
        onPressed: ShellState.ask("anything")
    }

}
