import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string executable:
        "/Users/mac/Developer/dotfiles/dotfiles/macos/quickshell/adapter-test/window-geometry"

    property var windows: []

    signal geometryChanged()

    function refresh() {
        if (!geometryProcess.running)
            geometryProcess.running = true
    }

    function acceptGeometry(raw) {
        try {
            windows = JSON.parse(raw)
            geometryChanged()
        } catch (error) {
            console.warn("Geometry parsing failed:", error)
        }
    }

    function geometryFor(windowId) {
        const window = windows.find(
            w => w.id === Number(windowId)
        )

        if (!window)
            return null

        const screen = Quickshell.screens[0]
        if (!screen)
            return null

        const scale = screen.devicePixelRatio || 1

        return {
            id: window.id,
            x: window.x / scale,
            y: window.y / scale,
            width: window.width / scale,
            height: window.height / scale
        }
    }

    Process {
        id: geometryProcess

        command: [root.executable]

        stdout: StdioCollector {
            onStreamFinished: root.acceptGeometry(this.text)
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("Geometry helper:", this.text)
            }
        }
    }
}
