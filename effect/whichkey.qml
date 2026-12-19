import QtQuick

// The which-key cheat sheet: a centred card with the keyboard shortcuts in columns. The effect fades it with
// hintOpacity from its frame clock; the effect routes clicks through hit(). `groups` is [{name, rows: [{label, keys}]}].
Item {
    required property QtObject theme
    id: root
    function hit(x, y, item) {
        item = item || root
        for (let child of item.children) {
            if (!child.visible || !child.contains(child.mapFromItem(root, x, y))) continue
            if (child.actionId) return child.actionId
            let key = hit(x, y, child)
            if (key) return key
        }
        return ""
    }
    property var groups: []
    property real hintOpacity: 0

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.max(100, parent.width - 48)
        height: columns.implicitHeight + 78
        scale: Math.min(1, (root.height - 16) / height)
        radius: 14
        opacity: hintOpacity
        color: Qt.alpha(theme.surface, 0.96)
        border.width: 1
        border.color: Qt.alpha(theme.wash, 0.2)

        Text {
            readonly property string actionId: "search"
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 8 }
            text: "Search commands and shortcuts   ›"
            color: theme.accent
            font.pixelSize: 15
            padding: 6
        }
        Row {
            id: columns
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 16
            spacing: 20
            Repeater {
                model: groups
                delegate: Column {
                    required property var modelData
                    id: column
                    width: (card.width - 40 - (groups.length - 1) * columns.spacing) / groups.length
                    spacing: 5
                    Text {
                        text: modelData.name
                        color: theme.accent
                        font.pixelSize: 12
                        font.bold: true
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1
                        bottomPadding: 4
                    }
                    Repeater {
                        model: modelData.rows
                        delegate: Row {
                            required property var modelData
                            readonly property string actionId: modelData.action
                            spacing: 8
                            Text {
                                width: column.width * 0.49
                                text: modelData.label
                                color: theme.text
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                            Text {
                                width: column.width * 0.51 - 8
                                wrapMode: Text.Wrap
                                text: modelData.keys
                                color: theme.textDim
                                font.pixelSize: 13
                            }
                        }
                    }
                }
            }
        }
    }
}
