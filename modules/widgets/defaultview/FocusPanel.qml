pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.theme
import qs.modules.components
import qs.modules.services
import qs.config

// Panel expandido al pasar el mouse sobre la isla de foco.
//  Hoy    -> lista desplazable de tareas pendientes + entrada rápida
//  Semana -> gráfica interactiva de los últimos 7 días
//  Foco   -> historial de sesiones de hoy
Item {
    id: root
    implicitWidth: 640
    implicitHeight: 272

    property string tab: "hoy"
    property int hoveredDayIndex: -1

    readonly property string fontName: Config.theme.font
    readonly property int weekTotal: FocusService.weekStats.reduce((a, d) => a + d.minutes, 0)
    readonly property int weekAvg: Math.round(weekTotal / 7)

    function fmtMin(m) {
        return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min";
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // ---- Barra superior: pestañas animadas + chip resumen de hoy ----
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            StyledRect {
                id: tabBarContainer
                variant: "internalbg"
                Layout.preferredHeight: 30
                Layout.preferredWidth: tabsRow.implicitWidth + 8
                radius: Styling.radius(-6)

                // Indicador deslizante detrás de la pestaña activa
                StyledRect {
                    id: activeTabIndicator
                    variant: "focus"
                    radius: Styling.radius(-8)
                    height: 24
                    y: 3
                    x: {
                        if (root.tab === "hoy") return 4 + tabHoy.x;
                        if (root.tab === "semana") return 4 + tabSemana.x;
                        return 4 + tabFoco.x;
                    }
                    width: {
                        if (root.tab === "hoy") return tabHoy.width;
                        if (root.tab === "semana") return tabSemana.width;
                        return tabFoco.width;
                    }

                    Behavior on x {
                        enabled: Config.animDuration > 0
                        NumberAnimation { duration: Config.animDuration * 0.7; easing.type: Easing.OutCubic }
                    }
                    Behavior on width {
                        enabled: Config.animDuration > 0
                        NumberAnimation { duration: Config.animDuration * 0.7; easing.type: Easing.OutCubic }
                    }
                }

                Row {
                    id: tabsRow
                    anchors.centerIn: parent
                    spacing: 2

                    Item {
                        id: tabHoy
                        width: hoyRow.implicitWidth + 20
                        height: 24

                        Row {
                            id: hoyRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Hoy"
                                color: root.tab === "hoy" ? Colors.overBackground : Colors.outline
                                font.family: root.fontName
                                font.pixelSize: Styling.fontSize(-2)
                                font.weight: root.tab === "hoy" ? Font.DemiBold : Font.Normal
                            }

                            StyledRect {
                                visible: FocusService.pendingToday.length > 0
                                anchors.verticalCenter: parent.verticalCenter
                                variant: root.tab === "hoy" ? "primary" : "common"
                                width: Math.max(16, countBadgeText.implicitWidth + 8)
                                height: 15
                                radius: 8
                                enableBorder: false

                                Text {
                                    id: countBadgeText
                                    anchors.centerIn: parent
                                    text: FocusService.pendingToday.length
                                    color: root.tab === "hoy" ? Styling.srItem("primary") : Colors.overSurfaceVariant
                                    font.family: root.fontName
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tab = "hoy"
                        }
                    }

                    Item {
                        id: tabSemana
                        width: semanaText.implicitWidth + 22
                        height: 24

                        Text {
                            id: semanaText
                            anchors.centerIn: parent
                            text: "Semana"
                            color: root.tab === "semana" ? Colors.overBackground : Colors.outline
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-2)
                            font.weight: root.tab === "semana" ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tab = "semana"
                        }
                    }

                    Item {
                        id: tabFoco
                        width: focoText.implicitWidth + 22
                        height: 24

                        Text {
                            id: focoText
                            anchors.centerIn: parent
                            text: "Foco"
                            color: root.tab === "foco" ? Colors.overBackground : Colors.outline
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-2)
                            font.weight: root.tab === "foco" ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tab = "foco"
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            StyledRect {
                variant: "common"
                Layout.preferredHeight: 28
                Layout.preferredWidth: todayChipRow.implicitWidth + 18
                radius: Styling.radius(-6)

                Row {
                    id: todayChipRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.timer
                        font.family: Icons.font
                        font.pixelSize: 13
                        color: Colors.primary
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Hoy: " + root.fmtMin(FocusService.focusMinutesToday)
                        color: Colors.overSurfaceVariant
                        font.family: root.fontName
                        font.pixelSize: Styling.fontSize(-2)
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // ---- Cuerpo principal ----
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // ---- Tarjeta Hero izquierda ----
            StyledRect {
                variant: "internalbg"
                Layout.preferredWidth: 224
                Layout.fillHeight: true
                radius: Styling.radius(0)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    // Estado superior (activo)
                    RowLayout {
                        visible: FocusService.active
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            Layout.preferredWidth: 7
                            Layout.preferredHeight: 7
                            radius: 4
                            color: FocusService.running ? Colors.primary : Colors.warning
                        }

                        Text {
                            text: FocusService.running ? "En foco" : "En pausa"
                            color: FocusService.running ? Colors.primary : Colors.warning
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-3)
                            font.weight: Font.DemiBold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: Math.round(FocusService.progress * 100) + "%"
                            color: Colors.outline
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-3)
                            font.weight: Font.Bold
                        }
                    }

                    // Cifra principal
                    Text {
                        text: FocusService.active ? FocusService.timeLeftText : (FocusService.focusMinutesToday + " min")
                        color: Colors.overBackground
                        font.family: root.fontName
                        font.pixelSize: 30
                        font.weight: Font.Bold
                    }

                    // Título o resumen
                    Text {
                        text: FocusService.active
                            ? FocusService.title
                            : ("de foco hoy · " + FocusService.sessionsToday.length + (FocusService.sessionsToday.length === 1 ? " sesión" : " sesiones"))
                        color: FocusService.active ? Colors.overSurfaceVariant : Colors.outline
                        font.family: root.fontName
                        font.pixelSize: FocusService.active ? Styling.fontSize(-1) : Styling.fontSize(-3)
                        font.weight: FocusService.active ? Font.DemiBold : Font.Normal
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    // Selector de duración (solo inactivo)
                    RowLayout {
                        visible: !FocusService.active
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        spacing: 4

                        Repeater {
                            model: [15, 25, 45, 60]
                            delegate: StyledRect {
                                id: presetPill
                                required property int modelData
                                readonly property bool selected: FocusService.selectedMinutes === modelData
                                variant: selected ? "primary" : (presetArea.containsMouse ? "focus" : "common")
                                Layout.fillWidth: true
                                Layout.preferredHeight: 24
                                radius: Styling.radius(-8)

                                Text {
                                    anchors.centerIn: parent
                                    text: presetPill.modelData + "m"
                                    color: presetPill.selected ? Styling.srItem("primary") : Colors.overSurfaceVariant
                                    font.family: root.fontName
                                    font.pixelSize: 11
                                    font.weight: presetPill.selected ? Font.Bold : Font.Medium
                                }

                                MouseArea {
                                    id: presetArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: FocusService.selectedMinutes = presetPill.modelData
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // Botón de inicio rápido (inactivo)
                    StyledRect {
                        visible: !FocusService.active
                        variant: quickStartArea.containsMouse ? "primaryfocus" : "primary"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: Styling.radius(-6)
                        scale: quickStartArea.pressed ? 0.96 : 1.0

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
                                font.pixelSize: 13
                                color: Styling.srItem("primary")
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Iniciar foco"
                                color: Styling.srItem("primary")
                                font.family: root.fontName
                                font.pixelSize: Styling.fontSize(-2)
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            id: quickStartArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: FocusService.startQuick()
                        }
                    }

                    // Controles de sesión activa
                    RowLayout {
                        visible: FocusService.active
                        Layout.fillWidth: true
                        spacing: 5

                        StyledRect {
                            variant: extendArea.containsMouse ? "focus" : "common"
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 28
                            radius: Styling.radius(-8)

                            Text {
                                anchors.centerIn: parent
                                text: "+5m"
                                color: Colors.overBackground
                                font.family: root.fontName
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: extendArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: FocusService.extend(5)
                            }
                        }

                        StyledRect {
                            variant: heroPauseArea.containsMouse ? "focus" : "common"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: Styling.radius(-8)

                            Text {
                                anchors.centerIn: parent
                                text: FocusService.running ? "Pausar" : "Seguir"
                                color: Colors.overBackground
                                font.family: root.fontName
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                id: heroPauseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: FocusService.toggle()
                            }
                        }

                        StyledRect {
                            variant: heroDoneArea.containsMouse ? "primaryfocus" : "primary"
                            Layout.preferredWidth: 54
                            Layout.preferredHeight: 28
                            radius: Styling.radius(-8)

                            Text {
                                anchors.centerIn: parent
                                text: "Listo"
                                color: Styling.srItem("primary")
                                font.family: root.fontName
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: heroDoneArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: FocusService.done()
                            }
                        }

                        StyledRect {
                            variant: heroCancelArea.containsMouse ? "error" : "common"
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: Styling.radius(-8)

                            Text {
                                anchors.centerIn: parent
                                text: Icons.cancel
                                font.family: Icons.font
                                font.pixelSize: 12
                                color: heroCancelArea.containsMouse ? Styling.srItem("error") : Colors.outline
                            }

                            MouseArea {
                                id: heroCancelArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: FocusService.cancel()
                            }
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
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Siguiente"
                            color: Colors.overBackground
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-2)
                            font.weight: Font.DemiBold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: FocusService.pendingToday.length + (FocusService.pendingToday.length === 1 ? " pendiente" : " pendientes")
                            color: Colors.outline
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-3)
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: tasksList
                            anchors.fill: parent
                            clip: true
                            spacing: 4
                            boundsBehavior: Flickable.StopAtBounds
                            model: FocusService.pendingToday

                            delegate: StyledRect {
                                id: taskRow
                                required property var modelData
                                width: tasksList.width
                                height: 32
                                radius: Styling.radius(-8)
                                variant: rowHover.hovered ? "common" : "transparent"

                                HoverHandler {
                                    id: rowHover
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    // Círculo para completar
                                    Rectangle {
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        radius: 8
                                        color: checkArea.containsMouse ? taskRow.modelData.color : "transparent"
                                        border.width: 2
                                        border.color: taskRow.modelData.color

                                        Text {
                                            anchors.centerIn: parent
                                            visible: checkArea.containsMouse
                                            text: Icons.accept
                                            font.family: Icons.font
                                            font.pixelSize: 10
                                            color: Colors.background
                                        }

                                        MouseArea {
                                            id: checkArea
                                            anchors.fill: parent
                                            anchors.margins: -3
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: FocusService.completeTask(taskRow.modelData.id)
                                        }
                                    }

                                    Text {
                                        text: taskRow.modelData.title
                                        color: Colors.overBackground
                                        font.family: root.fontName
                                        font.pixelSize: Styling.fontSize(-1)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    StyledRect {
                                        visible: (taskRow.modelData.time || "") !== ""
                                        variant: "common"
                                        Layout.preferredHeight: 18
                                        Layout.preferredWidth: timeBadgeText.implicitWidth + 10
                                        radius: Styling.radius(-8)
                                        enableBorder: false

                                        Text {
                                            id: timeBadgeText
                                            anchors.centerIn: parent
                                            text: taskRow.modelData.time || ""
                                            color: Colors.overSurfaceVariant
                                            font.family: root.fontName
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                        }
                                    }

                                    Text {
                                        visible: rowHover.hovered
                                        text: Icons.trash
                                        font.family: Icons.font
                                        font.pixelSize: 13
                                        color: delArea.containsMouse ? Colors.error : Colors.outline

                                        MouseArea {
                                            id: delArea
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: FocusService.removeTask(taskRow.modelData.id)
                                        }
                                    }

                                    Text {
                                        text: Icons.play
                                        font.family: Icons.font
                                        font.pixelSize: 13
                                        color: playArea.containsMouse ? Colors.primary : Colors.outline

                                        MouseArea {
                                            id: playArea
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: FocusService.startTask(taskRow.modelData.id)
                                        }
                                    }
                                }
                            }
                        }

                        // Estado vacío
                        Column {
                            anchors.centerIn: parent
                            visible: FocusService.pendingToday.length === 0
                            spacing: 4

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Icons.accept
                                font.family: Icons.font
                                font.pixelSize: 20
                                color: Colors.primary
                                opacity: 0.7
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Todo despejado por hoy"
                                color: Colors.outline
                                font.family: root.fontName
                                font.pixelSize: Styling.fontSize(-2)
                            }
                        }
                    }

                    // Entrada de nueva tarea
                    StyledRect {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: Styling.radius(-6)
                        variant: newTask.activeFocus ? "focus" : "internalbg"

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.IBeamCursor
                            onClicked: newTask.forceActiveFocus()
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 8

                            Text {
                                text: Icons.plus
                                font.family: Icons.font
                                font.pixelSize: 13
                                color: newTask.activeFocus ? Colors.primary : Colors.outline
                            }

                            TextInput {
                                id: newTask
                                Layout.fillWidth: true
                                color: Colors.overBackground
                                selectionColor: Colors.primary
                                selectedTextColor: Styling.srItem("primary")
                                font.family: root.fontName
                                font.pixelSize: Styling.fontSize(-1)
                                clip: true

                                onActiveFocusChanged: FocusService.inputFocused = activeFocus

                                Keys.onEscapePressed: {
                                    focus = false;
                                }

                                onAccepted: {
                                    if (text.trim().length > 0) {
                                        FocusService.addTask(text);
                                        text = "";
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: newTask.text === ""
                                    text: "Agregar tarea (ej. Gimnasio 17:30)"
                                    color: Colors.outline
                                    font: newTask.font
                                }
                            }

                            StyledRect {
                                visible: newTask.text.trim().length > 0
                                variant: addBtnArea.containsMouse ? "primaryfocus" : "primary"
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22
                                radius: 11

                                Text {
                                    anchors.centerIn: parent
                                    text: Icons.plus
                                    font.family: Icons.font
                                    font.pixelSize: 11
                                    color: Styling.srItem("primary")
                                }

                                MouseArea {
                                    id: addBtnArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (newTask.text.trim().length > 0) {
                                            FocusService.addTask(newTask.text);
                                            newTask.text = "";
                                        }
                                    }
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

                        Text {
                            text: "Últimos 7 días"
                            color: Colors.overBackground
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-2)
                            font.weight: Font.DemiBold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: {
                                if (root.hoveredDayIndex >= 0 && root.hoveredDayIndex < FocusService.weekStats.length) {
                                    const d = FocusService.weekStats[root.hoveredDayIndex];
                                    return (d.today ? "Hoy" : d.label) + " · " + root.fmtMin(d.minutes);
                                }
                                return "Total: " + root.fmtMin(root.weekTotal) + " · Prom: " + root.weekAvg + "m/día";
                            }
                            color: root.hoveredDayIndex >= 0 ? Colors.primary : Colors.outline
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-3)
                            font.weight: root.hoveredDayIndex >= 0 ? Font.DemiBold : Font.Normal
                        }
                    }

                    StyledRect {
                        variant: "internalbg"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Styling.radius(-4)

                        readonly property real maxMin: Math.max(30, ...FocusService.weekStats.map(d => d.minutes))

                        // Línea sutil del promedio semanal
                        Rectangle {
                            visible: root.weekAvg > 0
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            height: 1
                            color: Qt.alpha(Colors.outline, 0.28)
                            y: Math.max(24, parent.height - 46 - ((parent.height - 62) * root.weekAvg / parent.maxMin))
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            Repeater {
                                model: FocusService.weekStats
                                delegate: ColumnLayout {
                                    id: bar
                                    required property var modelData
                                    required property int index
                                    readonly property real maxMin: Math.max(30, ...FocusService.weekStats.map(d => d.minutes))
                                    readonly property bool hovered: barArea.containsMouse

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 4

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: bar.modelData.minutes > 0 ? bar.modelData.minutes + "m" : "·"
                                        color: bar.hovered ? Colors.overBackground : Colors.outline
                                        font.family: root.fontName
                                        font.pixelSize: 10
                                        font.weight: bar.hovered || bar.modelData.today ? Font.Bold : Font.Normal
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        Rectangle {
                                            anchors.bottom: parent.bottom
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: Math.min(32, parent.width)
                                            height: Math.max(6, parent.height * bar.modelData.minutes / bar.maxMin)
                                            radius: 6
                                            scale: bar.hovered ? 1.05 : 1.0
                                            color: bar.modelData.today
                                                ? (bar.hovered ? Qt.lighter(Colors.primary, 1.15) : Colors.primary)
                                                : Qt.alpha(Colors.primary, bar.hovered ? 0.72 : 0.35)

                                            Behavior on height {
                                                enabled: Config.animDuration > 0
                                                NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
                                            }
                                            Behavior on scale {
                                                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                                            }
                                        }

                                        MouseArea {
                                            id: barArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onEntered: root.hoveredDayIndex = bar.index
                                            onExited: if (root.hoveredDayIndex === bar.index) root.hoveredDayIndex = -1
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: bar.modelData.label
                                        color: bar.modelData.today ? Colors.overBackground : (bar.hovered ? Colors.overSurfaceVariant : Colors.outline)
                                        font.family: root.fontName
                                        font.pixelSize: Styling.fontSize(-3)
                                        font.weight: bar.modelData.today ? Font.Bold : Font.Normal
                                    }
                                }
                            }
                        }
                    }
                }

                // ===== FOCO (sesiones de hoy) =====
                ColumnLayout {
                    anchors.fill: parent
                    visible: root.tab === "foco"
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Sesiones de hoy"
                            color: Colors.overBackground
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-2)
                            font.weight: Font.DemiBold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.fmtMin(FocusService.focusMinutesToday)
                            color: Colors.outline
                            font.family: root.fontName
                            font.pixelSize: Styling.fontSize(-3)
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: sessionsList
                            anchors.fill: parent
                            clip: true
                            spacing: 4
                            boundsBehavior: Flickable.StopAtBounds
                            model: FocusService.sessionsToday.slice().reverse()

                            delegate: StyledRect {
                                required property var modelData
                                width: sessionsList.width
                                height: 32
                                radius: Styling.radius(-8)
                                variant: "common"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredWidth: 7
                                        Layout.preferredHeight: 7
                                        radius: 4
                                        color: Colors.primary
                                    }

                                    Text {
                                        text: modelData.title
                                        color: Colors.overBackground
                                        font.family: root.fontName
                                        font.pixelSize: Styling.fontSize(-1)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    StyledRect {
                                        variant: "internalbg"
                                        Layout.preferredHeight: 18
                                        Layout.preferredWidth: durText.implicitWidth + 10
                                        radius: Styling.radius(-8)
                                        enableBorder: false

                                        Text {
                                            id: durText
                                            anchors.centerIn: parent
                                            text: Math.max(1, Math.round(modelData.secs / 60)) + " min"
                                            color: Colors.primary
                                            font.family: root.fontName
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                        }
                                    }

                                    Text {
                                        text: Qt.formatTime(new Date(modelData.at), "HH:mm")
                                        color: Colors.outline
                                        font.family: root.fontName
                                        font.pixelSize: Styling.fontSize(-3)
                                    }
                                }
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            visible: FocusService.sessionsToday.length === 0
                            spacing: 4

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Icons.timer
                                font.family: Icons.font
                                font.pixelSize: 20
                                color: Colors.outline
                                opacity: 0.7
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Aún no hay sesiones hoy"
                                color: Colors.outline
                                font.family: root.fontName
                                font.pixelSize: Styling.fontSize(-2)
                            }
                        }
                    }
                }
            }
        }
    }
}
