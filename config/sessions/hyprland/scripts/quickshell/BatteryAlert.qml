import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: alertScope

    readonly property int batLevel: {
        let n = parseInt(BarData.batPercent);
        return isNaN(n) ? 100 : n;
    }
    readonly property string batStatus: BarData.batStatus
    readonly property bool isDischarging: !BarData.isDesktop && batStatus === "Discharging"

    property string alertMode: "none" // "none" | "low" | "critical"
    readonly property bool alertVisible: alertMode !== "none"
    property bool isTestMode: false
    property int displayLevel: batLevel
    property int countdownSeconds: 60

    property bool warned15: false
    property bool warned5: false

    function dismissAlert() {
        suspendCountdownTimer.stop();
        autoDismissTimer.stop();
        alertMode = "none";
        isTestMode = false;
    }

    function suspendNow() {
        let wasTest = isTestMode;
        dismissAlert();
        if (!wasTest) {
            Quickshell.execDetached(["systemctl", "suspend"]);
        }
    }

    function evaluateBattery() {
        if (BarData.isDesktop || batStatus === "Unknown" || batStatus === "") return;

        if (!isDischarging) {
            if (!isTestMode && alertMode !== "none") {
                dismissAlert();
            }
            if (batLevel > 5 || batStatus === "Charging" || batStatus === "Full") {
                warned5 = false;
            }
            if (batLevel > 17 || batStatus === "Charging" || batStatus === "Full") {
                warned15 = false;
            }
            return;
        }

        if (batLevel <= 5) {
            if (!warned5) {
                warned5 = true;
                warned15 = true;
                isTestMode = false;
                displayLevel = batLevel;
                countdownSeconds = 60;
                alertMode = "critical";
                autoDismissTimer.stop();
                suspendCountdownTimer.restart();
            } else if (alertMode === "critical" && !isTestMode) {
                displayLevel = batLevel;
            }
        } else if (batLevel <= 15) {
            if (!warned15) {
                warned15 = true;
                isTestMode = false;
                displayLevel = batLevel;
                alertMode = "low";
                suspendCountdownTimer.stop();
                autoDismissTimer.restart();
            } else if (alertMode === "low" && !isTestMode) {
                displayLevel = batLevel;
            }
        } else if (batLevel > 17) {
            warned15 = false;
            warned5 = false;
        }
    }

    Connections {
        target: BarData
        function onBatPercentChanged() { alertScope.evaluateBattery(); }
        function onBatStatusChanged() { alertScope.evaluateBattery(); }
    }

    // Revisa estado inicial tras cargar BarData (útil si el equipo arranca ya con <= 15%)
    Timer {
        interval: 2500
        running: true
        repeat: false
        onTriggered: alertScope.evaluateBattery()
    }

    // Auto-ocultar aviso de 15% tras 20 s
    Timer {
        id: autoDismissTimer
        interval: 20000
        repeat: false
        onTriggered: {
            if (alertScope.alertMode === "low") {
                alertScope.dismissAlert();
            }
        }
    }

    // Cuenta atrás de 60 s para suspensión al 5%
    Timer {
        id: suspendCountdownTimer
        interval: 1000
        repeat: true
        running: false
        onTriggered: {
            if (alertScope.alertMode !== "critical") {
                stop();
                return;
            }
            if (!alertScope.isTestMode && !alertScope.isDischarging) {
                alertScope.dismissAlert();
                return;
            }
            if (!alertScope.isTestMode && (alertScope.countdownSeconds % 2 === 0)) {
                acQuickCheck.running = false;
                acQuickCheck.running = true;
            }
            alertScope.countdownSeconds -= 1;
            if (alertScope.countdownSeconds <= 0) {
                stop();
                let wasTest = alertScope.isTestMode;
                alertScope.dismissAlert();
                if (!wasTest && alertScope.isDischarging) {
                    Quickshell.execDetached(["systemctl", "suspend"]);
                }
            }
        }
    }

    // Verificación rápida de cargador durante la cuenta atrás crítica
    Process {
        id: acQuickCheck
        command: ["bash", "-c", "cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                let st = this.text.trim();
                if (st !== "" && st !== "Discharging" && !alertScope.isTestMode && alertScope.alertMode === "critical") {
                    alertScope.dismissAlert();
                }
            }
        }
    }

    IpcHandler {
        target: "batteryalert"

        function testLow(): void {
            alertScope.isTestMode = true;
            alertScope.displayLevel = 15;
            alertScope.alertMode = "low";
            suspendCountdownTimer.stop();
            autoDismissTimer.restart();
        }

        function testCritical(): void {
            alertScope.isTestMode = true;
            alertScope.displayLevel = 5;
            alertScope.countdownSeconds = 60;
            alertScope.alertMode = "critical";
            autoDismissTimer.stop();
            suspendCountdownTimer.restart();
        }

        function dismiss(): void {
            alertScope.dismissAlert();
        }
    }

    Variants {
        model: alertScope.alertVisible ? Quickshell.screens : []

        delegate: Component {
            PanelWindow {
                id: alertWindow
                required property var modelData
                screen: modelData

                WlrLayershell.namespace: "qs-battery-alert"
                WlrLayershell.layer: WlrLayer.Overlay
                exclusionMode: ExclusionMode.Ignore
                focusable: false
                color: "transparent"

                anchors {
                    top: true
                }
                margins.top: 76

                readonly property bool isCritical: alertScope.alertMode === "critical"
                readonly property color accentColor: isCritical ? Theme.red : Theme.yellow

                implicitWidth: 460
                implicitHeight: isCritical ? 214 : 146

                Rectangle {
                    id: card
                    anchors.fill: parent
                    radius: 14
                    color: Qt.alpha(Theme.base, 0.94)
                    border.width: 2
                    border.color: alertWindow.accentColor

                    // Franja superior luminosa
                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 2
                        height: 3
                        radius: 2
                        color: alertWindow.accentColor
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 12

                        // Encabezado
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                width: 40
                                height: 40
                                radius: 10
                                color: Qt.alpha(alertWindow.accentColor, 0.16)
                                border.width: 1
                                border.color: Qt.alpha(alertWindow.accentColor, 0.55)

                                Text {
                                    anchors.centerIn: parent
                                    text: alertWindow.isCritical ? "󰂃" : "󰁻"
                                    font.family: "Iosevka Nerd Font"
                                    font.pixelSize: 22
                                    color: alertWindow.accentColor
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: alertWindow.isCritical
                                        ? ShellSettings.tr(
                                            "Batería crítica (" + alertScope.displayLevel + "%)",
                                            "Critical Battery (" + alertScope.displayLevel + "%)"
                                          )
                                        : ShellSettings.tr(
                                            "Batería baja (" + alertScope.displayLevel + "%)",
                                            "Low Battery (" + alertScope.displayLevel + "%)"
                                          )
                                    font.family: "Iosevka Nerd Font"
                                    font.pixelSize: 16
                                    font.bold: true
                                    color: alertWindow.accentColor
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: alertWindow.isCritical
                                        ? ShellSettings.tr(
                                            "El sistema entrará en suspensión en " + alertScope.countdownSeconds + " s. Conecta el cargador para cancelar.",
                                            "System will enter suspend in " + alertScope.countdownSeconds + " s. Plug in the charger to cancel."
                                          )
                                        : ShellSettings.tr(
                                            "Conecta el cargador pronto. Al 5% el sistema se suspenderá automáticamente.",
                                            "Plug in your charger soon. At 5% the system will suspend automatically."
                                          )
                                    font.family: "Iosevka Nerd Font"
                                    font.pixelSize: 13
                                    color: Theme.text
                                }
                            }
                        }

                        // Barra de progreso de cuenta atrás (solo en alerta crítica 5%)
                        Rectangle {
                            visible: alertWindow.isCritical
                            Layout.fillWidth: true
                            height: 8
                            radius: 4
                            color: Qt.alpha(Theme.surface1, 0.85)
                            clip: true

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(0, parent.width * (alertScope.countdownSeconds / 60.0))
                                radius: 4
                                color: Theme.red

                                Behavior on width {
                                    NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        // Botones de acción
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Text {
                                visible: alertScope.isTestMode
                                text: ShellSettings.tr("Modo prueba", "Test mode")
                                font.family: "Iosevka Nerd Font"
                                font.pixelSize: 11
                                color: Theme.subtext0
                            }

                            Item { Layout.fillWidth: true }

                            // Botón Suspender ahora (solo al 5%)
                            Rectangle {
                                visible: alertWindow.isCritical
                                implicitHeight: 32
                                implicitWidth: suspendRow.implicitWidth + 22
                                radius: 8
                                color: suspendMa.containsMouse
                                    ? Qt.alpha(Theme.red, 0.32)
                                    : Qt.alpha(Theme.red, 0.20)
                                border.width: 1
                                border.color: Qt.alpha(Theme.red, 0.70)

                                RowLayout {
                                    id: suspendRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        text: "󰤄"
                                        font.family: "Iosevka Nerd Font"
                                        font.pixelSize: 14
                                        color: Theme.red
                                    }
                                    Text {
                                        text: ShellSettings.tr("Suspender ahora", "Suspend now")
                                        font.family: "Iosevka Nerd Font"
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: Theme.text
                                    }
                                }

                                MouseArea {
                                    id: suspendMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: alertScope.suspendNow()
                                }
                            }

                            // Botón Cancelar / Entendido
                            Rectangle {
                                implicitHeight: 32
                                implicitWidth: dismissRow.implicitWidth + 22
                                radius: 8
                                color: dismissMa.containsMouse
                                    ? Qt.alpha(Theme.surface2, 0.90)
                                    : Qt.alpha(Theme.surface1, 0.85)
                                border.width: 1
                                border.color: Qt.alpha(Theme.overlay0, 0.55)

                                RowLayout {
                                    id: dismissRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        text: alertWindow.isCritical ? "󰅖" : "󰄬"
                                        font.family: "Iosevka Nerd Font"
                                        font.pixelSize: 14
                                        color: Theme.subtext1
                                    }
                                    Text {
                                        text: alertWindow.isCritical
                                            ? ShellSettings.tr("Cancelar", "Cancel")
                                            : ShellSettings.tr("Entendido", "Got it")
                                        font.family: "Iosevka Nerd Font"
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: Theme.text
                                    }
                                }

                                MouseArea {
                                    id: dismissMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: alertScope.dismissAlert()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
