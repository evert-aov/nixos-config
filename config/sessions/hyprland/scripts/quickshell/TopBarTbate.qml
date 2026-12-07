import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.SystemTray

Variants {
    model: (!ShellSettings.zenMode && ShellSettings.barStyle === "tbate") ? Quickshell.screens : []

    delegate: Component {
        PanelWindow {
            id: barWindow
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            Scaler {
                id: scaler
                currentWidth: barWindow.width
            }

            function s(val) {
                return scaler.s(val);
            }

            function toRoman(idStr) {
                const romans = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"];
                const n = parseInt(idStr);
                if (n >= 1 && n <= romans.length) return romans[n - 1];
                return idStr;
            }

            property int barHeight: s(34)
            readonly property bool isFlush: ShellSettings.noGaps
            readonly property int outerRadius: isFlush ? 0 : s(8)
            readonly property int pillRadius: isFlush ? s(4) : s(6)
            readonly property int itemRadius: isFlush ? s(3) : s(5)

            implicitHeight: barHeight
            margins {
                top: isFlush ? 0 : s(6)
                bottom: 0
                left: isFlush ? 0 : s(10)
                right: isFlush ? 0 : s(10)
            }
            exclusiveZone: isFlush ? barHeight : (barHeight + s(4))
            color: "transparent"

            MatugenColors {
                id: mocha
            }

            // TBATE Novel/Manhwa Aether Core & Relic Gold accents
            readonly property color aetherViolet: Theme.aetherAccent
            readonly property color relicGold: Theme.relicAccent
            readonly property color abyssObsidian: Qt.rgba(mocha.base.r, mocha.base.g, mocha.base.b, 0.82)
            readonly property color runeBorder: Qt.alpha(Theme.relicAccent, 0.30)
            readonly property color innerPill: Qt.rgba(mocha.crust.r, mocha.crust.g, mocha.crust.b, 0.56)
            readonly property color innerPillHover: Qt.rgba(mocha.surface1.r, mocha.surface1.g, mocha.surface1.b, 0.72)
            readonly property color innerBorder: Qt.alpha(Theme.aetherAccent, 0.22)

            // Live Data Bindings from BarData
            readonly property bool isRecording: BarData.isRecording
            readonly property bool isDesktop: BarData.isDesktop
            readonly property string ethStatus: BarData.ethStatus
            readonly property string timeStr: BarData.timeStr
            readonly property string fullDateStr: BarData.fullDateStr
            readonly property string weatherIcon: BarData.weatherIcon
            readonly property string weatherTemp: BarData.weatherTemp
            readonly property string wifiStatus: BarData.wifiStatus
            readonly property string wifiIcon: BarData.wifiIcon
            readonly property string btStatus: BarData.btStatus
            readonly property string btIcon: BarData.btIcon
            readonly property string volPercent: BarData.volPercent
            readonly property string volIcon: BarData.volIcon
            readonly property bool isMuted: BarData.isMuted
            readonly property string batPercent: BarData.batPercent
            readonly property string batIcon: BarData.batIcon
            readonly property string batStatus: BarData.batStatus
            readonly property bool isCoffeeActive: BarData.isCoffeeActive
            readonly property string kbLayout: BarData.kbLayout
            readonly property string cpuPercent: BarData.cpuPercent
            readonly property string ramPercent: BarData.ramPercent
            readonly property var workspacesModel: BarData.workspaces
            readonly property var musicData: BarData.musicData

            property string displayTitle: ""
            property string displayArtist: ""
            onMusicDataChanged: {
                if (musicData && musicData.status !== "Stopped" && musicData.title !== "") {
                    displayTitle = musicData.title;
                    displayArtist = musicData.artist || "";
                }
            }

            readonly property bool isMediaActive: musicData && musicData.status !== "Stopped" && musicData.title !== ""
            readonly property bool isPlaying: musicData && musicData.status === "Playing"
            readonly property bool isWifiOn: wifiStatus.toLowerCase() === "enabled" || wifiStatus.toLowerCase() === "on"
            readonly property bool isBtOn: btStatus.toLowerCase() === "enabled" || btStatus.toLowerCase() === "on"
            readonly property bool showEthernet: ethStatus === "Connected" || (isDesktop && !isWifiOn)
            readonly property int batCap: parseInt(batPercent) || 0
            readonly property bool isCharging: batStatus === "Charging" || batStatus === "Full"

            // TBATE Core Stage dynamic color
            readonly property color coreStageColor: {
                if (isCharging) return relicGold;
                if (batCap >= 85) return relicGold;
                if (batCap >= 45) return aetherViolet;
                if (batCap >= 20) return mocha.peach;
                return mocha.red;
            }

            property real introOpacity: 0
            NumberAnimation on introOpacity {
                from: 0; to: 1; duration: 350; easing.type: Easing.OutCubic; running: true
            }

            // =================================================================
            // TBATE AETHER CORE BAR (Obsidian Glass + Amethyst & Relic Gold)
            // =================================================================
            Rectangle {
                id: mainBar
                anchors.fill: parent
                radius: barWindow.outerRadius
                color: barWindow.abyssObsidian
                border.width: barWindow.isFlush ? 0 : 1
                border.color: barWindow.runeBorder
                opacity: barWindow.introOpacity
                clip: true

                // Subtle Aether violet-to-gold top accent hairline
                Rectangle {
                    visible: !barWindow.isFlush
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    anchors.leftMargin: parent.radius
                    anchors.rightMargin: parent.radius
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.aetherAccent, 0.35) }
                        GradientStop { position: 0.5; color: Qt.alpha(Theme.relicAccent, 0.55) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.aetherAccent, 0.35) }
                    }
                }

                // Bottom Relic Gold hairline in flush mode
                Rectangle {
                    visible: barWindow.isFlush
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.aetherAccent, 0.45) }
                        GradientStop { position: 0.5; color: Qt.alpha(Theme.relicAccent, 0.60) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.aetherAccent, 0.45) }
                    }
                }

                // =============================================================
                // LEFT: Aether Crest + Relic Chambers (Roman Workspaces) + Media
                // =============================================================
                Row {
                    id: leftCluster
                    anchors.left: parent.left
                    anchors.leftMargin: barWindow.s(6)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: barWindow.s(6)

                    // 1. Aether Crest & Quick Relics Pill
                    Rectangle {
                        height: barWindow.s(24)
                        width: actionsRow.implicitWidth + barWindow.s(12)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.runeBorder

                        Row {
                            id: actionsRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(4)

                            // Aether Core Launcher
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: crestMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󱐋"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                    color: crestMa.containsMouse ? barWindow.relicGold : barWindow.aetherViolet
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: crestMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle applauncher"])
                                }
                            }

                            // Sylvie Leywin Assistant (Super + H)
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: sylvieMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰋗"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: sylvieMa.containsMouse ? barWindow.aetherViolet : barWindow.relicGold
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: sylvieMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle guide"])
                                }
                            }

                            // Wallpaper / Realm Scenery
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: wpMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰸉"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: wpMa.containsMouse ? barWindow.relicGold : mocha.subtext0
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: wpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle wallpaper"])
                                }
                            }

                            // Switch Shell Style (TBATE -> Slim -> Islands)
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: styleMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰕮"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: styleMa.containsMouse ? barWindow.aetherViolet : barWindow.relicGold
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: styleMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/toggle_bar_style.sh"])
                                }
                            }

                            // Toggle Padding / Flush Tiling
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: ShellSettings.noGaps
                                    ? Qt.alpha(Theme.aetherAccent, 0.28)
                                    : (gapsMa.containsMouse ? barWindow.innerPillHover : "transparent")
                                Text {
                                    anchors.centerIn: parent
                                    text: ShellSettings.noGaps ? "󰕰" : "󰕯"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: ShellSettings.noGaps ? barWindow.relicGold : (gapsMa.containsMouse ? barWindow.aetherViolet : mocha.subtext0)
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: gapsMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/toggle_gaps.sh toggle"])
                                }
                            }
                        }
                    }

                    // 2. Relictombs Chambers (Roman Numeral Workspaces I..IX)
                    Rectangle {
                        height: barWindow.s(24)
                        width: workspacesModel.count > 0 ? wsRow.implicitWidth + barWindow.s(12) : 0
                        visible: workspacesModel.count > 0
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder

                        Row {
                            id: wsRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(3)

                            Repeater {
                                model: workspacesModel
                                delegate: Rectangle {
                                    id: wsItem
                                    property bool isActive: index === workspacesModel.activeIndex
                                    property bool isOccupied: model.wsState === "occupied"
                                    property bool isHovered: wsMa.containsMouse

                                    width: isActive ? barWindow.s(28) : barWindow.s(22)
                                    height: barWindow.s(18)
                                    radius: barWindow.itemRadius
                                    color: isActive
                                        ? barWindow.aetherViolet
                                        : (isHovered
                                            ? Qt.alpha(Theme.aetherAccent, 0.24)
                                            : (isOccupied ? Qt.alpha(Theme.aetherAccent, 0.14) : "transparent"))
                                    border.width: isActive ? 1 : 0
                                    border.color: barWindow.relicGold
                                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: barWindow.toRoman(model.wsId)
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: barWindow.s(9)
                                        font.weight: wsItem.isActive ? Font.Black : (wsItem.isOccupied ? Font.Bold : Font.Medium)
                                        color: wsItem.isActive ? mocha.crust : (wsItem.isOccupied ? barWindow.relicGold : (wsItem.isHovered ? mocha.text : mocha.overlay0))
                                    }

                                    MouseArea {
                                        id: wsMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh " + model.wsId])
                                    }
                                }
                            }
                        }
                    }

                    // 3. Compact Media Transport
                    Rectangle {
                        height: barWindow.s(24)
                        width: mediaCtrlRow.implicitWidth + barWindow.s(14)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder

                        Row {
                            id: mediaCtrlRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(8)

                            Text {
                                text: "󰒮"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                color: prevMa.containsMouse ? barWindow.relicGold : mocha.subtext0
                                MouseArea {
                                    id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Quickshell.execDetached(["playerctl", "previous"]); BarData.refreshMusic(); }
                                }
                            }
                            Text {
                                text: barWindow.isPlaying ? "󰏤" : "󰐊"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(15)
                                color: playMa.containsMouse ? barWindow.relicGold : (barWindow.isPlaying ? barWindow.aetherViolet : mocha.subtext0)
                                MouseArea {
                                    id: playMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Quickshell.execDetached(["playerctl", "play-pause"]); BarData.refreshMusic(); }
                                }
                            }
                            Text {
                                text: "󰒭"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                color: nextMa.containsMouse ? barWindow.relicGold : mocha.subtext0
                                MouseArea {
                                    id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Quickshell.execDetached(["playerctl", "next"]); BarData.refreshMusic(); }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // CENTER: Aether Resonance (Media) + Cycle (Clock/Weather) + Pulse
                // =============================================================
                Row {
                    id: centerCluster
                    anchors.centerIn: parent
                    spacing: barWindow.s(6)

                    // Active Media Pill
                    Rectangle {
                        visible: barWindow.isMediaActive
                        height: barWindow.s(24)
                        width: Math.min(mediaTrackRow.implicitWidth + barWindow.s(18), barWindow.s(235))
                        radius: barWindow.pillRadius
                        color: mediaPillMa.containsMouse ? barWindow.innerPillHover : Qt.rgba(mocha.crust.r, mocha.crust.g, mocha.crust.b, 0.72)
                        border.width: 1
                        border.color: barWindow.isPlaying ? barWindow.aetherViolet : barWindow.innerBorder
                        clip: true
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            id: mediaTrackRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(6)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰎈"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                color: barWindow.isPlaying ? barWindow.relicGold : barWindow.aetherViolet
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.displayArtist !== "" ? (barWindow.displayTitle + " [" + barWindow.displayArtist + "]") : barWindow.displayTitle
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(11); font.weight: Font.Bold
                                color: mocha.text
                                width: Math.min(implicitWidth, barWindow.s(190))
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: mediaPillMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle music"])
                        }
                    }

                    // Cycle (Clock + Weather + Vigil/Coffee)
                    Rectangle {
                        height: barWindow.s(24)
                        width: cycleRow.implicitWidth + barWindow.s(18)
                        radius: barWindow.pillRadius
                        color: clockMa.containsMouse ? barWindow.innerPillHover : barWindow.innerPill
                        border.width: 1
                        border.color: clockMa.containsMouse ? barWindow.relicGold : barWindow.runeBorder
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            id: cycleRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(7)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.timeStr
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(12); font.weight: Font.Black
                                color: mocha.text
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !barWindow.isMediaActive
                                text: barWindow.fullDateStr
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Medium
                                color: mocha.subtext0
                            }

                            Rectangle {
                                width: 1; height: barWindow.s(11); anchors.verticalCenter: parent.verticalCenter
                                color: barWindow.runeBorder
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.weatherIcon
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                color: barWindow.aetherViolet
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.weatherTemp
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(11); font.weight: Font.Bold
                                color: barWindow.relicGold
                            }

                            Rectangle {
                                width: 1; height: barWindow.s(11); anchors.verticalCenter: parent.verticalCenter
                                color: barWindow.runeBorder
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.isCoffeeActive ? "󰅶" : "󰅷"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                color: barWindow.isCoffeeActive ? barWindow.relicGold : (coffeeMa.containsMouse ? mocha.text : mocha.subtext0)
                                MouseArea {
                                    id: coffeeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        BarData.isCoffeeActive = !barWindow.isCoffeeActive;
                                        Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/coffee.sh --toggle"]);
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: clockMa
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            width: parent.width - barWindow.s(26)
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle calendar"])
                        }
                    }

                    // Aether Resonance Equalizer (when music playing)
                    Rectangle {
                        visible: barWindow.isPlaying
                        height: barWindow.s(24)
                        width: barWindow.s(36)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder

                        Row {
                            anchors.centerIn: parent
                            spacing: barWindow.s(2)
                            height: barWindow.s(12)

                            Repeater {
                                model: [
                                    { lo: 3, hi: 11, dur: 410 },
                                    { lo: 4, hi: 12, dur: 300 },
                                    { lo: 2, hi: 11, dur: 470 },
                                    { lo: 4, hi: 12, dur: 350 },
                                    { lo: 3, hi: 9,  dur: 430 }
                                ]
                                delegate: Rectangle {
                                    width: barWindow.s(2)
                                    height: barWindow.s(modelData.lo)
                                    radius: 1
                                    anchors.bottom: parent.bottom
                                    color: index % 2 === 0 ? barWindow.aetherViolet : barWindow.relicGold

                                    SequentialAnimation on height {
                                        running: barWindow.isPlaying
                                        loops: Animation.Infinite
                                        NumberAnimation { to: barWindow.s(modelData.hi); duration: modelData.dur; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: barWindow.s(modelData.lo); duration: modelData.dur; easing.type: Easing.InOutSine }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle music"])
                        }
                    }
                }

                // =============================================================
                // RIGHT: Recording + Tray + Realmheart (CPU/RAM) + Aether Core (BAT/HW) + Gate
                // =============================================================
                Row {
                    id: rightCluster
                    anchors.right: parent.right
                    anchors.rightMargin: barWindow.s(6)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: barWindow.s(6)

                    // Recording Indicator
                    Rectangle {
                        visible: barWindow.isRecording
                        height: barWindow.s(24)
                        width: recRow.implicitWidth + barWindow.s(14)
                        radius: barWindow.pillRadius
                        color: Qt.rgba(mocha.red.r, mocha.red.g, mocha.red.b, 0.25)
                        border.width: 1
                        border.color: mocha.red

                        Row {
                            id: recRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(5)
                            Text {
                                text: ""; font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13); color: mocha.red
                                SequentialAnimation on opacity {
                                    running: barWindow.isRecording; loops: Animation.Infinite
                                    NumberAnimation { to: 0.25; duration: 550 }
                                    NumberAnimation { to: 1.0; duration: 550 }
                                }
                            }
                            Text { text: "REC"; font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Black; color: mocha.red }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/screenshot.sh"])
                        }
                    }

                    // System Tray
                    Rectangle {
                        visible: trayRepeater.count > 0
                        height: barWindow.s(24)
                        width: trayRow.implicitWidth + barWindow.s(14)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder

                        Row {
                            id: trayRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(7)

                            Repeater {
                                id: trayRepeater
                                model: SystemTray.items
                                delegate: Image {
                                    id: tbateTrayIcon
                                    source: modelData.icon || ""
                                    fillMode: Image.PreserveAspectFit
                                    sourceSize: Qt.size(barWindow.s(15), barWindow.s(15))
                                    width: barWindow.s(15); height: barWindow.s(15)
                                    anchors.verticalCenter: parent.verticalCenter
                                    opacity: tbateTrayMa.containsMouse ? 1.0 : 0.85

                                    QsMenuAnchor {
                                        id: tbateMenuAnchor
                                        anchor.window: barWindow
                                        anchor.item: tbateTrayIcon
                                        menu: modelData.menu
                                    }

                                    MouseArea {
                                        id: tbateTrayMa
                                        anchors.fill: parent; hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                        onClicked: mouse => {
                                            if (mouse.button === Qt.LeftButton) {
                                                if (modelData.isMenuOnly || modelData.onlyMenu) tbateMenuAnchor.open();
                                                else if (typeof modelData.activate === "function") modelData.activate();
                                            } else if (mouse.button === Qt.MiddleButton) {
                                                if (typeof modelData.secondaryActivate === "function") modelData.secondaryActivate();
                                            } else if (mouse.button === Qt.RightButton) {
                                                if (modelData.menu) tbateMenuAnchor.open();
                                                else if (typeof modelData.contextMenu === "function") modelData.contextMenu(mouse.x, mouse.y);
                                                else if (typeof modelData.activate === "function") modelData.activate();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Realmheart Telemetry Pill (CPU Core + Aether Pool RAM)
                    Rectangle {
                        height: barWindow.s(24)
                        width: sysRow.implicitWidth + barWindow.s(16)
                        radius: barWindow.pillRadius
                        color: sysMa.containsMouse ? barWindow.innerPillHover : barWindow.innerPill
                        border.width: 1
                        border.color: sysMa.containsMouse ? barWindow.aetherViolet : barWindow.innerBorder
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            id: sysRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(6)
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "󰯊"; font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12); color: barWindow.aetherViolet }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: barWindow.cpuPercent; font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Bold; color: mocha.text }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "󰍛"; font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12); color: barWindow.relicGold }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: barWindow.ramPercent; font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Bold; color: mocha.text }
                        }

                        MouseArea {
                            id: sysMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle sysmon"])
                        }
                    }

                    // Hardware & Aether Core Battery Pill
                    Rectangle {
                        height: barWindow.s(24)
                        width: hwRow.implicitWidth + barWindow.s(16)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.runeBorder

                        Row {
                            id: hwRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(9)

                            // Keyboard Layout
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.kbLayout
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Black
                                color: kbMa.containsMouse ? barWindow.relicGold : mocha.subtext0
                                MouseArea {
                                    id: kbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", "main", "next"])
                                }
                            }

                            // Customization Language Toggle (ES / EN)
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: uiLangTxt.implicitWidth + barWindow.s(8)
                                height: barWindow.s(16)
                                radius: barWindow.s(4)
                                color: uiLangMa.containsMouse ? barWindow.innerPillHover : Qt.alpha(barWindow.aetherViolet, 0.14)
                                border.width: 1
                                border.color: uiLangMa.containsMouse ? barWindow.relicGold : Qt.alpha(barWindow.aetherViolet, 0.40)

                                Text {
                                    id: uiLangTxt
                                    anchors.centerIn: parent
                                    text: ShellSettings.uiLanguage.toUpperCase()
                                    font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(9); font.weight: Font.Black
                                    color: uiLangMa.containsMouse ? barWindow.relicGold : barWindow.aetherViolet
                                }

                                MouseArea {
                                    id: uiLangMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/toggle_language.sh", "toggle"])
                                }
                            }

                            // Volume
                            Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: volInnerRow.implicitWidth
                                height: barWindow.s(20)
                                Row {
                                    id: volInnerRow
                                    anchors.centerIn: parent
                                    spacing: barWindow.s(4)
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: barWindow.volIcon
                                        font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                        color: barWindow.isMuted ? mocha.overlay0 : barWindow.relicGold
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: barWindow.volPercent
                                        font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Bold
                                        color: mocha.text
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle volume"])
                                }
                            }

                            // Network
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.showEthernet ? "󰈀" : barWindow.wifiIcon
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                color: (barWindow.showEthernet ? barWindow.ethStatus === "Connected" : barWindow.isWifiOn) ? barWindow.aetherViolet : mocha.overlay0
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle network wifi"])
                                }
                            }

                            // Bluetooth
                            Text {
                                visible: !barWindow.isDesktop
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.btIcon
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                color: barWindow.isBtOn ? barWindow.relicGold : mocha.overlay0
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle network bt"])
                                }
                            }

                            // Aether Core Battery Gauge
                            Item {
                                visible: !barWindow.isDesktop
                                anchors.verticalCenter: parent.verticalCenter
                                width: batInnerRow.implicitWidth
                                height: barWindow.s(20)
                                Row {
                                    id: batInnerRow
                                    anchors.centerIn: parent
                                    spacing: barWindow.s(4)
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: barWindow.batIcon
                                        font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                        color: barWindow.coreStageColor
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: barWindow.batPercent
                                        font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Black
                                        color: barWindow.coreStageColor
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle battery"])
                                }
                            }
                        }
                    }

                    // Lock & Ascender Gate Pill
                    Rectangle {
                        height: barWindow.s(24)
                        width: powerRow.implicitWidth + barWindow.s(12)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.runeBorder

                        Row {
                            id: powerRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(6)

                            Rectangle {
                                width: barWindow.s(20); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: lockMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰌾"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12)
                                    color: lockMa.containsMouse ? barWindow.relicGold : mocha.subtext0
                                }
                                MouseArea {
                                    id: lockMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/lock.sh"])
                                }
                            }

                            Rectangle {
                                width: barWindow.s(20); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: pwrMa.containsMouse ? Qt.alpha(Theme.aetherAccent, 0.28) : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12)
                                    color: pwrMa.containsMouse ? barWindow.relicGold : barWindow.aetherViolet
                                }
                                MouseArea {
                                    id: pwrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle battery"])
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
