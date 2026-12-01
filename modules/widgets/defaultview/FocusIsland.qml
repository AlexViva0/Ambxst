import QtQuick
import QtQuick.Layouts
import qs.modules.theme
import qs.modules.services
import qs.config

// Estado compacto de la isla: anillo con minutos, título, barra de progreso,
// tiempo restante y botones pausar / listo. Estilo "Dynamic Island".
Item {
    id: root
    implicitWidth: 460
    implicitHeight: 68

    readonly property color ink: "#ffffff"
    readonly property color dim: "#9a9aa2"
    readonly property color accent: "#0a84ff"

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 14

        // Anillo con los minutos que faltan
        Item {
            Layout.preferredWidth: 46
            Layout.preferredHeight: 46
            Layout.alignment: Qt.AlignVCenter

            Canvas {
                id: ring
                anchors.fill: parent
                antialiasing: true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const c = width / 2, r = c - 3;
                    ctx.lineWidth = 4;
                    ctx.lineCap = "round";
                    ctx.strokeStyle = "#2c2c31";
                    ctx.beginPath(); ctx.arc(c, c, r, 0, Math.PI * 2); ctx.stroke();
                    ctx.strokeStyle = "#f2f2f7";
                    ctx.beginPath();
                    const start = -Math.PI / 2;
                    ctx.arc(c, c, r, start, start + Math.PI * 2 * Math.max(0.02, 1 - FocusService.progress), false);
                    ctx.stroke();
                }
                Connections {
                    target: FocusService
                    function onRemainingChanged() { ring.requestPaint(); }
                    function onTotalSecsChanged() { ring.requestPaint(); }
                }
                Component.onCompleted: requestPaint()
            }
            Text {
                anchors.centerIn: parent
                text: FocusService.minutesLeft
                color: root.ink
                font.family: Config.theme.font
                font.pixelSize: 16
                font.weight: Font.Bold
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            Text {
                text: FocusService.title
                color: root.ink
                font.family: Config.theme.font
                font.pixelSize: 15
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 3
                radius: 2
                color: "#2c2c31"
                Rectangle {
                    width: parent.width * FocusService.progress
                    height: parent.height
                    radius: 2
                    color: "#f2f2f7"
                    Behavior on width { NumberAnimation { duration: 400 } }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: FocusService.timeLeftText + " restantes · termina " + FocusService.endsAtText
                    color: root.dim
                    font.family: Config.theme.font
                    font.pixelSize: 11
                }
                Item { Layout.fillWidth: true }
                Text {
                    visible: FocusService.nextTask !== null && FocusService.nextTask.id !== FocusService.taskId
                    text: FocusService.nextTask ? "Sigue: " + FocusService.nextTask.title + (FocusService.nextTask.time ? " " + FocusService.nextTask.time : "") : ""
                    color: root.dim
                    font.family: Config.theme.font
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    Layout.maximumWidth: 150
                }
            }
        }

        // Pausar / reanudar
        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            radius: 17
            color: pauseArea.containsMouse ? "#3a3a40" : "#26262b"
            Text {
                anchors.centerIn: parent
                text: FocusService.running ? Icons.pause : Icons.play
                font.family: Icons.font
                font.pixelSize: 15
                color: root.ink
            }
            MouseArea {
                id: pauseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: FocusService.toggle()
            }
        }

        // Listo
        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            radius: 17
            color: doneArea.containsMouse ? Qt.lighter(root.accent, 1.15) : root.accent
            Text {
                anchors.centerIn: parent
                text: Icons.accept
                font.family: Icons.font
                font.pixelSize: 16
                color: "#ffffff"
            }
            MouseArea {
                id: doneArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: FocusService.done()
            }
        }
    }
}
