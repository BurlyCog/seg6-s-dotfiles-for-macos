import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: surface

    property string layer: "line"
    property bool keyboard: false
    property bool persistent: false

    readonly property real notchLeft: 0
    readonly property real notchRight: 0

WlrLayershell.layer:
    layer === "page" ? WlrLayer.Background :
    layer === "overlay" ? WlrLayer.Overlay :
    (layer === "above" || layer === "line") ? WlrLayer.Top :
    WlrLayer.Bottom

    focusable: keyboard

    visible: layer !== "overlay" || persistent || keyboard || lingering.running

    onKeyboardChanged: {
        if (!keyboard)
            lingering.restart()
    }

    Timer {
        id: lingering
        interval: 400
    }
}
