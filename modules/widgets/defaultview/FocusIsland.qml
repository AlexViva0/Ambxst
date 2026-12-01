pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.theme
import qs.modules.components
import qs.modules.services
import qs.config

// Estado compacto de la isla: anillo con minutos, estado vivo/pausa,
// barra de progreso, tiempo restante y controles rápidos.
Item {
    id: root
    implicitWidth: 480
    implicitHeight: 68

    readonly property color statusColor: FocusService.running ? Colors.primary : Colors.warning
    readonly property bool showCancel: islandHover.hovered || cancelArea.containsMouse

    HoverHandler {
        id: islandHover
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12

        // Anillo circular de progreso
        Item {
            Layout.preferredWidth: 46
            Layout.preferredHeight: 46
            Layout.alignment: Qt.AlignVCenter

            Canvas {
                id: ring
                anchors.fill: parent
                antialiasing: true

                property real animatedProgress: FocusService.progress

                Behavior on animatedProgress {
                    enabled: Config.animDuration > 0
                    NumberAnimation {
                        duration: 400
                        easing.type: Easing.OutCubic
                    }
                }

                onAnimatedProgressChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const c = width / 2;
                    const r = c - 3;
                    ctx.lineWidth = 4;
                    ctx.lineCap = "round";

                    ctx.strokeStyle = Qt.alpha(Colors.overBackground, 0.14);
                    ctx.beginPath();
                    ctx.arc(c, c, r, 0, Math.PI * 2);
                    ctx.stroke();

                    ctx.strokeStyle = root.statusColor;
                    ctx.beginPath();
                    const start = -Math.PI / 2;
                    const sweep = Math.PI * 2 * Math.max(0.02, 1 - animatedProgress);
                    ctx.arc(c, c, r, start, start + sweep, false);
                    ctx.stroke();
                }

                Connections {
                    target: FocusService
                    function onRunningChanged() { ring.requestPaint(); }
                    function onTotalSecsChanged() { ring.requestPaint(); }
                }

                Connections {
                    target: Colors
                    function onPrimaryChanged() { ring.requestPaint(); }
                    function onWarningChanged() { ring.requestPaint(); }
                    function onOverBackgroundChanged() { ring.requestPaint(); }
                }

                Component.onCompleted: requestPaint()
            }

            Text {
                id: minutesText
                anchors.centerIn: parent
                text: FocusService.minutesLeft
                color: Colors.overBackground
                font.family: Config.theme.font
                font.pixelSize: Styling.fontSize(2)
                font.weight: Font.Bold

                SequentialAnimation on opacity {
                    running: !FocusService.running && FocusService.active
                    loops: Animation.Infinite
                    alwaysRunToEnd: false
                    NumberAnimation { to: 0.45; duration: 750; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                }

                onVisibleChanged: {
                    if (FocusService.running)
                        opacity = 1.0;
                }

                Connections {
                    target: FocusService
                    function onRunningChanged() {
                        if (FocusService.running)
                            minutesText.opacity = 1.0;
                    }
                }
            }
        }

        // Centro: título, barra de progreso y subtítulo
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.preferredWidth: 6
                    Layout.preferredHeight: 6
                    radius: 3
                    color: root.statusColor
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: FocusService.title
                    color: Colors.overBackground
                    font.family: Config.theme.font
                    font.pixelSize: Styling.fontSize(1)
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                StyledRect {
                    visible: !FocusService.running
                    variant: "common"
                    radius: Styling.radius(-8)
                    Layout.preferredHeight: 16
                    Layout.preferredWidth: pauseLabel.implicitWidth + 10
                    enableBorder: false

                    Text {
                        id: pauseLabel
                        anchors.centerIn: parent
                        text: "PAUSA"
                        color: Colors.warning
                        font.family: Config.theme.font
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 0.5
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 3
                radius: 2
                color: Qt.alpha(Colors.overBackground, 0.14)

                Rectangle {
                    width: parent.width * FocusService.progress
                    height: parent.height
                    radius: 2
                    color: root.statusColor

                    Behavior on width {
                        enabled: Config.animDuration > 0
                        NumberAnimation {
                            duration: 400
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on color {
                        enabled: Config.animDuration > 0
                        ColorAnimation { duration: 200 }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: FocusService.running
                        ? (FocusService.timeLeftText + " restantes · termina " + FocusService.endsAtText)
                        : ("En pausa · " + FocusService.timeLeftText + " restantes")
                    color: FocusService.running ? Colors.outline : Colors.warning
                    font.family: Config.theme.font
                    font.pixelSize: Styling.fontSize(-3)
                    elide: Text.ElideRight
                }

                Item { Layout.fillWidth: true }

                Text {
                    visible: FocusService.nextTask !== null && FocusService.nextTask.id !== FocusService.taskId
                    text: FocusService.nextTask ? "Sigue: " + FocusService.nextTask.title + (FocusService.nextTask.time ? " " + FocusService.nextTask.time : "") : ""
                    color: Colors.outline
                    font.family: Config.theme.font
                    font.pixelSize: Styling.fontSize(-3)
                    elide: Text.ElideRight
                    Layout.maximumWidth: 145
                }
            }
        }

        // Controles: Cancelar (al hacer hover) + Pausar/Seguir + Listo
        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 6

            StyledRect {
                id: cancelBtn
                variant: cancelArea.containsMouse ? "error" : "common"
                Layout.preferredWidth: root.showCancel ? 28 : 0
                Layout.preferredHeight: 28
                radius: 14
                opacity: root.showCancel ? 1 : 0
                visible: Layout.preferredWidth > 1
                scale: cancelArea.pressed ? 0.9 : 1.0

                Behavior on Layout.preferredWidth {
                    enabled: Config.animDuration > 0
                    NumberAnimation { duration: Config.animDuration / 2; easing.type: Easing.OutCubic }
                }
                Behavior on opacity {
                    enabled: Config.animDuration > 0
                    NumberAnimation { duration: Config.animDuration / 2 }
                }
                Behavior on scale {
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: Icons.cancel
                    font.family: Icons.font
                    font.pixelSize: 13
                    color: cancelArea.containsMouse ? Styling.srItem("error") : Colors.overSurfaceVariant
                }

                MouseArea {
                    id: cancelArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: FocusService.cancel()
                }
            }

            StyledRect {
                variant: pauseArea.containsMouse ? "focus" : "common"
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                scale: pauseArea.pressed ? 0.9 : 1.0

                Behavior on scale {
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: FocusService.running ? Icons.pause : Icons.play
                    font.family: Icons.font
                    font.pixelSize: 15
                    color: Colors.overBackground
                }

                MouseArea {
                    id: pauseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: FocusService.toggle()
                }
            }

            StyledRect {
                variant: doneArea.containsMouse ? "primaryfocus" : "primary"
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                scale: doneArea.pressed ? 0.9 : 1.0

                Behavior on scale {
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: Icons.accept
                    font.family: Icons.font
                    font.pixelSize: 16
                    color: Styling.srItem("primary")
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
}
