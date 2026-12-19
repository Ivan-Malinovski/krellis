import QtQuick

// The tab strip of every tabbed tile, along the top of the tile. The effect places the strips (the scene covers the
// work area) and does all the pointer handling through tabAt(); this only paints.
Item {
    required property QtObject theme
    id: root
    property string hovered: ""
    property string pressed: ""
    property var strips: []   // [{x, y, w, h, tabs: [{title, selected}], width (of one tab)}]
    Repeater {
        model: root.strips.length
        Item {
            id: strip
            required property int index
            readonly property var modelData: root.strips[index] || ({x:0,y:0,w:0,h:0,width:0,tabs:[]})
            x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(root.theme.surface, 0.96)
                border.color: root.theme.cardBorder
                border.width: 1
            }
            Repeater {
                model: strip.modelData.tabs.length
                Rectangle {
                    id: tab
                    readonly property var modelData: strip.modelData.tabs[index] || ({view:"",title:"",selected:false})
                    required property int index
                    x: index * strip.modelData.width
                    width: strip.modelData.width; height: strip.height
                    readonly property bool down: modelData.view !== "" && modelData.view === root.pressed
                    scale: down ? 0.95 : 1
                    y: down && root.hovered !== modelData.view ? -3 : 0
                    color: down ? root.theme.well : root.hovered === modelData.view ? root.theme.wellHover : modelData.selected ? root.theme.accentStrong : "transparent"
                    Behavior on color { ColorAnimation { duration: Math.round(90 * root.theme.motionScale) } }
                    Behavior on scale { NumberAnimation { duration: Math.round(65 * root.theme.motionScale) } }
                    Behavior on y { NumberAnimation { duration: Math.round(100 * root.theme.motionScale) } }
                    border.color: modelData.selected ? root.theme.accent : root.theme.cardBorder
                    border.width: 1
                    Text {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        verticalAlignment: Text.AlignVCenter
                        text: tab.modelData.title
                        color: tab.modelData.selected ? root.theme.text : root.theme.textDim
                        font.pixelSize: Math.max(8, Math.min(12, strip.height - 10))
                        elide: Text.ElideRight
                    }
                }
            }
            Rectangle {
                readonly property int active: strip.modelData.tabs.findIndex(t => t.selected)
                visible: active >= 0
                x: Math.max(0, active) * strip.modelData.width
                width: strip.modelData.width; height: 3; radius: 1.5
                anchors.bottom: parent.bottom
                color: root.theme.accent
                Behavior on x { NumberAnimation { duration: Math.round(165 * root.theme.motionScale); easing.type: Easing.OutCubic } }
            }
        }
    }
}
