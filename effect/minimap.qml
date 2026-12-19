import QtQuick

// The workspace minimap: every panel as a tile, the live camera as a frame. The effect feeds
// `tiles` when the layout changes and the camera every frame; clicks are routed through hit().
Item {
    required property QtObject theme
    id: root
    property var tiles: []           // [{id, x, y, w, h, focused, floating, vacant, urgent, tint}] in 0..1 units
    property real camX: 0
    property real camY: 0
    property real camW: 1
    property real camH: 1
    property real aspect: 0.6
    property bool shown: false
    property string stateText: "Overview"
    property bool floatFirst: false  // the active mode, named in the header
    property var settingsRows: []    // [{key, label, on}] the common settings the cogwheel panel toggles
    property bool settingsOpen: false
    onOpenChanged: if (!open) settingsOpen = false
    property string hoverKey: ""
    property int scratchCount: 0     // scratch windows on any output
    property bool scratchEnabled: false
    property bool scratchShown: false
    property bool scratchActive: false   // the active window is a scratch window
    property bool scratchCanMark: false
    property int urgentCount: 0      // windows asking for attention, on any tab
    onUrgentCountChanged: if (urgentCount > 0 && shown) peek.restart() // slide out for a moment so the amber tile is seen
    property bool pinned: false      // stays out instead of sliding off the screen edge
    // Auto-hide: out while the pointer is over it, for a moment after it appears or is left, or while a
    // square is dragged on it. Otherwise only a slim tab shows at the screen edge.
    readonly property bool hot: hoverKey.indexOf("map:") === 0
    readonly property bool open: shown && (pinned || hot || preview.length > 0 || bandOn || peek.running || linger.running)
    property real slide: open ? 1 : 0
    Behavior on slide { NumberAnimation { duration: Math.round(240 * root.theme.motionScale); easing.type: Easing.OutCubic } }
    Timer { id: peek; interval: 1800 }
    Timer { id: linger; interval: 450 }
    onShownChanged: if (shown) peek.restart()
    onHotChanged: if (!hot) linger.restart()
    property rect band: Qt.rect(0, 0, 0, 0)   // the square being dragged, in stage pixels
    property bool bandOn: false
    property var preview: []
    property var picks: []                    // tile ids the square touches
    readonly property rect cogRect: Qt.rect(card.x + cog.x, card.y + cog.y, cog.width, cog.height)
    readonly property bool settingsShown: open && settingsOpen && !helpOpen
    // The panel sits over the card, right-aligned with it; the last row opens the full settings module.
    readonly property real rowH: 22
    readonly property real panelH: 30 + (settingsRows.length + 1) * rowH + 8
    readonly property real panelX: width - edge - cardW
    readonly property real panelY: height - cardH - 6 - panelH
    readonly property var rowRects: {
        var r = []
        for (var i = 0; i <= settingsRows.length; ++i) r.push(Qt.rect(panelX + 8, panelY + 30 + i * rowH, cardW - 16, rowH))
        return r
    }
    readonly property rect stageRect: Qt.rect(card.x + stage.x, card.y + stage.y, stage.width, stage.height)
    readonly property bool helpOpen: open && hoverKey === "map:help"
    readonly property var help: scratchEnabled ? helpAll : helpAll.filter(r => r[0] !== "Meta+G" && r[0] !== "Meta+Shift+G")
    readonly property var helpAll: [
        ["Alt / Meta + scroll", "Zoom a column and row"],
        ["Scroll on a title bar", "Zoom, no key needed"],
        ["Drag a square on the map", "Zoom to the tiles it touches"],
        ["Click the Tiling / Floating pill", "Switch mode"],
        ["Click a zoomed tile on the map", "Zoom back out"],
        ["Ctrl+Alt + drag", "Pan"],
        ["Meta + drag", "Zoom to a rectangle"],
        ["Meta+Alt + Up", "Overview"],
        ["Meta+Alt + Down", "Step out"],
        ["Meta+Alt + Left / Right", "Back / forward"],
        ["Meta + [ / ]", "Previous / next panel"],
        ["Meta+Ctrl + arrows", "Focus the tile in that direction"],
        ["Meta + arrows, or A S D F", "Move the panel that way (A left, S down, D up, F right)"],
        ["Meta+Ctrl+R", "Resize with the arrow keys"],
        ["Meta+G", "Show / hide the scratchpad"],
        ["Meta+Shift+G", "Make / unmake a scratch window"],
        ["Meta+Shift+Return", "Maximize panel"],
        ["Meta+Shift+F", "Float / tile panel"],
        ["Meta+Shift+D", "Dock beside the stage"],
        ["Meta+Shift+H", "Hide to the dock"],
        ["Meta+Shift+W", "Close panel"],
        ["Shift + drag a title bar", "Float it (inverts the mode)"],
        ["Meta+Alt+F", "Floating / tiling mode"],
        ["Meta+Alt+B / M / S", "Bar / map / save view"],
        ["Meta+Alt+Escape", "Turn Krellis off"]
    ]
    readonly property real helpH: 30 + help.length * 15 + 8
    readonly property real cardH: mapH + 24 + 26 + (scratchEnabled ? 24 : 0)
    readonly property real mapW: 232
    readonly property real mapH: Math.round(mapW * aspect)
    readonly property bool settled: shown ? (card.opacity > 0.99 && Math.abs(slide - (open ? 1 : 0)) < 0.002 && !peek.running && !linger.running)
                                          : card.opacity < 0.01
    // The scene always has room for the help sheet (a resize does not re-render); only inputRect takes input.
    readonly property real sheetW: 340
    implicitWidth: sheetW
    implicitHeight: cardH + helpH
    readonly property real cardW: mapW + 24
    readonly property real edge: 12    // gap between the open card and the screen edge
    // Collapsed, only the tab takes input; open, the card (and the sheet while it is shown), at its final place.
    readonly property rect inputRect: !open ? Qt.rect(width - tab.width + 4, height - tab.height - 8, tab.width - 4, tab.height)
                                            : (helpOpen ? Qt.rect(0, 0, width, height)
                                                        : settingsShown ? Qt.rect(panelX, panelY, cardW + edge, height - panelY)
                                                                        : Qt.rect(width - edge - cardW, height - cardH, cardW + edge, cardH))

    function hit(px, py, item) {
        item = item || root
        var kids = item.children
        for (var i = kids.length - 1; i >= 0; --i) {
            var c = kids[i]
            if (!c.enabled || !c.visible || c.width <= 0 || c.height <= 0) continue
            var p = item.mapToItem(c, px, py)
            if (p.x < 0 || p.y < 0 || p.x > c.width || p.y > c.height) continue
            var r = hit(p.x, p.y, c)
            if (r) return r
            if (c.hitKey) return c.hitKey
        }
        return ""
    }

    // Shortcut sheet above the card. The scene grows to hold it only while the (?) is hovered, so it never
    // blocks the windows behind it otherwise. It carries the help key itself so it stays open under the pointer.
    Rectangle {
        id: sheet
        enabled: root.helpOpen
        visible: enabled || opacity > 0
        x: 0; y: 0
        width: parent.width - root.edge
        height: root.helpH
        radius: 14
        color: Qt.alpha(theme.surface, 0.95)
        border.width: 1
        border.color: Qt.alpha(theme.wash, 0.15)
        opacity: root.helpOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Math.round(120 * root.theme.motionScale) } }
        property string hitKey: "map:help"
        Text { x: 12; y: 9; text: "Krellis shortcuts"; color: theme.textSoft; font.pixelSize: 12; font.bold: true }
        Column {
            x: 12; y: 30
            spacing: 0
            Repeater {
                model: root.help
                Row {
                    required property var modelData
                    height: 15
                    spacing: 8
                    Text { width: 150; text: modelData[0]; color: theme.text; font.pixelSize: 10; elide: Text.ElideRight }
                    Text { text: modelData[1]; color: theme.textDim; font.pixelSize: 10 }
                }
            }
        }
    }

    // Common settings, opened by the cogwheel. Rows are toggles (the effect owns the state and the file); the last
    // one opens the full module. The panel carries its own key so the pointer resting on it keeps the map out.
    Rectangle {
        id: settingsPanel
        enabled: root.settingsShown
        visible: enabled || opacity > 0
        x: root.panelX; y: root.panelY
        width: root.cardW
        height: root.panelH
        radius: 14
        color: Qt.alpha(theme.surface, 0.95)
        border.width: 1
        border.color: Qt.alpha(theme.wash, 0.15)
        opacity: root.settingsShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Math.round(120 * root.theme.motionScale) } }
        property string hitKey: "map:settings"
        Text { x: 12; y: 9; text: "Settings"; color: theme.textSoft; font.pixelSize: 12; font.bold: true }
        Repeater {
            model: root.settingsRows
            Rectangle {
                required property var modelData
                required property int index
                property string hitKey: "map:set:" + modelData.key
                x: 8; y: 30 + index * root.rowH
                width: parent.width - 16; height: root.rowH
                radius: 6
                color: root.hoverKey === hitKey ? Qt.alpha(theme.wash, 0.14) : "transparent"
                Text { x: 6; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 52; text: modelData.label; color: theme.text; font.pixelSize: 10; elide: Text.ElideRight }
                Rectangle {
                    x: parent.width - 34; anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 14; radius: 7
                    color: modelData.on ? Qt.alpha(theme.accent, 0.45) : Qt.alpha(theme.wash, 0.18)
                    border.width: 1
                    border.color: modelData.on ? theme.accent : Qt.alpha(theme.wash, 0.25)
                    Rectangle {
                        y: 2; x: modelData.on ? 16 : 2
                        width: 10; height: 10; radius: 5
                        color: modelData.on ? theme.accent : theme.textSoft
                        Behavior on x { NumberAnimation { duration: Math.round(120 * root.theme.motionScale); easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
        Rectangle {
            property string hitKey: "map:set:more"
            x: 8; y: 30 + root.settingsRows.length * root.rowH
            width: parent.width - 16; height: root.rowH
            radius: 6
            color: root.hoverKey === hitKey ? Qt.alpha(theme.wash, 0.14) : "transparent"
            Text { x: 6; anchors.verticalCenter: parent.verticalCenter; text: "All settings…"; color: theme.textSoft; font.pixelSize: 10 }
        }
    }

    Rectangle {
        id: card
        anchors.bottom: parent.bottom
        property string hitKey: "map:card"
        x: (root.width + 4) + ((root.width - root.edge - width) - (root.width + 4)) * root.slide
        width: root.cardW
        height: root.cardH
        radius: 14
        color: Qt.alpha(theme.surface, 0.9)
        border.width: 1
        border.color: Qt.alpha(theme.wash, 0.15)
        opacity: root.shown ? 1 : 0
        transform: Translate { y: root.shown ? 0 : 14; Behavior on y { NumberAnimation { duration: Math.round(300 * root.theme.motionScale); easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0.75, 0.2, 1, 1, 1] } } }
        Behavior on opacity { NumberAnimation { duration: Math.round(300 * root.theme.motionScale); easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0.75, 0.2, 1, 1, 1] } }

        Row {
            x: 12; y: 8
            spacing: 6
            Text { text: "Workspace"; color: theme.textDim; font.pixelSize: 11 }
            Text { text: "·  " + root.stateText; color: theme.textSoft; font.pixelSize: 11 }
        }

        Rectangle {
            id: mode
            property string hitKey: "map:mode"
            x: parent.width - 12 - 16 - 6 - 16 - 6 - 16 - 6 - width
            y: 7
            width: modeText.width + 14
            height: 16
            radius: 8
            color: Qt.alpha(root.floatFirst ? theme.warm : theme.cool, root.hoverKey === "map:mode" ? 0.4 : 0.25)
            border.width: 1
            border.color: Qt.alpha(root.floatFirst ? theme.warm : theme.cool, 0.5)
            Text {
                id: modeText
                anchors.centerIn: parent
                text: root.floatFirst ? "Floating" : "Tiling"
                color: theme.text
                font.pixelSize: 10
            }
        }

        // The cogwheel opens the common settings over the card. Click it again, or leave the map, to close it.
        Rectangle {
            id: cog
            property string hitKey: "map:cog"
            x: parent.width - 12 - 16 - 6 - 16 - 6 - 16
            y: 7
            width: 16; height: 16
            radius: 8
            color: root.settingsOpen ? Qt.alpha(theme.accent, 0.3) : Qt.alpha(theme.wash, root.hoverKey === "map:cog" ? 0.25 : 0.15)
            border.width: 1
            border.color: root.settingsOpen ? theme.accent : Qt.alpha(theme.wash, 0.2)
            Item {
                anchors.centerIn: parent
                width: 10; height: 10
                readonly property color ink: root.settingsOpen ? theme.accent : theme.textSoft
                rotation: root.settingsOpen ? 45 : 0
                Behavior on rotation { NumberAnimation { duration: Math.round(180 * root.theme.motionScale); easing.type: Easing.OutCubic } }
                // Four bars across the middle make eight teeth; the ring and hub sit on top.
                Repeater {
                    model: 4
                    Rectangle { required property int index; anchors.centerIn: parent; width: 10; height: 2; radius: 0.5; color: parent.ink; rotation: index * 45 }
                }
                Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: theme.surface; border.width: 1.5; border.color: parent.ink }
            }
        }

        // The pin keeps the map out; unpinned, it slides off the edge when the pointer is elsewhere.
        Rectangle {
            id: pin
            property string hitKey: "map:pin"
            x: parent.width - 12 - 16 - 6 - 16
            y: 7
            width: 16; height: 16
            radius: 8
            color: root.pinned ? Qt.alpha(theme.accent, 0.3) : Qt.alpha(theme.wash, root.hoverKey === "map:pin" ? 0.25 : 0.15)
            border.width: 1
            border.color: root.pinned ? theme.accent : Qt.alpha(theme.wash, 0.2)
            Item {
                anchors.centerIn: parent
                width: 10; height: 10
                rotation: root.pinned ? 0 : 40
                Behavior on rotation { NumberAnimation { duration: Math.round(140 * root.theme.motionScale) } }
                readonly property color ink: root.pinned ? theme.accent : theme.textSoft
                Rectangle { x: 3; y: 0; width: 4; height: 4; radius: 1; color: parent.ink }
                Rectangle { x: 1; y: 4; width: 8; height: 1.5; color: parent.ink }
                Rectangle { x: 4.25; y: 5.5; width: 1.5; height: 4.5; color: parent.ink }
            }
        }

        // Hovering the (?) opens the shortcut sheet. The hit area reaches up to the card's top edge so the
        // pointer can travel from the button into the sheet without the hover dropping.
        Item {
            id: helpArea
            x: parent.width - 12 - 16 - 6
            y: 0
            width: 28
            height: 30
            property string hitKey: "map:help"
            Rectangle {
                id: helpButton
                x: 6; y: 7
                width: 16; height: 16
                radius: 8
                color: root.helpOpen ? Qt.alpha(theme.accent, 0.3) : Qt.alpha(theme.wash, 0.15)
                border.width: 1
                border.color: root.helpOpen ? theme.accent : Qt.alpha(theme.wash, 0.2)
                Text { anchors.centerIn: parent; text: "?"; color: theme.text; font.pixelSize: 10; font.bold: true }
            }
        }

        // The scratchpad: summon or dismiss it, and mark the active window as one.
        Row {
            visible: root.scratchEnabled
            x: 12; y: 30 + root.mapH + 8
            spacing: 6
            Rectangle {
                property string hitKey: "map:scratch"
                width: scratchText.width + 18; height: 18; radius: 9
                opacity: root.scratchCount > 0 ? 1 : 0.5
                color: root.scratchShown ? Qt.alpha(theme.accentSoft, root.hoverKey === "map:scratch" ? 0.4 : 0.25) : Qt.alpha(theme.wash, root.hoverKey === "map:scratch" ? 0.25 : 0.15)
                border.width: 1
                border.color: root.scratchShown ? Qt.alpha(theme.accentSoft, 0.5) : Qt.alpha(theme.wash, 0.2)
                Text {
                    id: scratchText
                    anchors.centerIn: parent
                    text: root.scratchCount === 0 ? "Scratchpad" : "Scratchpad  ·  " + (root.scratchShown ? "hide" : "show" + (root.scratchCount > 1 ? " (" + root.scratchCount + ")" : ""))
                    color: theme.text; font.pixelSize: 10
                }
            }
            Rectangle {
                property string hitKey: "map:scratch-mark"
                width: markText.width + 18; height: 18; radius: 9
                opacity: root.scratchCanMark ? 1 : 0.5
                color: Qt.alpha(theme.wash, root.hoverKey === "map:scratch-mark" ? 0.25 : 0.15)
                border.width: 1
                border.color: Qt.alpha(theme.wash, 0.2)
                Text {
                    id: markText
                    anchors.centerIn: parent
                    text: root.scratchActive ? "Unmark" : "Mark active"
                    color: theme.text; font.pixelSize: 10
                }
            }
        }

        Item {
            id: stage
            x: 12; y: 30
            width: root.mapW
            height: root.mapH
            property string hitKey: "map:overview"

            Rectangle { anchors.fill: parent; radius: 6; color: theme.stage }

            Repeater {
                model: root.tiles
                Rectangle {
                    required property var modelData
                    property string hitKey: modelData.floating ? "map:focus:" + modelData.id : "map:frame:" + modelData.id
                    x: modelData.x * stage.width + (modelData.floating ? 0.75 : 1.5)
                    y: modelData.y * stage.height + (modelData.floating ? 0.75 : 1.5)
                    width: Math.max(1, modelData.w * stage.width - (modelData.floating ? 1.5 : 3))
                    height: Math.max(1, modelData.h * stage.height - (modelData.floating ? 1.5 : 3))
                    radius: 3
                    color: modelData.vacant ? "transparent" : modelData.tint
                    readonly property bool picked: root.bandOn ? root.picks.indexOf(modelData.id) >= 0 : root.preview.indexOf(modelData.id) >= 0
                    opacity: modelData.vacant ? 0.7 : picked ? 1 : (root.bandOn ? 0.4 : (root.hoverKey === hitKey ? 1 : (modelData.focused ? 0.95 : 0.75)))
                    border.width: modelData.urgent ? 2 : modelData.vacant ? 1 : picked ? 1.5 : (modelData.focused ? 1.5 : 0)
                    border.color: modelData.urgent ? theme.warm : modelData.vacant ? theme.textDim : theme.tileOutline
                    Behavior on x { NumberAnimation { duration: Math.round(460 * root.theme.motionScale); easing.type: Easing.OutQuint } }
                    Behavior on y { NumberAnimation { duration: Math.round(460 * root.theme.motionScale); easing.type: Easing.OutQuint } }
                    Behavior on width { NumberAnimation { duration: Math.round(460 * root.theme.motionScale); easing.type: Easing.OutQuint } }
                    Behavior on height { NumberAnimation { duration: Math.round(460 * root.theme.motionScale); easing.type: Easing.OutQuint } }
                    Behavior on opacity { NumberAnimation { duration: Math.round(120 * root.theme.motionScale) } }
                    Rectangle { visible: !modelData.vacant; width: parent.width; height: Math.min(parent.height, 3.5); radius: 1.5; color: Qt.alpha(theme.wash, 0.22) }
                }
            }

            Rectangle {
                visible: root.bandOn
                x: root.band.x; y: root.band.y
                width: root.band.width; height: root.band.height
                radius: 2
                color: Qt.alpha(theme.accent, 0.15)
                border.width: 1
                border.color: theme.accent
            }

            // The camera frame: an accent line with a dark halo, sitting just outside the tiles it frames so it
            // never merges with the focused tile's border. The card's margin around the stage leaves room for both.
            Rectangle {
                readonly property real inflate: 2
                x: root.camX * stage.width - inflate - 1
                y: root.camY * stage.height - inflate - 1
                width: Math.max(4, root.camW * stage.width + 2 * inflate + 2)
                height: Math.max(4, root.camH * stage.height + 2 * inflate + 2)
                radius: 6
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(theme.halo, 0.7)
            }
            Rectangle {
                readonly property real inflate: 2
                x: root.camX * stage.width - inflate
                y: root.camY * stage.height - inflate
                width: Math.max(2, root.camW * stage.width + 2 * inflate)
                height: Math.max(2, root.camH * stage.height + 2 * inflate)
                radius: 5
                color: Qt.alpha(theme.accent, 0.08)
                border.width: 1.5
                border.color: theme.accent
            }
        }
    }

    // The strip between the open card and the screen edge counts as the card, so the pointer can rest on the
    // spot where the tab was without the map closing under it.
    Item {
        property string hitKey: "map:card"
        visible: root.open
        x: root.width - root.edge; y: root.height - root.cardH
        width: root.edge; height: root.cardH
    }

    // What shows while the map is tucked away: a slim tab at the screen edge. Hovering it brings the map back.
    Rectangle {
        id: tab
        property string hitKey: "map:tab"
        visible: root.shown && root.slide < 0.5
        x: root.width - 20
        y: root.height - height - 8
        width: 24; height: 44
        radius: 8
        color: root.hoverKey === "map:tab" ? Qt.alpha(theme.surfaceHover, 0.9) : Qt.alpha(theme.surface, 0.7)
        border.width: root.urgentCount > 0 ? 2 : 1
        border.color: root.urgentCount > 0 ? theme.warm : Qt.alpha(theme.wash, 0.2)
        opacity: root.shown ? 1 - root.slide * 2 : 0
        Text { x: 4; anchors.verticalCenter: parent.verticalCenter; text: "‹"; color: theme.textSoft; font.pixelSize: 18 }
    }
}
