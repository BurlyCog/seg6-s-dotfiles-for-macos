pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "RailLogic.js" as RailLogic
import "Logic.js" as Logic
import "platform"

Surface {
    id: line
    layer: "underNotifications"
    readonly property real u: Theme.unit(screen)
    readonly property string here: Desktop.showing[screen.name] ?? ""
    readonly property var desks: RailLogic.workspaceNames(Desktop.workspaces, screen.name, Desktop.occupied)
    readonly property var player: Media.player
    property string tip: ""
    property real tipX: 0
    property bool calendar: false
    property date month: new Date()
    readonly property real room: width - 32 * u
    function say(word, text: string): void {
        tip = word.hovered ? text : "";
        if (word.hovered)
            tipX = word.mapToItem(null, word.width / 2, 0).x;
    }

    mask: Region {
    Region {
        item: deskRow
    }
    Region {
        item: status
    }
    }

    anchors {
        left: true
        right: true
        top: true
    }
    margins {
        top: 0
    }
    implicitHeight: 45 * u

    color: Theme.bg

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    onDesksChanged: Desktop.noteWaiting(Desktop.workspaces.filter(w => w.urgent).map(w => w.name))

    Row {
        id: deskRow
        x: 30 * line.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14 * line.u
        Repeater {
            id: deskItems
            model: line.desks
            Item {
                id: desk
                required property string modelData
                readonly property bool current: modelData === line.here
                readonly property var entry: Desktop.workspaces.find(w => w.name === modelData)
                width: label.width
                height: label.height
                Row {
                    id: label
                    spacing: 4 * line.u
                    Text {
                        text: desk.modelData
                        color: name.color
                        font {
                            family: Theme.mono
                            pixelSize: 11
                        }
                    }
                    Small {
                        id: name
                        screen: line.screen
                        lit: desk.current || !!desk.entry?.urgent
                        text: Logic.deskName(Desktop.windows, desk.modelData)
                    }
                    Rectangle {
                        visible: !!desk.entry?.urgent
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8 * line.u
                        height: width
                        radius: width / 2
                        color: Theme.signal
                        SequentialAnimation on opacity {
                            running: !!desk.entry?.urgent
                            loops: Animation.Infinite
                            NumberAnimation {
                                to: 0.25
                                duration: 900
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                to: 1
                                duration: 900
                                easing.type: Easing.InOutSine
                            }
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5 * line.u
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Desktop.goTo(desk.modelData)
                }
            }
        }
    }

    Rectangle {
        readonly property Item under: {
            line.desks;
            return deskItems.count > 0 ? deskItems.itemAt(line.desks.indexOf(line.here)) : null;
        }
        visible: under !== null
        x: deskRow.x + (under ? under.x : 0)
        y: deskRow.y + deskRow.height + 3 * line.u
        width: under ? under.width : 0
        height: 1
        color: Theme.fg
        Behavior on x {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }

    Row {
        id: status
        anchors {
            right: parent.right
            rightMargin: 30 * line.u
            verticalCenter: parent.verticalCenter
        }
        spacing: 12 * line.u
        Row {
            visible: line.player !== null
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6 * line.u
            Small {
                id: playWord
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                lit: false
                text: line.player?.isPlaying ? "playing" : "paused"
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 10 * line.u
                height: width
                radius: width / 2
                color: line.player?.isPlaying ? Theme.fg : "transparent"
                border {
                    width: 1
                    color: Theme.fg
                }
            }
            Small {
                anchors.baseline: playWord.baseline
                screen: line.screen
                link: true
                width: Math.max(0, Math.min(implicitWidth, 300 * line.u, line.room - rest.width - status.spacing - playWord.width - 24 * line.u))
                elide: Text.ElideRight
                text: line.player?.trackTitle || line.player?.identity || ""
                onPressed: event => {
                    if (event.button === Qt.RightButton)
                        line.player.next();
                    else if (event.button === Qt.MiddleButton)
                        line.player.previous();
                    else
                        line.player.togglePlaying();
                }
            }
        }
        Row {
            id: rest
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12 * line.u
            Small {
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                lit: !Sound.muted
                text: Sound.available ? (Sound.muted ? "muted" : "vol " + Math.round(Sound.volume * 100)) : "vol —"
                onPressed: event => {
                    if (event.button === Qt.RightButton)
                        Sound.openMixer();
                    else if (Sound.available)
                        Sound.setMuted(!Sound.muted);
                }
                property real turned: 0
                onWheeled: event => {
                    if (!Sound.available)
                        return;
                    turned += event.angleDelta.y;
                    const notches = turned > 0 ? Math.floor(turned / 120) : Math.ceil(turned / 120);
                    if (notches === 0)
                        return;
                    turned -= notches * 120;
                    Sound.setVolume(Math.max(0, Math.min(Sound.loudest, Math.round(Sound.volume * 100 + notches * 2) / 100)));
                }
            }
            Small {
                id: netWord
                visible: Machine.network !== null
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                lit: Machine.network?.up ?? false
                color: Machine.network && !Machine.network.up ? Theme.signal : (lit ? Theme.fg : Theme.dim)
                text: Machine.network?.word ?? ""
                onHoveredChanged: line.say(netWord, Machine.network?.detail ?? "")
                onPressed: Machine.open("network")
            }
            Small {
                id: batteryWord
                visible: Machine.battery !== null
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                lit: Machine.battery?.spending ?? false
                color: Machine.battery?.low ? Theme.signal : (lit ? Theme.fg : Theme.dim)
                text: Machine.battery ? "bat " + Machine.battery.percent + (Machine.battery.charging ? "+" : "") : ""
                onHoveredChanged: line.say(batteryWord, Machine.battery?.detail ?? "")
                onPressed: Machine.open("battery")
            }
            Small {
                screen: line.screen
                link: true
                lit: false
                text: Qt.locale("C").toString(clock.date, "ddd d MMM")
                onPressed: time.pressed(null)
            }
            Small {
                id: time
                screen: line.screen
                link: true
                lit: false
                text: Qt.formatDateTime(clock.date, "HH:mm:ss")
                onPressed: {
                    line.month = new Date();
                    line.calendar = !line.calendar;
                }
            }
        }
    }

    Sheet {
        id: almanac
        readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
        readonly property real cell: 3 * Theme.small(line.screen)
        anchor.window: line
        anchor.rect.x: Math.round(line.width - implicitWidth - 16 * line.u)
        anchor.rect.y: Math.round(line.height + 6 * line.u)
        visible: line.calendar
        pad: 22 * line.u
        onVisibleChanged: {
            if (!visible)
                line.calendar = false;
        }
        Column {
            spacing: 12 * line.u
            Row {
                spacing: 24 * line.u
                Small {
                    screen: line.screen
                    link: true
                    width: almanac.cell * 5
                    text: Qt.formatDate(line.month, "MMMM yyyy")
                    onPressed: line.month = new Date()
                }
                Small {
                    screen: line.screen
                    link: true
                    text: "←"
                    onPressed: line.month = new Date(line.month.getFullYear(), line.month.getMonth() - 1, 1)
                }
                Small {
                    screen: line.screen
                    link: true
                    text: "→"
                    onPressed: line.month = new Date(line.month.getFullYear(), line.month.getMonth() + 1, 1)
                }
            }
            Row {
                Repeater {
                    model: 8
                    Small {
                        required property int index
                        screen: line.screen
                        lit: false
                        width: almanac.cell
                        horizontalAlignment: Text.AlignRight
                        text: index === 0 ? "wk" : Qt.locale("C").dayName((almanac.firstDay + index - 1) % 7, Locale.ShortFormat).slice(0, 2)
                    }
                }
            }
            Column {
                spacing: 6 * line.u
                Repeater {
                    model: RailLogic.monthWeeks(line.month.getFullYear(), line.month.getMonth(), almanac.firstDay, clock.date)
                    Row {
                        id: week
                        required property var modelData
                        Small {
                            screen: line.screen
                            lit: false
                            opacity: 0.6
                            width: almanac.cell
                            horizontalAlignment: Text.AlignRight
                            text: week.modelData.week
                        }
                        Repeater {
                            model: week.modelData.days
                            Item {
                                id: day
                                required property var modelData
                                width: almanac.cell
                                height: number.height
                                Rectangle {
                                    visible: day.modelData.today
                                    anchors.right: parent.right
                                    anchors.rightMargin: -5 * line.u
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: number.implicitWidth + 10 * line.u
                                    height: parent.height + 6 * line.u
                                    color: Theme.fg
                                }
                                Small {
                                    id: number
                                    screen: line.screen
                                    width: parent.width
                                    horizontalAlignment: Text.AlignRight
                                    color: day.modelData.today ? Theme.bg : (day.modelData.inMonth ? Theme.fg : Theme.faint)
                                    text: day.modelData.day
                                }
                            }
                        }
                    }
                }
            }
            Small {
                screen: line.screen
                lit: false
                text: Qt.formatDateTime(clock.date, "dddd d MMMM") + " · week " + RailLogic.isoWeek(clock.date)
            }
        }
    }

    PopupWindow {
        anchor.window: line
        anchor.rect.x: Math.round(Math.max(8, Math.min(line.width - implicitWidth - 8, line.tipX - implicitWidth / 2)))
        anchor.rect.y: line.height
        implicitWidth: Math.ceil(name.implicitWidth + 28 * line.u)
        implicitHeight: Math.ceil(name.implicitHeight + 18 * line.u)
        visible: line.tip.length > 0 && ShellState.menuItem === null
        color: Theme.bg
        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            border {
                width: 1
                color: Theme.faint
            }
        }
        Small {
            id: name
            anchors.centerIn: parent
            screen: line.screen
            text: line.tip
        }
    }
}
