pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.modules.theme
import qs.modules.components
import qs.modules.services
import qs.config

Item {
    id: root

    property int maxContentWidth: 480
    readonly property int contentWidth: Math.min(width, maxContentWidth)
    readonly property real sideMargin: (width - contentWidth) / 2

    Component.onCompleted: {
        // Defer scan to avoid blocking UI initialization
        initialScanTimer.start();
    }

    Timer {
        id: initialScanTimer
        interval: 300
        repeat: false
        onTriggered: NetworkService.rescanWifi()
    }

    // Network list - fills entire width for scroll/drag
    ListView {
        id: networkList
        anchors.fill: parent
        clip: true
        spacing: 4
        cacheBuffer: 1000
        reuseItems: true

        model: NetworkService.friendlyWifiNetworks

        header: Item {
            width: networkList.width
            height: titlebar.height + 8 + (currentCard.visible ? currentCard.height + 8 : 0)

            PanelTitlebar {
                id: titlebar
                width: root.contentWidth
                anchors.horizontalCenter: parent.horizontalCenter
                title: I18n.t("wifi.title")
                statusText: NetworkService.wifiConnecting ? I18n.t("wifi.connecting") : (NetworkService.wifiStatus === "limited" ? I18n.t("wifi.limited") : "")
                statusColor: NetworkService.wifiStatus === "limited" ? Colors.warning : Styling.srItem("overprimary")
                showToggle: true
                toggleChecked: NetworkService.wifiStatus !== "disabled"

                actions: [
                    {
                        icon: Icons.globe,
                        tooltip: I18n.t("wifi.open_portal"),
                        enabled: NetworkService.wifiStatus === "limited",
                        onClicked: function () {
                            NetworkService.openPublicWifiPortal();
                        }
                    },
                    {
                        icon: Icons.popOpen,
                        tooltip: I18n.t("wifi.network_settings"),
                        onClicked: function () {
                            Quickshell.execDetached(["nm-connection-editor"]);
                        }
                    },
                    {
                        icon: Icons.sync,
                        tooltip: I18n.t("wifi.rescan"),
                        enabled: NetworkService.wifiEnabled,
                        loading: NetworkService.wifiScanning || NetworkService.isUpdating,
                        onClicked: function () {
                            NetworkService.rescanWifi();
                        }
                    }
                ]

                onToggleChanged: checked => {
                    NetworkService.enableWifi(checked);
                    if (checked) {
                        NetworkService.rescanWifi();
                    }
                }
            }

            // Red actual: tarjeta fija arriba con el estado de la conexión
            StyledRect {
                id: currentCard
                variant: "primary"
                radius: Styling.radius(4)
                width: root.contentWidth
                height: 68
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: titlebar.bottom
                anchors.topMargin: 8
                visible: NetworkService.wifiStatus === "connected" || NetworkService.wifiStatus === "limited" || NetworkService.networkName !== ""

                readonly property var net: NetworkService.active
                readonly property int strength: net ? net.strength : NetworkService.networkStrength
                readonly property string ssid: net ? net.ssid : NetworkService.networkName
                readonly property color cardInk: Styling.srItem("primary")

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 19
                        color: Qt.alpha(currentCard.cardInk, 0.14)

                        Text {
                            anchors.centerIn: parent
                            text: currentCard.strength > 80 ? Icons.wifiHigh : currentCard.strength > 55 ? Icons.wifiMedium : currentCard.strength > 30 ? Icons.wifiLow : Icons.wifiNone
                            font.family: Icons.font
                            font.pixelSize: 22
                            color: currentCard.cardInk
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: currentCard.ssid
                            font.family: Config.theme.font
                            font.pixelSize: Config.theme.fontSize + 2
                            font.weight: Font.Bold
                            color: currentCard.cardInk
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.preferredHeight: 18
                                Layout.preferredWidth: statusChipText.implicitWidth + 12
                                radius: 9
                                color: Qt.alpha(currentCard.cardInk, 0.16)

                                Text {
                                    id: statusChipText
                                    anchors.centerIn: parent
                                    text: NetworkService.wifiStatus === "limited" ? I18n.t("wifi.limited") : I18n.t("wifi.connected")
                                    font.family: Config.theme.font
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    color: currentCard.cardInk
                                }
                            }

                            Rectangle {
                                Layout.preferredHeight: 18
                                Layout.preferredWidth: strengthChipText.implicitWidth + 10
                                radius: 9
                                color: Qt.alpha(currentCard.cardInk, 0.12)

                                Text {
                                    id: strengthChipText
                                    anchors.centerIn: parent
                                    text: currentCard.strength + "%"
                                    font.family: Config.theme.font
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: currentCard.cardInk
                                }
                            }

                            Rectangle {
                                visible: Boolean(currentCard.net)
                                Layout.preferredHeight: 18
                                Layout.preferredWidth: bandChipText.implicitWidth + 10
                                radius: 9
                                color: Qt.alpha(currentCard.cardInk, 0.12)

                                Text {
                                    id: bandChipText
                                    anchors.centerIn: parent
                                    text: (currentCard.net && currentCard.net.is5GHz) ? "5 GHz" : "2.4 GHz"
                                    font.family: Config.theme.font
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: currentCard.cardInk
                                }
                            }

                            Item { Layout.fillWidth: true }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 16
                        color: Qt.alpha(currentCard.cardInk, disconnectArea.containsMouse ? 0.24 : 0.12)
                        scale: disconnectArea.pressed ? 0.92 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: Icons.wifiX
                            font.family: Icons.font
                            font.pixelSize: 16
                            color: currentCard.cardInk
                        }

                        MouseArea {
                            id: disconnectArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NetworkService.disconnectWifiNetwork()
                        }

                        StyledToolTip {
                            show: disconnectArea.containsMouse
                            tooltipText: I18n.t("wifi.disconnect")
                        }
                    }
                }
            }
        }

        delegate: Item {
            required property var modelData
            width: networkList.width
            height: networkItem.height

            WifiNetworkItem {
                id: networkItem
                width: root.contentWidth
                anchors.horizontalCenter: parent.horizontalCenter
                network: parent.modelData
            }
        }

        // Empty state
        Text {
            anchors.centerIn: parent
            visible: networkList.count === 0 && !NetworkService.wifiScanning
            text: NetworkService.wifiEnabled ? I18n.t("wifi.no_networks") : I18n.t("wifi.disabled")
            font.family: Config.theme.font
            font.pixelSize: Config.theme.fontSize
            color: Colors.overSurfaceVariant
        }
    }
}
