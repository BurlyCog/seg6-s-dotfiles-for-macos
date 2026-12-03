
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "platform"

QtObject {
    id: root
    property var colors: ({})
    property var who: ({})

    readonly property color bg: colors.bg || "#202020"
    readonly property color fg: colors.fg || "#CEC9BE"
    readonly property color dim: colors.dim || "#A6A3A0"
    readonly property color faint: colors.surface_alt || "#343434"
    readonly property color signal: colors.red || "#D17E7F"

    readonly property string mono: "Departure Mono"
    readonly property string serif: "Newsreader"

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")

    readonly property int tick: 80
    readonly property real step: tick / 1000

    function unit(screen): real {
        return screen ? Math.min(1, screen.height / 1440) : 1;
    }

    function small(screen): int {
        return !screen || screen.height >= 1300 ? 22 : 11;
    }

    property FileView palette: FileView {
        path: root.configHome + "/quickshell/folio/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.colors = JSON.parse(text());
            } catch (error) {
                console.warn("Folio palette:", error);
            }
        }
    }

    property FileView whoFile: FileView {
        path: root.configHome + "/quickshell/folio/who.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.who = JSON.parse(text());
            } catch (error) {
                console.warn("Folio who:", error);
            }
        }
    }
}
