import QtQuick
import QtQuick.Effects
import qs.Commons
import "."

// Liquid Glass tab bar (GlassTabBar): a dark rail matching the island pill
// with icon + label tabs. The selection slab is a straight dark-glass pill
// that springs between tabs when one is clicked; tabs themselves stay crisp
// and readable above the slab.
Item {
  id: root
  property var tabs: []
  property int currentIndex: 0
  signal selected(int index)

  readonly property bool animate: Style.duration(1) > 0
  readonly property bool polished: App.glass === true
  readonly property int count: tabs ? tabs.length : 0
  readonly property real padX: 5
  readonly property real padY: 4
  readonly property real gap: 3
  readonly property real cellW: count > 0 ? (width - 2 * padX - (count - 1) * gap) / count : 0
  readonly property real cellH: Math.max(0, height - 2 * padY)
  readonly property real lensX: padX + Math.max(0, Math.min(count - 1, currentIndex)) * (cellW + gap)
  readonly property color selectedInk: Qt.rgba(0.62, 0.89, 0.94, 1.0)
  readonly property color idleInk: Qt.rgba(0.94, 0.95, 0.97, 0.94)
  readonly property var railStops: polished ? [
    Qt.rgba(0.12, 0.135, 0.16, 0.50),
    Qt.rgba(0.085, 0.095, 0.115, 0.55),
    Qt.rgba(0.055, 0.062, 0.078, 0.60)
  ] : [
    Qt.rgba(0.030, 0.033, 0.040, 0.96),
    Qt.rgba(0.018, 0.020, 0.026, 0.96),
    Qt.rgba(0.008, 0.009, 0.012, 0.96)
  ]
  readonly property var slabStops: polished ? [
    Qt.rgba(0.30, 0.325, 0.36, 0.55),
    Qt.rgba(0.22, 0.24, 0.27, 0.52),
    Qt.rgba(0.16, 0.175, 0.20, 0.50)
  ] : [
    Qt.rgba(0.115, 0.125, 0.145, 0.96),
    Qt.rgba(0.09, 0.098, 0.115, 0.96),
    Qt.rgba(0.06, 0.066, 0.078, 0.96)
  ]
  readonly property real railBorderAlpha: polished ? 0.14 : 0.09
  readonly property real slabBorderAlpha: polished ? 0.30 : 0.16
  property int hoverIndex: -1

  implicitHeight: 52
  height: implicitHeight
  width: parent ? parent.width : 0

  function tabGlyph(tab) {
    return String(tab && tab.glyph !== undefined ? tab.glyph : "")
  }
  function tabLabel(tab) {
    return String(tab && tab.label !== undefined ? tab.label : "")
  }
  function tabTip(tab) {
    return String(tab && tab.tip !== undefined ? tab.tip : tabLabel(tab))
  }
  function select(index) {
    if (index < 0 || index >= count) return
    if (index !== currentIndex) root.selected(index)
  }

  Item {
    id: barBody
    width: root.width
    height: root.height

    // Dark rail that matches the pill body: near-black on the opaque pill and
    // a darker translucent glass when Liquid Glass is on.
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      gradient: Gradient {
        GradientStop { position: 0.0; color: root.railStops[0] }
        GradientStop { position: 0.5; color: root.railStops[1] }
        GradientStop { position: 1.0; color: root.railStops[2] }
      }
    }
    GlassSurface {
      anchors.fill: parent
      radius: height / 2
      tint: root.polished ? Qt.rgba(0.42, 0.46, 0.52, 1) : Qt.rgba(0.55, 0.59, 0.66, 1)
      tintAlpha: root.polished ? 0.05 : 0.03
      sheen: root.polished ? 0.78 : 0.5
      rim: root.polished ? 0.86 : 0.62
      hover: root.hoverIndex >= 0 ? (root.polished ? 0.22 : 0.12) : 0
      depth: 0.9
      chroma: 0
    }
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: "transparent"
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, root.railBorderAlpha)
    }

    // Selection slab: a straight, neutral frosted-glass pill that only slides
    // vertically centered between tabs, with a crisp white rim and soft shadow.
    Item {
      id: lens
      x: root.lensX
      y: root.padY
      z: 0
      width: root.cellW
      height: root.cellH
      Behavior on x { enabled: root.animate; SpringAnimation { spring: 5.6; damping: 0.64; epsilon: 0.25 } }

      RectangularShadow {
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(0, 0, 0, 0.28)
        blur: 10
        offset: Qt.vector2d(0, 2)
      }
      Rectangle {
        anchors.fill: parent
        radius: height / 2
        gradient: Gradient {
          GradientStop { position: 0.0; color: root.slabStops[0] }
          GradientStop { position: 0.55; color: root.slabStops[1] }
          GradientStop { position: 1.0; color: root.slabStops[2] }
        }
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, root.slabBorderAlpha)
      }
      GlassSurface {
        anchors.fill: parent
        radius: height / 2
        tint: root.polished ? Qt.rgba(0.90, 0.92, 0.95, 1) : Qt.rgba(0.62, 0.66, 0.72, 1)
        tintAlpha: root.polished ? 0.075 : 0.05
        sheen: root.polished ? 0.98 : 0.62
        rim: root.polished ? 1.04 : 0.72
        hover: 0.1
        depth: 0.94
        chroma: 0
      }
    }

    // Tab glyphs + labels: crisp above the slab so text never bends or blurs.
    Item {
      id: tabsLayer
      x: 0
      y: 0
      width: root.width
      height: root.height
      z: 1

      Repeater {
        model: root.tabs
        delegate: Item {
          id: tabItem
          required property var modelData
          required property int index
          readonly property bool selected: root.currentIndex === index
          readonly property bool hovered: root.hoverIndex === index
          x: root.padX + index * (root.cellW + root.gap)
          y: root.padY
          width: root.cellW
          height: root.cellH

          G {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: tabItem.selected ? 4 : 6 }
            text: root.tabGlyph(tabItem.modelData)
            color: tabItem.selected ? root.selectedInk : (tabItem.hovered ? Qt.rgba(1, 1, 1, 1) : root.idleInk)
            opacity: tabItem.selected ? 1 : (tabItem.hovered ? 1 : 0.94)
            font.pixelSize: tabItem.selected ? 23 : 22
            scale: tabItem.selected ? 1.0 : (tabItem.hovered ? 1.04 : 0.98)
            Behavior on scale { enabled: root.animate; SpringAnimation { spring: 7.4; damping: 0.5; epsilon: 0.003 } }
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
            Behavior on color { ColorAnimation { duration: Style.duration(120) } }
            Behavior on font.pixelSize { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
          }
          T {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
            width: parent.width - 4
            horizontalAlignment: Text.AlignHCenter
            text: root.tabLabel(tabItem.modelData)
            elide: Text.ElideRight
            color: tabItem.selected ? root.selectedInk : (tabItem.hovered ? Qt.rgba(1, 1, 1, 1) : root.idleInk)
            opacity: tabItem.selected ? 1 : (tabItem.hovered ? 1 : 0.94)
            font.pixelSize: 11
            font.weight: tabItem.selected ? Font.Bold : Font.Medium
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
            Behavior on color { ColorAnimation { duration: Style.duration(120) } }
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton
            onEntered: {
              root.hoverIndex = tabItem.index
              if (App.root) App.root.showTip(root.tabTip(tabItem.modelData), tabItem)
            }
            onExited: {
              if (root.hoverIndex === tabItem.index) root.hoverIndex = -1
              if (App.root) App.root.hideTip(tabItem)
            }
            onClicked: root.select(tabItem.index)
          }
        }
      }
    }
  }
}
