import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

Rectangle {
    id: board
    required property var schedule
    required property real sf
    required property real epoch
    signal openSchedule()
    readonly property var lessons: schedule && schedule.lessons ? schedule.lessons : []
    readonly property bool needsLogin: schedule && schedule.status === "signin"
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Qt.tint(Theme.mantle, Qt.alpha(Theme.aetherAccent, 0.14)) }
        GradientStop { position: 0.6; color: Theme.mantle }
        GradientStop { position: 1; color: Qt.tint(Theme.mantle, Qt.alpha(Theme.relicAccent, 0.12)) }
    }
    border.color: Qt.alpha(Theme.relicAccent, 0.55)
    radius: 12 * sf

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * board.sf
        spacing: 5 * board.sf
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "⚔"
                color: Theme.relicAccent
                font.pixelSize: 24 * board.sf
            }
            Label {
                Layout.fillWidth: true
                text: board.lessons.length
                    ? ShellSettings.tr("Gremio de Xyrus · ", "Xyrus Guild · ") + board.schedule.header
                    : ShellSettings.tr("Gremio de Xyrus", "Xyrus Guild")
                elide: Text.ElideRight
                font.family: "serif"
                font.bold: true
                font.pixelSize: 21 * board.sf
                color: Theme.text
            }
            Button {
                visible: board.needsLogin || !!(board.schedule && board.schedule.link)
                text: board.needsLogin
                    ? ShellSettings.tr("Conectar Studie+", "Connect Studie+")
                    : ShellSettings.tr("Abrir horario ↗", "Open schedule ↗")
                onClicked: board.openSchedule()
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.relicAccent }
        Label {
            visible: !board.lessons.length
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: board.needsLogin ? ShellSettings.tr("Inicia sesión en Studie+ para ver tus clases. Al terminar, cierra esa ventana de Firefox.", "Sign in to Studie+ to view your classes. Close that Firefox window when done.")
                : board.schedule && board.schedule.status === "unavailable" ? ShellSettings.tr("No se pudo consultar Studie+. Vuelve a abrir el horario más tarde.", "Could not reach Studie+. Reopen the schedule later.")
                : !board.schedule || board.schedule.status === "loading" ? ShellSettings.tr("Consultando el horario…", "Checking schedule…")
                : ShellSettings.tr("Sin compromisos registrados.", "No scheduled commitments.")
            color: Theme.subtext1
        }
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: board.lessons
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                required property int index
                required property var modelData
                readonly property bool active: board.epoch >= modelData.start && board.epoch < modelData.end
                width: ListView.view.width
                height: 30 * board.sf
                color: active ? Qt.alpha(Theme.aetherAccent, 0.24) : (index % 2 ? Theme.surface0 : Qt.alpha(Theme.base, 0.55))
                Rectangle {
                    anchors.left: parent.left
                    height: parent.height - 2
                    width: 3 * board.sf
                    color: modelData.type === "class" ? Theme.relicAccent : Theme.aetherAccent
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8 * board.sf
                    anchors.rightMargin: 12 * board.sf
                    spacing: 12 * board.sf
                    Label {
                        Layout.preferredWidth: 150 * board.sf
                        text: modelData.time || Qt.formatTime(new Date(modelData.start * 1000), "HH:mm")
                        color: Theme.relicAccent
                        font.family: "JetBrains Mono"
                        font.pixelSize: 14 * board.sf
                    }
                    Label {
                        Layout.fillWidth: true
                        text: modelData.subject || (ShellSettings.tr("Descanso · ", "Break · ") + modelData.desc)
                        font.family: "serif"
                        font.pixelSize: 17 * board.sf
                        elide: Text.ElideRight
                        color: Theme.text
                    }
                    Label { text: modelData.room || ""; color: Theme.subtext0 }
                }
            }
        }
    }
}
