import QtQuick
import Quickshell
import "platform"

ShellRoot {
    PanelWindow {
        anchors {
            top: true
            left: true
        }

        implicitWidth: 700
        implicitHeight: 260

        color: "#202020"

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            Text {
                color: "white"
                text: "AeroSpace Platform Test"
            }

            Text {
                color: "white"
                text: "Focused output: " + Desktop.focusedOutput
            }

            Text {
                color: "white"
                text: "Focused window: " +
                    (Desktop.inFocus ? Desktop.inFocus.id : "None")
            }

            Text {
                color: "white"
                text: "Workspaces: " +
                    JSON.stringify(Desktop.workspaces.map(w => w.name))
            }

            Text {
                color: "white"
                text: "Windows: " + Desktop.windows.length
            }

            Text {
                color: "white"
                text: "Showing: " + JSON.stringify(Desktop.showing)
            }
        }
    }
}