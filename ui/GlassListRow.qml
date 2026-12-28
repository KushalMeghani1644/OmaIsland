import QtQuick
import qs.Commons
import "."

// Compact glass list row for accordion settings panels: supports a trailing
// glass toggle (with the kit Switch motion) or a chevron link.
Item {
  id: row
  property string glyph: ""
  property string label: ""
  property string detail: ""
  property string tip: ""
  property bool toggle: false
  property bool checked: false
  property bool showArrow: false
  property bool active: false
  property color ink: Theme.fg
  property color accent: Theme.accent
  property real rowHeight: 28
  signal hit()
  signal toggled()

  readonly property bool animate: Style.duration(1) > 0
  readonly property bool hovered: rowMouse.containsMouse

  implicitHeight: rowHeight
  height: rowHeight
  width: parent ? parent.width : 0

  GlassSurface {
    anchors.fill: parent
    radius: 9
    visible: row.hovered || row.active
    opacity: row.hovered || row.active ? 1 : 0
    tintAlpha: row.hovered ? 0.12 : 0.085
    sheen: row.hovered ? 0.98 : 0.78
    rim: row.hovered ? 1.04 : 0.84
    hover: row.hovered ? 1 : 0
    depth: 0.84
    Behavior on opacity { NumberAnimation { duration: Style.duration(100) } }
  }
  Rectangle {
    anchors.fill: parent
    radius: 9
    color: "transparent"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, row.active ? 0.18 : 0.055)
  }
  G {
    x: 6
    width: 18
    anchors.verticalCenter: parent.verticalCenter
    text: row.glyph
    color: row.active ? row.accent : (row.toggle && row.checked ? row.ink : Theme.dim)
    font.pixelSize: 14
  }
  T {
    id: labelText
    x: 26
    anchors.verticalCenter: parent.verticalCenter
    width: Math.max(0, row.width - 26 - (row.toggle ? 54 : row.showArrow ? 24 : 8))
    text: row.label
    elide: Text.ElideRight
    color: row.ink
    font.pixelSize: 10
    font.bold: row.toggle && row.checked
  }
  T {
    visible: row.detail !== "" && !row.toggle && !row.showArrow
    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
    text: row.detail
    color: Theme.dim
    font.pixelSize: 9
  }
  TogglePill {
    id: togglePill
    visible: row.toggle
    z: 2
    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
    checked: row.checked
    accentColor: row.accent
    ink: row.ink
    onToggled: row.toggled()
  }
  G {
    visible: row.showArrow
    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
    text: "󰅂"
    color: row.hovered ? row.ink : Theme.dim
    font.pixelSize: 10
  }
  MouseArea {
    id: rowMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onEntered: { if (row.tip !== "" && App.root) App.root.showTip(row.tip, row) }
    onExited: { if (App.root) App.root.hideTip(row) }
    onClicked: {
      if (row.toggle && !row.showArrow) {
        if (row.hovered && row.tip !== "") { /* keep tip visible */ }
        togglePill.activate()
      } else {
        row.hit()
      }
    }
  }
}
