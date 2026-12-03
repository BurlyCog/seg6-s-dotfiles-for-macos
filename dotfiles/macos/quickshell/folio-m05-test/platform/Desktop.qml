
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

DeskState {
    id: desktop

    // --------------------------------------------------
    // Workspaces
    // --------------------------------------------------

    readonly property var workspaces:
        AeroSpaceAdapter.workspaces.map(w => ({
            name: w.workspace,
            monitor: w["monitor-name"] ? {
                name: w["monitor-name"]
            } : null,
            active: w["workspace-is-visible"],
            urgent: false
        }))

    // --------------------------------------------------
    // Focused window and geometry
    // --------------------------------------------------

    inFocus: {
        const focused = AeroSpaceAdapter.focusedWindow

        if (!focused)
            return null

        const geometry = WindowGeometry.geometryFor(
            focused["window-id"]
        )

        if (!geometry)
            return null

        return {
            id: geometry.id,
            x: geometry.x,
            y: geometry.y,
            width: geometry.width,
            height: geometry.height,
            desk: focused.workspace ?? ""
        }
    }

    windowCorner: 10

    readonly property string focusedOutput:
        AeroSpaceAdapter.focusedMonitorName

    // --------------------------------------------------
    // Window and monitor state
    // --------------------------------------------------

    function read(): void {
        const focusedId = Number(
            AeroSpaceAdapter.focusedWindow?.["window-id"] ?? 0
        )

        windows = AeroSpaceAdapter.windows
            .filter(w => w.workspace !== null)
            .map(w => ({
                id: w["window-id"],
                app: w["app-name"],
                title: w["window-title"],
                workspace: w.workspace,
                focused: Number(w["window-id"]) === focusedId,
                urgent: false
            }))

        const seen = {}

        for (const monitor of AeroSpaceAdapter.monitors) {
            if (monitor.activeWorkspace)
                seen[monitor.name] = monitor.activeWorkspace.name
        }

        showing = seen

        settle()
    }

    // --------------------------------------------------
    // AeroSpace commands
    // --------------------------------------------------

    property var actionQueue: []

    function enqueue(args: var): void {
        actionQueue = actionQueue.concat([args])
        runNextCommand()
    }

    function runNextCommand(): void {
        if (actionProcess.running || actionQueue.length === 0)
            return

        const next = actionQueue[0]

        actionQueue = actionQueue.slice(1)

        actionProcess.command = [
            AeroSpaceAdapter.executable,
            ...next
        ]

        actionProcess.running = true
    }

    function goTo(desk: string): void {
        if (!desk)
            return

        enqueue([
            "workspace",
            "--",
            desk
        ])
    }

    function focus(window): void {
        if (!window || window.id === undefined)
            return

        enqueue([
            "focus",
            "--window-id",
            String(window.id)
        ])
    }

    function merge(from: string, onto: string): void {
        if (!from || !onto || from === onto)
            return

        for (const window of AeroSpaceAdapter.windows) {
            if (window.workspace === from) {
                enqueue([
                    "move-node-to-workspace",
                    "--window-id",
                    String(window["window-id"]),
                    "--",
                    onto
                ])
            }
        }
    }

property Process actionProcess: Process {
    command: [AeroSpaceAdapter.executable]

    onExited: (exitCode, exitStatus) => {
        if (exitCode !== 0)
            console.warn("AeroSpace action failed:", exitCode)

        Qt.callLater(desktop.runNextCommand)
    }

    stderr: StdioCollector {
        onStreamFinished: {
            if (this.text.trim())
                console.warn("AeroSpace command:", this.text)
        }
    }
}

    // --------------------------------------------------
    // Refresh and event handling
    // --------------------------------------------------

    property Timer gather: Timer {
        interval: 40
        repeat: false

        onTriggered: desktop.read()
    }

    property Timer geometryGather: Timer {
        interval: 100
        repeat: false

        onTriggered: WindowGeometry.refresh()
    }

property Connections adapterConnections: Connections {
    target: AeroSpaceAdapter
    // keep all existing handlers unchanged
            function onSnapshotChanged() {
            desktop.gather.restart()
            desktop.geometryGather.restart()
        }
}

    Component.onCompleted: {
        AeroSpaceAdapter.refresh()
        WindowGeometry.refresh()

        gather.restart()
        geometryGather.restart()
    }
}
