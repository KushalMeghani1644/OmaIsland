import QtQuick
import "."

// Shared translucent glass card used behind grouped controls and stats.
// Mirrors the kit's GlassCard surface: a soft body tint with a delicate
// internal catch-light and 1px rim, driven by the micro-glass shader.
Item {
  id: root
  property real radius: 18
  property color tint: Qt.rgba(0.70, 0.77, 0.88, 1)
  property real tintAlpha: 0.055
  property real sheen: 0.72
  property real rim: 0.78
  property real hover: 0
  property real depth: 0.9
  property real chroma: 0
  default property alias content: contentArea.data

  GlassSurface {
    anchors.fill: parent
    radius: root.radius
    tint: root.tint
    tintAlpha: root.tintAlpha
    sheen: root.sheen
    rim: root.rim
    hover: root.hover
    depth: root.depth
    chroma: root.chroma
  }
  Rectangle {
    anchors.fill: parent
    radius: root.radius
    color: "transparent"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, App.glass ? 0.07 : 0.06)
  }
  Item {
    id: contentArea
    anchors.fill: parent
  }
}
