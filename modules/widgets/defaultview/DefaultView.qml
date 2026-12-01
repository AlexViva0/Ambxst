import QtQuick
import Quickshell.Services.Mpris
import qs.modules.theme
import qs.modules.services
import qs.modules.notch
import qs.modules.components
import qs.config

Item {
    id: root
    anchors.top: parent.top
    focus: false

    // Layout constants
    readonly property int notificationPadding: 16
    readonly property int notificationPaddingBottom: Config.notchTheme === "island" ? 20 : 16
    readonly property int notificationPaddingTop: 8

    // State
    readonly property bool hasActiveNotifications: Notifications.popupList.length > 0
    readonly property var activePlayer: MprisController.activePlayer
    property bool notchHovered: false
    property bool parentHoverActive: false
    property bool isNavigating: false

    // Position detection
    readonly property string notchPosition: Config.notchPosition ?? "top"
    readonly property bool isBottom: notchPosition === "bottom"

    HoverHandler {
        id: contentHoverHandler
    }

    readonly property bool expandedState: contentHoverHandler.hovered || notchHovered || parentHoverActive || isNavigating || Visibilities.playerMenuOpen

    property bool mediaHoverExpanded: false

    // --- Modo foco (estilo isla con temporizador) ---
    readonly property bool focusMode: FocusService.active && !hasActiveNotifications
    readonly property bool focusPanelOpen: focusMode && (expandedState || FocusService.inputFocused) && !(Config.notch.disableHoverExpansion ?? true)
    readonly property real focusIslandHeight: 68
    readonly property real focusPanelHeight: 272

    Timer {
        id: mediaHoverTimer
        interval: 1000
        running: expandedState && activePlayer !== null && !hasActiveNotifications && !mediaHoverExpanded && !(Config.notch.disableHoverExpansion ?? true)
        onTriggered: mediaHoverExpanded = true
    }

    onExpandedStateChanged: {
        if (!expandedState) {
            mediaHoverExpanded = false;
        }
    }

    onActivePlayerChanged: {
        if (!activePlayer) {
            mediaHoverExpanded = false;
        }
    }

    property real mainRowMargin: 16

    Behavior on mainRowMargin {
        enabled: Config.animDuration > 0
        NumberAnimation {
            duration: Config.animDuration
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }

    // Computed dimensions
    readonly property real mainRowContentWidth: 200 + userInfo.width + separator1.width + separator2.width + focusButton.width + notifIndicator.width + (mainRow.spacing * 5) + mainRowMargin
    readonly property real mainRowHeight: Config.showBackground ? (Config.notchTheme === "island" ? 36 : 44) : (Config.notchTheme === "island" ? 36 : 40)
    readonly property real notificationMinWidth: expandedState ? 420 : 320
    readonly property real notificationContainerHeight: notificationView.implicitHeight + notificationPaddingTop + notificationPaddingBottom

    implicitWidth: Math.round(focusMode ? (focusPanelOpen ? 640 : 480) : ((hasActiveNotifications || mediaHoverExpanded) ? Math.max(notificationMinWidth + (notificationPadding * 2), mainRowContentWidth) : mainRowContentWidth))

    implicitHeight: focusMode ? focusIslandHeight + (focusPanelOpen ? focusPanelHeight : 0) : (hasActiveNotifications ? mainRowHeight + notificationContainerHeight : mainRowHeight)

    Behavior on implicitHeight {
        enabled: Config.animDuration > 0
        NumberAnimation {
            duration: Config.animDuration
            easing.type: Easing.OutBack
            easing.overshoot: 1.1
        }
    }

    Behavior on implicitWidth {
        enabled: Config.animDuration > 0
        NumberAnimation {
            duration: Config.animDuration
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }

    Keys.onPressed: event => {
        if (expandedState && activePlayer) {
            if (event.key === Qt.Key_Space) {
                activePlayer.togglePlaying();
                event.accepted = true;
            } else if (event.key === Qt.Key_Left && activePlayer.canSeek) {
                activePlayer.position = Math.max(0, activePlayer.position - 10);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right && activePlayer.canSeek) {
                activePlayer.position = Math.min(activePlayer.length, activePlayer.position + 10);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up && activePlayer.canGoPrevious) {
                activePlayer.previous();
                event.accepted = true;
            } else if (event.key === Qt.Key_Down && activePlayer.canGoNext) {
                activePlayer.next();
                event.accepted = true;
            }
        }
    }

    Column {
        anchors.fill: parent
        spacing: 0

        // If bottom position, we populate content bottom-up.
        // But Column fills top-down. 
        // We can move the mainRow to the bottom of this Column or use a different layout strategy.
        // Easiest is to reverse the visual order by using move property or just conditionally rendering order? 
        // QML items can be reordered visually? No.
        // We can use States or just conditional anchoring if not using Column.
        // But this uses Column.

        // Reorder children based on position:
        // Top: mainRow then notificationContainer
        // Bottom: notificationContainer then mainRow
        
        // Since we cannot dynamically reorder children in a Column easily without Repeater/Loader tricks,
        // we can use Item + Anchors instead of Column for full control.
        
    }

    Item {
        anchors.fill: parent

        FocusIsland {
            id: focusIsland
            visible: root.focusMode
            width: parent.width
            height: root.focusIslandHeight
            anchors.top: parent.top
        }

        FocusPanel {
            id: focusPanel
            visible: root.focusPanelOpen
            opacity: root.focusPanelOpen ? 1 : 0
            width: parent.width
            height: root.focusPanelHeight
            anchors.top: focusIsland.bottom
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        // mainRow container
        Row {
            id: mainRow
            visible: !root.focusMode
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: isBottom ? undefined : parent.top
            anchors.bottom: isBottom ? parent.bottom : undefined
            width: parent.width - mainRowMargin
            height: mainRowHeight
            spacing: 4
            z: 2 // Ensure it stays above notifications if overlap occurs (though they shouldn't)

            UserInfo {
                id: userInfo
                anchors.verticalCenter: parent.verticalCenter
            }

            Separator {
                id: separator1
                vert: true
                anchors.verticalCenter: parent.verticalCenter
            }

            CompactPlayer {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - userInfo.width - separator1.width - separator2.width - focusButton.width - notifIndicator.width - (parent.spacing * 5)
                height: 32
                player: activePlayer
                notchHovered: expandedState
            }

            Separator {
                id: separator2
                vert: true
                anchors.verticalCenter: parent.verticalCenter
            }

            Item {
                id: focusButton
                implicitWidth: 24
                implicitHeight: 24
                width: 24
                height: 24
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.centerIn: parent
                    text: Icons.timer
                    font.family: Icons.font
                    font.pixelSize: 16
                    color: focusBtnArea.containsMouse ? Colors.primary : Colors.overBackground

                    Behavior on color {
                        enabled: Config.animDuration > 0
                        ColorAnimation { duration: Config.animDuration / 2 }
                    }
                }

                Rectangle {
                    visible: FocusService.pendingToday.length > 0
                    width: 5
                    height: 5
                    radius: 3
                    color: Colors.primary
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 2
                    anchors.rightMargin: 2
                }

                MouseArea {
                    id: focusBtnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: FocusService.startQuick()
                }
            }

            NotificationIndicator {
                id: notifIndicator
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Notification container with its own padding
        Item {
            id: notificationContainer
            width: parent.width
            height: hasActiveNotifications ? notificationContainerHeight : 0
            visible: hasActiveNotifications
            
            // Position relative to mainRow
            anchors.top: isBottom ? undefined : mainRow.bottom
            anchors.bottom: isBottom ? mainRow.top : undefined
            
            NotchNotificationView {
                id: notificationView
                anchors.fill: parent
                // Invert padding based on position? Or keep as is?
                // If bottom, "top" margin is visually the one close to mainRow?
                // Let's keep padding consistent for now, but ensure proper spacing.
                anchors.topMargin: notificationPaddingTop
                anchors.leftMargin: notificationPadding
                anchors.rightMargin: notificationPadding
                anchors.bottomMargin: notificationPaddingBottom
                visible: hasActiveNotifications
                opacity: visible ? 1 : 0
                notchHovered: expandedState
                onIsNavigatingChanged: root.isNavigating = isNavigating

                Behavior on opacity {
                    enabled: Config.animDuration > 0
                    NumberAnimation {
                        duration: Config.animDuration
                        easing.type: Easing.OutQuart
                    }
                }
            }
        }
    }
}
