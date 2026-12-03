
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

Scope {
    id: root

    LockAuth {
        id: checker
        config: "screensaver"
    }

    WlSessionLock {
        locked: ShellState.locked

        WlSessionLockSurface {
            id: surface
            color: Theme.bg

            LockFace {
                anchors.fill: parent
                screen: surface.screen
                auth: checker
            }
        }
    }
}
