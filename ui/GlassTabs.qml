import QtQuick
import qs.Commons
import "."

// Liquid Glass segmented tabs (GlassTabs): a glass rail with a travelling
// lens that springs between options and carries a bright blue rim accent.
Item {
  id: root
  property var tabs: []
  property int currentIndex: 0
  property int trackHeight: 30
  property color accent: Theme.accent
  signal selected(int index)

  readonly property bool animate: Style.duration(1) > 0
  readonly property int count: tabs ? tabs.length : 0
  readonly property real padding: 3
  readonly property real gap: 2
  readonly property real tabWidth: count > 0 ? (width - 2 * padding - (count - 1) * gap) / count : 0
  property bool hovered: dragArea.containsMouse

  implicitHeight: trackHeight
  height: trackHeight
  width: parent ? parent.width : implicitWidth

  function tabLabel(tab) {
    return typeof tab === "string" ? tab : String(tab && tab.label !== undefined ? tab.label : "")
  }
  function tabGlyph(tab) {
    return tab && typeof tab === "object" ? String(tab.glyph || "") : ""
  }
  function select(index) {
    if (index < 0 || index >= count) return
    if (index !== currentIndex) root.selected(index)
  }

  GlassSurface {
    anchors.fill: parent
    radius: height / 2
    tintAlpha: 0.07
    sheen: 0.72
    rim: 0.80
    hover: root.hovered ? 0.45 : 0
    depth: 0.86
  }
  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)
  }

  // Travelling selection lens.
  Item {
    id: lens
    x: root.padding + root.currentIndex * (root.tabWidth + root.gap)
    y: root.padding
    width: root.tabWidth
    height: root.height - 2 * root.padding
    scale: root.hovered ? 1.02 : 1.0
    Behavior on x { enabled: root.animate; SpringAnimation { spring: 5.6; damping: 0.62; epsilon: 0.25 } }
    Behavior on width { enabled: root.animate; SpringAnimation { spring: 6.4; damping: 0.64; epsilon: 0.25 } }
    Behavior on scale { enabled: root.animate; SpringAnimation { spring: 7.0; damping: 0.54; epsilon: 0.002 } }
    GlassSurface {
      anchors.fill: parent
      radius: height / 2
      tintAlpha: 0.14
      sheen: 1.06
      rim: 1.18
      hover: 1
      depth: 0.94
      chroma: 0.20
    }
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: "transparent"
      border.width: 1
      border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.72)
    }
  }

  Repeater {
    model: root.tabs
    delegate: Item {
      id: tabItem
      required property var modelData
      required property int index
      readonly property bool selected: root.currentIndex === index
      x: root.padding + index * (root.tabWidth + root.gap)
      y: root.padding
      width: root.tabWidth
      height: root.height - 2 * root.padding
      scale: selected ? 1.0 : (tabMouse.containsMouse ? 1.025 : 0.99)
      Behavior on scale { enabled: root.animate; SpringAnimation { spring: 7.2; damping: 0.52; epsilon: 0.002 } }
      G {
        visible: root.tabGlyph(tabItem.modelData) !== ""
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -5 }
        text: root.tabGlyph(tabItem.modelData)
        color: tabItem.selected ? Theme.fg : Theme.dim
        font.pixelSize: 12
      }
      DialNumber {
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: visible ? 0 : 0 }
        visible: root.tabGlyph(tabItem.modelData) === ""
        width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        text: root.tabLabel(tabItem.modelData)
        color: tabItem.selected ? Theme.fg : (tabMouse.containsMouse ? Theme.fg : Theme.dim)
        font: Qt.font({ family: Style.font.family, pixelSize: 10, bold: tabItem.selected })
      }
      DialNumber {
        visible: root.tabGlyph(tabItem.modelData) !== ""
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
        width: parent.width - 6
        horizontalAlignment: Text.AlignHCenter
        text: root.tabLabel(tabItem.modelData)
        color: tabItem.selected ? Theme.fg : Theme.dim
        font: Qt.font({ family: Style.font.family, pixelSize: 7, bold: tabItem.selected })
      }
      MouseArea {
        id: tabMouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.select(tabItem.index)
      }
    }
  }

  MouseArea {
    id: dragArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    z: -1
    onWheel: function(wheel) {
      if (wheel.angleDelta.y === 0) return
      root.select(Math.max(0, Math.min(root.count - 1, root.currentIndex + (wheel.angleDelta.y > 0 ? -1 : 1))))
    }
  }
}
