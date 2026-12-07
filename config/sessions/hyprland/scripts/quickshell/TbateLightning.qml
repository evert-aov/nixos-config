import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: lightningScope

    property var latestEvent: null
    property int eventSeq: 0

    Process {
        id: eventWatcher
        running: ShellSettings.tbateMode
        command: ["python3", "-u", Quickshell.env("HOME") + "/.config/hypr/scripts/quickshell/watchers/window_events.py"]
        stdout: SplitParser {
            onRead: data => {
                let txt = (data || "").trim();
                if (txt.length === 0) return;
                try {
                    let parsed = JSON.parse(txt);
                    lightningScope.latestEvent = parsed;
                    lightningScope.eventSeq++;
                } catch (e) {}
            }
        }
    }

    Variants {
        model: ShellSettings.tbateMode ? Quickshell.screens : []

        delegate: Component {
            PanelWindow {
                id: fxWindow
                required property var modelData
                screen: modelData

                WlrLayershell.namespace: "qs-tbate-lightning"
                WlrLayershell.layer: WlrLayer.Overlay
                exclusionMode: ExclusionMode.Ignore
                focusable: false
                color: "transparent"

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }

                // Fully click-through empty input mask
                mask: Region {}

                property var bursts: []
                property double lastBurstTs: 0
                property bool surfaceActive: false
                visible: surfaceActive

                Timer {
                    id: hideGraceTimer
                    interval: 750
                    repeat: false
                    onTriggered: {
                        if (fxWindow.bursts.length === 0) {
                            fxWindow.surfaceActive = false;
                        }
                    }
                }

                function makeBolt(x1, y1, x2, y2, jag, segments) {
                    let pts = [];
                    let dx = x2 - x1;
                    let dy = y2 - y1;
                    let len = Math.sqrt(dx * dx + dy * dy) || 1;
                    let nx = -dy / len;
                    let ny = dx / len;
                    for (let i = 0; i <= segments; i++) {
                        let t = i / segments;
                        let offset = (i === 0 || i === segments)
                            ? 0
                            : (Math.random() - 0.5) * 2.0 * jag * Math.sin(t * Math.PI);
                        pts.push({
                            x: x1 + dx * t + nx * offset,
                            y: y1 + dy * t + ny * offset
                        });
                    }
                    return pts;
                }

                function spawnBurst(ev) {
                    let now = Date.now();
                    if (now - lastBurstTs < 90) return;
                    lastBurstTs = now;

                    let rx = ev.x, ry = ev.y, rw = ev.w, rh = ev.h;
                    let cx = rx + rw * 0.5;
                    let cy = ry + rh * 0.5;
                    let isOpen = (ev.event === "open");
                    let bolts = [];
                    let sparks = [];

                    if (isOpen) {
                        // Dark Aether God Step burst: perimeter arcs + diagonal convergence
                        bolts.push(makeBolt(rx, ry, rx + rw, ry, 18, 12));
                        bolts.push(makeBolt(rx + rw, ry, rx + rw, ry + rh, 18, 10));
                        bolts.push(makeBolt(rx + rw, ry + rh, rx, ry + rh, 18, 12));
                        bolts.push(makeBolt(rx, ry + rh, rx, ry, 18, 10));
                        bolts.push(makeBolt(cx, cy, rx + rw * 0.15, ry + rh * 0.15, 26, 8));
                        bolts.push(makeBolt(cx, cy, rx + rw * 0.85, ry + rh * 0.85, 26, 8));
                    } else {
                        // Destruction Dark Aether slash collapsing across the closed window
                        bolts.push(makeBolt(rx + rw * 0.08, ry + rh * 0.88, rx + rw * 0.92, ry + rh * 0.12, 34, 14));
                        bolts.push(makeBolt(rx + rw * 0.14, ry + rh * 0.18, rx + rw * 0.86, ry + rh * 0.82, 26, 11));
                        bolts.push(makeBolt(cx, cy - rh * 0.35, cx, cy + rh * 0.35, 22, 9));
                    }

                    for (let i = 0; i < 16; i++) {
                        let a = Math.random() * Math.PI * 2;
                        let spd = 28 + Math.random() * 75;
                        sparks.push({
                            x: cx + (Math.random() - 0.5) * rw * 0.6,
                            y: cy + (Math.random() - 0.5) * rh * 0.6,
                            vx: Math.cos(a) * spd,
                            vy: Math.sin(a) * spd,
                            sz: 2.5 + Math.random() * 3.5,
                            gold: (i % 3 === 0)
                        });
                    }

                    let arr = bursts.slice();
                    arr.push({
                        kind: ev.event,
                        x: rx, y: ry, w: rw, h: rh,
                        bolts: bolts,
                        sparks: sparks,
                        born: now,
                        duration: isOpen ? 340 : 300
                    });
                    if (arr.length > 3) arr = arr.slice(arr.length - 3);
                    hideGraceTimer.stop();
                    surfaceActive = true;
                    bursts = arr;
                    fxCanvas.requestPaint();
                }

                Connections {
                    target: lightningScope
                    function onEventSeqChanged() {
                        let ev = lightningScope.latestEvent;
                        if (!ev) return;
                        if (ev.monitor !== "" && ev.monitor !== fxWindow.modelData.name) return;
                        fxWindow.spawnBurst(ev);
                    }
                }

                Timer {
                    interval: 33 // ~30 FPS: reduce a la mitad la carga de buffers fullscreen en amdgpu/ttm
                    repeat: true
                    running: fxWindow.bursts.length > 0
                    onTriggered: {
                        let now = Date.now();
                        let alive = [];
                        for (let i = 0; i < fxWindow.bursts.length; i++) {
                            let b = fxWindow.bursts[i];
                            if (now - b.born < b.duration) {
                                alive.push(b);
                            }
                        }
                        fxWindow.bursts = alive;
                        fxCanvas.requestPaint();
                        if (alive.length === 0) {
                            hideGraceTimer.restart();
                        }
                    }
                }

                Canvas {
                    id: fxCanvas
                    anchors.fill: parent
                    antialiasing: true

                    onPaint: {
                        let ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        let now = Date.now();

                        for (let i = 0; i < fxWindow.bursts.length; i++) {
                            let b = fxWindow.bursts[i];
                            let p = Math.min(1.0, (now - b.born) / b.duration);
                            let inv = 1.0 - p;
                            // Subtle lightning flicker
                            let flicker = 0.72 + 0.28 * Math.sin(p * Math.PI * 10);
                            let alpha = Math.pow(inv, 1.35) * flicker;
                            let isOpen = (b.kind === "open");

                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";

                            // Faint dark-void flash inside window silhouette
                            ctx.save();
                            ctx.fillStyle = isOpen ? "#120624" : "#080312";
                            ctx.globalAlpha = alpha * (isOpen ? 0.16 : 0.24);
                            ctx.fillRect(b.x, b.y, b.w, b.h);
                            ctx.restore();

                            for (let j = 0; j < b.bolts.length; j++) {
                                let pts = b.bolts[j];
                                if (pts.length < 2) continue;

                                // Helper to trace path with subtle micro-jitter per frame
                                function traceBolt(jitter) {
                                    ctx.beginPath();
                                    for (let k = 0; k < pts.length; k++) {
                                        let jx = (k === 0 || k === pts.length - 1) ? 0 : (Math.random() - 0.5) * jitter;
                                        let jy = (k === 0 || k === pts.length - 1) ? 0 : (Math.random() - 0.5) * jitter;
                                        let px = pts[k].x + jx;
                                        let py = pts[k].y + jy;
                                        if (k === 0) ctx.moveTo(px, py);
                                        else ctx.lineTo(px, py);
                                    }
                                }

                                // Layer 1: Wide Dark Obsidian Lightning Shadow (gives the "dark lightning" look!)
                                traceBolt(4);
                                ctx.strokeStyle = "#070210";
                                ctx.lineWidth = (isOpen ? 13 : 16) * (0.5 + 0.5 * inv);
                                ctx.globalAlpha = alpha * 0.92;
                                ctx.stroke();

                                // Layer 2: Intense Aether Violet Plasma Glow
                                traceBolt(3);
                                ctx.strokeStyle = isOpen ? Theme.aetherAccent : Qt.darker(Theme.aetherAccent, 1.6);
                                ctx.lineWidth = (isOpen ? 5.5 : 7.0) * (0.4 + 0.6 * inv);
                                ctx.globalAlpha = alpha * 0.95;
                                ctx.stroke();

                                // Layer 3: Razor-sharp inner core (Relic Gold on open, Dark-Violet-White on close)
                                traceBolt(1.5);
                                ctx.strokeStyle = isOpen ? Theme.relicAccent : Qt.lighter(Theme.aetherAccent, 1.25);
                                ctx.lineWidth = 1.8 * (0.4 + 0.6 * inv);
                                ctx.globalAlpha = alpha;
                                ctx.stroke();
                            }

                            // Flying Aether spark diamonds
                            for (let s = 0; s < b.sparks.length; s++) {
                                let sp = b.sparks[s];
                                let dir = isOpen ? 1.0 : -0.7;
                                let sx = sp.x + sp.vx * p * dir;
                                let sy = sp.y + sp.vy * p * dir;
                                let sz = sp.sz * inv;
                                ctx.save();
                                ctx.translate(sx, sy);
                                ctx.beginPath();
                                ctx.moveTo(0, -sz);
                                ctx.lineTo(sz * 0.65, 0);
                                ctx.lineTo(0, sz);
                                ctx.lineTo(-sz * 0.65, 0);
                                ctx.closePath();
                                ctx.fillStyle = sp.gold ? Theme.relicAccent : Theme.aetherAccent;
                                ctx.globalAlpha = alpha * 0.9;
                                ctx.fill();
                                ctx.restore();
                            }
                        }
                    }
                }
            }
        }
    }
}
