import QtQuick
import qs.Commons
import "."
Rectangle { id: menuRow; required property var rowData; property string glyph: ""; property string name: ""; property string detail: ""; property bool connected: false; property bool menuActive: false
  signal activated; signal menu(real anchorX, real anchorY)
  width: parent?parent.width:0; height: 25
  readonly property bool animate: Style.duration(1) > 0
  radius: 7; color: App.glass ? "transparent" : (rowMouse.containsMouse ? Theme.chip : menuRow.connected ? Qt.rgba(Theme.fg.r,Theme.fg.g,Theme.fg.b,.06) : "transparent")
  scale: rowMouse.pressed ? 0.985 : 1.0
  Behavior on scale { enabled: menuRow.animate; SpringAnimation { spring: 8.0; damping: 0.56; epsilon: 0.002 } }
  GlassSurface { visible: App.glass; anchors.fill: parent; radius: 7; tint: menuRow.connected ? Qt.rgba(0.86,0.92,1.0,1) : Qt.rgba(0.90,0.93,1.0,1); opacity: rowMouse.containsMouse || menuRow.menuActive ? 1 : menuRow.connected ? 0.78 : 0; tintAlpha: rowMouse.containsMouse || menuRow.menuActive ? 0.12 : 0.06; sheen: rowMouse.containsMouse || menuRow.menuActive ? 0.96 : 0.66; rim: rowMouse.containsMouse || menuRow.menuActive ? 1.02 : 0.72; hover: rowMouse.containsMouse || menuRow.menuActive ? 1 : 0; depth: 0.85; Behavior on opacity { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } } }
  Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border.width: menuRow.connected ? 1 : 0; border.color: Qt.rgba(Theme.fg.r,Theme.fg.g,Theme.fg.b,.12) }
  G { x: 6; width: 18; anchors.verticalCenter: parent.verticalCenter; text: menuRow.glyph
    color: menuRow.connected?Theme.fg:Theme.dim }
  T { x: 30; width: menuRow.width-128; anchors.verticalCenter: parent.verticalCenter; text: menuRow.name; elide: Text.ElideRight; color: menuRow.connected?Theme.fg:Theme.dim; font.pixelSize: 11 }
  T { anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter }
    text: menuRow.detail; font.pixelSize: 9 }
  MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton|Qt.RightButton
    onClicked: function(mouse){
      if(mouse.button===Qt.RightButton) menuRow.menu(mouse.x, mouse.y)
      else menuRow.activated()
    } }
  IconBtn { id: dotsBtn; box: 20; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
    glyph: "⋯"; ink: menuRow.menuActive ? Theme.fg : Theme.dim
    onHit: menuRow.menu(dotsBtn.x + dotsBtn.width / 2, dotsBtn.y + dotsBtn.height / 2) } }
