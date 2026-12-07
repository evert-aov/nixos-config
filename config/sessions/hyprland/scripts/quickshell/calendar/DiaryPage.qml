import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"

Rectangle {
    id: page
    required property real sf
    required property string scriptsDir
    signal closePage()
    readonly property date entryDate: new Date()

    color: ShellSettings.tbateMode ? Qt.alpha(Theme.base, 0.96) : Theme.panelBackground
    border.color: ShellSettings.tbateMode ? Qt.alpha(Theme.relicAccent, 0.35) : Theme.surface1
    border.width: 1
    radius: 20 * sf
    clip: true

    TbateBackdrop {
        anchors.fill: parent
        sigilOpacity: 0.12
    }

    MouseArea { anchors.fill: parent }

    FileView {
        id: note
        path: Quickshell.env("HOME") + "/Life/Obsidian/Diary/" + Qt.formatDate(page.entryDate, "yyyy/dd.MM") + ".md"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 56 * page.sf, 760 * page.sf)
        height: parent.height - 52 * page.sf
        spacing: 12 * page.sf

        RowLayout {
            Layout.fillWidth: true
            spacing: 10 * page.sf

            Text {
                text: "󰂺"
                font.family: "Iosevka Nerd Font"
                font.pixelSize: 18 * page.sf
                color: ShellSettings.tbateMode ? Theme.relicAccent : Theme.mauve
            }

            Label {
                Layout.fillWidth: true
                text: Qt.formatDate(page.entryDate, "dd.MM.yyyy")
                font.family: "JetBrains Mono"
                font.weight: Font.Bold
                font.pixelSize: 13 * page.sf
                color: Theme.subtext0
            }

            Rectangle {
                height: 32 * page.sf
                width: obsLbl.implicitWidth + 24 * page.sf
                radius: 8 * page.sf
                color: obsMa.containsMouse
                    ? Qt.alpha(Theme.aetherAccent, 0.24)
                    : Qt.alpha(Theme.surface0, 0.85)
                border.color: obsMa.containsMouse ? Theme.relicAccent : Qt.alpha(Theme.aetherAccent, 0.45)
                border.width: 1

                Text {
                    id: obsLbl
                    anchors.centerIn: parent
                    text: "󰠮  " + ShellSettings.tr("Escribir en Obsidian", "Write in Obsidian")
                    font.family: "JetBrains Mono"
                    font.weight: Font.Bold
                    font.pixelSize: 12 * page.sf
                    color: Theme.text
                }

                MouseArea {
                    id: obsMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached([
                        "bash",
                        page.scriptsDir + "/diary_manager.sh",
                        "--tbate",
                        Qt.formatDate(page.entryDate, "yyyy-MM-dd")
                    ])
                }
            }

            Rectangle {
                height: 32 * page.sf
                width: backLbl.implicitWidth + 24 * page.sf
                radius: 8 * page.sf
                color: backMa.containsMouse
                    ? Qt.alpha(Theme.relicAccent, 0.22)
                    : Qt.alpha(Theme.surface0, 0.85)
                border.color: backMa.containsMouse ? Theme.relicAccent : Theme.surface1
                border.width: 1

                Text {
                    id: backLbl
                    anchors.centerIn: parent
                    text: "󰌍  " + ShellSettings.tr("Volver", "Back")
                    font.family: "JetBrains Mono"
                    font.weight: Font.Bold
                    font.pixelSize: 12 * page.sf
                    color: backMa.containsMouse ? Theme.relicAccent : Theme.text
                }

                MouseArea {
                    id: backMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.closePage()
                }
            }
        }

        Label {
            text: ShellSettings.tr("Crónica del día", "Daily Chronicle")
            font.family: "JetBrains Mono"
            font.weight: Font.Black
            font.pixelSize: 26 * page.sf
            color: ShellSettings.tbateMode ? Theme.relicAccent : Theme.text
        }

        Rectangle {
            Layout.fillWidth: true
            height: 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Theme.aetherAccent }
                GradientStop { position: 0.5; color: Theme.relicAccent }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Rectangle {
            Layout.fillHeight: true
            Layout.fillWidth: true
            radius: 12 * page.sf
            color: Qt.alpha(Theme.mantle, 0.72)
            border.color: Theme.surface1
            border.width: 1

            ScrollView {
                id: scroll
                anchors.fill: parent
                anchors.margins: 16 * page.sf
                contentWidth: availableWidth
                clip: true

                Text {
                    width: scroll.availableWidth
                    readonly property string body: note.loaded ? note.text().replace(/^#diary\s*/, "").replace(/^# Crónica del día\s*/, "").replace(/\n*> ¿Qué harías distinto mañana\?\s*$/, "").trim() : ""
                    text: body || ShellSettings.tr("La página de hoy está en blanco.", "Today's page is blank.")
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    lineHeight: 1.45
                    font.family: "JetBrains Mono"
                    font.pixelSize: 15 * page.sf
                    color: body ? Theme.text : Theme.subtext0
                }
            }
        }

        Label {
            text: "󱐋  " + ShellSettings.tr("¿Qué harías distinto mañana?", "What would you do differently tomorrow?")
            color: ShellSettings.tbateMode ? Theme.aetherAccent : Theme.subtext1
            font.family: "JetBrains Mono"
            font.italic: true
            font.pixelSize: 14 * page.sf
        }
    }
}
