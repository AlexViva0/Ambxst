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
                height: 64
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: titlebar.bottom
                anchors.topMargin: 8
                visible: NetworkService.wifiStatus === "connected" || NetworkService.wifiStatus === "limited" || NetworkService.networkName !== ""

                readonly property var net: NetworkService.active
                readonly property int strength: net ? net.strength : NetworkService.networkStrength
                readonly property string ssid: net ? net.ssid : NetworkService.networkName

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 12

                    Text {
                        text: currentCard.strength > 80 ? Icons.wifiHigh : currentCard.strength > 55 ? Icons.wifiMedium : currentCard.strength > 30 ? Icons.wifiLow : Icons.wifiNone
                        font.family: Icons.font
                        font.pixelSize: 26
                        color: Styling.srItem("primary")
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: currentCard.ssid
                            font.family: Config.theme.font
                            font.pixelSize: Config.theme.fontSize + 2
                            font.weight: Font.Bold
                            color: Styling.srItem("primary")
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: (NetworkService.wifiStatus === "limited" ? I18n.t("wifi.limited") : I18n.t("wifi.connected"))
                                  + "  ·  " + currentCard.strength + "%"
                                  + (currentCard.net && currentCard.net.is5GHz ? "  ·  5 GHz" : "")
                            font.family: Config.theme.font
                            font.pixelSize: Styling.fontSize(-1)
                            color: Styling.srItem("primary")
                            opacity: 0.8
                            elide: Text.ElideRight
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
