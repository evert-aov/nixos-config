import QtQuick
import QtQuick.Window
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: window
    focus: true

    // Compatibility with Main.qml preloadWidget properties
    property var notifModel: null
    property var liveNotifs: null

    // --- Responsive Scaling Logic ---
    Scaler {
        id: scaler
        currentWidth: Screen.width
    }

    function s(val) {
        return scaler.s(val);
    }

    Caching { id: paths }

    // -------------------------------------------------------------------------
    // COLORS (Dynamic Matugen Palette)
    // -------------------------------------------------------------------------
    MatugenColors { id: _theme }

    readonly property color base: _theme.base
    readonly property color mantle: _theme.mantle
    readonly property color crust: _theme.crust
    readonly property color text: _theme.text
    readonly property color subtext0: _theme.subtext0
    readonly property color overlay0: _theme.overlay0 || "#6c7086"
    readonly property color surface0: _theme.surface0
    readonly property color surface1: _theme.surface1
    readonly property color surface2: _theme.surface2
    readonly property color mauve: _theme.mauve || "#cba6f7"
    readonly property color pink: _theme.pink || "#f5c2e7"
    readonly property color blue: _theme.blue || "#89b4fa"
    readonly property color sapphire: _theme.sapphire || "#74c7ec"
    readonly property color green: _theme.green || "#a6e3a1"
    readonly property color peach: _theme.peach || "#fab387"

    // -------------------------------------------------------------------------
    // STATE: SECTIONS (apps | files | terminal) & WALLPAPER
    // -------------------------------------------------------------------------
    property string activeSection: "apps"
    property string currentDir: Quickshell.env("HOME")
    property string wallpaperSource: "file://" + paths.getCacheDir("wallpaper_picker") + "/current_wallpaper.png"
    property int wallpaperRevision: 0

    property var allApps: []
    property var allFiles: []
    readonly property var terminalPresets: [
        { name: ShellSettings.tr("Terminal Kitty", "Kitty Shell"),          cmd: "kitty",                                      glyph: "󰆍", kind: "exec" },
        { name: ShellSettings.tr("Archivos Yazi", "Yazi Files"),            cmd: "kitty yazi",                                 glyph: "󰉋", kind: "exec" },
        { name: "Neovim",                                                   cmd: "kitty nvim",                                 glyph: "", kind: "exec" },
        { name: ShellSettings.tr("Monitor del Sistema", "System Monitor"),  cmd: "kitty htop",                                 glyph: "󰄪", kind: "exec" },
        { name: "Fastfetch",                                                cmd: "kitty --hold fastfetch",                     glyph: "󰌢", kind: "exec" },
        { name: ShellSettings.tr("Directorio NixOS", "NixOS Directory"),    cmd: "kitty --directory ~/nixos-configuration",    glyph: "󱄅", kind: "exec" },
        { name: ShellSettings.tr("Desplegar NixOS", "Deploy NixOS"),        cmd: "kitty --hold -d ~/nixos-configuration ./deploy.sh", glyph: "󰑓", kind: "exec" },
        { name: ShellSettings.tr("Espejo Android", "Android Mirror"),       cmd: "bash ~/.config/hypr/scripts/scrcpy_launch.sh", glyph: "󰄜", kind: "exec" },
        { name: ShellSettings.tr("Selector de Color", "Color Picker"),      cmd: "bash ~/.config/hypr/scripts/color_picker.sh",  glyph: "󰈊", kind: "exec" }
    ]

    function evaluateMath(raw) {
        let s = (raw || "").trim();
        if (!s.startsWith("=")) return null;
        let expr = s.slice(1).trim();
        if (expr.length === 0) return null;
        // Allow numbers, operators, parens, commas, spaces, and Math identifiers only
        if (!/^[0-9+\-*/().,%^ \tA-Za-z]+$/.test(expr)) return null;
        let transformed = expr
            .replace(/\^/g, "**")
            .replace(/\bpi\b/gi, "Math.PI")
            .replace(/\be\b/g, "Math.E")
            .replace(/\b(sqrt|abs|sin|cos|tan|log|log10|exp|pow|round|floor|ceil|min|max)\b/gi, function(m) {
                return "Math." + m.toLowerCase();
            });
        // Reject any remaining bare identifiers that aren't Math.*
        let stripped = transformed.replace(/Math\.[A-Za-z0-9]+/g, "");
        if (/[A-Za-z_]/.test(stripped)) return null;
        try {
            let val = Function("\"use strict\"; return (" + transformed + ");")();
            if (typeof val === "number" && isFinite(val)) {
                return Number.isInteger(val) ? String(val) : String(parseFloat(val.toFixed(8)));
            }
        } catch (e) {
            return null;
        }
        return null;
    }

    readonly property bool isTbate: ShellSettings.tbateMode
    readonly property color aetherViolet: Theme.aetherAccent
    readonly property color relicGold: Theme.relicAccent

    readonly property var sectionDefs: isTbate ? [
        { id: "apps",     glyph: "󱐋", label: ShellSettings.tr("Reliquias", "Relics"), placeholder: ShellSettings.tr("Ascender: buscar reliquias y apps...", "Ascend: search relics & apps...") },
        { id: "files",    glyph: "󰉋", label: ShellSettings.tr("Zonas", "Zones"),      placeholder: ShellSettings.tr("Explorar zonas Relictomb...", "Explore Relictomb zones...") },
        { id: "terminal", glyph: "󰆍", label: ShellSettings.tr("Canto", "Chant"),      placeholder: ShellSettings.tr("Invocar comando en terminal...", "Cast command in terminal...") }
    ] : [
        { id: "apps",     glyph: "󰀻", label: ShellSettings.tr("Apps", "Apps"),           placeholder: ShellSettings.tr("Buscar aplicaciones...", "Search apps...") },
        { id: "files",    glyph: "󰉋", label: ShellSettings.tr("Directorio", "Directory"), placeholder: ShellSettings.tr("Filtrar directorio...", "Filter directory...") },
        { id: "terminal", glyph: "󰆍", label: ShellSettings.tr("Terminal", "Terminal"),   placeholder: ShellSettings.tr("Ejecutar en terminal...", "Run command in terminal...") }
    ]

    function currentPlaceholder() {
        for (let i = 0; i < sectionDefs.length; i++) {
            if (sectionDefs[i].id === activeSection) return sectionDefs[i].placeholder;
        }
        return ShellSettings.tr("Buscar...", "Search...");
    }

    function currentSectionGlyph() {
        for (let i = 0; i < sectionDefs.length; i++) {
            if (sectionDefs[i].id === activeSection) return sectionDefs[i].glyph;
        }
        return "󰍉";
    }

    function shellQuote(str) {
        return "'" + String(str).replace(/'/g, "'\\''") + "'";
    }

    function closeLauncher() {
        Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/qs_manager.sh", "close"]);
    }

    function switchSection(secId) {
        if (window.activeSection === secId) {
            searchInput.forceActiveFocus();
            return;
        }
        window.activeSection = secId;
        searchInput.text = "";
        if (secId === "files") {
            loadDirectory(window.currentDir, false);
        } else {
            rebuildList("");
        }
        searchInput.forceActiveFocus();
    }

    function cycleSection(step) {
        let idx = 0;
        for (let i = 0; i < sectionDefs.length; i++) {
            if (sectionDefs[i].id === activeSection) {
                idx = i;
                break;
            }
        }
        let next = (idx + step + sectionDefs.length) % sectionDefs.length;
        switchSection(sectionDefs[next].id);
    }

    // -------------------------------------------------------------------------
    // LIVE WALLPAPER FETCHER (awww query -> fallback current_wallpaper.png)
    // -------------------------------------------------------------------------
    Process {
        id: wallpaperPoller
        running: true
        command: ["bash", "-c", "img=$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1); if [ -n \"$img\" ] && [ -f \"$img\" ]; then printf '%s' \"$img\"; else printf '%s' \"$HOME/.cache/quickshell/wallpaper_picker/current_wallpaper.png\"; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                let p = (this.text || "").trim();
                if (p.length > 0) {
                    let nextUrl = "file://" + p;
                    if (nextUrl !== window.wallpaperSource) {
                        window.wallpaperSource = nextUrl;
                    } else {
                        window.wallpaperRevision++;
                    }
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // APPS & DIRECTORY FETCHERS
    // -------------------------------------------------------------------------
    Process {
        id: appFetcher
        running: true
        command: ["bash", "-c", "python3 " + Quickshell.env("HOME") + "/.config/hypr/scripts/quickshell/applauncher/app_fetcher.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (this.text && this.text.trim().length > 0) {
                        window.allApps = JSON.parse(this.text);
                        if (window.activeSection === "apps") {
                            rebuildList(searchInput.text);
                        }
                    }
                } catch (e) {
                    console.log("Error parsing apps list:", e);
                }
            }
        }
    }

    property string pendingDirPath: Quickshell.env("HOME")
    property bool pendingShowHidden: false

    function loadDirectory(dirPath, showHidden) {
        window.pendingDirPath = dirPath;
        window.pendingShowHidden = !!showHidden;
        dirFetcher.running = false;
        dirFetcher.command = [
            "python3",
            Quickshell.env("HOME") + "/.config/hypr/scripts/quickshell/applauncher/dir_fetcher.py",
            window.pendingDirPath,
            window.pendingShowHidden ? "1" : "0"
        ];
        dirFetcher.running = true;
    }

    Process {
        id: dirFetcher
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (this.text && this.text.trim().length > 0) {
                        let parsed = JSON.parse(this.text);
                        window.currentDir = parsed.cwd || window.currentDir;
                        window.allFiles = parsed.items || [];
                        if (window.activeSection === "files") {
                            rebuildList(searchInput.text);
                        }
                    }
                } catch (e) {
                    console.log("Error parsing directory list:", e);
                }
            }
        }
    }

    ListModel {
        id: listModel
    }

    // -------------------------------------------------------------------------
    // UNIFIED LIST BUILDER & ITEM ACTIVATION
    // -------------------------------------------------------------------------
    function rebuildList(rawQuery) {
        let rawTrim = (rawQuery || "").trim();
        let q = rawTrim.toLowerCase();
        listModel.clear();

        // Instant calculator mode whenever input starts with '='
        if (rawTrim.startsWith("=")) {
            let calcResult = evaluateMath(rawTrim);
            if (calcResult !== null) {
                listModel.append({
                    name: "= " + calcResult + ShellSettings.tr("  (Enter para copiar)", "  (Enter to copy)"),
                    exec: calcResult,
                    icon: "",
                    glyph: "󰃬",
                    action: "copy_calc",
                    path: ""
                });
            } else {
                listModel.append({
                    name: ShellSettings.tr("Escribe expresión, ej. = 1500 * 0.13", "Type expression, e.g. = 1500 * 0.13"),
                    exec: "",
                    icon: "",
                    glyph: "󰃬",
                    action: "noop",
                    path: ""
                });
            }
            itemList.currentIndex = 0;
            itemList.positionViewAtBeginning();
            return;
        }

        if (activeSection === "apps") {
            for (let i = 0; i < allApps.length; i++) {
                let a = allApps[i];
                if (q === "" || a.name.toLowerCase().includes(q)) {
                    listModel.append({
                        name: a.name,
                        exec: a.exec,
                        icon: a.icon || "",
                        glyph: "󰀻",
                        action: "app",
                        path: ""
                    });
                }
            }
        } else if (activeSection === "files") {
            for (let i = 0; i < allFiles.length; i++) {
                let f = allFiles[i];
                if (q === "" || f.name.toLowerCase().includes(q)) {
                    listModel.append({
                        name: f.name,
                        exec: "",
                        icon: "",
                        glyph: f.glyph || (f.isDir ? "󰉋" : "󰈙"),
                        action: f.action || (f.isDir ? "cd" : "open_file"),
                        path: f.path || ""
                    });
                }
            }
        } else if (activeSection === "terminal") {
            let trimmed = (rawQuery || "").trim();
            if (trimmed.length > 0) {
                listModel.append({
                    name: ShellSettings.tr("Ejecutar: ", "Run: ") + trimmed,
                    exec: "kitty --hold -e bash -lc " + shellQuote(trimmed),
                    icon: "",
                    glyph: "󰆍",
                    action: "term_run",
                    path: ""
                });
            }
            for (let i = 0; i < terminalPresets.length; i++) {
                let t = terminalPresets[i];
                if (q === "" || t.name.toLowerCase().includes(q) || t.cmd.toLowerCase().includes(q)) {
                    listModel.append({
                        name: t.name,
                        exec: t.cmd,
                        icon: "",
                        glyph: t.glyph,
                        action: "app",
                        path: ""
                    });
                }
            }
        }

        if (listModel.count > 0) {
            itemList.currentIndex = 0;
            itemList.positionViewAtBeginning();
        } else {
            itemList.currentIndex = -1;
        }
    }

    function activateItem(idx) {
        if (idx < 0 || idx >= listModel.count) return;
        let item = listModel.get(idx);

        if (item.action === "copy_calc" && item.exec !== "") {
            Quickshell.execDetached(["bash", "-c", "printf '%s' " + shellQuote(item.exec) + " | wl-copy && notify-send -a 'Calculator' -t 2200 'Resultado copiado' " + shellQuote(item.exec)]);
            closeLauncher();
        } else if (item.action === "noop") {
            return;
        } else if (item.action === "app" || item.action === "term_run") {
            Quickshell.execDetached(["bash", "-c", item.exec]);
            closeLauncher();
        } else if (item.action === "cd") {
            searchInput.text = "";
            loadDirectory(item.path, false);
        } else if (item.action === "open_dir") {
            Quickshell.execDetached(["bash", "-c", "nautilus " + shellQuote(item.path) + " >/dev/null 2>&1 &"]);
            closeLauncher();
        } else if (item.action === "open_file") {
            Quickshell.execDetached(["bash", "-c", "xdg-open " + shellQuote(item.path) + " >/dev/null 2>&1 &"]);
            closeLauncher();
        }
    }

    // -------------------------------------------------------------------------
    // FOCUS, LIFECYCLE & KEYBOARD SHORTCUTS
    // -------------------------------------------------------------------------
    Timer {
        id: focusTimer
        interval: 40
        running: true
        repeat: false
        onTriggered: searchInput.forceActiveFocus()
    }

    Connections {
        target: window
        function onVisibleChanged() {
            if (window.visible) {
                wallpaperPoller.running = false;
                wallpaperPoller.running = true;
                searchInput.text = "";
                if (window.activeSection === "files") {
                    loadDirectory(window.currentDir, false);
                } else {
                    rebuildList("");
                }
                focusTimer.restart();
                introAnim.restart();
            }
        }
    }

    Keys.onEscapePressed: {
        closeLauncher();
        event.accepted = true;
    }

    property real introPhase: 0
    NumberAnimation on introPhase {
        id: introAnim
        from: 0; to: 1; duration: 320; easing.type: Easing.OutCubic; running: true
    }

    // -------------------------------------------------------------------------
    // UI: ROUNDED BORDERED RECTANGLE (~63% LIVE WALLPAPER | ~37% FROSTED LIST)
    // -------------------------------------------------------------------------
    Rectangle {
        id: cardRoot
        anchors.fill: parent
        radius: window.s(22)
        color: "transparent"

        opacity: window.introPhase
        scale: 0.96 + (0.04 * window.introPhase)

        // Rounded corner mask applied to the entire composed card (wallpaper + frosted pane)
        Item {
            id: cardMask
            anchors.fill: parent
            layer.enabled: true
            visible: false
            Rectangle {
                anchors.fill: parent
                radius: cardRoot.radius
                color: "black"
            }
        }

        Item {
            id: cardContent
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: cardMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            Rectangle {
                anchors.fill: parent
                color: window.crust
            }

            // Full-bleed wallpaper layer across the card
            Image {
                id: wallpaperImg
                anchors.fill: parent
                source: window.wallpaperSource + (window.wallpaperRevision > 0 ? "?v=" + window.wallpaperRevision : "")
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                cache: false
            }

            // Main horizontal split: 63% wallpaper showcase + 37% frosted list panel
            RowLayout {
                anchors.fill: parent
                spacing: 0

            // =========================================================
            // LEFT (~63%): WALLPAPER SHOWCASE + FLOATING SECTION CIRCLES
            // =========================================================
            Item {
                id: leftPane
                Layout.fillHeight: true
                Layout.preferredWidth: Math.round(cardRoot.width * 0.63)
                clip: true

                // Subtle bottom gradient only if browsing a directory so cwd path is readable
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: window.s(54)
                    visible: window.activeSection === "files"
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: Qt.rgba(window.crust.r, window.crust.g, window.crust.b, 0.72) }
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: window.s(18)
                        anchors.rightMargin: window.s(18)
                        anchors.bottomMargin: window.s(12)
                        text: window.currentDir.replace(Quickshell.env("HOME"), "~")
                        font.family: "JetBrains Mono"
                        font.pixelSize: window.s(11)
                        font.weight: Font.Medium
                        color: window.text
                        elide: Text.ElideMiddle
                    }
                }

                // Floating vertical dock of circular section tabs (Apps, Directory, Terminal)
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: window.s(18)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: window.s(14)
                    z: 5

                    Repeater {
                        model: window.sectionDefs

                        Rectangle {
                            id: secBtn
                            property bool isActive: window.activeSection === modelData.id
                            width: window.s(42)
                            height: window.s(42)
                            radius: width / 2

                            color: isActive
                                ? Qt.rgba(window.text.r, window.text.g, window.text.b, 0.92)
                                : (secMa.containsMouse
                                    ? Qt.rgba(window.surface1.r, window.surface1.g, window.surface1.b, 0.85)
                                    : Qt.rgba(window.crust.r, window.crust.g, window.crust.b, 0.56))
                            border.width: 1
                            border.color: isActive
                                ? Qt.rgba(1, 1, 1, 0.9)
                                : Qt.rgba(window.text.r, window.text.g, window.text.b, secMa.containsMouse ? 0.35 : 0.16)

                            scale: secMa.pressed ? 0.92 : (secMa.containsMouse ? 1.06 : 1.0)
                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 180 } }
                            Behavior on border.color { ColorAnimation { duration: 180 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                font.family: "Iosevka Nerd Font"
                                font.pixelSize: window.s(17)
                                color: secBtn.isActive ? window.crust : window.text
                                Behavior on color { ColorAnimation { duration: 180 } }
                            }

                            // Hover label pill cleanly sliding out to the right
                            Rectangle {
                                anchors.left: parent.right
                                anchors.leftMargin: window.s(10)
                                anchors.verticalCenter: parent.verticalCenter
                                width: tipText.implicitWidth + window.s(18)
                                height: window.s(28)
                                radius: height / 2
                                color: Qt.rgba(window.crust.r, window.crust.g, window.crust.b, 0.82)
                                border.width: 1
                                border.color: Qt.rgba(window.mauve.r, window.mauve.g, window.mauve.b, 0.45)
                                opacity: secMa.containsMouse ? 1.0 : 0.0
                                visible: opacity > 0.01
                                Behavior on opacity { NumberAnimation { duration: 140 } }

                                Text {
                                    id: tipText
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: window.s(11)
                                    font.weight: Font.Medium
                                    color: window.text
                                }
                            }

                            MouseArea {
                                id: secMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: window.switchSection(modelData.id)
                            }
                        }
                    }
                }
            }

            // =========================================================
            // RIGHT (~37%): FROSTED GLASS PANEL WITH SEARCH & LIST
            // =========================================================
            Item {
                id: rightPane
                Layout.fillHeight: true
                Layout.fillWidth: true
                clip: true

                // Blurred slice of the same wallpaper behind the right glass pane
                Item {
                    anchors.fill: parent
                    clip: true

                    Image {
                        x: -leftPane.width
                        y: 0
                        width: cardRoot.width
                        height: cardRoot.height
                        source: wallpaperImg.source
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        cache: false
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blurMax: 48
                            blur: 0.72
                            saturation: 0.15
                        }
                    }

                    // Translucent Matugen dark glass tint over blurred wallpaper
                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(window.base.r, window.base.g, window.base.b, 0.76)
                    }

                    // Subtle inner left glass edge divider
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 1
                        color: Qt.rgba(window.text.r, window.text.g, window.text.b, 0.12)
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.topMargin: window.s(18)
                    anchors.bottomMargin: window.s(16)
                    anchors.leftMargin: window.s(16)
                    anchors.rightMargin: window.s(16)
                    spacing: window.s(12)

                    // Sleek pill search bar
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: window.s(40)
                        radius: height / 2
                        color: Qt.rgba(window.crust.r, window.crust.g, window.crust.b, 0.48)
                        border.width: 1
                        border.color: searchInput.activeFocus
                            ? Qt.rgba(window.mauve.r, window.mauve.g, window.mauve.b, 0.65)
                            : Qt.rgba(window.text.r, window.text.g, window.text.b, 0.12)
                        Behavior on border.color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: window.s(14)
                            anchors.rightMargin: window.s(14)
                            spacing: window.s(10)

                            Text {
                                text: window.currentSectionGlyph()
                                font.family: "Iosevka Nerd Font"
                                font.pixelSize: window.s(15)
                                color: searchInput.activeFocus ? window.mauve : window.subtext0
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            TextField {
                                id: searchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                background: Item {}
                                color: window.text
                                font.family: "JetBrains Mono"
                                font.pixelSize: window.s(13)
                                placeholderText: window.currentPlaceholder()
                                placeholderTextColor: Qt.rgba(window.subtext0.r, window.subtext0.g, window.subtext0.b, 0.8)
                                verticalAlignment: TextInput.AlignVCenter
                                focus: true

                                onTextChanged: {
                                    if (window.activeSection === "files" && text.startsWith(".") && !window.pendingShowHidden) {
                                        loadDirectory(window.currentDir, true);
                                    } else {
                                        rebuildList(text);
                                    }
                                }

                                Keys.onDownPressed: {
                                    if (itemList.currentIndex < listModel.count - 1) {
                                        itemList.currentIndex++;
                                    }
                                    event.accepted = true;
                                }
                                Keys.onUpPressed: {
                                    if (itemList.currentIndex > 0) {
                                        itemList.currentIndex--;
                                    }
                                    event.accepted = true;
                                }
                                Keys.onReturnPressed: {
                                    activateItem(itemList.currentIndex);
                                    event.accepted = true;
                                }
                                Keys.onEnterPressed: {
                                    activateItem(itemList.currentIndex);
                                    event.accepted = true;
                                }
                                Keys.onTabPressed: {
                                    cycleSection(1);
                                    event.accepted = true;
                                }
                                Keys.onBacktabPressed: {
                                    cycleSection(-1);
                                    event.accepted = true;
                                }
                                Keys.onEscapePressed: {
                                    closeLauncher();
                                    event.accepted = true;
                                }
                            }
                        }
                    }

                    // Application / Directory / Terminal list
                    ListView {
                        id: itemList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: listModel
                        spacing: window.s(6)
                        currentIndex: 0
                        boundsBehavior: Flickable.StopAtBounds
                        highlightFollowsCurrentItem: true
                        highlightMoveDuration: 180
                        highlightMoveVelocity: -1

                        onCurrentIndexChanged: {
                            if (currentIndex >= 0) {
                                positionViewAtIndex(currentIndex, ListView.Contain);
                            }
                        }

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            contentItem: Rectangle {
                                implicitWidth: window.s(3)
                                radius: window.s(2)
                                color: Qt.rgba(window.text.r, window.text.g, window.text.b, 0.25)
                            }
                        }

                        // Rounded pill highlight matching the reference screenshot
                        highlight: Rectangle {
                            radius: window.s(24)
                            color: Qt.rgba(window.mauve.r, window.mauve.g, window.mauve.b, 0.32)
                            border.width: 1
                            border.color: Qt.rgba(window.mauve.r, window.mauve.g, window.mauve.b, 0.55)
                        }

                        delegate: Item {
                            width: ListView.view.width
                            height: window.s(48)

                            property bool isCurrent: index === itemList.currentIndex

                            Rectangle {
                                anchors.fill: parent
                                radius: window.s(24)
                                color: itemMa.containsMouse && !isCurrent
                                    ? Qt.rgba(window.surface1.r, window.surface1.g, window.surface1.b, 0.35)
                                    : "transparent"
                                Behavior on color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: window.s(10)
                                    anchors.rightMargin: window.s(14)
                                    spacing: window.s(12)

                                    // Circular icon badge (like reference screenshot)
                                    Rectangle {
                                        Layout.preferredWidth: window.s(34)
                                        Layout.preferredHeight: window.s(34)
                                        radius: width / 2
                                        color: isCurrent
                                            ? Qt.rgba(window.crust.r, window.crust.g, window.crust.b, 0.72)
                                            : Qt.rgba(window.crust.r, window.crust.g, window.crust.b, 0.42)
                                        clip: true
                                        Behavior on color { ColorAnimation { duration: 150 } }

                                        Image {
                                            anchors.centerIn: parent
                                            width: window.s(22)
                                            height: window.s(22)
                                            visible: model.icon !== ""
                                            source: model.icon === ""
                                                ? ""
                                                : (model.icon.startsWith("/") ? "file://" + model.icon : "image://icon/" + model.icon)
                                            sourceSize: Qt.size(48, 48)
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            smooth: true
                                            mipmap: true
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: model.icon === ""
                                            text: model.glyph
                                            font.family: "Iosevka Nerd Font"
                                            font.pixelSize: window.s(16)
                                            color: isCurrent ? window.mauve : window.text
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: model.name
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: window.s(13)
                                        font.weight: isCurrent ? Font.DemiBold : Font.Normal
                                        color: window.text
                                        elide: Text.ElideRight
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                MouseArea {
                                    id: itemMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: itemList.currentIndex = index
                                    onClicked: {
                                        itemList.currentIndex = index;
                                        activateItem(index);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        }

        // Crisp outer accent border drawn cleanly above all layers
        Rectangle {
            anchors.fill: parent
            radius: cardRoot.radius
            color: "transparent"
            border.width: 2
            border.color: window.isTbate
                ? Qt.alpha(Theme.relicAccent, 0.65)
                : Qt.rgba(window.mauve.r, window.mauve.g, window.mauve.b, 0.65)
            z: 20
        }
    }
}
