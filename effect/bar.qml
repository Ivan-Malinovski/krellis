import QtQuick

// The bottom bar: navigation on the left, the dock of hidden windows in the middle, the map toggle
// on the right. Input is routed by the effect: it calls hit() for the item under the pointer and
// sets hoverKey, so the QML never has to receive real events.
Item {
    required property QtObject theme
    id: root
    property var framings: []        // [{id, name, current}]
    property var icons: []
    property int viewPage: 0
    property int dockPage: 0
    readonly property bool compact: width < 960
    readonly property int viewCount: Math.max(1, Math.floor((width * (labels.length ? 0.53 : 0.9) - (compact ? 202 : 325)) / 135))
    readonly property int dockCount: Math.max(1, Math.floor((width - left.width - 180) / 132))
    readonly property int viewStart: Math.min(viewPage, Math.max(0, Math.ceil(framings.length / viewCount) - 1)) * viewCount
    readonly property int dockStart: Math.min(dockPage, Math.max(0, Math.ceil(labels.length / dockCount) - 1)) * dockCount
    function page(key) {
        if (key === "views") viewPage = (viewStart / viewCount + 1) % Math.ceil(framings.length / viewCount)
        else dockPage = (dockStart / dockCount + 1) % Math.ceil(labels.length / dockCount)
    }
    property var labels: []          // dock chips (hidden windows)
    property bool overviewCurrent: false
    property bool canBack: false
    property bool canForward: false
    property bool mapOn: false
    property string countText: ""
    property string hint: ""         // a modal hint (resize mode) shown in place of the count
    property string hoverKey: ""
    property string pressKey: ""
    property bool naming: false
    property bool nameError: false
    property alias framingName: nameInput.text
    function beginName(name) { nameInput.text = name; nameInput.forceActiveFocus(); nameInput.selectAll() }


    readonly property color ink: theme.text
    readonly property color dim: theme.textDim
    readonly property color well: theme.well
    readonly property var curve: [0.2, 0.75, 0.2, 1, 1, 1]

    // The key of the deepest item under (px, py) that declares a hitKey.
    function hit(px, py, item) {
        item = item || root
        var kids = item.children
        for (var i = kids.length - 1; i >= 0; --i) {
            var c = kids[i]
            if (!c.visible || c.enabled === false || c.width <= 0 || c.height <= 0) continue
            var p = item.mapToItem(c, px, py)
            if (p.x < 0 || p.y < 0 || p.x > c.width || p.y > c.height) continue
            var r = hit(p.x, p.y, c)
            if (r) return r
            if (c.hitKey) return c.hitKey
        }
        return ""
    }
    function chipRect(i) {
        chips.forceLayout()
        var it = i >= dockStart && i < dockStart + dockCount ? chipRepeater.itemAt(i - dockStart) : moreDock
        if (!it) return Qt.rect(0, 0, 0, 0)
        var p = it.mapToItem(root, 0, 0)
        return Qt.rect(p.x, p.y, it.width, it.height)
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(theme.surface, 0.9)
        Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Qt.alpha(theme.wash, 0.15) }
    }

    component Pill: Rectangle {
        id: pill
        property string hitKey: ""
        property alias label: text.text
        property bool current: false
        property bool enabledLook: true
        property int pad: 12
        height: 30
        width: text.implicitWidth + pad * 2
        radius: 9
        scale: root.pressKey === hitKey && hitKey !== "" ? 0.94 : 1
        opacity: enabledLook ? 1 : 0.4
        color: current ? theme.accentStrong : (root.hoverKey === hitKey && hitKey !== "" && enabledLook ? theme.wellHover : root.well)
        Behavior on color { ColorAnimation { duration: Math.round(120 * root.theme.motionScale) } }
        Behavior on scale { NumberAnimation { duration: Math.round(90 * root.theme.motionScale); easing.type: Easing.OutCubic } }
        Text {
            id: text
            anchors.centerIn: parent
            width: parent.width - pill.pad * 2
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: root.ink
            font.pixelSize: 13
        }
    }

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Pill { hitKey: "overview"; visible: !root.naming; label: root.compact ? "▦" : "▦  Overview"; current: root.overviewCurrent }
        Row {
            visible: !root.naming
            spacing: 6
            Repeater {
                model: root.framings.slice(root.viewStart, root.viewStart + root.viewCount)
                Item {
                    required property var modelData
                    property string hitKey: ""
                    height: 30
                    width: go.width + rm.width + 2
                    opacity: 0
                    scale: 0.8
                    Component.onCompleted: { opacity = 1; scale = 1 }
                    Behavior on opacity { NumberAnimation { duration: Math.round(260 * root.theme.motionScale); easing.type: Easing.BezierSpline; easing.bezierCurve: root.curve } }
                    Behavior on scale { NumberAnimation { duration: Math.round(260 * root.theme.motionScale); easing.type: Easing.BezierSpline; easing.bezierCurve: root.curve } }
                    Row {
                        spacing: 2
                        Pill {
                            id: go
                            hitKey: "framing:" + modelData.id
                            label: (modelData.partial ? "◐  " : "◲  ") + modelData.name
                            width: root.width < 700 ? 62 : 98
                            pad: 6
                            current: modelData.current
                            border.width: modelData.color ? 2 : 0
                            border.color: [theme.cardBorder, theme.accent, theme.warm, theme.cool, theme.accentSoft, theme.error, theme.text, theme.textDim][modelData.color]
                        }
                        Pill { id: rm; hitKey: "rm:" + modelData.id; label: "×"; pad: 8 }
                    }
                }
            }
        }
        Pill { visible: !root.naming && root.framings.length > root.viewCount; hitKey: "page:views"; label: "…"; pad: 7 }
        Pill { hitKey: "save"; label: root.naming ? "Save" : "+"; pad: 10 }
        Item {
            width: root.naming ? 220 : 0
            height: 30
            clip: true
            opacity: root.naming ? 1 : 0
            Behavior on width { NumberAnimation { duration: Math.round(460 * root.theme.motionScale); easing.type: Easing.OutQuint } }
            Behavior on opacity { NumberAnimation { duration: Math.round(220 * root.theme.motionScale); easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] } }
            Rectangle {
                width: 220; height: 30; radius: 9
                color: theme.card
                border.color: root.nameError ? theme.error : theme.accentSoft
                TextInput {
                    id: nameInput
                    property string hitKey: "name-edit"
                    anchors.fill: parent; anchors.margins: 7
                    enabled: root.naming
                    color: root.ink; selectionColor: theme.accentStrong; selectedTextColor: theme.text
                    font.pixelSize: 13
                    maximumLength: 80
                    selectByMouse: true; clip: true
                    Text { text: root.nameError ? "Enter a name" : "Name this view"; color: root.dim; visible: nameInput.text.length === 0 }
                }
            }
        }
        Pill { visible: root.naming; hitKey: "name-cancel"; label: "×"; pad: 8 }
        Pill { visible: !root.naming; hitKey: "back"; label: "‹"; pad: 10; enabledLook: root.canBack }
        Pill { visible: !root.naming; hitKey: "forward"; label: "›"; pad: 10; enabledLook: root.canForward }
        Text {
            anchors.verticalCenter: undefined
            height: 30
            verticalAlignment: Text.AlignVCenter
            visible: !root.naming && (!root.compact || root.hint !== "")
            width: 108; elide: Text.ElideRight
            text: root.hint !== "" ? root.hint : root.countText
            color: root.hint !== "" ? theme.accentSoft : root.dim
            font.pixelSize: 12
        }
    }

    Row {
        id: chips
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(left.width + 24, Math.min((root.width - width) / 2, root.width - width - 108))
        Behavior on x { NumberAnimation { duration: Math.round(180 * root.theme.motionScale); easing.type: Easing.OutCubic } }
        spacing: 8
        Repeater {
            id: chipRepeater
            model: root.labels.slice(root.dockStart, root.dockStart + root.dockCount)
            Rectangle {
                required property string modelData
                property string hitKey: "dock:" + (root.dockStart + index)
                required property int index
                height: 30
                width: Math.min(124, Math.max(34, root.width - left.width - 180))
                radius: 9
                color: root.hoverKey === hitKey ? theme.wellHover : root.well
                opacity: 0
                scale: 0.6
                Component.onCompleted: { opacity = 1; scale = 1 }
                Behavior on color { ColorAnimation { duration: Math.round(120 * root.theme.motionScale) } }
                Behavior on opacity { NumberAnimation { duration: Math.round(380 * root.theme.motionScale); easing.type: Easing.BezierSpline; easing.bezierCurve: root.curve } }
                Behavior on scale { NumberAnimation { duration: Math.round(380 * root.theme.motionScale); easing.type: Easing.BezierSpline; easing.bezierCurve: root.curve } }
                Image {
                    x: 7; y: 5; width: 20; height: 20
                    source: root.icons[root.dockStart + index] || ""
                }
                Text {
                    id: chipText
                    x: 31; width: Math.max(0, parent.width - 38)
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: root.ink
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
            }
        }
        Pill { id: moreDock; visible: root.labels.length > root.dockCount; hitKey: "page:dock"; label: "…"; pad: 7 }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Pill { hitKey: "map"; label: root.compact ? "◫" : "◫  Map"; current: root.mapOn }
    }
}
