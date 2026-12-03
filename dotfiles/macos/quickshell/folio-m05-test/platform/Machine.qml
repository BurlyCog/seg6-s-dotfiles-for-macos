pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import "../Logic.js" as Logic

QtObject {
    id: machine

    // Battery
    readonly property var cell: UPower.displayDevice

    readonly property var battery: cell.isPresent ? ({
        percent: Math.round(cell.percentage * 100),
        charging: cell.state === UPowerDeviceState.Charging,
        spending: UPower.onBattery,
        low: UPower.onBattery && cell.percentage <= 0.15,
        detail: UPower.onBattery
            ? (cell.timeToEmpty > 0
                ? Logic.lasting(cell.timeToEmpty * 1000) + " left"
                : "on battery")
            : (cell.state === UPowerDeviceState.Charging
                ? (cell.timeToFull > 0
                    ? "full in " + Logic.lasting(cell.timeToFull * 1000)
                    : "charging")
                : (cell.state === UPowerDeviceState.FullyCharged
                    ? "charged"
                    : "plugged in, not charging"))
    }) : null

    // Bluetooth
    readonly property var paired:
        Bluetooth.devices.values.filter(d => d.connected)

    readonly property var bluetooth:
        Bluetooth.defaultAdapter.enabled && paired.length > 0 ? ({
            count: paired.length,
            detail: Logic.list(paired.map(d => d.name))
        }) : null

    // Network and VPN status
    property var network: ({
        up: false,
        word: "offline",
        detail: "no default route"
    })

    property var vpn: null

    function acceptNetworkStatus(text: string): void {
        const lines = text.split(/\r?\n/)
        const marker = lines.find(line =>
            line.startsWith("FOLIO_IFACE=")
        )

        const iface = marker
            ? marker.substring("FOLIO_IFACE=".length).trim()
            : ""

        network = iface ? ({
            up: true,
            word: "online",
            detail: "default route via " + iface
        }) : ({
            up: false,
            word: "offline",
            detail: "no default route"
        })

        const connected = lines.some(line =>
            /\(Connected\)/i.test(line)
        )

        vpn = connected ? ({
            detail: "VPN connected"
        }) : null
    }

    function refreshNetwork(): void {
        if (!networkProcess.running)
            networkProcess.running = true
    }

    property Process networkProcess: Process {
        command: [
            "/bin/sh",
            "-c",
            "iface=$(/sbin/route -n get default 2>/dev/null | /usr/bin/awk '/interface:/{print $2; exit}'); " +
            "printf 'FOLIO_IFACE=%s\\n' \"$iface\"; " +
            "/usr/sbin/scutil --nc list 2>/dev/null"
        ]

        stdout: StdioCollector {
            onStreamFinished:
                machine.acceptNetworkStatus(this.text)
        }

        stderr: StdioCollector {}
    }

    property Timer networkPoll: Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: machine.refreshNetwork()
    }

    // Settings shortcuts
    function open(what: string): void {
        const panes = {
            battery: "x-apple.systempreferences:com.apple.Battery-Settings.extension",
            network: "x-apple.systempreferences:com.apple.wifi-settings-extension",
            vpn: "x-apple.systempreferences:com.apple.NetworkExtensionSettingsUI.NESettingsUIExtension",
            bluetooth: "x-apple.systempreferences:com.apple.BluetoothSettings"
        }

        if (panes[what])
            Quickshell.execDetached(["/usr/bin/open", panes[what]])
    }

    Component.onCompleted: refreshNetwork()
}
