import QtQuick
import QtQuick.Layouts
import qs.modules.theme
import qs.modules.services
import qs.config

// Panel al pasar el mouse sobre la isla. Pestañas con datos reales:
//  Hoy    -> tareas pendientes (marcar, iniciar foco, borrar, agregar)
//  Semana -> minutos de foco de los últimos 7 días
//  Foco   -> sesiones de hoy
Item {
    id: root
    implicitWidth: 620
    implicitHeight: 250

    property string tab: "hoy"

    readonly property color ink: "#ffffff"
    readonly property color dim: "#9a9aa2"
    readonly property color card: "#18181b"
    readonly property color accent: "#0a84ff"
    readonly property string fontName: Config.theme.font

    function fmtMin(m) { return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min"; }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // ---- Pestañas ----
        Rectangle {
            Layout.preferredHeight: 28
            Layout.preferredWidth: tabsRow.implicitWidth + 8
            radius: 9
            color: "#1d1d21"
            Row {
                id: tabsRow
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: [{ id: "hoy", label: "Hoy" }, { id: "semana", label: "Semana" }, { id: "foco", label: "Foco" }]
                    delegate: Rectangle {
                        required property var modelData
                        width: tabText.implicitWidth + 22
                        height: 22
                        radius: 7
                        color: root.tab === modelData.id ? "#3a3a40" : "transparent"
                        Text {
                            id: tabText
                            anchors.centerIn: parent
                            text: parent.modelData.label
                            color: root.tab === parent.modelData.id ? root.ink : root.dim
                            font.family: root.fontName
                            font.pixelSize: 12
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tab = parent.modelData.id
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // ---- Tarjeta izquierda: foco actual o resumen de hoy ----
            Rectangle {
                Layout.preferredWidth: 220
                Layout.fillHeight: true
                radius: 16
                color: root.card

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    Text {
                        text: FocusService.active ? FocusService.timeLeftText : FocusService.focusMinutesToday + " min"
                        color: root.ink
                        font.family: root.fontName
                        font.pixelSize: 26
                        font.weight: Font.Bold
                    }
                    Text {
                        text: FocusService.active ? FocusService.title : "de foco hoy · " + FocusService.sessionsToday.length + (FocusService.sessionsToday.length === 1 ? " sesión" : " sesiones")
                        color: FocusService.active ? root.ink : root.dim
                        font.family: root.fontName
                        font.pixelSize: FocusService.active ? 13 : 11
                        font.weight: FocusService.active ? Font.DemiBold : Font.Normal
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: !FocusService.active
                        text: "Toca ▶ en una tarea para empezar " + FocusService.defaultMinutes + " min."
                        color: root.dim
                        font.family: root.fontName
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        visible: FocusService.active
                        spacing: 8
                        Rectangle {
                            Layout.preferredWidth: 84; Layout.preferredHeight: 28; radius: 14
                            color: "#2a2a2f"
                            Text { anchors.centerIn: parent; text: FocusService.running ? "Pausar" : "Seguir"; color: root.ink; font.family: root.fontName; font.pixelSize: 12 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.toggle() }
                        }
                        Rectangle {
                            Layout.preferredWidth: 72; Layout.preferredHeight: 28; radius: 14
                            color: root.accent
                            Text { anchors.centerIn: parent; text: "Listo"; color: "#fff"; font.family: root.fontName; font.pixelSize: 12; font.weight: Font.DemiBold }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.done() }
                        }
                    }
                }
            }

            // ---- Contenido derecho según pestaña ----
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // ===== HOY =====
                ColumnLayout {
                    anchors.fill: parent
                    visible: root.tab === "hoy"
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Siguiente"; color: root.ink; font.family: root.fontName; font.pixelSize: 12; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        Text { text: FocusService.pendingToday.length + " pendientes"; color: root.dim; font.family: root.fontName; font.pixelSize: 11 }
                    }

                    Repeater {
                        model: FocusService.pendingToday.slice(0, 4)
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            radius: 10
                            color: rowArea.containsMouse ? "#1d1d21" : "transparent"

                            MouseArea {
                                id: rowArea
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.NoButton
                            }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 10
                                // círculo: marcar como hecha
                                Rectangle {
                                    Layout.preferredWidth: 16; Layout.preferredHeight: 16; radius: 8
                                    color: checkArea.containsMouse ? row.modelData.color : "transparent"
                                    border.width: 2; border.color: row.modelData.color
                                    MouseArea { id: checkArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.completeTask(row.modelData.id) }
                                }
                                Text {
                                    text: row.modelData.title
                                    color: root.ink
                                    font.family: root.fontName
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text { text: row.modelData.time; color: root.dim; font.family: root.fontName; font.pixelSize: 12 }
                                Text {
                                    visible: rowArea.containsMouse
                                    text: "✕"; color: delArea.containsMouse ? "#e5534b" : root.dim
                                    font.pixelSize: 11
                                    MouseArea { id: delArea; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.removeTask(row.modelData.id) }
                                }
                                Text {
                                    text: Icons.play
                                    font.family: Icons.font
                                    font.pixelSize: 13
                                    color: playArea.containsMouse ? root.accent : root.dim
                                    MouseArea { id: playArea; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.startTask(row.modelData.id) }
                                }
                            }
                        }
                    }

                    Text {
                        visible: FocusService.pendingToday.length === 0
                        text: "Nada pendiente hoy 🎉"
                        color: root.dim
                        font.family: root.fontName
                        font.pixelSize: 13
                        Layout.topMargin: 8
                    }

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 10
                        color: root.card
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8
                            Text { text: Icons.plus; font.family: Icons.font; font.pixelSize: 13; color: root.dim }
                            TextInput {
                                id: newTask
                                Layout.fillWidth: true
                                color: root.ink
                                font.family: root.fontName
                                font.pixelSize: 13
                                clip: true
                                onAccepted: { FocusService.addTask(text); text = ""; }
                                Text {
                                    visible: newTask.text === ""
                                    text: "Agregar tarea (ej. Gimnasio 17:30)"
                                    color: root.dim
                                    font: newTask.font
                                }
                            }
                        }
                    }
                }

                // ===== SEMANA =====
                ColumnLayout {
                    anchors.fill: parent
                    visible: root.tab === "semana"
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Últimos 7 días"; color: root.ink; font.family: root.fontName; font.pixelSize: 12; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.fmtMin(FocusService.weekStats.reduce((a, d) => a + d.minutes, 0)) + " en total"
                            color: root.dim; font.family: root.fontName; font.pixelSize: 11
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8
                        Repeater {
                            model: FocusService.weekStats
                            delegate: ColumnLayout {
                                id: bar
                                required property var modelData
                                readonly property real maxMin: Math.max(30, ...FocusService.weekStats.map(d => d.minutes))
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 4
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: Math.min(34, parent.width)
                                        height: Math.max(4, parent.height * bar.modelData.minutes / bar.maxMin)
                                        radius: 6
                                        color: bar.modelData.today ? root.accent : "#3a3a40"
                                        Behavior on height { NumberAnimation { duration: 250 } }
                                    }
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: bar.modelData.minutes > 0 ? bar.modelData.minutes + "m" : ""
                                    color: root.dim; font.family: root.fontName; font.pixelSize: 10
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: bar.modelData.label
                                    color: bar.modelData.today ? root.ink : root.dim
                                    font.family: root.fontName; font.pixelSize: 11
                                    font.weight: bar.modelData.today ? Font.Bold : Font.Normal
                                }
                            }
                        }
                    }
                }

                // ===== FOCO (sesiones de hoy) =====
                ColumnLayout {
                    anchors.fill: parent
                    visible: root.tab === "foco"
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Sesiones de hoy"; color: root.ink; font.family: root.fontName; font.pixelSize: 12; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        Text { text: root.fmtMin(FocusService.focusMinutesToday); color: root.dim; font.family: root.fontName; font.pixelSize: 11 }
                    }
                    Repeater {
                        model: FocusService.sessionsToday.slice(-5).reverse()
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            spacing: 10
                            Rectangle { Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: 4; color: root.accent }
                            Text { text: modelData.title; color: root.ink; font.family: root.fontName; font.pixelSize: 13; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: Math.round(modelData.secs / 60) + " min"; color: root.dim; font.family: root.fontName; font.pixelSize: 12 }
                            Text { text: Qt.formatTime(new Date(modelData.at), "HH:mm"); color: root.dim; font.family: root.fontName; font.pixelSize: 12 }
                        }
                    }
                    Text {
                        visible: FocusService.sessionsToday.length === 0
                        text: "Aún no hay sesiones hoy."
                        color: root.dim; font.family: root.fontName; font.pixelSize: 13
                        Layout.topMargin: 8
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
