
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Temporary development path. Update after dotdrop deployment.
    readonly property string executable:
        "/Users/mac/Developer/dotfiles/dotfiles/macos/quickshell/folio-platform-m05/window-geometry"

    property var windows: []

    function refresh() {
        if (!geometryProcess.running)
            geometryProcess.running = true
    }

function geometryFor(windowId) {
    const window = windows.find(w => w.id === Number(windowId))
    if (!window)
        return null

    return {
        id: window.id,
        x: window.x,
        y: window.y,
        width: window.width,
        height: window.height
    }
}

    Process {
        id: geometryProcess

        command: [root.executable]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.windows = JSON.parse(this.text)
                } catch (error) {
                    console.warn("Geometry parsing failed:", error)
                }
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("Geometry helper:", this.text)
            }
        }
    }
}
