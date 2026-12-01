pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.theme
import qs.modules.components
import qs.modules.services
import qs.config

// Widget compacto de Foco para el Dashboard (reemplaza la tarjeta vacía debajo del calendario).
StyledRect {
    id: root
    variant: "pane"
    radius: Styling.radius(4)
    Layout.fillWidth: true
    Layout.preferredHeight: 150
    implicitHeight: 150

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Encabezado
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: Icons.timer
                font.family: Icons.font
                font.pixelSize: 15
                color: Colors.primary
            }

            Text {
                text: "Foco"
                color: Colors.overBackground
                font.family: Config.theme.font
                font.pixelSize: Styling.fontSize(-1)
                font.weight: Font.Bold
            }

            Item { Layout.fillWidth: true }

            StyledRect {
                variant: "internalbg"
                Layout.preferredHeight: 20
                Layout.preferredWidth: badgeText.implicitWidth + 12
                radius: Styling.radius(-8)
                enableBorder: false

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: FocusService.active
                        ? FocusService.timeLeftText
                        : (FocusService.focusMinutesToday + "m hoy")
                    color: FocusService.active
                        ? (FocusService.running ? Colors.primary : Colors.warning)
                        : Colors.overSurfaceVariant
                    font.family: Config.theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
        }

        // Estado ACTIVO
        ColumnLayout {
            visible: FocusService.active
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: FocusService.title
                color: Colors.overSurfaceVariant
                font.family: Config.theme.font
                font.pixelSize: Styling.fontSize(-2)
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 4
                radius: 2
                color: Qt.alpha(Colors.overBackground, 0.14)

                Rectangle {
                    width: parent.width * FocusService.progress
                    height: parent.height
                    radius: 2
                    color: FocusService.running ? Colors.primary : Colors.warning

                    Behavior on width {
                        enabled: Config.animDuration > 0
                        NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                StyledRect {
                    variant: widgetPauseArea.containsMouse ? "focus" : "common"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    radius: Styling.radius(-6)

                    Text {
                        anchors.centerIn: parent
                        text: FocusService.running ? "Pausar" : "Seguir"
                        color: Colors.overBackground
                        font.family: Config.theme.font
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: widgetPauseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: FocusService.toggle()
                    }
                }

                StyledRect {
                    variant: widgetExtendArea.containsMouse ? "focus" : "common"
                    Layout.preferredWidth: 42
                    Layout.preferredHeight: 28
                    radius: Styling.radius(-6)

                    Text {
                        anchors.centerIn: parent
                        text: "+5m"
                        color: Colors.overBackground
                        font.family: Config.theme.font
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: widgetExtendArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: FocusService.extend(5)
                    }
                }

                StyledRect {
                    variant: widgetDoneArea.containsMouse ? "primaryfocus" : "primary"
                    Layout.preferredWidth: 58
                    Layout.preferredHeight: 28
                    radius: Styling.radius(-6)

                    Text {
                        anchors.centerIn: parent
                        text: "Listo"
                        color: Styling.srItem("primary")
                        font.family: Config.theme.font
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }

                    MouseArea {
                        id: widgetDoneArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: FocusService.done()
                    }
                }
            }
        }

        // Estado INACTIVO
        ColumnLayout {
            visible: !FocusService.active
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: FocusService.nextTask
                    ? ("Siguiente: " + FocusService.nextTask.title + (FocusService.nextTask.time ? " · " + FocusService.nextTask.time : ""))
                    : "Sin tareas pendientes"
                color: Colors.overSurfaceVariant
                font.family: Config.theme.font
                font.pixelSize: Styling.fontSize(-2)
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [15, 25, 45]
                    delegate: StyledRect {
                        id: durBtn
                        required property int modelData
                        readonly property bool selected: FocusService.selectedMinutes === modelData
                        variant: selected ? "primary" : (durArea.containsMouse ? "focus" : "common")
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        radius: Styling.radius(-8)

                        Text {
                            anchors.centerIn: parent
                            text: durBtn.modelData + "m"
                            color: durBtn.selected ? Styling.srItem("primary") : Colors.overSurfaceVariant
                            font.family: Config.theme.font
                            font.pixelSize: 11
                            font.weight: durBtn.selected ? Font.Bold : Font.Medium
                        }

                        MouseArea {
                            id: durArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: FocusService.selectedMinutes = durBtn.modelData
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            StyledRect {
                variant: startFocusArea.containsMouse ? "primaryfocus" : "primary"
                Layout.fillWidth: true
                Layout.preferredHeight: 30
                radius: Styling.radius(-6)
                scale: startFocusArea.pressed ? 0.96 : 1.0

                Behavior on scale {
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.play
                        font.family: Icons.font
                        font.pixelSize: 12
                        color: Styling.srItem("primary")
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Iniciar foco"
                        color: Styling.srItem("primary")
                        font.family: Config.theme.font
                        font.pixelSize: Styling.fontSize(-2)
                        font.weight: Font.Bold
                    }
                }

                MouseArea {
                    id: startFocusArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        FocusService.startQuick();
                        Visibilities.setActiveModule("");
                    }
                }
            }
        }
    }
}
