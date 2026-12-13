import QtQuick
import Quickshell
import Quickshell.Services.Notifications
pragma Singleton

Singleton {
    id: root

    property var history: []
    property var popups: []
    property bool dnd: Settings.notificationsDnd

    readonly property int count: root.history.length
    readonly property int popupCount: root.popups.length
    readonly property bool silenced: root.dnd || Onyx.gamingActive || (Settings.notificationsDndFullscreen === true && Onyx.fullscreenActive)
    readonly property int criticalCount: root.history.filter((n) => {
        return n && n.urgency === NotificationUrgency.Critical;
    }).length
    readonly property var groupedHistory: {
        if (!Settings.notificationsGrouping)
            return root.history.map((notification) => {
                return { "latest": notification, "count": 1 };
            });
        const groups = [];
        const lookup = new Map();
        for (const notification of root.history) {
            const app = root.appName(notification);
            if (lookup.has(app)) {
                groups[lookup.get(app)].count++;
            } else {
                lookup.set(app, groups.length);
                groups.push({ "latest": notification, "count": 1 });
            }
        }
        return groups;
    }

    Connections {
        target: Settings
        function onNotificationsDndChanged() {
            root.dnd = Settings.notificationsDnd;
        }
    }

    NotificationServer {
        id: server

        bodySupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: true
        imageSupported: true
        actionsSupported: true
        actionIconsSupported: true
        inlineReplySupported: true
        persistenceSupported: true
        keepOnReload: true

        onNotification: (notification) => {
            root.add(notification);
        }
    }

    function add(notification) {
        if (!notification)
            return ;

        notification.tracked = true;
        const app = notification.appName || notification.desktopEntry || "Unknown";
        if (Settings.isMuted(app)) {
            notification.tracked = false;
            return ;
        }
        let list = root.history.slice();
        list.unshift(notification);
        const max = Math.max(5, Settings.notificationsMaxHistory || 60);
        while (list.length > max) {
            const old = list.pop();
            if (old)
                old.tracked = false;
        }
        root.history = list;
        if (!root.silenced) {
            let stack = root.popups.slice();
            stack.unshift(notification);
            if (stack.length > 4)
                stack = stack.slice(0, 4);
            root.popups = stack;
        }
    }

    function dismiss(notification) {
        if (!notification)
            return ;

        root.history = root.history.filter((n) => {
            return n !== notification;
        });
        root.popups = root.popups.filter((n) => {
            return n !== notification;
        });
        try {
            notification.dismiss();
        } catch (error) {
        }
    }

    function dismissPopup(notification) {
        root.popups = root.popups.filter((n) => {
            return n !== notification;
        });
    }

    function clear() {
        const list = root.history.slice();
        root.history = [];
        root.popups = [];
        for (const notification of list) {
            try {
                notification.dismiss();
            } catch (error) {
            }
        }
    }

    function toggleDnd() {
        root.dnd = !root.dnd;
        Settings.set("notificationsDnd", root.dnd);
    }

    function setDnd(value) {
        root.dnd = value === true;
        Settings.set("notificationsDnd", root.dnd);
    }

    function appName(notification) {
        return notification.appName || notification.desktopEntry || "Unknown";
    }

    function appIcon(notification) {
        if (notification.appIcon)
            return notification.appIcon;
        const entry = DesktopEntries.heuristicLookup(root.appName(notification));
        return entry && entry.icon ? entry.icon : "dialog-information";
    }

    function urgency(notification) {
        if (notification.urgency === NotificationUrgency.Critical)
            return "critical";
        if (notification.urgency === NotificationUrgency.Low)
            return "low";
        return "normal";
    }
}
