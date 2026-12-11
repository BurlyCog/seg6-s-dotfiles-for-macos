pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "platform"

Surface {
    id: ring

    layer: "line"

    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}

    readonly property var focused: RingState.now

    Rectangle {
        x: ring.focused.x - ring.screen.x
        y: ring.focused.y - ring.screen.y
        width: ring.focused.width
        height: ring.focused.height

        visible: RingState.lit &&
                 ring.focused.width > 0 &&
                 ring.focused.height > 0

        color: "transparent"

        border {
            color: "#ff0000"
            width: 3
        }

        radius: 0
        antialiasing: true
    }
}
