import QtQuick

Item {
    id: backdrop
    property bool compact: false
    property real sigilOpacity: compact ? 0.14 : 0.16
    property color aetherViolet: "#c084fc"
    property color relicGold: "#f5c97a"

    readonly property bool isActive: ShellSettings.tbateMode && visible
    visible: ShellSettings.tbateMode
    clip: true

    property real phase: 0
    NumberAnimation on phase {
        from: 0
        to: Math.PI * 2
        duration: 42000
        loops: Animation.Infinite
        running: backdrop.isActive
    }

    onPhaseChanged: {
        if (backdrop.isActive) sigilCanvas.requestPaint();
    }
    onWidthChanged: if (backdrop.isActive) sigilCanvas.requestPaint()
    onHeightChanged: if (backdrop.isActive) sigilCanvas.requestPaint()
    Component.onCompleted: if (backdrop.isActive) sigilCanvas.requestPaint()

    // Subtle deep obsidian-amethyst diagonal glaze
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.rgba(0.45, 0.20, 0.78, 0.08) }
            GradientStop { position: 0.55; color: Qt.rgba(0.05, 0.03, 0.10, 0.02) }
            GradientStop { position: 1.0; color: Qt.rgba(0.96, 0.79, 0.48, 0.06) }
        }
    }

    // Counter-rotating octagonal Djinn Godrune sigil + floating Aether diamond motes
    Canvas {
        id: sigilCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (width <= 4 || height <= 4) return;

            var cx = backdrop.compact ? width * 0.86 : width * 0.5;
            var cy = backdrop.compact ? height * 0.50 : height * 0.46;
            var baseR = backdrop.compact
                ? Math.min(width, height) * 0.52
                : Math.min(width, height) * 0.36;

            function drawPolygon(r, sides, rot, color, lw, alpha) {
                ctx.save();
                ctx.translate(cx, cy);
                ctx.rotate(rot);
                ctx.beginPath();
                for (var i = 0; i <= sides; i++) {
                    var a = (i / sides) * Math.PI * 2;
                    var px = Math.cos(a) * r;
                    var py = Math.sin(a) * r;
                    if (i === 0) ctx.moveTo(px, py);
                    else ctx.lineTo(px, py);
                }
                ctx.closePath();
                ctx.globalAlpha = alpha;
                ctx.strokeStyle = color;
                ctx.lineWidth = lw;
                ctx.stroke();
                ctx.restore();
            }

            // Outer octagonal Aether ring
            drawPolygon(baseR, 8, backdrop.phase, "#c084fc", 1.2, backdrop.sigilOpacity);
            // Counter-rotating Relic Gold inner octagon
            drawPolygon(baseR * 0.78, 8, -backdrop.phase * 1.35 + Math.PI / 8, "#f5c97a", 1.0, backdrop.sigilOpacity * 0.85);
            // Four-pointed Godrune star (two offset diamonds)
            drawPolygon(baseR * 0.60, 4, backdrop.phase * 1.8, "#c084fc", 1.0, backdrop.sigilOpacity * 0.9);
            drawPolygon(baseR * 0.60, 4, backdrop.phase * 1.8 + Math.PI / 4, "#f5c97a", 0.9, backdrop.sigilOpacity * 0.65);

            // Subtle cardinal rune ticks on outer seal
            ctx.save();
            ctx.translate(cx, cy);
            ctx.rotate(backdrop.phase * 0.5);
            ctx.strokeStyle = "#f5c97a";
            ctx.lineWidth = 1.0;
            ctx.globalAlpha = backdrop.sigilOpacity * 0.75;
            for (var k = 0; k < 8; k++) {
                var ang = (k / 8) * Math.PI * 2;
                ctx.beginPath();
                ctx.moveTo(Math.cos(ang) * (baseR * 0.88), Math.sin(ang) * (baseR * 0.88));
                ctx.lineTo(Math.cos(ang) * (baseR * 1.06), Math.sin(ang) * (baseR * 1.06));
                ctx.stroke();
            }
            ctx.restore();

            // Drifting Aether diamond motes
            var moteCount = backdrop.compact ? 6 : 12;
            for (var m = 0; m < moteCount; m++) {
                var seed = (m * 1.6180339) % 1.0;
                var mx = ((seed * 1.13 + Math.sin(backdrop.phase * 2 + m) * 0.03) % 1.0) * width;
                var progress = ((m / moteCount) + (backdrop.phase / (Math.PI * 2)) * 2.0) % 1.0;
                var my = (1.0 - progress) * height;
                var sz = (backdrop.compact ? 2.2 : 3.0) + (m % 3) * 1.1;
                var mAlpha = Math.sin(progress * Math.PI) * (backdrop.sigilOpacity * 1.6);

                ctx.save();
                ctx.translate(mx, my);
                ctx.beginPath();
                ctx.moveTo(0, -sz);
                ctx.lineTo(sz * 0.7, 0);
                ctx.lineTo(0, sz);
                ctx.lineTo(-sz * 0.7, 0);
                ctx.closePath();
                ctx.fillStyle = (m % 3 === 0) ? "#f5c97a" : "#c084fc";
                ctx.globalAlpha = mAlpha;
                ctx.fill();
                ctx.restore();
            }
        }
    }
}
