pragma Singleton
import QtQuick
import Quickshell.Services.Notifications

QtObject {
    id: notices

    property bool quiet: false
    property var history: []
    property int missed: 0

    readonly property var live: server.trackedNotifications

    function critical(note): bool {
        return note.urgency === NotificationUrgency.Critical;
    }

    function clear(): void {
        history = [];
        missed = 0;
    }

    function forget(index: int): void {
        history = history.filter((_, i) => i !== index);
    }

    property NotificationServer server: NotificationServer {
        onNotification: notification => {
            const isCritical =
                notification.urgency === NotificationUrgency.Critical;

            notices.history = [{
                app: notification.appName || "notification",
                summary: notification.summary,
                body: notification.body,
                icon: notification.appIcon,
                time: Date.now(),
                critical: isCritical
            }].concat(notices.history).slice(0, 40);

            notification.tracked = !notices.quiet;

            if (!notification.tracked)
                notices.missed++;
        }
    }
}
