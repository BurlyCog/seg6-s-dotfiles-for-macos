import QtQuick
import Quickshell
import Quickshell.Wayland

// Folio surfaces use macOS window levels through the fork's layer-shell bridge.
PanelWindow {
    id: surface

    property string layer: "line"
    property bool keyboard: false

    // Notch geometry will be added through an AppKit helper.
    readonly property real notchLeft: 0
    readonly property real notchRight: 0

    WlrLayershell.layer:
        layer === "page" ? WlrLayer.Background :
        layer === "overlay" ? WlrLayer.Top :
        layer === "above" ? WlrLayer.Top :
        layer === "line" ? WlrLayer.Bottom :
        WlrLayer.Bottom

    focusable: keyboard

    visible: layer !== "overlay" || keyboard || lingering.running

    onKeyboardChanged: {
        if (!keyboard)
            lingering.restart()
    }

    Timer {
        id: lingering
        interval: 400
    }
}
