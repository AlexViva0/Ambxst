import QtQuick
import QtQuick.Effects
import qs.modules.theme
import qs.modules.corners
import qs.modules.components
import qs.config

// Fondo tipo pestaña/notch invertida para las esquinas superiores de la barra.
// Replica la silueta del Dock/Notch en tema default con esquinas cóncavas y borde continuo.
Item {
    id: root

    required property string side // "left" | "right"
    required property real bodyWidth
    required property real bodyHeight
    property bool unifiedEffectActive: false

    readonly property int filletSize: Config.roundness > 0 ? Math.min(Config.roundness + 4, Math.floor(bodyHeight / 2)) : 0
    readonly property int innerRadius: Config.roundness > 0 ? Math.min(Config.roundness + 4, Math.floor(bodyHeight / 2)) : 0

    width: Math.max(1, bodyWidth + filletSize)
    height: Math.max(1, bodyHeight + filletSize)

    StyledRect {
        id: tabBackground
        variant: "bg"
        visible: Config.showBackground
        anchors.fill: parent
        enableBorder: false
        animateRadius: false
        radius: 0

        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: tabMask
            maskThresholdMin: 0.5
            maskThresholdMax: 1.0
            maskSpreadAtMin: 1.0
        }
    }

    Item {
        id: tabMask
        visible: false
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true

        Rectangle {
            id: mainBodyMask
            x: root.side === "left" ? 0 : root.filletSize
            y: 0
            width: Math.max(1, root.bodyWidth)
            height: Math.max(1, root.bodyHeight)
            color: "white"

            bottomRightRadius: root.side === "left" ? root.innerRadius : 0
            bottomLeftRadius: root.side === "right" ? root.innerRadius : 0
        }

        // Esquina cóncava junto al borde superior
        RoundCorner {
            x: root.side === "left" ? root.bodyWidth : 0
            y: 0
            size: Math.max(root.filletSize, 1)
            visible: root.filletSize > 0
            corner: root.side === "left" ? RoundCorner.CornerEnum.TopLeft : RoundCorner.CornerEnum.TopRight
            color: "white"
        }

        // Esquina cóncava junto al borde lateral de la pantalla
        RoundCorner {
            x: root.side === "left" ? 0 : (root.width - root.filletSize)
            y: root.bodyHeight
            size: Math.max(root.filletSize, 1)
            visible: root.filletSize > 0
            corner: root.side === "left" ? RoundCorner.CornerEnum.TopLeft : RoundCorner.CornerEnum.TopRight
            color: "white"
        }
    }

    Canvas {
        id: outlineCanvas
        anchors.fill: parent
        z: 5000
        antialiasing: true

        readonly property var borderData: Config.theme.srBg.border
        readonly property int borderWidth: borderData[1]
        readonly property color borderColor: Config.resolveColor(borderData[0])

        visible: Config.showBackground && borderWidth > 0 && !root.unifiedEffectActive

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            if (borderWidth <= 0 || root.bodyWidth <= 0 || root.bodyHeight <= 0)
                return;

            ctx.strokeStyle = borderColor;
            ctx.lineWidth = borderWidth;
            ctx.lineJoin = "round";
            ctx.lineCap = "round";

            const offset = borderWidth / 2;
            const fs = root.filletSize;
            const ir = root.innerRadius;
            const bw = root.bodyWidth;
            const bh = root.bodyHeight;
            const R = Math.max(0, fs - offset);
            const rC = Math.max(0, ir - offset);

            ctx.beginPath();

            if (root.side === "left") {
                if (fs > offset) {
                    ctx.moveTo(offset, bh + fs - 2 * offset);
                    ctx.arc(fs, bh + fs - 2 * offset, R, Math.PI, 3 * Math.PI / 2, false);
                } else {
                    ctx.moveTo(offset, bh - offset);
                }

                ctx.lineTo(Math.max(fs, bw - ir), bh - offset);

                if (rC > 0) {
                    ctx.arcTo(bw - offset, bh - offset, bw - offset, bh - ir, rC);
                } else {
                    ctx.lineTo(bw - offset, bh - offset);
                }

                ctx.lineTo(bw - offset, fs);

                if (fs > offset) {
                    ctx.arc(bw + fs - 2 * offset, fs, R, Math.PI, 3 * Math.PI / 2, false);
                } else {
                    ctx.lineTo(bw - offset, offset);
                }
            } else {
                if (fs > offset) {
                    ctx.moveTo(2 * offset, offset);
                    ctx.arc(2 * offset, fs, R, 3 * Math.PI / 2, 2 * Math.PI, false);
                } else {
                    ctx.moveTo(fs + offset, offset);
                }

                ctx.lineTo(fs + offset, Math.max(fs, bh - ir));

                if (rC > 0) {
                    ctx.arcTo(fs + offset, bh - offset, fs + ir, bh - offset, rC);
                } else {
                    ctx.lineTo(fs + offset, bh - offset);
                }

                ctx.lineTo(width - fs, bh - offset);

                if (fs > offset) {
                    ctx.arc(width - fs, bh + fs - 2 * offset, R, 3 * Math.PI / 2, 2 * Math.PI, false);
                } else {
                    ctx.lineTo(width - offset, bh - offset);
                }
            }

            ctx.stroke();
        }

        Connections {
            target: root
            function onBodyWidthChanged() { outlineCanvas.requestPaint(); }
            function onBodyHeightChanged() { outlineCanvas.requestPaint(); }
            function onFilletSizeChanged() { outlineCanvas.requestPaint(); }
            function onInnerRadiusChanged() { outlineCanvas.requestPaint(); }
            function onSideChanged() { outlineCanvas.requestPaint(); }
        }
        Connections {
            target: Colors
            function onPrimaryChanged() { outlineCanvas.requestPaint(); }
        }
        Connections {
            target: Config.theme.srBg
            function onBorderChanged() { outlineCanvas.requestPaint(); }
        }
    }
}
