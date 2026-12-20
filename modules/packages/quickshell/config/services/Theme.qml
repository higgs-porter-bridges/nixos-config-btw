pragma Singleton
import QtQuick
import Quickshell
import "."

Singleton {
    id: theme

    // Base Carbonfox palette (typed colors from generated Colors singleton)
    readonly property color bg0: Colors.bg0
    readonly property color bg1: Colors.bg1
    readonly property color bg2: Colors.bg2
    readonly property color bg3: Colors.bg3
    readonly property color bg4: Colors.bg4
    readonly property color fg0: Colors.fg0
    readonly property color fg1: Colors.fg1
    readonly property color fg2: Colors.fg2
    readonly property color fg3: Colors.fg3
    readonly property color sel0: Colors.sel0
    readonly property color sel1: Colors.sel1
    readonly property color comment: Colors.comment

    readonly property color black: Colors.black
    readonly property color red: Colors.red
    readonly property color green: Colors.green
    readonly property color yellow: Colors.yellow
    readonly property color blue: Colors.blue
    readonly property color magenta: Colors.magenta
    readonly property color cyan: Colors.cyan
    readonly property color white: Colors.white
    readonly property color orange: Colors.orange
    readonly property color pink: Colors.pink

    // Semantic tokens
    readonly property color background: Colors.background
    readonly property color foreground: Colors.foreground
    readonly property color surface: Colors.surface
    readonly property color hover: Colors.hover
    readonly property color border: Colors.border
    readonly property color muted: Colors.muted
    readonly property color secondary: Colors.secondary
    readonly property color selection: Colors.selection
    readonly property color accent: Colors.accent
    readonly property color danger: Colors.red
    readonly property color warning: Colors.pink
    readonly property color success: Colors.green

    // Frosted glass tokens
    readonly property real glassAlpha: 0.66
    readonly property real glassHoverAlpha: 0.76
    readonly property real glassElevatedAlpha: 0.52
    readonly property real borderAlpha: 0.45
    readonly property real subtleBorderAlpha: 0.28
    readonly property real shadowAlpha: 0.50

    readonly property color glassBackground: Qt.alpha(background, glassAlpha)
    readonly property color glassSurface: Qt.alpha(surface, glassElevatedAlpha)
    readonly property color glassCapsule: Qt.alpha(surface, 0.46)
    readonly property color glassCapsuleBorder: Qt.alpha(fg0, 0.07)
    readonly property color glassRim: Qt.alpha(fg0, 0.09)
    readonly property color glassHover: Qt.alpha(surface, glassHoverAlpha)
    readonly property color glassActive: Qt.alpha(hover, 0.82)
    readonly property color glassBorder: Qt.alpha(border, borderAlpha)
    readonly property color glassSubtleBorder: Qt.alpha(border, subtleBorderAlpha)
    readonly property color shadowColor: Qt.alpha(bg0, shadowAlpha)

    // Bundled variable icon font so standalone `nix run` never falls back to raw ligature text
    FontLoader {
        id: symbolFont
        source: Qt.resolvedUrl("../fonts/MaterialSymbolsRounded.ttf")
    }

    // Typography
    readonly property string fontSans: "Noto Sans"
    readonly property string fontMono: "0xProto Nerd Font"
    readonly property string fontIcon: "0xProto Nerd Font Propo"
    readonly property string fontSymbol: symbolFont.status === FontLoader.Ready
        ? symbolFont.name
        : "Material Symbols Rounded"

    // Layout & Radii
    readonly property int barWidth: 38
    readonly property int barMargin: 10
    readonly property int barRadius: 10
    readonly property int barOuterWidth: barWidth
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 18

    // Motion
    readonly property int animFast: 120
    readonly property int animNormal: 180
    readonly property int animSlow: 260
}
