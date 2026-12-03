pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: adapter

    readonly property string executable: "/opt/homebrew/bin/aerospace"

    property var workspaces: []
    property var windows: []
    property var focusedWindow: null

    readonly property string focusedMonitorName: {
        if (focusedWindow && focusedWindow["monitor-name"])
            return focusedWindow["monitor-name"];

        const active = workspaces.find(
            w => w["workspace-is-focused"]
        );

        return active ? active["monitor-name"] : "";
    }

    readonly property var monitors: {
        const result = [];

        for (const workspace of workspaces) {
            const name = workspace["monitor-name"];
            if (!name)
                continue;

            let monitor = result.find(m => m.name === name);

            if (!monitor) {
                monitor = {
                    name: name,
                    activeWorkspace: null
                };
                result.push(monitor);
            }

            if (workspace["workspace-is-visible"]) {
                monitor.activeWorkspace = {
                    name: workspace.workspace
                };
            }
        }

        return result;
    }

    signal snapshotChanged()

    // Accept either a JSON array or a single JSON object.
    function parseList(raw) {
        try {
            const parsed = JSON.parse(raw);

            if (Array.isArray(parsed))
                return parsed;

            return parsed ? [parsed] : [];
        } catch (error) {
            console.warn("AeroSpace: JSON parsing failed:", error);
            return [];
        }
    }

    function acceptWorkspaces(raw) {
        workspaces = parseList(raw);
        snapshotChanged();
    }

    function acceptWindows(raw) {
        windows = parseList(raw);
        snapshotChanged();
    }

function acceptFocusedWindow(raw) {
    if (!raw.trim()) {
        focusedWindow = null;
        snapshotChanged();
        return;
    }


    const result = parseList(raw);
    focusedWindow = result.length > 0 ? result[0] : null;
    snapshotChanged();
}

    // Request fresh snapshots without starting duplicate processes.
    function refresh() {
        if (!workspacesProcess.running)
            workspacesProcess.running = true;

        if (!windowsProcess.running)
            windowsProcess.running = true;

        if (!focusedWindowProcess.running)
            focusedWindowProcess.running = true;
    }

    function handleEvent(data) {
        const line = data.trim();
        if (!line)
            return;

        try {
            JSON.parse(line);
            refreshDebounce.restart();
        } catch (error) {
            console.warn("AeroSpace: invalid event:", line);
        }
    }

    // 1. All workspaces.
    Process {
        id: workspacesProcess

command: [
    adapter.executable,
    "list-workspaces",
    "--all",
    "--format",
    "%{workspace} %{workspace-is-focused} %{workspace-is-visible} %{monitor-id} %{monitor-name} %{workspace-root-container-layout}",
    "--json"
]

        stdout: StdioCollector {
            onStreamFinished: {
                console.log("WORKSPACES:", this.text.length, "bytes");
                adapter.acceptWorkspaces(this.text);
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("Workspaces error:", this.text);
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("Workspaces process failed:", exitCode);
        }
    }

    // 2. All windows.
    Process {
        id: windowsProcess

command: [
    adapter.executable,
    "list-windows",
    "--all",
    "--format",
    "%{window-id} %{app-name} %{app-bundle-id} %{app-pid} %{window-title} %{workspace} %{workspace-is-focused} %{workspace-is-visible} %{monitor-id} %{monitor-name} %{window-is-fullscreen} %{window-layout}",
    "--json"
]

        stdout: StdioCollector {
            onStreamFinished: {
                console.log("WINDOWS:", this.text.length, "bytes");
                adapter.acceptWindows(this.text);
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("Windows error:", this.text);
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("Windows process failed:", exitCode);
        }
    }

    // 3. Currently focused window.
    Process {
        id: focusedWindowProcess

command: [
    adapter.executable,
    "list-windows",
    "--focused",
    "--format",
    "%{window-id} %{app-name} %{app-bundle-id} %{app-pid} %{window-title} %{workspace} %{workspace-is-focused} %{workspace-is-visible} %{monitor-id} %{monitor-name} %{window-is-fullscreen} %{window-layout}",
    "--json"
]

        stdout: StdioCollector {
            onStreamFinished: {
                console.log("FOCUSED WINDOW:", this.text.length, "bytes");
                adapter.acceptFocusedWindow(this.text);
            }
        }

stderr: StdioCollector {
    onStreamFinished: {
        const message = this.text.trim();

        if (message && !message.includes("No window is focused"))
            console.warn("Focused window error:", message);
    }
}

onExited: (exitCode, exitStatus) => {
    if (exitCode !== 0 && exitCode !== 2)
        console.warn("Focused window process failed:", exitCode);
}
    }
    // Coalesce bursts of AeroSpace events.
    Timer {
        id: refreshDebounce
        interval: 60
        repeat: false

        onTriggered: adapter.refresh()
    }

    // Persistent event subscription.
    Process {
        id: subscriptionProcess

        command: [
            adapter.executable,
            "subscribe",
            "--all"
        ]

        running: true

        stdout: SplitParser {
            onRead: data => adapter.handleEvent(data)
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("AeroSpace subscription:", this.text);
            }
        }

        onRunningChanged: {
            if (!running)
                subscriptionRestart.start();
        }
    }

    // Restart subscription if it exits.
    Timer {
        id: subscriptionRestart
        interval: 1500
        repeat: false

        onTriggered: subscriptionProcess.running = true
    }

    Component.onCompleted: refresh()
}
