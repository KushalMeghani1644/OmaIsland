import QtQuick
import qs.Commons
import "."
Rectangle { id: btn; property string glyph: ""; property string tip: ""; property color ink: Theme.fg; property int box: 24; signal hit; width: box; height: box; radius: box/2
  readonly property bool animate: Style.duration(1) > 0
  color: App.glass ? "transparent" : (area.containsMouse||area.pressed ? Theme.chip : "transparent")
  scale: area.pressed ? 0.89 : (area.containsMouse ? 1.06 : 1.0)
  Behavior on scale { enabled: btn.animate; SpringAnimation { spring: 7.4; damping: 0.46; epsilon: 0.002 } }
  GlassSurface { visible: App.glass
    anchors.fill: parent; radius: btn.radius
    tint: Qt.rgba(0.90, 0.93, 1.0, 1)
    tintAlpha: area.pressed ? 0.16 : area.containsMouse ? 0.10 : 0.055
    sheen: area.containsMouse ? 1.0 : 0.70
    rim: area.containsMouse ? 1.05 : 0.74
    hover: area.containsMouse ? 1 : 0; depth: 0.8
  }
  G { anchors.centerIn: parent; text: btn.glyph; color: btn.ink; font.pixelSize: Math.round(btn.box*.55) }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: { if(btn.tip&&App.root)App.root.showTip(btn.tip,btn) }
    onExited: { if(btn.tip&&App.root)App.root.hideTip(btn) }
    onClicked: btn.hit() } }
