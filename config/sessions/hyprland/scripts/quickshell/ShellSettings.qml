pragma Singleton
import QtQuick
import Quickshell

Scope {
    readonly property alias values: settings.value
    readonly property real uiScale: Number(values.uiScale) > 0 ? Number(values.uiScale) : 1.0
    readonly property int workspaceCount: Number(values.workspaceCount) > 0 ? Math.floor(Number(values.workspaceCount)) : 8
    readonly property bool topbarHelpIcon: values.topbarHelpIcon !== false
    readonly property string barStyle: (values.barStyle === "tbate" || values.barStyle === "islands" || values.barStyle === "slim") ? values.barStyle : "tbate"
    readonly property bool tbateMode: barStyle === "tbate"
    readonly property bool convergence: tbateMode && atmosphere.value.name === "convergence"
    WatchedJson {
        id: atmosphere
        path: Quickshell.env("HOME") + "/.config/hypr/tbate-atmosphere.json"
    }
    readonly property bool noGaps: values.noGaps === true
    readonly property bool zenMode: values.zenMode === true
    readonly property string uiLanguage: (values.uiLanguage === "en" || values.uiLanguage === "es") ? values.uiLanguage : "es"
    function tr(esText, enText) {
        return uiLanguage === "en" ? enText : esText;
    }
    WatchedJson {
        id: settings
        path: Quickshell.env("HOME") + "/.config/hypr/settings.json"
    }
}
