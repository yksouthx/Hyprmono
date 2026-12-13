import QtQuick
import Quickshell
pragma Singleton

Singleton {
    id: root

    readonly property var palettes: ({
        "obsidian": {
            "light": false,
            "bg": "#040507",
            "surface": "#0b0d10",
            "surfaceAlt": "#13161a",
            "surfaceHigh": "#1d2127",
            "border": "#2b3037",
            "borderStrong": "#414852",
            "accent": "#d7dde5",
            "fg": "#f5f7fa",
            "muted": "#8f98a3",
            "danger": "#e06c75",
            "success": "#98c379",
            "warning": "#e5c07b"
        },
        "ruby": {
            "light": false,
            "bg": "#120608",
            "surface": "#1c0b0e",
            "surfaceAlt": "#2a1014",
            "surfaceHigh": "#35151b",
            "border": "#4a1f27",
            "borderStrong": "#6b2c37",
            "accent": "#e5484d",
            "fg": "#ffe9ea",
            "muted": "#b98a8f",
            "danger": "#ff6369",
            "success": "#46a758",
            "warning": "#f5a623"
        },
        "purple": {
            "light": false,
            "bg": "#0b0712",
            "surface": "#130d1f",
            "surfaceAlt": "#1c132b",
            "surfaceHigh": "#251a38",
            "border": "#33244d",
            "borderStrong": "#4b3670",
            "accent": "#a78bfa",
            "fg": "#f1eaff",
            "muted": "#9a8bb5",
            "danger": "#f87171",
            "success": "#4ade80",
            "warning": "#fbbf24"
        },
        "cream": {
            "light": true,
            "bg": "#f4efe6",
            "surface": "#faf7f0",
            "surfaceAlt": "#e9e1d3",
            "surfaceHigh": "#ded4c2",
            "border": "#cfc4b2",
            "borderStrong": "#b5a58e",
            "accent": "#8a5a2b",
            "fg": "#2b241c",
            "muted": "#6f6457",
            "danger": "#b23a3a",
            "success": "#3f7d4f",
            "warning": "#b07d2a"
        },
        "titanium": {
            "light": false,
            "bg": "#0c0e10",
            "surface": "#15181c",
            "surfaceAlt": "#1d2228",
            "surfaceHigh": "#272d35",
            "border": "#353c45",
            "borderStrong": "#4b5563",
            "accent": "#9aa7b5",
            "fg": "#eef2f6",
            "muted": "#8a96a3",
            "danger": "#e06c75",
            "success": "#7fbf8a",
            "warning": "#d6b26a"
        }
    })

    readonly property var palette: root.palettes[Settings.theme] || root.palettes.obsidian
    readonly property bool isLight: root.palette.light === true
    readonly property color bg: root.palette.bg
    readonly property color surface: root.palette.surface
    readonly property color surfaceAlt: root.palette.surfaceAlt
    readonly property color surfaceHigh: root.palette.surfaceHigh
    readonly property color border: root.palette.border
    readonly property color borderStrong: root.palette.borderStrong
    readonly property color fg: root.palette.fg
    readonly property color muted: root.palette.muted
    readonly property color danger: root.palette.danger
    readonly property color success: root.palette.success
    readonly property color warning: root.palette.warning

    readonly property color accent: Settings.accent && Settings.accent.length > 0
        ? Settings.accent : root.palette.accent
    readonly property color onAccent: root.luma(root.accent) > 0.55 ? "#111111" : "#ffffff"
    readonly property color accentSoft: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
    readonly property color accentBorder: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.42)
    readonly property color hover: root.isLight ? Qt.darker(root.surfaceAlt, 1.08) : Qt.lighter(root.surfaceAlt, 1.12)
    readonly property color pressed: root.isLight ? Qt.darker(root.surfaceAlt, 1.18) : Qt.lighter(root.surfaceAlt, 1.2)
    readonly property color scrim: Qt.rgba(0, 0, 0, root.isLight ? 0.35 : 0.58)
    readonly property color shadow: Qt.rgba(0, 0, 0, root.isLight ? 0.18 : 0.5)
    readonly property color hairline: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, root.isLight ? 0.12 : 0.07)
    readonly property color textFaint: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.42)
    readonly property real panelOpacity: Math.max(0.35, Math.min(1, Number(Settings.opacity) || 0.94))
    readonly property color panel: Qt.rgba(root.surface.r, root.surface.g, root.surface.b, root.panelOpacity)

    readonly property string displayFont: "JetBrainsMono Nerd Font"
    readonly property string bodyFont: "Noto Sans"
    readonly property string monoFont: "JetBrainsMono Nerd Font"

    readonly property real uiScale: Math.max(0.7, Math.min(1.5, Number(Settings.uiScale) || 1))
    readonly property real fontScale: Math.max(0.7, Math.min(1.6, Number(Settings.fontScale) || 1))
    readonly property real animationSpeed: Math.max(0.25, Math.min(3, Number(Settings.animationSpeed) || 1))
    readonly property int gap: root.dp(8)
    readonly property int radius: Math.max(0, Math.round((Number(Settings.cornerRadius) || 0) * root.uiScale))
    readonly property int radiusSmall: Math.max(2, Math.round(root.radius * 0.55))
    readonly property int radiusLarge: Math.round(root.radius * 1.35)
    readonly property int barInset: root.dp(4)
    readonly property int panelInset: root.dp(12)
    readonly property int barHeight: Math.max(20, Math.round((Number(Settings.barHeight) || 40) * root.uiScale))

    readonly property bool motion: !Onyx.reducedMotion
    readonly property int durationFast: root.motion ? Math.round(120 / root.animationSpeed) : 0
    readonly property int duration: root.motion ? Math.round(220 / root.animationSpeed) : 0
    readonly property int durationSlow: root.motion ? Math.round(380 / root.animationSpeed) : 0

    function dp(value) {
        return Math.round(value * root.uiScale);
    }

    function fs(value) {
        return Math.round(value * root.uiScale * root.fontScale);
    }

    function rad(value) {
        return Math.min(root.radius, Math.round(value * root.uiScale));
    }

    function luma(color) {
        return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b;
    }

    function withAlpha(color, alpha) {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }

    function icon(name, fallback) {
        return Quickshell.iconPath(name, fallback || "application-x-executable");
    }
}
