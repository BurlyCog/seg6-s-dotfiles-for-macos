pragma ComponentBehavior: Bound
import QtQuick
import ".."

Rectangle {
    id: strip

    property var screen
    readonly property real u: Theme.unit(screen)
    readonly property var items: []

    signal tipped(string text, real x)

    visible: false
    width: 0
    height: 0
    color: "transparent"
}
