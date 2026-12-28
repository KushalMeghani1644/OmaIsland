import QtQuick
import qs.Commons
import "."
Rectangle { id: chipItem; property string glyph: ""; property string tip: ""; property color ink: Theme.fg; property bool active: false; property color activeFill: Theme.chip; property int box: 24
  property int glyphSize: Math.round(box*.55); signal hit; width: box; height: box; radius: box/2
  readonly property bool animate: Style.duration(1) > 0
  color: App.glass ? "transparent" : (active ? activeFill : area.containsMouse ? Theme.chip : "transparent")
  scale: area.pressed ? 0.89 : (area.containsMouse ? 1.06 : 1.0)
  Behavior on scale { enabled: chipItem.animate; SpringAnimation { spring: 7.4; damping: 0.46; epsilon: 0.002 } }
  GlassSurface { visible: App.glass
    anchors.fill: parent; radius: chipItem.radius
    tint: chipItem.active ? Qt.rgba(chipItem.activeFill.r, chipItem.activeFill.g, chipItem.activeFill.b, 1) : Qt.rgba(0.90, 0.93, 1.0, 1)
    tintAlpha: chipItem.active ? Math.max(0.24, chipItem.activeFill.a) : (area.pressed ? 0.16 : area.containsMouse ? 0.105 : 0.06)
    sheen: chipItem.active ? 1.05 : area.containsMouse ? 1.0 : 0.72
    rim: chipItem.active ? 1.12 : area.containsMouse ? 1.08 : 0.78
    hover: area.containsMouse ? 1 : 0; depth: 0.85
    chroma: chipItem.active ? 0.20 : 0
  }
  G { anchors.centerIn: parent; text: chipItem.glyph; color: chipItem.ink; font.pixelSize: chipItem.glyphSize }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: { if(chipItem.tip&&App.root)App.root.showTip(chipItem.tip,chipItem) }
    onExited: { if(chipItem.tip&&App.root)App.root.hideTip(chipItem) }
    onClicked: chipItem.hit() } }
