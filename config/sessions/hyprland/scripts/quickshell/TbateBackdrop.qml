import QtQuick

Item {
    id: backdrop
    property bool compact: false
    property real sigilOpacity: compact ? 0.14 : 0.16
    property color aetherViolet: Theme.aetherAccent
    property color relicGold: Theme.relicAccent

    readonly property bool isActive: ShellSettings.tbateMode && visible
    visible: ShellSettings.tbateMode
    clip: true

    property real phase: 0
    Timer {
        interval: 66 // ~15 FPS: visualmente fluido para un giro de 42s con ~75% menos carga GPU/VRAM
        repeat: true
        running: backdrop.isActive && backdrop.width > 4 && backdrop.height > 4
        onTriggered: {
            backdrop.phase = (backdrop.phase + (Math.PI * 2) * (66 / 42000)) % (Math.PI * 2);
            sigilCanvas.requestPaint();
        }
    }

    onIsActiveChanged: if (backdrop.isActive && width > 4 && height > 4) sigilCanvas.requestPaint()
    onWidthChanged: if (backdrop.isActive && width > 4 && height > 4) sigilCanvas.requestPaint()
    onHeightChanged: if (backdrop.isActive && width > 4 && height > 4) sigilCanvas.requestPaint()
    Component.onCompleted: if (backdrop.isActive && width > 4 && height > 4) sigilCanvas.requestPaint()

    // Subtle deep obsidian-amethyst diagonal glaze
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.alpha(Theme.aetherAccent, 0.08) }
            GradientStop { position: 0.55; color: Qt.rgba(0.05, 0.03, 0.10, 0.02) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.relicAccent, 0.06) }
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
            drawPolygon(baseR, 8, backdrop.phase, Theme.aetherAccent, 1.2, backdrop.sigilOpacity);
            // Counter-rotating Relic Gold inner octagon
            drawPolygon(baseR * 0.78, 8, -backdrop.phase * 1.35 + Math.PI / 8, Theme.relicAccent, 1.0, backdrop.sigilOpacity * 0.85);
            // Four-pointed Godrune star (two offset diamonds)
            drawPolygon(baseR * 0.60, 4, backdrop.phase * 1.8, Theme.aetherAccent, 1.0, backdrop.sigilOpacity * 0.9);
            drawPolygon(baseR * 0.60, 4, backdrop.phase * 1.8 + Math.PI / 4, Theme.relicAccent, 0.9, backdrop.sigilOpacity * 0.65);

            // Subtle cardinal rune ticks on outer seal
            ctx.save();
            ctx.translate(cx, cy);
            ctx.rotate(backdrop.phase * 0.5);
            ctx.strokeStyle = Theme.relicAccent;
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
                ctx.fillStyle = (m % 3 === 0) ? Theme.relicAccent : Theme.aetherAccent;
                ctx.globalAlpha = mAlpha;
                ctx.fill();
                ctx.restore();
            }
        }
    }
}
