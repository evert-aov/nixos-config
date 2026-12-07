import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.SystemTray

Variants {
    model: (!ShellSettings.zenMode && ShellSettings.barStyle === "slim") ? Quickshell.screens : []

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

            // --- Live Data Bindings from BarData ---
            readonly property bool isRecording: BarData.isRecording
            readonly property bool isDesktop: BarData.isDesktop
            readonly property string ethStatus: BarData.ethStatus
            readonly property string timeStr: BarData.timeStr
            readonly property string fullDateStr: BarData.fullDateStr
            readonly property string weatherIcon: BarData.weatherIcon
            readonly property string weatherTemp: BarData.weatherTemp
            readonly property string weatherHex: BarData.weatherHex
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
            readonly property color batColor: isCharging ? mocha.green : (batCap <= 20 ? mocha.red : mocha.text)

            // Reusable recessed pill colors (translucent frosted aesthetic)
            readonly property color outerGlass: Qt.rgba(mocha.base.r, mocha.base.g, mocha.base.b, 0.72)
            readonly property color outerBorder: Qt.rgba(mocha.text.r, mocha.text.g, mocha.text.b, 0.16)
            readonly property color innerPill: Qt.rgba(mocha.crust.r, mocha.crust.g, mocha.crust.b, 0.44)
            readonly property color innerPillHover: Qt.rgba(mocha.surface1.r, mocha.surface1.g, mocha.surface1.b, 0.65)
            readonly property color innerBorder: Qt.rgba(mocha.text.r, mocha.text.g, mocha.text.b, 0.08)

            property real introOpacity: 0
            NumberAnimation on introOpacity {
                from: 0; to: 1; duration: 350; easing.type: Easing.OutCubic; running: true
            }

            // =================================================================
            // FULL-WIDTH CONTINUOUS SLIM FROSTED CAPSULE BAR
            // =================================================================
            Rectangle {
                id: mainBar
                anchors.fill: parent
                radius: barWindow.outerRadius
                color: barWindow.outerGlass
                border.width: barWindow.isFlush ? 0 : 1
                border.color: barWindow.outerBorder
                opacity: barWindow.introOpacity
                clip: true

                // Subtle top glass sheen (floating mode)
                Rectangle {
                    visible: !barWindow.isFlush
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    anchors.leftMargin: parent.radius
                    anchors.rightMargin: parent.radius
                    color: Qt.rgba(1, 1, 1, 0.12)
                }

                // Clean bottom hairline border when flush against tiled windows
                Rectangle {
                    visible: barWindow.isFlush
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: barWindow.outerBorder
                }

                // =============================================================
                // LEFT CLUSTER: Quick Actions + Workspaces + Mini Media Controls
                // =============================================================
                Row {
                    id: leftCluster
                    anchors.left: parent.left
                    anchors.leftMargin: barWindow.s(6)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: barWindow.s(6)

                    // 1. Quick Actions Pill (NixOS Launcher, Search, Wallpaper, Bar Style)
                    Rectangle {
                        height: barWindow.s(24)
                        width: actionsRow.implicitWidth + barWindow.s(12)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder

                        Row {
                            id: actionsRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(4)

                            // NixOS / App Launcher
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: nixMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󱄅"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                    color: nixMa.containsMouse ? mocha.blue : mocha.mauve
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: nixMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle applauncher"])
                                }
                            }

                            // Wallpaper Picker
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: wpMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰸉"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: wpMa.containsMouse ? mocha.pink : mocha.subtext0
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: wpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle wallpaper"])
                                }
                            }

                            // Guide / Shortcuts
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: guideMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰋗"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: guideMa.containsMouse ? mocha.teal : mocha.subtext0
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: guideMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle guide"])
                                }
                            }

                            // Switch Bar Style (Slim <-> Islands)
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: styleMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰕮"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: styleMa.containsMouse ? mocha.mauve : mocha.subtext0
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: styleMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/toggle_bar_style.sh"])
                                }
                            }

                            // Toggle Window Gaps / Padding (Flush Tiling <-> Standard Gaps)
                            Rectangle {
                                width: barWindow.s(22); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: ShellSettings.noGaps
                                    ? Qt.rgba(mocha.mauve.r, mocha.mauve.g, mocha.mauve.b, 0.25)
                                    : (gapsMa.containsMouse ? barWindow.innerPillHover : "transparent")
                                Text {
                                    anchors.centerIn: parent
                                    text: ShellSettings.noGaps ? "󰕰" : "󰕯"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                    color: ShellSettings.noGaps ? mocha.mauve : (gapsMa.containsMouse ? mocha.blue : mocha.subtext0)
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                                MouseArea {
                                    id: gapsMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/toggle_gaps.sh toggle"])
                                }
                            }
                        }
                    }

                    // 2. Compact Workspaces Pill
                    Rectangle {
                        height: barWindow.s(24)
                        width: workspacesModel.count > 0 ? wsRow.implicitWidth + barWindow.s(10) : 0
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

                                    width: isActive ? barWindow.s(22) : barWindow.s(18)
                                    height: barWindow.s(18)
                                    radius: barWindow.pillRadius
                                    color: isActive
                                        ? mocha.mauve
                                        : (isHovered
                                            ? Qt.rgba(mocha.text.r, mocha.text.g, mocha.text.b, 0.22)
                                            : (isOccupied ? Qt.rgba(mocha.text.r, mocha.text.g, mocha.text.b, 0.12) : "transparent"))
                                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: model.wsId
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: barWindow.s(10)
                                        font.weight: wsItem.isActive ? Font.Black : (wsItem.isOccupied ? Font.Bold : Font.Medium)
                                        color: wsItem.isActive ? mocha.crust : (wsItem.isOccupied || wsItem.isHovered ? mocha.text : mocha.overlay0)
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

                    // 3. Compact Media Transport Pill (matching reference bar left side)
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
                                color: prevMa.containsMouse ? mocha.text : mocha.subtext0
                                MouseArea {
                                    id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Quickshell.execDetached(["playerctl", "previous"]); BarData.refreshMusic(); }
                                }
                            }
                            Text {
                                text: barWindow.isPlaying ? "󰏤" : "󰐊"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(15)
                                color: playMa.containsMouse ? mocha.green : (barWindow.isPlaying ? mocha.text : mocha.subtext0)
                                MouseArea {
                                    id: playMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Quickshell.execDetached(["playerctl", "play-pause"]); BarData.refreshMusic(); }
                                }
                            }
                            Text {
                                text: "󰒭"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                color: nextMa.containsMouse ? mocha.text : mocha.subtext0
                                MouseArea {
                                    id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Quickshell.execDetached(["playerctl", "next"]); BarData.refreshMusic(); }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // CENTER CLUSTER: Media Track + Clock + Weather + Equalizer
                // =============================================================
                Row {
                    id: centerCluster
                    anchors.centerIn: parent
                    spacing: barWindow.s(6)

                    // Active Media Track Pill (e.g. [ 󰎈 Song Title ])
                    Rectangle {
                        visible: barWindow.isMediaActive
                        height: barWindow.s(24)
                        width: Math.min(mediaTrackRow.implicitWidth + barWindow.s(18), barWindow.s(240))
                        radius: barWindow.pillRadius
                        color: mediaPillMa.containsMouse ? barWindow.innerPillHover : Qt.rgba(mocha.crust.r, mocha.crust.g, mocha.crust.b, 0.62)
                        border.width: 1
                        border.color: barWindow.isPlaying ? Qt.rgba(mocha.green.r, mocha.green.g, mocha.green.b, 0.45) : barWindow.innerBorder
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
                                color: barWindow.isPlaying ? mocha.green : mocha.mauve
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.displayArtist !== "" ? (barWindow.displayTitle + " [" + barWindow.displayArtist + "]") : barWindow.displayTitle
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(11); font.weight: Font.Bold
                                color: mocha.text
                                width: Math.min(implicitWidth, barWindow.s(195))
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: mediaPillMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle music"])
                        }
                    }

                    // Clock Pill
                    Rectangle {
                        height: barWindow.s(24)
                        width: clockRow.implicitWidth + barWindow.s(18)
                        radius: barWindow.pillRadius
                        color: clockMa.containsMouse ? barWindow.innerPillHover : barWindow.innerPill
                        border.width: 1
                        border.color: clockMa.containsMouse ? Qt.rgba(mocha.mauve.r, mocha.mauve.g, mocha.mauve.b, 0.45) : barWindow.innerBorder
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            id: clockRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(8)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.timeStr
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(12); font.weight: Font.Black
                                color: mocha.text
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.fullDateStr
                                visible: !barWindow.isMediaActive
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Medium
                                color: mocha.subtext0
                            }
                        }

                        MouseArea {
                            id: clockMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle calendar"])
                        }
                    }

                    // Weather + Coffee Pill
                    Rectangle {
                        height: barWindow.s(24)
                        width: weatherRow.implicitWidth + barWindow.s(16)
                        radius: barWindow.pillRadius
                        color: weatherMa.containsMouse ? barWindow.innerPillHover : barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            id: weatherRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(6)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.weatherIcon
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                color: Qt.tint(barWindow.weatherHex, Qt.rgba(mocha.mauve.r, mocha.mauve.g, mocha.mauve.b, 0.35))
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.weatherTemp
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(11); font.weight: Font.Bold
                                color: mocha.peach
                            }
                            Rectangle {
                                width: 1; height: barWindow.s(11); anchors.verticalCenter: parent.verticalCenter
                                color: Qt.rgba(mocha.text.r, mocha.text.g, mocha.text.b, 0.14)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.isCoffeeActive ? "󰅶" : "󰅷"
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(13)
                                color: barWindow.isCoffeeActive ? mocha.peach : (coffeeSlimMa.containsMouse ? mocha.text : mocha.subtext0)
                                MouseArea {
                                    id: coffeeSlimMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        BarData.isCoffeeActive = !barWindow.isCoffeeActive;
                                        Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/coffee.sh --toggle"]);
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: weatherMa
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            width: parent.width - barWindow.s(26)
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle calendar"])
                        }
                    }

                    // Mini Animated Equalizer Pill when Playing (echoes cava pill in reference bar)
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
                                    { lo: 3, hi: 11, dur: 420 },
                                    { lo: 4, hi: 12, dur: 310 },
                                    { lo: 2, hi: 10, dur: 490 },
                                    { lo: 4, hi: 12, dur: 360 },
                                    { lo: 3, hi: 9,  dur: 450 }
                                ]
                                delegate: Rectangle {
                                    width: barWindow.s(2)
                                    height: barWindow.s(modelData.lo)
                                    radius: 1
                                    anchors.bottom: parent.bottom
                                    color: index % 2 === 0 ? mocha.mauve : mocha.blue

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
                // RIGHT CLUSTER: Recording + Tray + Sys + Hardware + Lock/Power
                // =============================================================
                Row {
                    id: rightCluster
                    anchors.right: parent.right
                    anchors.rightMargin: barWindow.s(6)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: barWindow.s(6)

                    // Recording Indicator Pill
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

                    // System Tray Pill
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
                                    id: slimTrayIcon
                                    source: modelData.icon || ""
                                    fillMode: Image.PreserveAspectFit
                                    sourceSize: Qt.size(barWindow.s(15), barWindow.s(15))
                                    width: barWindow.s(15); height: barWindow.s(15)
                                    anchors.verticalCenter: parent.verticalCenter
                                    opacity: slimTrayMa.containsMouse ? 1.0 : 0.85

                                    QsMenuAnchor {
                                        id: slimMenuAnchor
                                        anchor.window: barWindow
                                        anchor.item: slimTrayIcon
                                        menu: modelData.menu
                                    }

                                    MouseArea {
                                        id: slimTrayMa
                                        anchors.fill: parent; hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                        onClicked: mouse => {
                                            if (mouse.button === Qt.LeftButton) {
                                                if (modelData.isMenuOnly || modelData.onlyMenu) slimMenuAnchor.open();
                                                else if (typeof modelData.activate === "function") modelData.activate();
                                            } else if (mouse.button === Qt.MiddleButton) {
                                                if (typeof modelData.secondaryActivate === "function") modelData.secondaryActivate();
                                            } else if (mouse.button === Qt.RightButton) {
                                                if (modelData.menu) slimMenuAnchor.open();
                                                else if (typeof modelData.contextMenu === "function") modelData.contextMenu(mouse.x, mouse.y);
                                                else if (typeof modelData.activate === "function") modelData.activate();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // System Monitor Pill (CPU + RAM)
                    Rectangle {
                        height: barWindow.s(24)
                        width: sysRow.implicitWidth + barWindow.s(16)
                        radius: barWindow.pillRadius
                        color: sysSlimMa.containsMouse ? barWindow.innerPillHover : barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            id: sysRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(6)
                            Text { anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12); color: mocha.green }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: barWindow.cpuPercent; font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Bold; color: mocha.text }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12); color: mocha.sapphire }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: barWindow.ramPercent; font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Bold; color: mocha.text }
                        }

                        MouseArea {
                            id: sysSlimMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle sysmon"])
                        }
                    }

                    // Unified Hardware Controls Pill (KB, Volume, WiFi, BT, Battery)
                    Rectangle {
                        height: barWindow.s(24)
                        width: hwRow.implicitWidth + barWindow.s(16)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder

                        Row {
                            id: hwRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(9)

                            // Keyboard Layout
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.kbLayout
                                font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Black
                                color: kbSlimMa.containsMouse ? mocha.mauve : mocha.subtext0
                                MouseArea {
                                    id: kbSlimMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", "main", "next"])
                                }
                            }

                            // Customization Language Toggle (ES / EN)
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: uiLangSlimTxt.implicitWidth + barWindow.s(8)
                                height: barWindow.s(16)
                                radius: barWindow.s(4)
                                color: uiLangSlimMa.containsMouse ? barWindow.innerPillHover : Qt.rgba(mocha.mauve.r, mocha.mauve.g, mocha.mauve.b, 0.14)
                                border.width: 1
                                border.color: uiLangSlimMa.containsMouse ? mocha.mauve : barWindow.innerBorder

                                Text {
                                    id: uiLangSlimTxt
                                    anchors.centerIn: parent
                                    text: ShellSettings.uiLanguage.toUpperCase()
                                    font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(9); font.weight: Font.Black
                                    color: uiLangSlimMa.containsMouse ? mocha.text : mocha.mauve
                                }

                                MouseArea {
                                    id: uiLangSlimMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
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
                                        color: barWindow.isMuted ? mocha.overlay0 : mocha.peach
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

                            // Network (WiFi / Eth)
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: barWindow.showEthernet ? "󰈀" : barWindow.wifiIcon
                                font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(14)
                                color: (barWindow.showEthernet ? barWindow.ethStatus === "Connected" : barWindow.isWifiOn) ? mocha.blue : mocha.overlay0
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
                                color: barWindow.isBtOn ? mocha.mauve : mocha.overlay0
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle network bt"])
                                }
                            }

                            // Battery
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
                                        color: barWindow.batColor
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: barWindow.batPercent
                                        font.family: "JetBrains Mono"; font.pixelSize: barWindow.s(10); font.weight: Font.Bold
                                        color: barWindow.batColor
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/qs_manager.sh toggle battery"])
                                }
                            }
                        }
                    }

                    // Lock & Power / Notifications Pill (far right edge matching screenshot)
                    Rectangle {
                        height: barWindow.s(24)
                        width: powerRow.implicitWidth + barWindow.s(12)
                        radius: barWindow.pillRadius
                        color: barWindow.innerPill
                        border.width: 1
                        border.color: barWindow.innerBorder

                        Row {
                            id: powerRow
                            anchors.centerIn: parent
                            spacing: barWindow.s(6)

                            Rectangle {
                                width: barWindow.s(20); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: lockSlimMa.containsMouse ? barWindow.innerPillHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰌾"
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12)
                                    color: lockSlimMa.containsMouse ? mocha.yellow : mocha.subtext0
                                }
                                MouseArea {
                                    id: lockSlimMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["bash", "-c", "~/.config/hypr/scripts/lock.sh"])
                                }
                            }

                            Rectangle {
                                width: barWindow.s(20); height: barWindow.s(20); radius: barWindow.itemRadius
                                color: pwrSlimMa.containsMouse ? Qt.rgba(mocha.red.r, mocha.red.g, mocha.red.b, 0.28) : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    font.family: "Iosevka Nerd Font"; font.pixelSize: barWindow.s(12)
                                    color: pwrSlimMa.containsMouse ? mocha.red : mocha.text
                                }
                                MouseArea {
                                    id: pwrSlimMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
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
