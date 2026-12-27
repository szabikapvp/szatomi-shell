// szatomi values, generated from tokens.json by build-tokens.mjs. Do not edit by hand.
pragma Singleton

import QtQuick

QtObject {
    // Follows the computer. Set it to choose yourself.
    property bool dark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark

    // Colors
    readonly property color szatomiBlack: "#0a0a0a" // Brand black. Text and black boxes. Same in both themes.
    readonly property color szatomiWhite: "#ffffff" // Brand white. Panels in the light theme. Same in both themes.
    readonly property color szatomiPaper: "#efeeea" // The warm off-white ground of the brand: pages, documents, print. Same in both themes.
    readonly property color szatomiRed: "#d71921" // Brand red, the one colour. Use it through the accent roles, not directly.
    readonly property color bg: dark ? "#000000" : "#efeeea" // Page ground. Panels sit on it with no border.
    readonly property color surface: dark ? "#151514" : "#ffffff" // Panels, cards, dialogs and the nav bar: any box on bg. Never outlined.
    readonly property color surfaceSide: dark ? "#1f1f1e" : "#e2e1db" // A darker area inside a panel that separates by fill, such as a sidebar.
    readonly property color surfaceHover: dark ? "#1c1c1b" : "#f5f4f1" // Hover fill of rows on surface.
    readonly property color surfaceActive: dark ? "#212120" : "#ecebe6" // Not for pressing: a pressed row keeps surface-hover and gets smaller. A selected row is inverse. Only for the web components.
    readonly property color control: dark ? "#262625" : "#e4e3dd" // Resting fill of secondary buttons, fields and tags, on bg and surface. Text on it is text or muted.
    readonly property color controlHover: dark ? "#30302e" : "#dad9d2" // Hover fill of control.
    readonly property color controlActive: dark ? "#3b3b39" : "#cfcec6" // The resting fill of unchecked boxes and of switches that are off. Use only text on it. Something pressed keeps control-hover and gets smaller.
    readonly property color inverse: dark ? "#f3f2ee" : "#0a0a0a" // The opposite box: black in light, near white in dark. The main button, anything selected or on, and the most important box of a view.
    readonly property color inverseHover: dark ? "#dad9d3" : "#2a2a29" // Hover fill of inverse.
    readonly property color inverseActive: dark ? "#bfbeb7" : "#40403e" // Not for pressing: a pressed box keeps inverse-hover and gets smaller. Only for the web components.
    readonly property color textOnInverse: dark ? "#0a0a0a" : "#ffffff" // Text and icons on inverse and its steps.
    readonly property color inverseControl: dark ? "#dedcd6" : "#212120" // Controls and the highlighted row inside an inverse box. Text on it is on-inverse.
    readonly property color inverseControlHover: dark ? "#cfcdc6" : "#353534" // Hover fill of inverse-control.
    readonly property color inverseMuted: dark ? "#5f5e5a" : "#a19f9a" // Secondary text on inverse and inverse-control.
    readonly property color inverseAccentText: dark ? "#b3141b" : "#ff4a50" // Red text on inverse and inverse-control.
    readonly property color float: dark ? "#232322" : "#dfded8" // Things that are gone after a moment: menus, open dropdown lists, tooltips and short messages. Flat, with no shadow and no line.
    readonly property color floatHover: dark ? "#323231" : "#cfcec6" // The highlighted row or a button on float.
    readonly property color floatActive: dark ? "#41413f" : "#c1c0b8" // Not for pressing: something pressed keeps float-hover and gets smaller. Only for the web components.
    readonly property color border: dark ? "#2b2b2a" : "#e4e3de" // The only line: a faint 1px divider between rows of the same list or table. Never around a panel.
    readonly property color borderStrong: dark ? "#4a4a47" : "#c9c8c2" // Lines of a list right on the cream, ASCII fields, and hatching or dots inside charts. Never an outline.
    readonly property color text: dark ? "#f3f2ee" : "#0a0a0a" // Primary text and icons.
    readonly property color muted: dark ? "#a19f9a" : "#5f5e5a" // Secondary text: labels, hints, metadata. At least 4.5:1 on bg, surface and control.
    readonly property color faint: dark ? "#6f6d68" : "#9a9892" // Disabled text and controls only. Never real content.
    readonly property color accent: "#d71921" // Solid red. Only for the one round main button, errors and deleting, something live, a pointer on a dial, ruler or chart, about to lose something, today, what matters now in a chart, and the control center button.
    readonly property color accentHover: "#b3141b" // Hover fill of accent.
    readonly property color accentActive: "#8e0f15" // Not for pressing: something pressed keeps accent-hover and gets smaller. Only for the web components.
    readonly property color textOnAccent: "#ffffff" // Text and icons on accent and its steps.
    readonly property color accentText: dark ? "#ff4a50" : "#d01820" // Red text on bg and surface: errors and failed states.
    readonly property color accentTextStrong: dark ? "#ff4a50" : "#b3141b" // Red text on control and float, where accent-text would be too light to read.
    readonly property color accentTextHover: dark ? "#ff7075" : "#a81219" // Red text on a hovered or pressed fill: control-hover, float-hover and their pressed steps.
    readonly property color focus: dark ? "#f3f2ee" : "#0a0a0a" // The keyboard focus ring, 2px with a 2px gap. Ink, so a focused field never looks like a wrong one.
    readonly property color dim: Qt.rgba(0, 0, 0, 0.45) // The dark layer over the same screen, behind a question that has to be answered first.

    // Space
    readonly property int space1: 4 // Between a small mark and its label, and between tiles of a chart.
    readonly property int space2: 8 // Gaps inside controls, between tags and between a label and its field.
    readonly property int space3: 12 // Between panels, and between items in a stack.
    readonly property int space4: 16 // Panel padding, the same on every side, and between groups in a panel.
    readonly property int space5: 24 // Around open content, between columns of facts and between parts of a page.
    readonly property int space6: 32 // Above a new title on a page.
    readonly property int space7: 48 // Between the columns of an open view.
    readonly property int space8: 64 // Top of a landing page.
    readonly property int padY2xs: 2 // Vertical padding of key hints (with pad-x-2xs).
    readonly property int padX2xs: 4 // Horizontal padding of key hints.
    readonly property int padYXs: 2 // Vertical padding of tags (with pad-x-xs).
    readonly property int padXXs: 6 // Horizontal padding of tags.
    readonly property int padYSm: 3 // Vertical padding of small buttons (with pad-x-sm).
    readonly property int padXSm: 8 // Horizontal padding of small buttons.
    readonly property int padYMd: 6 // Vertical padding of default buttons, inputs, list rows and the status line (with pad-x-md).
    readonly property int padXMd: 12 // Horizontal padding of default buttons, inputs, list rows and the status line.
    readonly property int padYLg: 10 // Vertical padding of large buttons and the prompt (with pad-x-lg).
    readonly property int padXLg: 16 // Horizontal padding of large buttons and the prompt.
    readonly property int padIconSm: 6 // The icon side of a small button, menu item or tab.
    readonly property int padIconMd: 8 // The icon side of a default button. Text sides use 12px.
    readonly property int padIconLg: 12 // The icon side of a large button.

    // Corners. Inside another shape: Szatomi.inner(outer corner, gap, its own corner)
    readonly property int radiusMark: 2 // Marks of 8px and smaller, such as the square in a tag. At 4px they would turn into circles.
    readonly property int radiusXs: 4 // The least round a nested shape gets, such as a key hint inside a button.
    readonly property int radiusSm: 5 // Tags, key hints, checkboxes, small buttons, and shapes 3px inside a control.
    readonly property int radiusMd: 8 // Buttons, fields, pictures and chart tiles.
    readonly property int radiusRow: 8 // The highlighted row of a list, the same as a button. More would make a row of 30px completely round.
    readonly property int radiusLg: 16 // Panels, cards and dialogs.
    readonly property int radiusBox: 20 // A box on a board.
    readonly property int radiusBoard: 32 // A panel that holds a grid of boxes: 20 for the box plus the 12px gap. The control center, the launcher, the window switcher.
    readonly property int radiusFloat: 12 // Menus, messages and the command line when it has no list of commands.
    readonly property int radiusFull: 9999 // Dials, and the one main icon-only button. Nothing else.
    readonly property int radiusWindow: 4 // Windows.
    function inner(outer: int, gap: int, own: int): int { return gap >= outer ? own : Math.max(4, outer - gap) }

    // Sizes
    readonly property int controlSm: 24 // Small controls inside a row or a line: 18px label + 2 × pad-y-sm.
    readonly property int controlMd: 30 // Buttons and fields: 18px label + 2 × pad-y-md.
    readonly property int controlLg: 44 // Large buttons (24px line + 2 × pad-y-lg): on touch screens and for the main button of a website.
    readonly property int controlMain: 76 // The round main icon button, once per screen.
    readonly property int contentMax: 960 // Maximum width of a tool's main column.
    readonly property int row: 30 // A row in a list, a menu or a table. On touch screens it is control-lg.
    readonly property int cell: 72 // One cell of a board of boxes. Boxes are 72, 156, 240 or 324px, with space-3 between them.
    readonly property int controlRound: 48 // The round main button beside other controls.
    readonly property int bar: 38 // The bar of the shell. Its buttons are control-md.
    readonly property int sideList: 240 // The list at the side of an app. It shrinks to 60px below 720px.
    readonly property int panelRing: 6 // The solid ring in bg around a white panel that floats over a window.
    readonly property int windowGap: 2 // Between windows, and between a window and the edge of the screen.

    // Times in ms
    readonly property int motionColor: 120 // Colors only, in a fixed time. They never bounce.
    readonly property int motion: 120 // Small things that open or move: dropdown, right-click menu, switch, rows, a list under the wheel.
    readonly property int motionClose: 85 // Small things that close.
    readonly property int motionPanel: 180 // Windows, questions and quick pop-ups that open or move.
    readonly property int motionPanelClose: 125 // Every panel, window and question that closes.
    readonly property int motionBounce: 180 // A notification arriving or getting wider, and a box dropped on the board. Never a panel that opens or changes its size.
    readonly property int motionThrow: 300 // What a hand has thrown. It keeps the speed of the hand, which CSS alone can't do.
    readonly property int motionReduced: 150 // Fading in place, when the computer asks for less movement.
    readonly property int timeHold: 800 // How long a button is held for something that can’t be undone.
    readonly property int timeTooltip: 500 // Before a tooltip appears.
    readonly property int timeLoading: 300 // Before a loading sign appears.
    readonly property int timePopup: 1500 // How long a volume pop-up and the word “Copied” stay.
    readonly property int timeMessage: 6000 // How long a message and a notification stay.

    // Springs, for everything that moves. The response is in seconds, a damping of 1 never goes too far
    readonly property var spring: ({ response: 0.0943, damping: 1 })
    readonly property var springClose: ({ response: 0.0668, damping: 1 })
    readonly property var springPanel: ({ response: 0.1414, damping: 1 })
    readonly property var springPanelClose: ({ response: 0.0982, damping: 1 })
    readonly property var springBounce: ({ response: 0.1414, damping: 0.72 })
    readonly property var springThrow: ({ response: 0.2357, damping: 0.8 })

    // Colors only: easing.type: Easing.BezierSpline; easing.bezierCurve: Szatomi.colorCurve
    readonly property var colorCurve: [0, 0, 0.58, 1, 1, 1]

    // Square dots
    readonly property int dotXs: 3 // Signal and tiny charts, gap 1px.
    readonly property int dotGapXs: 1 // Gap of dot-xs.
    readonly property int dotSm: 6 // Charts and dotted pictures up to 144px, gap 2px.
    readonly property int dotGapSm: 2 // Gap of dot-sm and dot-row.
    readonly property int dotRow: 8 // Single rows: battery, waiting, time left. Gap 2px.
    readonly property int dotMd: 9 // Dotted pictures of 216px, gap 3px.
    readonly property int dotGapMd: 3 // Gap of dot-md.
    readonly property int dotLg: 12 // Rows in a large box and wallpapers, gap 4px.
    readonly property int dotGapLg: 4 // Gap of dot-lg.
    readonly property real dotOff: 0.14 // Opacity of a square that is off.

    // Text
    readonly property string sans: "Geist"
    readonly property string mono: "Geist Mono"
    readonly property font textDisplay: Qt.font({ family: "Geist", pixelSize: 50, weight: 500, letterSpacing: -1.75 }) // Lines are 53 high. A landing title or poster line, once per page. Drop it to h1 below 600px.
    readonly property font textH1: Qt.font({ family: "Geist", pixelSize: 34, weight: 500, letterSpacing: -1.02 }) // Lines are 38 high. Page title.
    readonly property font textH2: Qt.font({ family: "Geist", pixelSize: 27, weight: 500, letterSpacing: -0.81 }) // Lines are 32 high. Section title, or the title of a large panel.
    readonly property font textH3: Qt.font({ family: "Geist", pixelSize: 16, weight: 500, letterSpacing: -0.16 }) // Lines are 22 high. Dialog and small panel titles.
    readonly property font textBody: Qt.font({ family: "Geist", pixelSize: 16, weight: 400, letterSpacing: 0 }) // Lines are 24 high. Default reading text. Keep it at 16px on mobile too.
    readonly property font textBodySm: Qt.font({ family: "Geist", pixelSize: 13, weight: 400, letterSpacing: 0 }) // Lines are 18 high. Rows, tables and text inside panels.
    readonly property font textLabel: Qt.font({ family: "Geist", pixelSize: 12, weight: 400, letterSpacing: 0 }) // Lines are 16 high. Field labels, hints and captions, in muted. Sentence case, never capitals.
    readonly property font textAction: Qt.font({ family: "Geist", pixelSize: 13, weight: 500, letterSpacing: 0 }) // Lines are 18 high. Buttons, tabs and nav links.
    readonly property font textTime: Qt.font({ family: "Geist", pixelSize: 13, weight: 700, letterSpacing: 0 }) // Lines are 18 high. The time on the bar, and nothing else. The only thing bolder than Medium.
    readonly property font textMono: Qt.font({ family: "Geist Mono", pixelSize: 13, weight: 400, letterSpacing: 0 }) // Lines are 18 high. Commands and code.
    readonly property font textMonoSm: Qt.font({ family: "Geist Mono", pixelSize: 12, weight: 400, letterSpacing: 0 }) // Lines are 16 high. Code blocks and terminal output.
    readonly property font textNumXl: Qt.font({ family: "Geist", pixelSize: 88, weight: 500, letterSpacing: -5.28 }) // Lines are 80 high. The one number of an open view.
    readonly property font textNumLg: Qt.font({ family: "Geist", pixelSize: 66, weight: 500, letterSpacing: -3.3 }) // Lines are 66 high. The number inside a dial or on a sign.
    readonly property font textNum: Qt.font({ family: "Geist", pixelSize: 44, weight: 500, letterSpacing: -2.2 }) // Lines are 44 high. A smaller centrepiece number.

    // The 16 colors of a terminal
    readonly property list<color> terminal: dark
        ? ["#3b3b39", "#ff4a50", "#3ddc84", "#ffd23f", "#4aa8ff", "#d98cff", "#4fdfe6", "#dad9d3", "#8a8883", "#ff7075", "#6aeaa3", "#ffe07a", "#7ec2ff", "#e6b3ff", "#86ecf1", "#f3f2ee"]
        : ["#0a0a0a", "#d01820", "#0d7a3c", "#8a6100", "#0b61b8", "#9333a8", "#0a7480", "#5f5e5a", "#5f5e5a", "#d71921", "#0c7f41", "#8f6500", "#0f6acb", "#a43cbb", "#0b7a86", "#0a0a0a"]
}
