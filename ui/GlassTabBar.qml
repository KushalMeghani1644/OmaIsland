import QtQuick
import QtQuick.Effects
import qs.Commons
import "."

// Liquid Glass tab bar (GlassTabBar): a frosted dark-gray rail with icon +
// label tabs. The selection slab is a straight frosted-glass pill that springs
// between tabs when one is clicked; tabs themselves stay crisp and readable
// above the slab.
Item {
  id: root
  property var tabs: []
  property int currentIndex: 0
  signal selected(int index)

  readonly property bool animate: Style.duration(1) > 0
  readonly property int count: tabs ? tabs.length : 0
  readonly property real padX: 5
  readonly property real padY: 4
  readonly property real gap: 3
  readonly property real cellW: count > 0 ? (width - 2 * padX - (count - 1) * gap) / count : 0
  readonly property real cellH: Math.max(0, height - 2 * padY)
  readonly property real lensX: padX + Math.max(0, Math.min(count - 1, currentIndex)) * (cellW + gap)
  readonly property color selectedInk: Qt.rgba(0.62, 0.89, 0.94, 1.0)
  readonly property color idleInk: Qt.rgba(0.94, 0.95, 0.97, 0.94)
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

    // Frosted dark-gray rail with a quiet specular rim. Kept fairly opaque so
    // bright text and video behind the pill never bleeds through the tabs.
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(0.285, 0.30, 0.325, 0.94) }
        GradientStop { position: 0.5; color: Qt.rgba(0.24, 0.255, 0.28, 0.94) }
        GradientStop { position: 1.0; color: Qt.rgba(0.22, 0.235, 0.26, 0.92) }
      }
    }
    GlassSurface {
      anchors.fill: parent
      radius: height / 2
      tint: Qt.rgba(0.60, 0.64, 0.70, 1)
      tintAlpha: 0.06
      sheen: 0.78
      rim: 0.86
      hover: root.hoverIndex >= 0 ? 0.22 : 0
      depth: 0.9
      chroma: 0
    }
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: "transparent"
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.14)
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
          GradientStop { position: 0.0; color: Qt.rgba(0.54, 0.565, 0.595, 0.95) }
          GradientStop { position: 0.55; color: Qt.rgba(0.48, 0.505, 0.535, 0.93) }
          GradientStop { position: 1.0; color: Qt.rgba(0.38, 0.40, 0.43, 0.91) }
        }
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.38)
      }
      GlassSurface {
        anchors.fill: parent
        radius: height / 2
        tint: Qt.rgba(0.90, 0.92, 0.95, 1)
        tintAlpha: 0.075
        sheen: 0.98
        rim: 1.04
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
