import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: root
    focus: true

    // Injected by Main.qml popup stack
    property var notifModel: null
    property var liveNotifs: null
    property int layoutWidth: 1200
    property int layoutHeight: 750

    Caching { id: paths }

    Scaler {
        id: scaler
        currentWidth: Screen.width
    }
    function s(val) { return scaler.s(val); }

    MatugenColors { id: _theme }
    readonly property color base: _theme.base
    readonly property color mantle: _theme.mantle
    readonly property color crust: _theme.crust
    readonly property color textCol: _theme.text
    readonly property color subtext0: _theme.subtext0
    readonly property color subtext1: _theme.subtext1
    readonly property color surface0: _theme.surface0
    readonly property color surface1: _theme.surface1
    readonly property color surface2: _theme.surface2
    readonly property color overlay0: _theme.overlay0
    readonly property color mauve: _theme.mauve
    readonly property color green: _theme.green
    readonly property color red: _theme.red

    // TBATE Aether Core & Relic Gold palette
    readonly property color aetherViolet: Theme.aetherAccent
    readonly property color relicGold: Theme.relicAccent
    readonly property color obsidianCard: ShellSettings.convergence ? Qt.alpha(Theme.base, 0.92) : Qt.rgba(0.075, 0.055, 0.125, 0.86)
    readonly property color obsidianDeep: ShellSettings.convergence ? Qt.alpha(Theme.crust, 0.96) : Qt.rgba(0.050, 0.036, 0.090, 0.94)
    readonly property color goldBorder: Qt.alpha(Theme.relicAccent, 0.34)
    readonly property color violetBorder: Qt.alpha(Theme.aetherAccent, 0.36)

    // -------------------------------------------------------------------------
    // STATE & BILINGUAL ENGINE (ES / EN)
    // -------------------------------------------------------------------------
    readonly property string lang: ShellSettings.uiLanguage
    property int currentTab: 0
    property string searchQuery: ""
    property string toastText: ""
    property string repoDir: Quickshell.env("HOME") + "/nixos-configuration"

    property var sys: ({
        lang: "es",
        generation: "...",
        kernel: "...",
        hostname: "nixos",
        barStyle: "tbate",
        noGaps: false,
        zenMode: false,
        themeMode: "dark",
        displayTone: "normal",
        powerProfile: "balanced",
        batCapacity: "--",
        batStatus: "Unknown",
        batThreshold: "80",
        services: []
    })

    property var allApps: []
    property var filteredApps: []
    property var portraitsList: []
    property bool portraitInitialized: false
    property var activePortrait: ({
        character: "sylvie",
        name: "SYLVIE LEYWIN",
        titleEs: "Vínculo · Guía de Éter",
        titleEn: "Bond · Aether Guide",
        clanEs: "Clan Indrath · Aevum",
        clanEn: "Indrath Clan · Aevum",
        path: ""
    })

    function shufflePortrait() {
        let list = root.portraitsList || [];
        if (list.length <= 1) return;
        let currentChar = root.activePortrait ? root.activePortrait.character : "sylvie";
        let currentPath = root.activePortrait ? root.activePortrait.path : "";
        let candidates = list.filter(p => p.path && p.character !== currentChar);
        if (!candidates.length) {
            candidates = list.filter(p => p.path && p.path !== currentPath);
        }
        if (!candidates.length) candidates = list.filter(p => !!p.path);
        if (!candidates.length) return;
        const picked = candidates[Math.floor(Math.random() * candidates.length)];
        root.activePortrait = picked;
        showToast(picked.name);
    }

    function t(esText, enText) {
        return root.lang === "es" ? esText : enText;
    }

    function setLanguage(newLang) {
        if (newLang !== "es" && newLang !== "en") return;
        Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/toggle_language.sh", "set", newLang]);
        showToast(newLang === "es" ? "Idioma cambiado a Español" : "Language switched to English");
    }

    function showToast(msg) {
        root.toastText = msg;
        toastTimer.restart();
    }

    Timer {
        id: toastTimer
        interval: 2200
        onTriggered: root.toastText = ""
    }

    function closeGuide() {
        closeSequence.start();
    }

    function runScript(scriptRel, argStr, closeAfter) {
        let cmd = ["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/" + scriptRel];
        if (argStr && argStr.length > 0) {
            let parts = argStr.split(" ");
            for (let i = 0; i < parts.length; i++) {
                if (parts[i].length > 0) cmd.push(parts[i]);
            }
        }
        Quickshell.execDetached(cmd);
        if (closeAfter) {
            closeGuide();
        } else {
            refreshTimer.restart();
        }
    }

    function runShellCmd(cmdStr, closeAfter) {
        Quickshell.execDetached(["bash", "-c", cmdStr]);
        if (closeAfter) {
            closeGuide();
        } else {
            refreshTimer.restart();
        }
    }

    function copyText(str) {
        Quickshell.execDetached(["wl-copy", str]);
        showToast(t("Copiado al portapapeles: ", "Copied to clipboard: ") + str);
    }

    function openInZed(absPath) {
        Quickshell.execDetached(["zeditor", absPath]);
        showToast(t("Abriendo en Zed...", "Opening in Zed..."));
    }

    function openDirInKitty(absDir) {
        Quickshell.execDetached(["kitty", "--directory", absDir]);
        showToast(t("Abriendo carpeta en Kitty...", "Opening folder in Kitty..."));
    }

    function launchApp(execStr) {
        Quickshell.execDetached(["bash", "-c", "nohup " + execStr + " >/dev/null 2>&1 &"]);
        showToast(t("Aplicación iniciada", "Application launched"));
    }

    function refreshSystem() {
        if (!brainProc.running) brainProc.running = true;
    }

    Timer {
        id: refreshTimer
        interval: 650
        onTriggered: root.refreshSystem()
    }

    // -------------------------------------------------------------------------
    // LIVE PROCESSES: SYLVIE BRAIN & APP FETCHER
    // -------------------------------------------------------------------------
    Process {
        id: brainProc
        command: ["python3", "-B", Quickshell.env("HOME") + "/.config/hypr/scripts/quickshell/guide/sylvie_brain.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let parsed = JSON.parse(this.text.trim());
                    root.sys = parsed;
                    if (Array.isArray(parsed.portraits)) {
                        root.portraitsList = parsed.portraits;
                    }
                    if (!root.portraitInitialized && parsed.activePortrait && parsed.activePortrait.path) {
                        root.activePortrait = parsed.activePortrait;
                        root.portraitInitialized = true;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: appFetchProc
        command: ["python3", "-B", Quickshell.env("HOME") + "/.config/hypr/scripts/quickshell/applauncher/app_fetcher.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let parsed = JSON.parse(this.text.trim());
                    if (Array.isArray(parsed)) {
                        root.allApps = parsed;
                        root.updateFilteredApps();
                    }
                } catch (e) {}
            }
        }
    }

    function updateFilteredApps() {
        let q = root.searchQuery.trim().toLowerCase();
        if (q.length === 0) {
            root.filteredApps = root.allApps;
            return;
        }
        let out = [];
        for (let i = 0; i < root.allApps.length; i++) {
            let a = root.allApps[i];
            if ((a.name && a.name.toLowerCase().indexOf(q) !== -1) ||
                (a.exec && a.exec.toLowerCase().indexOf(q) !== -1)) {
                out.push(a);
            }
        }
        root.filteredApps = out;
    }

    onSearchQueryChanged: updateFilteredApps()

    // -------------------------------------------------------------------------
    // SYLVIE DYNAMIC IN-CHARACTER DIALOGUE ENGINE (MANHWA / NOVEL LORE)
    // -------------------------------------------------------------------------
    function activeServicesCount() {
        let svcs = root.sys.services || [];
        let active = 0;
        for (let i = 0; i < svcs.length; i++) {
            if (svcs[i].active) active++;
        }
        return active + "/" + svcs.length;
    }

    readonly property string guideName: (({ sylvie: "Sylvie", seris: "Seris", tessia: "Tessia" })[activePortrait.character]) || "Sylvie"
    readonly property string greeting: activePortrait.character === "seris"
        ? t("Repasemos nuestras posiciones.", "Let us review our position.")
        : activePortrait.character === "tessia"
        ? t("Me alegra verte. Preparemos la jornada.", "Good to see you. Let’s prepare for the day.")
        : t("Aquí estoy, Arthur. Siento nuestro vínculo.", "I’m here, Arthur. I can feel our bond.")

    function getGuideSpeech() {
        let q = root.searchQuery.trim().toLowerCase();
        if (q.length > 0) {
            if (q.indexOf("ocr") !== -1 || q.indexOf("texto") !== -1 || q.indexOf("text") !== -1) {
                return t(
                    "Pulsa Super + Shift + O para extraer texto de cualquier región de pantalla al portapapeles con Tesseract (ES/EN).",
                    "Press Super + Shift + O to capture any screen region and copy extracted text with Tesseract OCR (ES/EN)."
                );
            }
            if (q.indexOf("qr") !== -1 || q.indexOf("codigo") !== -1 || q.indexOf("code") !== -1) {
                return t(
                    "Super + Shift + X escanea un código QR en pantalla con zbar, lo copia al portapapeles y te ofrece abrir enlaces.",
                    "Super + Shift + X scans an on-screen QR code with zbar, copies it to your clipboard, and lets you open links."
                );
            }
            if (q.indexOf("bat") !== -1 || q.indexOf("carga") !== -1 || q.indexOf("80") !== -1 || q.indexOf("power") !== -1) {
                return t(
                    "Tu batería está al " + root.sys.batCapacity + "% con límite ThinkPad en " + root.sys.batThreshold + "%. Usa Battery Care (Super + Shift + B) para alternar entre 80% y 100%.",
                    "Your battery is at " + root.sys.batCapacity + "% with ThinkPad limit set to " + root.sys.batThreshold + "%. Open Battery Care (Super + Shift + B) to toggle 80% or 100%."
                );
            }
            if (q.indexOf("deploy") !== -1 || q.indexOf("rebuild") !== -1 || q.indexOf("nixos") !== -1 || q.indexOf("gen") !== -1) {
                return t(
                    "Estás en la generación NixOS #" + root.sys.generation + ". Despliega siempre desde ~/nixos-configuration con ./deploy.sh para aplicar cambios y ver el nvd diff.",
                    "You are on NixOS generation #" + root.sys.generation + ". Always deploy from ~/nixos-configuration using ./deploy.sh to rebuild and inspect the nvd diff."
                );
            }
            if (q.indexOf("zen") !== -1 || q.indexOf("focus") !== -1 || q.indexOf("foco") !== -1) {
                return t(
                    "Super + Shift + Z activa el Modo Zen: oculta la barra, elimina bordes y brechas para máxima concentración. Super + Shift + T abre FocusTime.",
                    "Super + Shift + Z toggles Zen Mode: hides the bar and clears gaps/borders for pure focus. Super + Shift + T opens FocusTime."
                );
            }
            if (q.indexOf("gap") !== -1 || q.indexOf("borde") !== -1 || q.indexOf("flush") !== -1 || q.indexOf("pegad") !== -1) {
                return t(
                    "Super + Shift + G alterna el modo sin espacios (noGaps) y pega la barra superior al borde de pantalla de forma persistente.",
                    "Super + Shift + G toggles persistent flush no-gaps tiling and docks the top bar cleanly to the screen edge."
                );
            }
            if (q.indexOf("bar") !== -1 || q.indexOf("tbate") !== -1 || q.indexOf("slim") !== -1 || q.indexOf("estilo") !== -1 || q.indexOf("style") !== -1) {
                return t(
                    "Super + Shift + W cicla el estilo de barra entre TBATE Aether Core, Slim Minimal e Islands. Ahora mismo usas: " + root.sys.barStyle + ".",
                    "Super + Shift + W cycles the bar style between TBATE Aether Core, Slim Minimal, and Islands. Currently active: " + root.sys.barStyle + "."
                );
            }
            if (q.indexOf("color") !== -1 || q.indexOf("hex") !== -1 || q.indexOf("pick") !== -1) {
                return t(
                    "Super + Shift + K activa el cuentagotas hyprpicker, copia el código HEX y muestra una vista previa del color.",
                    "Super + Shift + K launches hyprpicker, copies the HEX value, and shows a live color swatch notification."
                );
            }
            if (q.indexOf("scrcpy") !== -1 || q.indexOf("android") !== -1 || q.indexOf("tel") !== -1 || q.indexOf("phone") !== -1 || q.indexOf("kde") !== -1) {
                return t(
                    "Super + Shift + M refleja tu Android con scrcpy (USB/Wi-Fi). KDE Connect sincroniza portapapeles y notificaciones en segundo plano.",
                    "Super + Shift + M mirrors your Android via scrcpy (USB/Wi-Fi). KDE Connect syncs clipboard and notifications automatically."
                );
            }
            if (q.indexOf("calc") !== -1 || q.indexOf("mat") !== -1 || q.indexOf("=") !== -1) {
                return t(
                    "Abre el Launcher con Super + A y escribe '=' seguido de una expresión matemática para calcular y copiar al instante.",
                    "Open the Launcher with Super + A and prefix with '=' to evaluate math expressions and copy results instantly."
                );
            }
            if (q.indexOf("noche") !== -1 || q.indexOf("night") !== -1 || q.indexOf("tono") !== -1 || q.indexOf("tone") !== -1 || q.indexOf("tema") !== -1 || q.indexOf("theme") !== -1) {
                return t(
                    "Super + Shift + D alterna tema Claro/Oscuro (Matugen) y Super + Shift + N cicla el tono de pantalla (Normal, Cálido, Noche con hyprsunset).",
                    "Super + Shift + D toggles Light/Dark Matugen themes, and Super + Shift + N cycles display tones (Normal, Warm, Night via hyprsunset)."
                );
            }
            if (q.indexOf("fastfetch") !== -1 || q.indexOf("fetch") !== -1 || q.indexOf("terminal") !== -1 || q.indexOf("kitty") !== -1) {
                return t(
                    "Cada terminal Kitty nueva ejecuta 'fetch' con tu estandarte TBATE. Super + Enter abre Kitty y Super + ` despliega el Scratchpad flotante.",
                    "Every new Kitty terminal opens with your TBATE 'fetch' banner. Super + Enter launches Kitty and Super + ` toggles the floating Scratchpad."
                );
            }
            if (q.indexOf("postgres") !== -1 || q.indexOf("mongo") !== -1 || q.indexOf("docker") !== -1 || q.indexOf("db") !== -1 || q.indexOf("serv") !== -1) {
                return t(
                    "Tus servicios locales (" + activeServicesCount() + " activos) incluyen PostgreSQL, MongoDB, Docker y respaldos automáticos diarios.",
                    "Your local stack (" + activeServicesCount() + " active) runs PostgreSQL, MongoDB, Docker, and automated daily DB backups."
                );
            }
            if (q.indexOf("captura") !== -1 || q.indexOf("screen") !== -1 || q.indexOf("print") !== -1 || q.indexOf("foto") !== -1) {
                return t(
                    "Print captura región, Shift + Print edita con Satty, Super + Print captura pantalla completa y Super + Shift + Print completa + edición.",
                    "Print captures a region, Shift + Print opens Satty editor, Super + Print captures full screen, and Super + Shift + Print captures + edits."
                );
            }
            if (["sylvie", "seris", "tessia"].some(name => q.includes(name)) || q.indexOf("arthur") !== -1 || q.indexOf("grey") !== -1 || q.indexOf("aether") !== -1 || q.indexOf("eter") !== -1) {
                return greeting + " " + t("Pregúntame por un atajo o una aplicación.", "Ask me about a shortcut or an app.");
            }
            return t(
                "He filtrado los registros del santuario para \"" + root.searchQuery.trim() + "\". Cambia de pestaña arriba para ver resultados en Atajos, Apps, Configs o Poderes.",
                "I filtered the sanctuary records for \"" + root.searchQuery.trim() + "\". Switch tabs above to inspect matches across Keybinds, Apps, Configs, or Powers."
            );
        }

        if (currentTab > 0 && activePortrait.character !== "sylvie") {
            const strategy = [t("Escoge una maniobra y prueba su atajo.", "Choose a maneuver and test its shortcut."),
                              t("Revisa el inventario antes de elegir una herramienta.", "Review the inventory before choosing a tool."),
                              t("Aquí se decide cómo opera el sistema.", "This is where system strategy is set."),
                              t("Copia la orden cuando estés listo.", "Copy the command when you are ready.")];
            const field = [t("Practiquemos los atajos juntos.", "Let’s practice these shortcuts together."),
                           t("Elige la herramienta que llevaremos hoy.", "Choose the tool we’ll take today."),
                           t("Revisemos el mapa de tus configuraciones.", "Let’s check your configuration map."),
                           t("Prepara tus comandos para la próxima salida.", "Prepare your commands for the next outing.")];
            return (activePortrait.character === "seris" ? strategy : field)[currentTab - 1];
        }
        if (root.currentTab === 0) {
            return greeting + " " + t(
                "NixOS #" + root.sys.generation + ". Batería al " + root.sys.batCapacity + "% (límite " + root.sys.batThreshold + "%) y " + activeServicesCount() + " servicios activos.",
                "NixOS #" + root.sys.generation + ". Battery at " + root.sys.batCapacity + "% (" + root.sys.batThreshold + "% cap) and " + activeServicesCount() + " services active."
            );
        } else if (root.currentTab === 1) {
            return t(
                "Aquí tienes todos los sellos de Hyprland y Quickshell. Usa el buscador superior o haz clic en el botón de ejecución para probar un atajo.",
                "Here are all your Hyprland and Quickshell bindings. Filter with the search bar or click a run icon to trigger an action directly."
            );
        } else if (root.currentTab === 2) {
            return t(
                "Percibo " + root.allApps.length + " aplicaciones listas en tu sistema. Escribe cualquier nombre arriba y haz clic para abrirla al instante.",
                "I sense " + root.allApps.length + " applications ready on your system. Type any name above and click to launch it right away."
            );
        } else if (root.currentTab === 3) {
            return t(
                "Este es el mapa de tus runas en ~/nixos-configuration. Puedes abrir cualquier archivo directo en Zed o su carpeta en Kitty.",
                "This is the map of your runes in ~/nixos-configuration. Open any file directly in Zed or jump to its directory in Kitty."
            );
        } else {
            return t(
                "Tus herramientas avanzadas de terminal y automatización están listas. Haz clic en copiar para llevar cualquier comando al portapapeles.",
                "Your advanced terminal workflows and automations are ready. Click copy to place any command directly into your clipboard."
            );
        }
    }

    // -------------------------------------------------------------------------
    // KNOWLEDGE BASE: TABS, QUICK ACTIONS, KEYBINDS, CONFIGS, POWERS
    // -------------------------------------------------------------------------
    readonly property var tabsMeta: [
        { id: 0, icon: "󱐋", es: "Resumen",         en: "Overview" },
        { id: 1, icon: "󰌌", es: "Atajos",          en: "Keybinds" },
        { id: 2, icon: "󰀻", es: "Aplicaciones",    en: "Apps" },
        { id: 3, icon: "󰒓", es: "Configuraciones", en: "Configs" },
        { id: 4, icon: "󰯊", es: "Poderes & CLI",   en: "Powers & CLI" }
    ]

    readonly property var quickActions: [
        { icon: "󰊄", es: "OCR Texto",       en: "OCR Text",       key: "Super+Shift+O", script: "ocr.sh",              args: "",       close: true },
        { icon: "󰐲", es: "Escanear QR",     en: "Scan QR",        key: "Super+Shift+X", script: "qr_scan.sh",          args: "",       close: true },
        { icon: "󰈊", es: "Selector Color",  en: "Color Picker",   key: "Super+Shift+K", script: "color_picker.sh",     args: "",       close: true },
        { icon: "󰛐", es: "Modo Zen",        en: "Zen Mode",       key: "Super+Shift+Z", script: "zen_mode.sh",         args: "toggle", close: false },
        { icon: "󰕰", es: "Sin Espacios",    en: "Flush No-Gaps",  key: "Super+Shift+G", script: "toggle_gaps.sh",      args: "toggle", close: false },
        { icon: "󱔓", es: "Estilo Barra",    en: "Bar Style",      key: "Super+Shift+W", script: "toggle_bar_style.sh", args: "",       close: false },
        { icon: "󰔎", es: "Claro / Oscuro",  en: "Light / Dark",   key: "Super+Shift+D", script: "quickshell/wallpaper/toggle_theme_mode.sh", args: "", close: false },
        { icon: "󰖔", es: "Tono Pantalla",   en: "Display Tone",   key: "Super+Shift+N", script: "display_tone.sh",     args: "cycle",  close: false },
        { icon: "󰁹", es: "Batería 80/100%", en: "Battery 80/100%",key: "BAT0 Care",     script: "battery_threshold.sh",args: "toggle", close: false },
        { icon: "󰆍", es: "Scratchpad",      en: "Scratchpad",     key: "Super+`",       script: "scratchpad.sh",       args: "",       close: true },
        { icon: "󰄜", es: "Android scrcpy",  en: "Android scrcpy", key: "Super+Shift+M", script: "scrcpy_launch.sh",    args: "",       close: true },
        { icon: "󱄅", es: "Repo NixOS",      en: "NixOS Repo",     key: "Kitty",         script: "__KITTY_REPO__",      args: "",       close: true }
    ]

    readonly property var keybindsData: [
        // Quickshell & Popups
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + A",         icon: "󰀻", es: "Launcher de aplicaciones, carpetas, terminal y calculadora (=)", en: "App launcher, directories, terminal & calculator (=)", run: "qs_manager.sh toggle applauncher" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + H",         icon: "󰋗", es: "Abrir / cerrar asistente Sylvie Leywin",                         en: "Toggle Sylvie Leywin system assistant",               run: "" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + W",         icon: "󰸉", es: "Selector de fondos con generación dinámica Matugen",             en: "Wallpaper picker with dynamic Matugen colors",        run: "qs_manager.sh toggle wallpaper" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + S",         icon: "󰃭", es: "Calendario, reloj mundial y clima real (Open-Meteo)",            en: "Calendar, world clock & live Open-Meteo weather",     run: "qs_manager.sh toggle calendar" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + Shift + B", icon: "󰁹", es: "Centro de batería (80/100%), perfiles y notificaciones",         en: "Battery Care (80/100%), power profiles & notifs",     run: "qs_manager.sh toggle battery" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + N",         icon: "󰤨", es: "Panel de Wi-Fi y Bluetooth",                                     en: "Wi-Fi and Bluetooth control hub",                     run: "qs_manager.sh toggle network" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + V",         icon: "󰕾", es: "Mezclador de volumen PipeWire (entradas / salidas)",             en: "PipeWire volume mixer (I/O & streams)",               run: "qs_manager.sh toggle volume" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + Shift + Q", icon: "󰎆", es: "Reproductor multimedia con visualizador y letras",               en: "Media player with visualizer and lyrics",             run: "qs_manager.sh toggle music" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + Shift + C", icon: "󰅌", es: "Historial del portapapeles (texto e imágenes)",                  en: "Clipboard history (text & images)",                   run: "qs_manager.sh toggle clipboard" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + Shift + T", icon: "󰄉", es: "Temporizador Pomodoro FocusTime",                                en: "FocusTime Pomodoro timer",                            run: "qs_manager.sh toggle focustime" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + M",         icon: "󰍹", es: "Gestor de monitores y resolución",                               en: "Monitors and display layout manager",                 run: "qs_manager.sh toggle monitors" },
        { catEs: "Quickshell", catEn: "Quickshell", keys: "Super + Tab",       icon: "󰖯", es: "Selector visual de ventanas abiertas (Shift+Tab atrás)",         en: "Visual open-windows switcher (Shift+Tab back)",       run: "qs_manager.sh open windows next" },

        // Superpowers & Toggles
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + O", icon: "󰊄", es: "OCR instantáneo de pantalla al portapapeles (ES/EN)",              en: "Instant screen OCR to clipboard (ES/EN)",             run: "ocr.sh" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + X", icon: "󰐲", es: "Escanear código QR en pantalla y copiar / abrir",                  en: "Scan on-screen QR code and copy / open",              run: "qr_scan.sh" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + K", icon: "󰈊", es: "Selector de color HEX con vista previa (hyprpicker)",              en: "HEX color picker with preview (hyprpicker)",          run: "color_picker.sh" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + Z", icon: "󰛐", es: "Alternar Modo Zen (sin barra, sin bordes, foco total)",            en: "Toggle Zen Mode (no bar, no borders, pure focus)",    run: "zen_mode.sh toggle" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + G", icon: "󰕰", es: "Alternar modo sin espacios (noGaps) y barra pegada",               en: "Toggle persistent flush no-gaps tiling & bar",        run: "toggle_gaps.sh toggle" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + W", icon: "󱔓", es: "Ciclar estilo de barra: TBATE / Slim / Islands",                   en: "Cycle bar style: TBATE / Slim / Islands",             run: "toggle_bar_style.sh" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + L", icon: "󰗊", es: "Alternar idioma de personalización (Español / Inglés)",          en: "Toggle customization UI language (English / Spanish)",run: "toggle_language.sh toggle" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + D", icon: "󰔎", es: "Alternar paleta Claro / Oscuro (Matugen)",                         en: "Toggle Light / Dark Matugen palette",                 run: "quickshell/wallpaper/toggle_theme_mode.sh" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + N", icon: "󰖔", es: "Ciclar tono de pantalla: Normal / Cálido / Noche",                 en: "Cycle display tone: Normal / Warm / Night",           run: "display_tone.sh cycle" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + ` (grave)", icon: "󰆍", es: "Terminal Scratchpad flotante instantáneo",                         en: "Floating dropdown terminal scratchpad",               run: "scratchpad.sh" },
        { catEs: "Superpoderes", catEn: "Powers", keys: "Super + Shift + M", icon: "󰄜", es: "Espejo Android vía scrcpy (USB / Wi-Fi)",                          en: "Android screen mirror via scrcpy (USB / Wi-Fi)",      run: "scrcpy_launch.sh" },

        // Applications
        { catEs: "Apps", catEn: "Apps", keys: "Super + Enter",     icon: "󰆍", es: "Abrir terminal Kitty (con banner TBATE Fastfetch)",  en: "Launch Kitty terminal (with TBATE Fastfetch banner)", run: "" },
        { catEs: "Apps", catEn: "Apps", keys: "Super + B",         icon: "󰈹", es: "Abrir navegador Firefox",                            en: "Launch Firefox browser",                              run: "" },
        { catEs: "Apps", catEn: "Apps", keys: "Super + E",         icon: "󰉋", es: "Abrir gestor de archivos Yazi en Kitty",             en: "Launch Yazi file manager in Kitty",                   run: "" },
        { catEs: "Apps", catEn: "Apps", keys: "Super + C",         icon: "󰨞", es: "Abrir editor Zed",                                   en: "Launch Zed editor",                                   run: "" },
        { catEs: "Apps", catEn: "Apps", keys: "Super + I",         icon: "󰬷", es: "Abrir IntelliJ IDEA (JetBrains Toolbox)",            en: "Launch IntelliJ IDEA (JetBrains Toolbox)",            run: "" },
        { catEs: "Apps", catEn: "Apps", keys: "Super + D",         icon: "󰆼", es: "Abrir DataGrip (JetBrains Toolbox)",                 en: "Launch DataGrip (JetBrains Toolbox)",                 run: "" },
        { catEs: "Apps", catEn: "Apps", keys: "Super + Shift + P", icon: "󰌠", es: "Abrir PyCharm (JetBrains Toolbox)",                  en: "Launch PyCharm (JetBrains Toolbox)",                  run: "" },
        { catEs: "Apps", catEn: "Apps", keys: "Super + O",         icon: "󰈙", es: "Abrir OnlyOffice Desktop Editors",                   en: "Launch OnlyOffice Desktop Editors",                   run: "" },

        // Capture, System & Media
        { catEs: "Captura & Sistema", catEn: "Capture & System", keys: "Print / Shift+Print",       icon: "󰹑", es: "Capturar región / Capturar región y editar en Satty",       en: "Region screenshot / Region screenshot + Satty edit",  run: "" },
        { catEs: "Captura & Sistema", catEn: "Capture & System", keys: "Super+Print / +Shift",      icon: "󰹑", es: "Captura pantalla completa / Completa + editar en Satty",    en: "Fullscreen capture / Fullscreen + Satty edit",        run: "" },
        { catEs: "Captura & Sistema", catEn: "Capture & System", keys: "Super + L",                 icon: "󰌾", es: "Bloquear sesión con Hyprlock",                              en: "Lock session with Hyprlock",                          run: "" },
        { catEs: "Captura & Sistema", catEn: "Capture & System", keys: "Super + P",                 icon: "󰍺", es: "Cambiar modo de pantallas (extender / espejo)",             en: "Switch display mode (extend / mirror)",               run: "" },
        { catEs: "Captura & Sistema", catEn: "Capture & System", keys: "Super + R",                 icon: "󰑐", es: "Recargar configuración de Hyprland y Quickshell",           en: "Reload Hyprland and Quickshell configuration",        run: "" },
        { catEs: "Captura & Sistema", catEn: "Capture & System", keys: "Super + Space",             icon: "󰐎", es: "Reproducir / pausar audio o vídeo (playerctl)",             en: "Play / pause active media (playerctl)",               run: "" },

        // Windows & Workspaces
        { catEs: "Ventanas", catEn: "Windows", keys: "Super + Q / Alt+F4",        icon: "󰅖", es: "Cerrar ventana activa (con efecto rayo oscuro TBATE)",     en: "Close active window (with TBATE dark lightning)",     run: "" },
        { catEs: "Ventanas", catEn: "Windows", keys: "Super + Flechas / Arrows",  icon: "󰁔", es: "Mover foco (Ctrl: mover ventana, Shift: redimensionar)",   en: "Move focus (Ctrl: move window, Shift: resize)",       run: "" },
        { catEs: "Ventanas", catEn: "Windows", keys: "Super + Shift + F / F11",   icon: "󰊓", es: "Alternar ventana flotante / Pantalla completa",            en: "Toggle floating window / Fullscreen",                 run: "" },
        { catEs: "Ventanas", catEn: "Windows", keys: "Super + 1..0 / +Shift",     icon: "󰖲", es: "Cambiar de escritorio (1-10) / Mover ventana al escritorio",en: "Switch workspace (1-10) / Move window to workspace",  run: "" },
        { catEs: "Ventanas", catEn: "Windows", keys: "Super + Click Izq / Der",   icon: "󰍽", es: "Arrastrar ventana / Redimensionar con ratón (3 dedos: WS)", en: "Drag / Resize window with mouse (3-finger swipe: WS)",run: "" }
    ]

    readonly property var configsData: [
        { icon: "󱄅", name: "configuration.nix",   rel: "configuration.nix",                                              dir: "",                                                      es: "Núcleo del sistema NixOS: módulos, kernel, servicios y boot",          en: "Core NixOS system: modules, kernel, services & boot" },
        { icon: "󰋜", name: "home.nix",            rel: "home.nix",                                                       dir: "",                                                      es: "Home Manager: paquetes de usuario, dotfiles y temas",                  en: "Home Manager: user packages, dotfiles & theming" },
        { icon: "󰜗", name: "deploy.sh",           rel: "deploy.sh",                                                      dir: "",                                                      es: "Script seguro de despliegue con nixos-rebuild + nvd diff",             en: "Safe deploy script running nixos-rebuild + nvd diff" },
        { icon: "󰌌", name: "keybindings.lua",     rel: "config/sessions/hyprland/config/keybindings.lua",                dir: "config/sessions/hyprland/config",                       es: "Todos los atajos de teclado y gestos de Hyprland (Hyprlua)",           en: "All Hyprland keybindings and touchpad gestures (Hyprlua)" },
        { icon: "󰒓", name: "settings.lua",        rel: "config/sessions/hyprland/config/settings.lua",                   dir: "config/sessions/hyprland/config",                       es: "Animaciones Bezier, bordes, blur, sombras y layout Hyprland",          en: "Bezier animations, borders, blur, shadows & Hyprland layout" },
        { icon: "󰖯", name: "rules.lua",           rel: "config/sessions/hyprland/config/rules.lua",                      dir: "config/sessions/hyprland/config",                       es: "Reglas de ventanas, opacidad, flotantes y scratchpad",                 en: "Window rules, opacity, floating rules & scratchpad" },
        { icon: "󱔓", name: "TopBarTbate.qml",     rel: "config/sessions/hyprland/scripts/quickshell/TopBarTbate.qml",    dir: "config/sessions/hyprland/scripts/quickshell",           es: "Barra superior TBATE Aether Core con iconos y telemetría",             en: "TBATE Aether Core top bar with glyphs & live telemetry" },
        { icon: "󰋗", name: "GuidePopup.qml",      rel: "config/sessions/hyprland/scripts/quickshell/guide/GuidePopup.qml",dir: "config/sessions/hyprland/scripts/quickshell/guide",    es: "Asistente bilingüe Sylvie Leywin (este panel)",                        en: "Bilingual Sylvie Leywin assistant (this panel)" },
        { icon: "󱐋", name: "TbateLightning.qml",  rel: "config/sessions/hyprland/scripts/quickshell/TbateLightning.qml", dir: "config/sessions/hyprland/scripts/quickshell",           es: "Efecto de rayo de Éter Oscuro al abrir y cerrar ventanas",             en: "Dark Aether lightning effect on window open & close" },
        { icon: "󰀻", name: "appLauncher.qml",     rel: "config/sessions/hyprland/scripts/quickshell/applauncher/appLauncher.qml", dir: "config/sessions/hyprland/scripts/quickshell/applauncher", es: "Launcher unificado: Apps, Carpetas, Terminal y Calculadora (=)", en: "Unified Launcher: Apps, Directories, Terminal & Calculator (=)" },
        { icon: "󰁹", name: "BatteryPopup.qml",    rel: "config/sessions/hyprland/scripts/quickshell/battery/BatteryPopup.qml",    dir: "config/sessions/hyprland/scripts/quickshell/battery",     es: "Panel de batería ThinkPad 80/100%, perfiles y notificaciones",   en: "ThinkPad 80/100% Battery Care, power profiles & notifications" },
        { icon: "󰚩", name: "fastfetch/config.jsonc", rel: "config/programs/fastfetch/config.jsonc",                      dir: "config/programs/fastfetch",                             es: "Banner TBATE Aether Core / Relictombs / Realmheart para Kitty",        en: "TBATE Aether Core / Relictombs / Realmheart Kitty banner" },
        { icon: "󰆍", name: "zsh/default.nix",     rel: "config/programs/zsh/default.nix",                                dir: "config/programs/zsh",                                   es: "Zsh turbo: zoxide, eza, bat, delta, auto-fetch y aliases",             en: "Zsh turbo: zoxide, eza, bat, delta, auto-fetch & aliases" },
        { icon: "󰌾", name: "gdm.nix",             rel: "config/system/gdm.nix",                                          dir: "config/system",                                         es: "Pantalla de inicio GDM con fondos TBATE rotativos y escudo",           en: "GDM login screen with rotating TBATE art & crest logo" },
        { icon: "󰕾", name: "swayosd.css.template",rel: "config/sessions/hyprland/matugen/templates/swayosd.css.template",dir: "config/sessions/hyprland/matugen/templates",            es: "OSD personalizado de brillo y volumen estilo Aether Core",             en: "Custom Aether Core brightness and volume OSD styling" }
    ]

    readonly property var powersData: [
        { icon: "󱄅", titleEs: "Despliegue NixOS + nvd diff",     titleEn: "NixOS Deploy + nvd diff",        cmd: "cd ~/nixos-configuration && ./deploy.sh", es: "Aplica toda tu configuración del sistema y Home Manager mostrando el resumen exacto de paquetes actualizados.", en: "Rebuilds full NixOS + Home Manager configuration and prints a concise nvd package diff." },
        { icon: "󰚩", titleEs: "Banner TBATE Fastfetch",          titleEn: "TBATE Fastfetch Banner",         cmd: "fetch",                                   es: "Muestra el panel Aether Core / Relictombs / Realmheart con arte TBATE. Se ejecuta automáticamente en cada terminal nueva.", en: "Renders the Aether Core / Relictombs / Realmheart system panel with TBATE art. Runs automatically in every new terminal." },
        { icon: "󰪚", titleEs: "Calculadora en Launcher",         titleEn: "Launcher Instant Calculator",    cmd: "= (2048 * 3) / 4",                        es: "Pulsa Super + A y comienza con '=' para evaluar operaciones matemáticas y copiar el resultado con Enter.", en: "Press Super + A and start with '=' to evaluate math expressions and copy the answer on Enter." },
        { icon: "󰉋", titleEs: "Navegación Turbo Zsh (zoxide)",   titleEn: "Zsh Turbo Navigation (zoxide)",  cmd: "z nixos",                                 es: "Salta a carpetas frecuentes con 'z', lista con iconos vía 'ls'/'ll'/'lt' (eza) y lee archivos coloreados con 'cat' (bat).", en: "Jump to frequent folders via 'z', inspect icon-rich listings with 'ls'/'ll'/'lt' (eza), and read highlighted files with 'cat' (bat)." },
        { icon: "󰊢", titleEs: "Git Diffs con Delta",             titleEn: "Delta Enhanced Git Diffs",       cmd: "git diff",                                es: "Todos los diffs y logs de Git usan resaltado sintáctico y líneas limpias con delta automáticamente.", en: "All Git diffs and logs render with syntax highlighting and clean side/unified framing via delta." },
        { icon: "󰅌", titleEs: "Copiar archivos e imágenes",      titleEn: "Clipboard File & Image Helpers", cmd: "qcopy archivo.txt",                       es: "Usa 'qcopy <archivo>' para copiar su contenido a Wayland y 'pasteimg out.png' para guardar imágenes del portapapeles.", en: "Use 'qcopy <file>' to copy file contents to Wayland and 'pasteimg out.png' to save clipboard images." },
        { icon: "󰁹", titleEs: "ThinkPad Battery Care + udev",    titleEn: "ThinkPad Battery Care + udev",   cmd: "~/.config/hypr/scripts/battery_threshold.sh toggle", es: "Alterna carga 80% (cuidado) / 100% (viaje) y cambia automáticamente perfil de energía al conectar o desconectar AC.", en: "Toggles 80% care / 100% travel charge thresholds and auto-switches power profiles on AC plug/unplug via udev." },
        { icon: "󰄜", titleEs: "Android scrcpy + KDE Connect",    titleEn: "Android scrcpy + KDE Connect",   cmd: "~/.config/hypr/scripts/scrcpy_launch.sh", es: "Refleja la pantalla de tu teléfono con Super + Shift + M y sincroniza notificaciones/portapapeles con KDE Connect.", en: "Mirror your phone screen with Super + Shift + M and sync clipboard/notifications seamlessly via KDE Connect." },
        { icon: "󱔓", titleEs: "Limine + Plymouth + GDM TBATE",   titleEn: "Limine + Plymouth + GDM TBATE",  cmd: "systemctl status gdm-rotate-wallpaper.service", es: "Arranque Limine con arte de Arthur/Grey, animación Plymouth NixOS y rotación secuencial de fondos TBATE en GDM.", en: "Limine bootloader with Arthur/Grey art, animated NixOS Plymouth splash, and sequential TBATE GDM wallpapers." },
        { icon: "󰂚", titleEs: "Alertas de Antigravity CLI",      titleEn: "Antigravity CLI Hook Alerts",    cmd: "~/.config/hypr/scripts/agy_notify.sh",    es: "Notificación visual y sonido sutil cuando Antigravity termina una tarea o espera tu respuesta.", en: "Desktop toast and subtle chime whenever Antigravity finishes a task or awaits your reply." }
    ]

    function filterKeybinds() {
        let q = root.searchQuery.trim().toLowerCase();
        if (q.length === 0) return root.keybindsData;
        let out = [];
        for (let i = 0; i < root.keybindsData.length; i++) {
            let k = root.keybindsData[i];
            let hay = (k.keys + " " + k.catEs + " " + k.catEn + " " + k.es + " " + k.en).toLowerCase();
            if (hay.indexOf(q) !== -1) out.push(k);
        }
        return out;
    }

    function filterConfigs() {
        let q = root.searchQuery.trim().toLowerCase();
        if (q.length === 0) return root.configsData;
        let out = [];
        for (let i = 0; i < root.configsData.length; i++) {
            let c = root.configsData[i];
            let hay = (c.name + " " + c.rel + " " + c.es + " " + c.en).toLowerCase();
            if (hay.indexOf(q) !== -1) out.push(c);
        }
        return out;
    }

    function filterPowers() {
        let q = root.searchQuery.trim().toLowerCase();
        if (q.length === 0) return root.powersData;
        let out = [];
        for (let i = 0; i < root.powersData.length; i++) {
            let p = root.powersData[i];
            let hay = (p.titleEs + " " + p.titleEn + " " + p.cmd + " " + p.es + " " + p.en).toLowerCase();
            if (hay.indexOf(q) !== -1) out.push(p);
        }
        return out;
    }

    // -------------------------------------------------------------------------
    // KEYBOARD NAVIGATION
    // -------------------------------------------------------------------------
    Keys.onEscapePressed: (event) => {
        if (root.searchQuery.length > 0) {
            root.searchQuery = "";
            searchInput.text = "";
        } else {
            root.closeGuide();
        }
        event.accepted = true;
    }

    Keys.onTabPressed: (event) => {
        root.currentTab = (root.currentTab + 1) % 5;
        event.accepted = true;
    }

    Keys.onBacktabPressed: (event) => {
        root.currentTab = (root.currentTab + 4) % 5;
        event.accepted = true;
    }

    // -------------------------------------------------------------------------
    // ENTRANCE / EXIT ANIMATIONS
    // -------------------------------------------------------------------------
    property real introProgress: 0.0

    Component.onCompleted: {
        openAnim.start();
    }

    NumberAnimation {
        id: openAnim
        target: root
        property: "introProgress"
        from: 0.0
        to: 1.0
        duration: 280
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: closeSequence
        NumberAnimation {
            target: root
            property: "introProgress"
            to: 0.0
            duration: 160
            easing.type: Easing.InCubic
        }
        ScriptAction {
            script: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/qs_manager.sh", "close"])
        }
    }

    // -------------------------------------------------------------------------
    // MAIN SANCTUARY CONTAINER
    // -------------------------------------------------------------------------
    Rectangle {
        id: mainFrame
        anchors.fill: parent
        radius: root.s(14)
        color: root.obsidianDeep
        border.color: root.goldBorder
        border.width: 1.2
        clip: true
        opacity: root.introProgress
        scale: 0.96 + (0.04 * root.introProgress)

        TbateBackdrop {
            anchors.fill: parent
            sigilOpacity: 0.13
        }

        // Subtle Relic Gold top highlight line
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.30; color: root.aetherViolet }
                GradientStop { position: 0.70; color: root.relicGold }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.s(16)
            spacing: root.s(16)

            // =================================================================
            // LEFT SIDEBAR: SYLVIE LEYWIN PORTRAIT & DYNAMIC DIALOGUE
            // =================================================================
            Rectangle {
                id: sylviePane
                Layout.preferredWidth: root.s(268)
                Layout.fillHeight: true
                radius: root.s(12)
                color: root.obsidianCard
                border.color: root.violetBorder
                border.width: 1
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: root.s(12)
                    spacing: root.s(10)

                    // Identity Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.s(8)

                        Rectangle {
                            width: root.s(28)
                            height: root.s(28)
                            radius: root.s(8)
                            color: Qt.alpha(Theme.relicAccent, 0.14)
                            border.color: root.goldBorder
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "󱐋"
                                font.family: "Iosevka Nerd Font"
                                font.pixelSize: root.s(15)
                                color: root.relicGold
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: root.s(1)

                            Text {
                                text: root.activePortrait ? root.activePortrait.name : "SYLVIE LEYWIN"
                                font.family: "JetBrains Mono"
                                font.pixelSize: root.s(13)
                                font.bold: true
                                color: root.relicGold
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: root.activePortrait
                                    ? root.t(root.activePortrait.titleEs, root.activePortrait.titleEn)
                                    : root.t("Vínculo · Guía de Éter", "Bond · Aether Guide")
                                font.family: "JetBrains Mono"
                                font.pixelSize: root.s(10)
                                color: root.subtext0
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        Rectangle {
                            width: root.s(8)
                            height: root.s(8)
                            radius: root.s(4)
                            color: "#a6e3a1"
                        }
                    }

                    // Dynamic TBATE Portrait Card (Random: Sylvie / Seris / Tessia)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: root.s(260)
                        radius: root.s(10)
                        color: Qt.rgba(0.04, 0.03, 0.07, 0.92)
                        border.color: root.goldBorder
                        border.width: 1
                        clip: true

                        // Soft radial violet aura behind portrait
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 1.15
                            height: parent.width * 1.15
                            radius: width / 2
                            color: Qt.alpha(Theme.aetherAccent, 0.09)
                        }

                        Image {
                            anchors.fill: parent
                            anchors.margins: root.s(4)
                            source: (root.activePortrait && root.activePortrait.path)
                                ? root.activePortrait.path
                                : ""
                            visible: source.toString().length > 0
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !root.activePortrait.path
                            text: root.guideName.slice(0, 1)
                            color: root.relicGold
                            font.family: "serif"
                            font.pixelSize: root.s(64)
                        }

                        // Subtle shuffle portrait button (Sylvie / Seris / Tessia)
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: root.s(8)
                            width: root.s(26)
                            height: root.s(26)
                            radius: root.s(7)
                            color: shufMouse.containsMouse ? Qt.alpha(Theme.relicAccent, 0.28) : Qt.rgba(0.05, 0.04, 0.09, 0.76)
                            border.color: shufMouse.containsMouse ? root.relicGold : root.goldBorder
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "󰒟"
                                font.family: "Iosevka Nerd Font"
                                font.pixelSize: root.s(13)
                                color: root.relicGold
                            }

                            MouseArea {
                                id: shufMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.shufflePortrait()
                            }
                        }

                        // Subtle bottom fade & lore caption
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: root.s(46)
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 1.0; color: Qt.rgba(0.04, 0.03, 0.07, 0.96) }
                            }

                            RowLayout {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: root.s(8)

                                Text {
                                    text: "󰠖  " + (root.activePortrait
                                        ? root.t(root.activePortrait.clanEs, root.activePortrait.clanEn)
                                        : root.t("Clan Indrath · Aevum", "Indrath Clan · Aevum"))
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(10)
                                    color: root.aetherViolet
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: "#" + root.sys.generation
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(10)
                                    font.bold: true
                                    color: root.relicGold
                                }
                            }
                        }
                    }

                    // Dynamic Dialogue Bubble
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.s(146)
                        radius: root.s(10)
                        color: Qt.rgba(0.10, 0.07, 0.16, 0.90)
                        border.color: root.violetBorder
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: root.s(10)
                            spacing: root.s(6)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: root.s(6)
                                Text {
                                    text: "󰍡"
                                    font.family: "Iosevka Nerd Font"
                                    font.pixelSize: root.s(12)
                                    color: root.relicGold
                                }
                                Text {
                                    text: root.t("Transmisión del Vínculo", "Bond Transmission")
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(10)
                                    font.bold: true
                                    color: root.relicGold
                                    Layout.fillWidth: true
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                text: root.getGuideSpeech()
                                font.family: "JetBrains Mono"
                                font.pixelSize: root.s(11)
                                color: root.textCol
                                wrapMode: Text.WordWrap
                                elide: Text.ElideRight
                                lineHeight: 1.28
                            }
                        }
                    }

                    // Quick Prompt Chips
                    Flow {
                        Layout.fillWidth: true
                        spacing: root.s(5)

                        Repeater {
                            model: [
                                { q: "OCR",      label: "OCR" },
                                { q: "Battery",  label: "80%" },
                                { q: "Deploy",   label: "Deploy" },
                                { q: "Zen",      label: "Zen" },
                                { q: "Bar",      label: "Bar" },
                                { q: "Fastfetch",label: "Fetch" }
                            ]
                            delegate: Rectangle {
                                height: root.s(22)
                                width: chipLbl.implicitWidth + root.s(14)
                                radius: root.s(6)
                                color: chipMouse.containsMouse ? Qt.alpha(Theme.relicAccent, 0.20) : Qt.alpha(Theme.aetherAccent, 0.12)
                                border.color: chipMouse.containsMouse ? root.relicGold : root.violetBorder
                                border.width: 1

                                Text {
                                    id: chipLbl
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(10)
                                    color: chipMouse.containsMouse ? root.relicGold : root.subtext1
                                }

                                MouseArea {
                                    id: chipMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        searchInput.text = modelData.q;
                                        root.searchQuery = modelData.q;
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // RIGHT MAIN PANEL: HEADER, SEARCH, TABS & DYNAMIC CONTENT
            // =================================================================
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: root.s(12)

                // Top Header Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.s(10)

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: root.s(2)

                        Text {
                            text: root.t("Santuario del Vínculo · Asistente del Sistema", "Bond Sanctuary · System Assistant")
                            font.family: "JetBrains Mono"
                            font.pixelSize: root.s(16)
                            font.bold: true
                            color: root.textCol
                        }
                        Text {
                            text: "NixOS #" + root.sys.generation + "  ·  Linux " + root.sys.kernel + "  ·  Hyprland + Quickshell  ·  " + root.allApps.length + " " + root.t("apps", "apps")
                            font.family: "JetBrains Mono"
                            font.pixelSize: root.s(11)
                            color: root.subtext0
                        }
                    }

                    // Bilingual ES | EN Toggle Pill
                    Rectangle {
                        height: root.s(30)
                        width: root.s(84)
                        radius: root.s(8)
                        color: root.obsidianCard
                        border.color: root.goldBorder
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: root.s(3)
                            spacing: root.s(2)

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: root.s(6)
                                color: root.lang === "es" ? Qt.alpha(Theme.relicAccent, 0.22) : "transparent"
                                border.color: root.lang === "es" ? root.relicGold : "transparent"
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "ES"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(11)
                                    font.bold: root.lang === "es"
                                    color: root.lang === "es" ? root.relicGold : root.subtext0
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setLanguage("es")
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: root.s(6)
                                color: root.lang === "en" ? Qt.alpha(Theme.relicAccent, 0.22) : "transparent"
                                border.color: root.lang === "en" ? root.relicGold : "transparent"
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "EN"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(11)
                                    font.bold: root.lang === "en"
                                    color: root.lang === "en" ? root.relicGold : root.subtext0
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setLanguage("en")
                                }
                            }
                        }
                    }

                    // Refresh Telemetry Button
                    Rectangle {
                        width: root.s(30)
                        height: root.s(30)
                        radius: root.s(8)
                        color: refMouse.containsMouse ? Qt.alpha(Theme.aetherAccent, 0.24) : root.obsidianCard
                        border.color: refMouse.containsMouse ? root.aetherViolet : root.violetBorder
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰑐"
                            font.family: "Iosevka Nerd Font"
                            font.pixelSize: root.s(14)
                            color: root.aetherViolet
                        }

                        MouseArea {
                            id: refMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.refreshSystem();
                                root.showToast(root.t("Telemetría sincronizada", "Telemetry refreshed"));
                            }
                        }
                    }

                    // Close Button
                    Rectangle {
                        width: root.s(30)
                        height: root.s(30)
                        radius: root.s(8)
                        color: closeMouse.containsMouse ? Qt.rgba(0.95, 0.35, 0.42, 0.24) : root.obsidianCard
                        border.color: closeMouse.containsMouse ? root.red : root.violetBorder
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: "Iosevka Nerd Font"
                            font.pixelSize: root.s(14)
                            color: closeMouse.containsMouse ? root.red : root.subtext1
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.closeGuide()
                        }
                    }
                }

                // Search / Ask Sylvie Bar
                Rectangle {
                    Layout.fillWidth: true
                    height: root.s(40)
                    radius: root.s(10)
                    color: root.obsidianCard
                    border.color: searchInput.activeFocus ? root.relicGold : root.violetBorder
                    border.width: 1.2

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: root.s(12)
                        anchors.rightMargin: root.s(10)
                        spacing: root.s(8)

                        Text {
                            text: "󰍉"
                            font.family: "Iosevka Nerd Font"
                            font.pixelSize: root.s(15)
                            color: searchInput.activeFocus ? root.relicGold : root.aetherViolet
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            color: root.textCol
                            font.family: "JetBrains Mono"
                            font.pixelSize: root.s(12)
                            selectionColor: root.aetherViolet
                            selectedTextColor: root.obsidianDeep
                            verticalAlignment: TextInput.AlignVCenter
                            onTextChanged: root.searchQuery = text

                            Keys.onEscapePressed: (event) => {
                                if (text.length > 0) {
                                    text = "";
                                    root.searchQuery = "";
                                } else {
                                    root.closeGuide();
                                }
                                event.accepted = true;
                            }
                            Keys.onTabPressed: (event) => {
                                root.currentTab = (root.currentTab + 1) % 5;
                                event.accepted = true;
                            }
                            Keys.onBacktabPressed: (event) => {
                                root.currentTab = (root.currentTab + 4) % 5;
                                event.accepted = true;
                            }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: searchInput.text.length === 0
                                text: root.t(
                                    "Pregúntale a " + root.guideName + " o filtra atajos, apps, configs, poderes...",
                                    "Ask " + root.guideName + " or filter keybinds, apps, configs, powers..."
                                )
                                font.family: "JetBrains Mono"
                                font.pixelSize: root.s(12)
                                color: root.overlay0
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: root.searchQuery.length > 0
                            width: root.s(22)
                            height: root.s(22)
                            radius: root.s(6)
                            color: clearMouse.containsMouse ? Qt.alpha(Theme.relicAccent, 0.20) : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: "Iosevka Nerd Font"
                                font.pixelSize: root.s(12)
                                color: root.subtext0
                            }

                            MouseArea {
                                id: clearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchInput.text = "";
                                    root.searchQuery = "";
                                }
                            }
                        }
                    }
                }

                // Navigation Tabs Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.s(8)

                    Repeater {
                        model: root.tabsMeta
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            height: root.s(36)
                            radius: root.s(9)
                            readonly property bool active: root.currentTab === modelData.id
                            color: active
                                ? Qt.alpha(Theme.aetherAccent, 0.22)
                                : (tabMouse.containsMouse ? Qt.alpha(Theme.aetherAccent, 0.10) : root.obsidianCard)
                            border.color: active ? root.relicGold : root.violetBorder
                            border.width: active ? 1.2 : 1

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: root.s(6)

                                Text {
                                    text: modelData.icon
                                    font.family: "Iosevka Nerd Font"
                                    font.pixelSize: root.s(14)
                                    color: active ? root.relicGold : root.aetherViolet
                                }
                                Text {
                                    text: root.lang === "es" ? modelData.es : modelData.en
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(11)
                                    font.bold: active
                                    color: active ? root.textCol : root.subtext1
                                }
                            }

                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.currentTab = modelData.id
                            }
                        }
                    }
                }

                // Dynamic Content Area
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // =========================================================
                    // TAB 0: OVERVIEW / RESUMEN (TELEMETRY + SERVICES + ACTIONS)
                    // =========================================================
                    Flickable {
                        anchors.fill: parent
                        visible: root.currentTab === 0
                        contentHeight: overviewCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: overviewCol
                            width: parent.width
                            spacing: root.s(12)

                            // Telemetry Status Cards (3x2 Grid)
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 3
                                rowSpacing: root.s(8)
                                columnSpacing: root.s(8)

                                Repeater {
                                    model: [
                                        {
                                            icon: "󱄅",
                                            label: root.t("Sistema NixOS", "NixOS System"),
                                            val: "Gen #" + root.sys.generation,
                                            sub: "Linux " + root.sys.kernel,
                                            accent: root.aetherViolet
                                        },
                                        {
                                            icon: "󰁹",
                                            label: root.t("Batería & Care", "Battery & Care"),
                                            val: root.sys.batCapacity + "% · " + root.sys.batThreshold + "% cap",
                                            sub: root.sys.batStatus + " · " + root.sys.powerProfile,
                                            accent: root.relicGold
                                        },
                                        {
                                            icon: "󱔓",
                                            label: root.t("Interfaz & Barra", "Shell & Bar"),
                                            val: root.sys.barStyle.toUpperCase(),
                                            sub: (root.sys.noGaps ? root.t("Sin espacios", "Flush no-gaps") : root.t("Con espacios", "Gapped")) +
                                                 (root.sys.zenMode ? " · ZEN" : ""),
                                            accent: root.aetherViolet
                                        },
                                        {
                                            icon: "󰔎",
                                            label: root.t("Tema & Pantalla", "Theme & Display"),
                                            val: root.sys.themeMode.toUpperCase() + " · " + root.sys.displayTone.toUpperCase(),
                                            sub: "Matugen + hyprsunset",
                                            accent: root.relicGold
                                        },
                                        {
                                            icon: "󰒋",
                                            label: root.t("Servicios Activos", "Active Services"),
                                            val: root.activeServicesCount(),
                                            sub: root.t("DB, Docker, KDE, OSD", "DB, Docker, KDE, OSD"),
                                            accent: root.green
                                        },
                                        {
                                            icon: "󰀻",
                                            label: root.t("Apps & Atajos", "Apps & Keybinds"),
                                            val: root.allApps.length + " " + root.t("apps", "apps"),
                                            sub: root.keybindsData.length + " " + root.t("atajos documentados", "documented binds"),
                                            accent: root.aetherViolet
                                        }
                                    ]
                                    delegate: Rectangle {
                                        Layout.fillWidth: true
                                        height: root.s(74)
                                        radius: root.s(10)
                                        color: root.obsidianCard
                                        border.color: root.violetBorder
                                        border.width: 1

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: root.s(10)
                                            spacing: root.s(10)

                                            Rectangle {
                                                width: root.s(34)
                                                height: root.s(34)
                                                radius: root.s(8)
                                                color: Qt.rgba(modelData.accent.r, modelData.accent.g, modelData.accent.b, 0.16)
                                                border.color: Qt.rgba(modelData.accent.r, modelData.accent.g, modelData.accent.b, 0.45)
                                                border.width: 1

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.icon
                                                    font.family: "Iosevka Nerd Font"
                                                    font.pixelSize: root.s(16)
                                                    color: modelData.accent
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: root.s(1)

                                                Text {
                                                    text: modelData.label
                                                    font.family: "JetBrains Mono"
                                                    font.pixelSize: root.s(10)
                                                    color: root.subtext0
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                                Text {
                                                    text: modelData.val
                                                    font.family: "JetBrains Mono"
                                                    font.pixelSize: root.s(12)
                                                    font.bold: true
                                                    color: root.textCol
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                                Text {
                                                    text: modelData.sub
                                                    font.family: "JetBrains Mono"
                                                    font.pixelSize: root.s(9)
                                                    color: root.subtext1
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Services Strip
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: svcCol.implicitHeight + root.s(24)
                                radius: root.s(10)
                                color: root.obsidianCard
                                border.color: root.violetBorder
                                border.width: 1
                                clip: true

                                ColumnLayout {
                                    id: svcCol
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: root.s(12)
                                    spacing: root.s(8)

                                    Text {
                                        text: "󰒋  " + root.t("Estado de Servicios Locales", "Local Services Telemetry")
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: root.s(11)
                                        font.bold: true
                                        color: root.relicGold
                                    }

                                    Flow {
                                        id: svcFlow
                                        Layout.fillWidth: true
                                        spacing: root.s(6)

                                        Repeater {
                                            model: root.sys.services || []
                                            delegate: Rectangle {
                                                height: root.s(26)
                                                width: svcRow.implicitWidth + root.s(18)
                                                radius: root.s(6)
                                                color: modelData.active
                                                    ? Qt.rgba(0.45, 0.85, 0.55, 0.14)
                                                    : Qt.rgba(0.50, 0.50, 0.58, 0.10)
                                                border.color: modelData.active
                                                    ? Qt.rgba(0.45, 0.85, 0.55, 0.48)
                                                    : Qt.rgba(0.50, 0.50, 0.58, 0.25)
                                                border.width: 1

                                                RowLayout {
                                                    id: svcRow
                                                    anchors.centerIn: parent
                                                    spacing: root.s(6)

                                                    Rectangle {
                                                        Layout.preferredWidth: root.s(6)
                                                        Layout.preferredHeight: root.s(6)
                                                        radius: root.s(3)
                                                        color: modelData.active ? "#a6e3a1" : root.overlay0
                                                    }
                                                    Text {
                                                        text: modelData.name
                                                        font.family: "JetBrains Mono"
                                                        font.pixelSize: root.s(10)
                                                        color: modelData.active ? root.textCol : root.subtext0
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Quick Cast Actions Header
                            Text {
                                text: "󱐋  " + root.t("Invocaciones Rápidas (1 clic)", "Quick Cast Actions (1-click)")
                                font.family: "JetBrains Mono"
                                font.pixelSize: root.s(12)
                                font.bold: true
                                color: root.relicGold
                            }

                            // Quick Cast Actions Grid (4x3)
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 4
                                rowSpacing: root.s(8)
                                columnSpacing: root.s(8)

                                Repeater {
                                    model: root.quickActions
                                    delegate: Rectangle {
                                        Layout.fillWidth: true
                                        height: root.s(64)
                                        radius: root.s(10)
                                        color: actMouse.containsMouse
                                            ? Qt.alpha(Theme.aetherAccent, 0.20)
                                            : root.obsidianCard
                                        border.color: actMouse.containsMouse ? root.relicGold : root.violetBorder
                                        border.width: 1

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: root.s(10)
                                            spacing: root.s(8)

                                            Text {
                                                text: modelData.icon
                                                font.family: "Iosevka Nerd Font"
                                                font.pixelSize: root.s(18)
                                                color: actMouse.containsMouse ? root.relicGold : root.aetherViolet
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: root.s(2)

                                                Text {
                                                    text: root.lang === "es" ? modelData.es : modelData.en
                                                    font.family: "JetBrains Mono"
                                                    font.pixelSize: root.s(11)
                                                    font.bold: true
                                                    color: root.textCol
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                                Text {
                                                    text: modelData.key
                                                    font.family: "JetBrains Mono"
                                                    font.pixelSize: root.s(9)
                                                    color: root.subtext0
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: actMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (modelData.script === "__KITTY_REPO__") {
                                                    root.openDirInKitty(root.repoDir);
                                                } else {
                                                    root.runScript(modelData.script, modelData.args, false);
                                                    root.showToast((root.lang === "es" ? modelData.es : modelData.en) + " 󰄬");
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.s(8)
                            }
                        }
                    }

                    // =========================================================
                    // TAB 1: KEYBINDS / ATAJOS
                    // =========================================================
                    ListView {
                        anchors.fill: parent
                        visible: root.currentTab === 1
                        clip: true
                        spacing: root.s(6)
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filterKeybinds()

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: root.s(46)
                            radius: root.s(9)
                            color: kbMouse.containsMouse ? Qt.alpha(Theme.aetherAccent, 0.14) : root.obsidianCard
                            border.color: kbMouse.containsMouse ? root.relicGold : root.violetBorder
                            border.width: 1

                            MouseArea {
                                id: kbMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.copyText(modelData.keys)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: root.s(12)
                                anchors.rightMargin: root.s(10)
                                spacing: root.s(10)

                                Text {
                                    text: modelData.icon
                                    font.family: "Iosevka Nerd Font"
                                    font.pixelSize: root.s(15)
                                    color: root.aetherViolet
                                }

                                Rectangle {
                                    Layout.preferredWidth: root.s(176)
                                    height: root.s(26)
                                    radius: root.s(6)
                                    color: Qt.alpha(Theme.relicAccent, 0.13)
                                    border.color: root.goldBorder
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.keys
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: root.s(10)
                                        font.bold: true
                                        color: root.relicGold
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.lang === "es" ? modelData.es : modelData.en
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(11)
                                    color: root.textCol
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    height: root.s(22)
                                    width: catTxt.implicitWidth + root.s(14)
                                    radius: root.s(6)
                                    color: Qt.alpha(Theme.aetherAccent, 0.12)

                                    Text {
                                        id: catTxt
                                        anchors.centerIn: parent
                                        text: root.lang === "es" ? modelData.catEs : modelData.catEn
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: root.s(9)
                                        color: root.subtext1
                                    }
                                }

                                Rectangle {
                                    visible: modelData.run && modelData.run.length > 0
                                    width: root.s(28)
                                    height: root.s(26)
                                    radius: root.s(6)
                                    color: runKbMouse.containsMouse ? Qt.alpha(Theme.relicAccent, 0.24) : Qt.alpha(Theme.relicAccent, 0.10)
                                    border.color: root.goldBorder
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰐊"
                                        font.family: "Iosevka Nerd Font"
                                        font.pixelSize: root.s(13)
                                        color: root.relicGold
                                    }

                                    MouseArea {
                                        id: runKbMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            let parts = modelData.run.split(" ");
                                            let scriptName = parts[0];
                                            let rest = parts.slice(1).join(" ");
                                            root.runScript(scriptName, rest, false);
                                            root.showToast(modelData.keys + " 󰄬");
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // =========================================================
                    // TAB 2: INSTALLED APPLICATIONS / APLICACIONES
                    // =========================================================
                    ColumnLayout {
                        anchors.fill: parent
                        visible: root.currentTab === 2
                        spacing: root.s(8)

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "󰀻  " + root.filteredApps.length + " / " + root.allApps.length + " " + root.t("aplicaciones detectadas (clic para abrir)", "installed applications (click to launch)")
                                font.family: "JetBrains Mono"
                                font.pixelSize: root.s(11)
                                color: root.subtext0
                                Layout.fillWidth: true
                            }
                        }

                        GridView {
                            id: appsGrid
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / 3)
                            cellHeight: root.s(62)
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.filteredApps

                            delegate: Item {
                                width: appsGrid.cellWidth
                                height: appsGrid.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: root.s(4)
                                    radius: root.s(9)
                                    color: appMouse.containsMouse ? Qt.alpha(Theme.aetherAccent, 0.18) : root.obsidianCard
                                    border.color: appMouse.containsMouse ? root.relicGold : root.violetBorder
                                    border.width: 1

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: root.s(10)
                                        spacing: root.s(10)

                                        Rectangle {
                                            width: root.s(30)
                                            height: root.s(30)
                                            radius: root.s(7)
                                            color: Qt.alpha(Theme.aetherAccent, 0.15)
                                            border.color: root.violetBorder
                                            border.width: 1

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰣆"
                                                font.family: "Iosevka Nerd Font"
                                                font.pixelSize: root.s(14)
                                                color: appMouse.containsMouse ? root.relicGold : root.aetherViolet
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: root.s(1)

                                            Text {
                                                text: modelData.name || ""
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: root.s(11)
                                                font.bold: true
                                                color: root.textCol
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                text: modelData.exec || ""
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: root.s(9)
                                                color: root.subtext0
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: appMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.launchApp(modelData.exec)
                                    }
                                }
                            }
                        }
                    }

                    // =========================================================
                    // TAB 3: CONFIGURATIONS / CONFIGURACIONES
                    // =========================================================
                    ListView {
                        anchors.fill: parent
                        visible: root.currentTab === 3
                        clip: true
                        spacing: root.s(7)
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filterConfigs()

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: root.s(64)
                            radius: root.s(9)
                            color: cfgMouse.containsMouse ? Qt.alpha(Theme.aetherAccent, 0.14) : root.obsidianCard
                            border.color: cfgMouse.containsMouse ? root.relicGold : root.violetBorder
                            border.width: 1

                            MouseArea {
                                id: cfgMouse
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: root.s(12)
                                anchors.rightMargin: root.s(12)
                                spacing: root.s(10)

                                Rectangle {
                                    width: root.s(34)
                                    height: root.s(34)
                                    radius: root.s(8)
                                    color: Qt.alpha(Theme.relicAccent, 0.12)
                                    border.color: root.goldBorder
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.icon
                                        font.family: "Iosevka Nerd Font"
                                        font.pixelSize: root.s(16)
                                        color: root.relicGold
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: root.s(2)

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: root.s(8)
                                        Text {
                                            text: modelData.name
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: root.s(12)
                                            font.bold: true
                                            color: root.textCol
                                        }
                                        Text {
                                            text: modelData.rel
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: root.s(10)
                                            color: root.aetherViolet
                                            elide: Text.ElideMiddle
                                            Layout.fillWidth: true
                                        }
                                    }
                                    Text {
                                        text: root.lang === "es" ? modelData.es : modelData.en
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: root.s(10)
                                        color: root.subtext1
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                // Open in Zed button
                                Rectangle {
                                    height: root.s(28)
                                    width: root.s(66)
                                    radius: root.s(7)
                                    color: zedBtnMouse.containsMouse ? Qt.alpha(Theme.relicAccent, 0.24) : Qt.alpha(Theme.relicAccent, 0.12)
                                    border.color: root.goldBorder
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰨞 Zed"
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: root.s(10)
                                        font.bold: true
                                        color: root.relicGold
                                    }

                                    MouseArea {
                                        id: zedBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openInZed(root.repoDir + "/" + modelData.rel)
                                    }
                                }

                                // Open Dir in Kitty button
                                Rectangle {
                                    height: root.s(28)
                                    width: root.s(74)
                                    radius: root.s(7)
                                    color: kittyBtnMouse.containsMouse ? Qt.alpha(Theme.aetherAccent, 0.24) : Qt.alpha(Theme.aetherAccent, 0.12)
                                    border.color: root.violetBorder
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰆍 Kitty"
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: root.s(10)
                                        font.bold: true
                                        color: root.aetherViolet
                                    }

                                    MouseArea {
                                        id: kittyBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            let target = modelData.dir.length > 0 ? (root.repoDir + "/" + modelData.dir) : root.repoDir;
                                            root.openDirInKitty(target);
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // =========================================================
                    // TAB 4: POWERS & CLI / PODERES & CLI
                    // =========================================================
                    ListView {
                        anchors.fill: parent
                        visible: root.currentTab === 4
                        clip: true
                        spacing: root.s(8)
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filterPowers()

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: pwrCol.implicitHeight + root.s(24)
                            radius: root.s(10)
                            color: root.obsidianCard
                            border.color: root.violetBorder
                            border.width: 1
                            clip: true

                            ColumnLayout {
                                id: pwrCol
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: root.s(12)
                                spacing: root.s(6)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: root.s(8)

                                    Text {
                                        text: modelData.icon
                                        font.family: "Iosevka Nerd Font"
                                        font.pixelSize: root.s(16)
                                        color: root.relicGold
                                    }
                                    Text {
                                        text: root.lang === "es" ? modelData.titleEs : modelData.titleEn
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: root.s(12)
                                        font.bold: true
                                        color: root.textCol
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        height: root.s(24)
                                        width: cmdLabel.implicitWidth + root.s(28)
                                        radius: root.s(6)
                                        color: copyMouse.containsMouse ? Qt.alpha(Theme.relicAccent, 0.22) : Qt.rgba(0.05, 0.04, 0.09, 0.85)
                                        border.color: copyMouse.containsMouse ? root.relicGold : root.goldBorder
                                        border.width: 1

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: root.s(6)
                                            Text {
                                                id: cmdLabel
                                                text: modelData.cmd
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: root.s(10)
                                                color: root.relicGold
                                            }
                                            Text {
                                                text: "󰆏"
                                                font.family: "Iosevka Nerd Font"
                                                font.pixelSize: root.s(11)
                                                color: root.aetherViolet
                                            }
                                        }

                                        MouseArea {
                                            id: copyMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.copyText(modelData.cmd)
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.lang === "es" ? modelData.es : modelData.en
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: root.s(11)
                                    color: root.subtext1
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.25
                                }
                            }
                        }
                    }
                }

                // Bottom Footer Hints & Toast
                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.s(12)

                    Text {
                        text: root.t(
                            "Tab: cambiar pestaña  ·  Esc: limpiar / cerrar  ·  Super + H: abrir la guía",
                            "Tab: switch tab  ·  Esc: clear / close  ·  Super + H: toggle guide"
                        )
                        font.family: "JetBrains Mono"
                        font.pixelSize: root.s(10)
                        color: root.overlay0
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: root.toastText.length > 0
                        height: root.s(24)
                        width: toastLbl.implicitWidth + root.s(18)
                        radius: root.s(6)
                        color: Qt.alpha(Theme.relicAccent, 0.18)
                        border.color: root.relicGold
                        border.width: 1

                        Text {
                            id: toastLbl
                            anchors.centerIn: parent
                            text: root.toastText
                            font.family: "JetBrains Mono"
                            font.pixelSize: root.s(10)
                            font.bold: true
                            color: root.relicGold
                        }
                    }
                }
            }
        }
    }
}
