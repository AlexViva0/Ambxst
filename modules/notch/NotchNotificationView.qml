import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.modules.theme
import qs.modules.services
import qs.modules.globals
import qs.modules.components
import qs.modules.notifications
import qs.config
import "../notifications/notification_utils.js" as NotificationUtils

Item {
    id: root

    implicitWidth: hovered ? 420 : 320
    implicitHeight: mainColumn.implicitHeight

    Behavior on implicitWidth {
        enabled: Config.animDuration > 0
        NumberAnimation {
            duration: Config.animDuration
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }

    property var currentNotification: {
        return (Notifications.popupList.length > currentIndex && currentIndex >= 0) ? Notifications.popupList[currentIndex] : (Notifications.popupList.length > 0 ? Notifications.popupList[0] : null);
    }
    property bool notchHovered: false
    property bool isNavigating: false
    property bool hovered: notchHovered || isNavigating

    // Índice actual para navegación
    property int currentIndex: 0
    // Contador para detectar cuando se añaden nuevas notificaciones
    property int lastNotificationCount: 0
    // Contador para forzar actualización del timestamp (incrementa cada minuto)
    property int timestampUpdateCounter: 0

    // Timer para forzar actualización del timestamp cada minuto
    // Solo corre cuando el componente es visible y hay notificaciones
    Timer {
        id: timestampUpdateTimer
        interval: 60000 // 1 minuto
        repeat: true
        running: root.visible && currentNotification !== null
        triggeredOnStart: false
        onTriggered: {
            // Incrementar contador para forzar re-evaluación del binding del timestamp
            root.timestampUpdateCounter++;
        }
    }

    // MouseArea para scroll y middle-click
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: false
        acceptedButtons: Qt.MiddleButton
        propagateComposedEvents: true
        z: 50

        // Navegación con rueda del ratón cuando hay múltiples notificaciones
        onWheel: wheel => {
            if (Notifications.popupList.length > 1) {
                if (wheel.angleDelta.y > 0) {
                    // Scroll hacia arriba - ir a la notificación anterior
                    navigateToPrevious();
                } else {
                    // Scroll hacia abajo - ir a la siguiente notificación
                    navigateToNext();
                }
            }
        }

        // Middle-click para descartar notificación
        onPressed: mouse => {
            if (mouse.button === Qt.MiddleButton && currentNotification) {
                if (Notifications.popupList.length > 1) {
                    root.isNavigating = true;
                    navigationHoverTimer.restart();
                }
                Notifications.discardNotification(currentNotification.id);
            }
            mouse.accepted = false;
        }
    }

    // Timer para mantener hover durante navegación
    Timer {
        id: navigationHoverTimer
        interval: Config.animDuration + 50
        repeat: false
        onTriggered: {
            root.isNavigating = false;
        }
    }

    // Funciones de navegación
    function navigateToNext() {
        if (Notifications.popupList.length > 1) {
            root.isNavigating = true;
            navigationHoverTimer.restart();
            const nextIndex = (currentIndex + 1) % Notifications.popupList.length;
            notificationStack.navigateToNotification(nextIndex);
        }
    }

    function navigateToPrevious() {
        if (Notifications.popupList.length > 1) {
            root.isNavigating = true;
            navigationHoverTimer.restart();
            const prevIndex = currentIndex > 0 ? currentIndex - 1 : Notifications.popupList.length - 1;
            notificationStack.navigateToNotification(prevIndex);
        }
    }

    function updateNotificationStack() {
        if (Notifications.popupList.length > 0 && notificationStack) {
            notificationStack.navigateToNotification(currentIndex);
        }
    }

    // Manejo del hover - pausa/reanuda timers de timeout de todas las notificaciones
    onHoveredChanged: {
        if (hovered) {
            // Pausar todos los timers de notificaciones activas
            Notifications.pauseAllTimers();
        } else {
            // Reanudar todos los timers de notificaciones activas
            Notifications.resumeAllTimers();
        }
    }

    // Sincronizar estado cuando el componente cambia de visibilidad
    onVisibleChanged: {
        if (visible && Notifications.popupList.length > 0) {
            // Ajustar índice si está fuera de rango
            if (currentIndex >= Notifications.popupList.length) {
                currentIndex = Math.max(0, Notifications.popupList.length - 1);
            }
            lastNotificationCount = Notifications.popupList.length;
            // Actualizar el stack si es necesario
            if (notificationStack.depth === 0) {
                notificationStack.push(notificationComponent, {
                    "notification": Notifications.popupList[currentIndex]
                });
            }
        } else if (!visible) {
            // Limpiar el stack cuando se oculta para evitar acumulación
            // Usar clear(StackView.Immediate) para evitar animaciones pendientes
            if (notificationStack.depth > 0) {
                notificationStack.clear(StackView.Immediate);
            }
            // Resetear contadores
            timestampUpdateCounter = 0;
        }
    }

    Column {
        id: mainColumn
        anchors.fill: parent
        spacing: 0

        // ÁREA DE CONTENIDO CON SCROLL: Combina contenido y botones de acción
        RowLayout {
            id: contentWithScrollArea
            width: parent.width
            implicitHeight: notificationStack.implicitHeight
            height: implicitHeight
            spacing: 8

            // Área principal de notificaciones (StackView)
            Item {
                id: notificationArea
                Layout.fillWidth: true
                Layout.preferredHeight: notificationStack.implicitHeight

                StackView {
                    id: notificationStack
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    implicitHeight: currentItem ? currentItem.implicitHeight : 0
                    height: implicitHeight
                    clip: true

                    // Crear componente inicial
                    Component.onCompleted: {
                        if (Notifications.popupList.length > 0) {
                            push(notificationComponent, {
                                "notification": Notifications.popupList[0]
                            });
                        }
                    }

                    // Función para navegar a una notificación específica
                    function navigateToNotification(index, forceDirection = null) {
                        if (index >= 0 && index < Notifications.popupList.length) {
                            const newNotification = Notifications.popupList[index];
                            const currentItem = notificationStack.currentItem;

                            if (!currentItem || !currentItem.notification || currentItem.notification.id !== newNotification.id) {

                                // Determinar dirección de la transición
                                let direction;
                                if (forceDirection !== null) {
                                    direction = forceDirection;
                                } else {
                                    direction = index > root.currentIndex ? StackView.PushTransition : StackView.PopTransition;
                                }

                                // Usar replace para evitar acumulación en el stack
                                replace(notificationComponent, {
                                    "notification": newNotification
                                }, direction);

                                root.currentIndex = index;
                            }
                        }
                    }

                    // Actualizar cuando cambie la lista de notificaciones
                    // Solo activo cuando el componente es visible para evitar trabajo duplicado
                    Connections {
                        target: root.visible ? Notifications : null
                        function onPopupListChanged() {
                            if (Notifications.popupList.length === 0) {
                                notificationStack.clear();
                                root.currentIndex = 0;
                                root.lastNotificationCount = 0;
                                return;
                            }

                            // Si no hay items en el stack, añadir la primera notificación
                            if (notificationStack.depth === 0) {
                                notificationStack.push(notificationComponent, {
                                    "notification": Notifications.popupList[0]
                                });
                                root.currentIndex = 0;
                                root.lastNotificationCount = Notifications.popupList.length;
                                return;
                            }

                            // Detectar nueva notificación: si la lista creció, ir a la más reciente (última)
                            // Solo si no hay hover para no interrumpir la interacción del usuario
                            if (Notifications.popupList.length > root.lastNotificationCount && !root.hovered) {
                                const newIndex = Notifications.popupList.length - 1;
                                root.currentIndex = newIndex;
                                notificationStack.navigateToNotification(newIndex, StackView.PushTransition);
                                root.lastNotificationCount = Notifications.popupList.length;
                                return;
                            }

                            // Actualizar el contador
                            root.lastNotificationCount = Notifications.popupList.length;

                            // Manejar eliminación de notificaciones
                            // Obtener la notificación actual antes del ajuste
                            const currentNotificationId = notificationStack.currentItem?.notification?.id;
                            const oldIndex = root.currentIndex;

                            // Ajustar el índice si es necesario
                            if (root.currentIndex >= Notifications.popupList.length) {
                                root.currentIndex = Math.max(0, Notifications.popupList.length - 1);
                            }

                            // Determinar si una notificación fue eliminada y calcular la dirección apropiada
                            const newNotification = Notifications.popupList[root.currentIndex];
                            let forceDirection = null;

                            // Si la notificación actual cambió, significa que se eliminó una
                            if (currentNotificationId && newNotification && currentNotificationId !== newNotification.id) {
                                // Si estábamos viendo una notificación posterior y ahora vemos una anterior,
                                // significa que se eliminó una notificación antes de la actual -> transición hacia abajo
                                if (oldIndex > 0 && root.currentIndex < oldIndex) {
                                    forceDirection = StackView.PopTransition; // Aparece desde arriba (hacia abajo)
                                } else
                                // Si se eliminó la notificación actual y vamos a la siguiente
                                if (root.currentIndex === oldIndex) {
                                    forceDirection = StackView.PushTransition; // Aparece desde abajo (hacia arriba)
                                }
                            }

                            // Navegar a la notificación actual con la dirección calculada
                            notificationStack.navigateToNotification(root.currentIndex, forceDirection);
                        }
                    }

                    // Transiciones verticales - igual que el launcher
                    pushEnter: Transition {
                        PropertyAnimation {
                            property: "y"
                            from: notificationStack.height
                            to: 0
                            duration: Config.animDuration
                            easing.type: Easing.OutCubic
                        }
                        PropertyAnimation {
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Config.animDuration
                            easing.type: Easing.OutQuart
                        }
                    }

                    pushExit: Transition {
                        PropertyAnimation {
                            property: "y"
                            from: 0
                            to: -notificationStack.height
                            duration: Config.animDuration
                            easing.type: Easing.OutCubic
                        }
                        PropertyAnimation {
                            property: "opacity"
                            from: 1
                            to: 0
                            duration: Config.animDuration
                            easing.type: Easing.OutQuart
                        }
                    }

                    popEnter: Transition {
                        PropertyAnimation {
                            property: "y"
                            from: -notificationStack.height
                            to: 0
                            duration: Config.animDuration
                            easing.type: Easing.OutCubic
                        }
                        PropertyAnimation {
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Config.animDuration
                            easing.type: Easing.OutQuart
                        }
                    }

                    popExit: Transition {
                        PropertyAnimation {
                            property: "y"
                            from: 0
                            to: notificationStack.height
                            duration: Config.animDuration
                            easing.type: Easing.OutCubic
                        }
                        PropertyAnimation {
                            property: "opacity"
                            from: 1
                            to: 0
                            duration: Config.animDuration
                            easing.type: Easing.OutQuart
                        }
                    }
                }

                // Componente de notificación reutilizable
                // - Compacto (sin hover): una línea con icono, título y cuerpo recortado.
                // - Expandido (hover): tarjeta completa con encabezado, título y cuerpo
                //   sin recortar, vista previa grande para imágenes horizontales y acciones.
                Component {
                    id: notificationComponent

                    Item {
                        id: notifItem
                        width: notificationStack.width
                        implicitHeight: hovered ? expandedCard.implicitHeight : compactRow.implicitHeight

                        property var notification
                        readonly property bool isCritical: notification && notification.urgency == NotificationUrgency.Critical
                        readonly property string imageSource: notification ? (notification.cachedImage || notification.image || "") : ""
                        readonly property string appIconSource: notification ? (notification.cachedAppIcon || notification.appIcon || "") : ""
                        readonly property string bodyText: notification ? processNotificationBody(notification.body || "", notification.appName) : ""
                        readonly property color accentText: isCritical ? Colors.criticalText : Styling.srItem("overprimary")
                        readonly property color mutedText: isCritical ? Colors.criticalText : Colors.outline
                        readonly property color mainText: isCritical ? Colors.criticalText : Colors.overBackground

                        // Relación de aspecto de la imagen para decidir si se muestra como vista previa grande
                        readonly property real imageAspect: previewProbe.status === Image.Ready && previewProbe.implicitHeight > 0 ? previewProbe.implicitWidth / previewProbe.implicitHeight : 0
                        readonly property bool hasWidePreview: imageSource !== "" && imageAspect > 1.25

                        Image {
                            id: previewProbe
                            visible: false
                            asynchronous: true
                            source: notifItem.imageSource
                        }

                        // Fondo de rayas para críticas
                        DiagonalStripePattern {
                            anchors.fill: parent
                            anchors.margins: hovered ? -8 : 0
                            visible: notifItem.isCritical
                            radius: Styling.radius(4)
                            animationRunning: visible
                        }

                        // ───────────── COMPACTO ─────────────
                        RowLayout {
                            id: compactRow
                            width: parent.width
                            implicitHeight: 32
                            spacing: 10
                            visible: opacity > 0
                            opacity: hovered ? 0 : 1

                            Behavior on opacity {
                                enabled: Config.animDuration > 0
                                NumberAnimation { duration: Config.animDuration / 2; easing.type: Easing.OutQuart }
                            }

                            NotificationAppIcon {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                Layout.alignment: Qt.AlignVCenter
                                size: 32
                                radius: Styling.radius(-4)
                                appName: notifItem.notification ? notifItem.notification.appName : ""
                                appIcon: notifItem.appIconSource
                                image: notifItem.imageSource
                                summary: notifItem.notification ? notifItem.notification.summary : ""
                                urgency: notifItem.notification ? notifItem.notification.urgency : NotificationUrgency.Normal
                            }

                            Text {
                                id: summaryCollapsed
                                Layout.maximumWidth: notifItem.bodyText.length > 0 ? compactRow.width * 0.55 : compactRow.width
                                text: notifItem.notification ? notifItem.notification.summary : ""
                                font.family: Config.theme.font
                                font.pixelSize: Config.theme.fontSize
                                font.weight: Font.Bold
                                color: notifItem.accentText
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                wrapMode: Text.NoWrap
                                verticalAlignment: Text.AlignVCenter
                            }

                            Text {
                                text: "•"
                                font.family: Config.theme.font
                                font.pixelSize: Config.theme.fontSize
                                font.weight: Font.Bold
                                color: notifItem.mutedText
                                visible: notifItem.bodyText.length > 0
                            }

                            Text {
                                Layout.fillWidth: true
                                text: notifItem.bodyText.replace(/\n/g, " ")
                                font.family: Config.theme.font
                                font.pixelSize: Config.theme.fontSize
                                font.weight: notifItem.isCritical ? Font.Bold : Font.Normal
                                color: notifItem.mainText
                                opacity: 0.85
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                wrapMode: Text.NoWrap
                                verticalAlignment: Text.AlignVCenter
                                visible: text.length > 0
                            }
                        }

                        // ───────────── EXPANDIDO (hover) ─────────────
                        Column {
                            id: expandedCard
                            width: parent.width
                            spacing: 10
                            visible: opacity > 0
                            opacity: hovered ? 1 : 0

                            Behavior on opacity {
                                enabled: Config.animDuration > 0
                                NumberAnimation { duration: Config.animDuration; easing.type: Easing.OutQuart }
                            }

                            // Encabezado: app • hora ............ [x]
                            RowLayout {
                                width: parent.width
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: {
                                        if (!notifItem.notification)
                                            return "";
                                        const app = notifItem.notification.appName || "";
                                        const time = (root.timestampUpdateCounter, NotificationUtils.getFriendlyNotifTimeString(notifItem.notification.time));
                                        return [app, time].filter(s => s && s.length > 0).join("  •  ");
                                    }
                                    font.family: Config.theme.font
                                    font.pixelSize: Styling.fontSize(-2)
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 0.3
                                    color: notifItem.mutedText
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }

                                Loader {
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    active: hovered
                                    sourceComponent: dismissButtonComponent
                                    onLoaded: item.notification = Qt.binding(() => notifItem.notification)
                                }
                            }

                            // Cuerpo: icono/imagen + título y texto completos
                            RowLayout {
                                width: parent.width
                                spacing: 12

                                NotificationAppIcon {
                                    Layout.preferredWidth: 52
                                    Layout.preferredHeight: 52
                                    Layout.alignment: Qt.AlignTop
                                    size: 52
                                    radius: Styling.radius(-2)
                                    appName: notifItem.notification ? notifItem.notification.appName : ""
                                    appIcon: notifItem.appIconSource
                                    // Si la imagen va como vista previa grande, aquí solo el icono de la app
                                    image: notifItem.hasWidePreview ? "" : notifItem.imageSource
                                    summary: notifItem.notification ? notifItem.notification.summary : ""
                                    urgency: notifItem.notification ? notifItem.notification.urgency : NotificationUrgency.Normal
                                }

                                Column {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 4

                                    Text {
                                        width: parent.width
                                        text: notifItem.notification ? notifItem.notification.summary : ""
                                        font.family: Config.theme.font
                                        font.pixelSize: Styling.fontSize(1)
                                        font.weight: Font.Bold
                                        font.underline: notifItem.isCritical
                                        color: notifItem.accentText
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 4
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: parent.width
                                        text: notifItem.bodyText
                                        font.family: Config.theme.font
                                        font.pixelSize: Config.theme.fontSize
                                        font.weight: notifItem.isCritical ? Font.Bold : Font.Normal
                                        lineHeight: 1.15
                                        color: notifItem.mainText
                                        opacity: 0.9
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 14
                                        elide: Text.ElideRight
                                        visible: text.length > 0
                                        onLinkActivated: link => Qt.openUrlExternally(link)
                                    }
                                }
                            }

                            // Vista previa grande (capturas, imágenes horizontales)
                            StyledRect {
                                id: previewFrame
                                variant: "internalbg"
                                width: parent.width
                                height: notifItem.hasWidePreview ? Math.min(200, Math.round(width / Math.max(notifItem.imageAspect, 1))) : 0
                                visible: notifItem.hasWidePreview
                                radius: Styling.radius(0)

                                ClippingRectangle {
                                    anchors.fill: parent
                                    radius: previewFrame.radius
                                    color: "transparent"

                                    Image {
                                        anchors.fill: parent
                                        // Preferir la imagen original (la de caché es una miniatura de baja resolución)
                                        source: {
                                            if (!notifItem.hasWidePreview)
                                                return "";
                                            const original = notifItem.notification.image || "";
                                            if (original.startsWith("/"))
                                                return "file://" + original;
                                            // Quickshell envuelve rutas locales como image://icon//ruta: cargar el archivo directo
                                            if (original.startsWith("image://icon//"))
                                                return "file://" + original.substring("image://icon/".length);
                                            return original || notifItem.imageSource;
                                        }
                                        onStatusChanged: if (status === Image.Error) source = notifItem.imageSource
                                        sourceSize.width: 860
                                        asynchronous: true
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                        mipmap: true
                                    }
                                }
                            }

                            // Acciones tipo píldora
                            RowLayout {
                                width: parent.width
                                spacing: 6
                                visible: notifItem.notification && notifItem.notification.actions.length > 0 && !notifItem.notification.isCached

                                Repeater {
                                    model: notifItem.notification ? notifItem.notification.actions : []

                                    Button {
                                        id: actionButton
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34
                                        text: modelData.text
                                        font.family: Config.theme.font
                                        font.pixelSize: Config.theme.fontSize
                                        font.weight: Font.Bold
                                        hoverEnabled: true

                                        background: Item {
                                            Rectangle {
                                                anchors.fill: parent
                                                visible: notifItem.isCritical
                                                color: actionButton.hovered ? Qt.lighter(Colors.criticalRed, 1.3) : Colors.criticalRed
                                                radius: height / 2
                                            }
                                            StyledRect {
                                                id: actionStyled
                                                anchors.fill: parent
                                                visible: !notifItem.isCritical
                                                variant: actionButton.pressed ? "primary" : (actionButton.hovered ? "focus" : "common")
                                                radius: height / 2
                                            }
                                        }

                                        contentItem: Text {
                                            text: actionButton.text
                                            font: actionButton.font
                                            color: notifItem.isCritical ? Colors.shadow : actionStyled.item
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            elide: Text.ElideRight
                                        }

                                        onClicked: Notifications.attemptInvokeAction(notifItem.notification.id, modelData.identifier)
                                    }
                                }
                            }
                        }
                    }
                }

                // Botón de descartar (reutilizable)
                Component {
                    id: dismissButtonComponent

                    Button {
                        id: dismissButton
                        property var notification
                        readonly property bool isCritical: notification && notification.urgency == NotificationUrgency.Critical
                        hoverEnabled: true

                        background: Item {
                            Rectangle {
                                anchors.fill: parent
                                visible: dismissButton.isCritical
                                color: dismissButton.hovered ? Qt.lighter(Colors.criticalRed, 1.3) : Colors.criticalRed
                                radius: height / 2
                            }
                            StyledRect {
                                anchors.fill: parent
                                visible: !dismissButton.isCritical
                                variant: dismissButton.pressed ? "error" : (dismissButton.hovered ? "focus" : "common")
                                radius: height / 2
                            }
                        }

                        contentItem: Text {
                            text: Icons.cancel
                            textFormat: Text.RichText
                            font.family: Icons.font
                            font.pixelSize: 14
                            color: dismissButton.isCritical ? Colors.shadow : (dismissButton.pressed ? Colors.overError : Colors.error)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        onClicked: {
                            if (notification)
                                Notifications.discardNotification(notification.id);
                        }
                    }
                }
            }

            // Indicadores de navegación (solo visible con múltiples notificaciones)
            Item {
                id: pageIndicators
                Layout.preferredWidth: (Notifications.popupList.length > 1) ? 8 : 0
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignVCenter
                visible: Notifications.popupList.length > 1
                clip: true

                Behavior on Layout.preferredWidth {
                    enabled: Config.animDuration > 0
                    NumberAnimation {
                        duration: Config.animDuration
                        easing.type: Easing.OutQuart
                    }
                }

                Column {
                    id: dotsColumn
                    width: parent.width
                    spacing: 4

                    // Posición Y animada para el efecto de scroll
                    y: {
                        if (Notifications.popupList.length <= 3)
                            return 0;

                        const totalNotifications = Notifications.popupList.length;
                        const dotHeight = 8 + 4; // altura del punto + spacing
                        const maxY = -(totalNotifications - 3) * dotHeight;
                        const currentIndex = root.currentIndex;

                        // Calcular posición basada en el índice actual
                        let targetY = 0;
                        if (currentIndex >= 1 && currentIndex < totalNotifications - 1) {
                            // Centrar en el punto actual (mantener en posición media)
                            targetY = -(currentIndex - 1) * dotHeight;
                        } else if (currentIndex >= totalNotifications - 1) {
                            // Al final, mostrar los últimos 3
                            targetY = maxY;
                        }

                        return Math.max(maxY, Math.min(0, targetY));
                    }

                    Behavior on y {
                        enabled: Config.animDuration > 0
                        NumberAnimation {
                            duration: Config.animDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Repeater {
                        model: Notifications.popupList.length

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            property bool isCritical: Notifications.popupList[index] && Notifications.popupList[index].urgency == NotificationUrgency.Critical
                            color: isCritical ? Colors.criticalRed : (index === root.currentIndex ? Styling.srItem("overprimary") : Colors.surfaceBright)

                            Behavior on color {
                                enabled: Config.animDuration > 0
                                ColorAnimation {
                                    duration: Config.animDuration
                                    easing.type: Easing.OutCubic
                                }
                            }

                            // Animación de escala para el punto activo
                            scale: index === root.currentIndex ? 1.0 : 0.5

                            Behavior on scale {
                                enabled: Config.animDuration > 0
                                NumberAnimation {
                                    duration: Config.animDuration
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Función auxiliar para procesar el cuerpo de la notificación
    function processNotificationBody(body, appName) {
        if (!body)
            return "";

        let processedBody = body;

        // Limpiar notificaciones de navegadores basados en Chromium
        if (appName) {
            const lowerApp = appName.toLowerCase();
            const chromiumBrowsers = ["brave", "chrome", "chromium", "vivaldi", "opera", "microsoft edge"];

            if (chromiumBrowsers.some(name => lowerApp.includes(name))) {
                const lines = body.split('\n\n');

                if (lines.length > 1 && lines[0].startsWith('<a')) {
                    processedBody = lines.slice(1).join('\n\n');
                }
            }
        }

        // No reemplazar saltos de línea con espacios
        return processedBody;
    }
}
