import QtQuick
import "."

// A small liquid-glass surface used for buttons, chips, fields and cards
// inside the pill. The pill itself desktops the backdrop; this adds the
// translucent body, top gloss, Fresnel rim and soft lower-edge thickness that
// make the controls read as little pieces of the same glass. In the default
// opaque black pill (or while showing the black launcher/terminal) it falls
// back to a flat tinted fill, unless a control opts into `preview` for a
// grab-to-preview touch of glass before Liquid Glass is enabled.
Item {
  id: root
  property real radius: height / 2
  property color tint: Qt.rgba(0.70, 0.77, 0.88, 1)
  property real tintAlpha: 0.065
  property real sheen: 0.72
  property real rim: 0.76
  property real hover: 0
  property real depth: 0.85
  property real chroma: 0
  property bool preview: false
  readonly property bool polished: App.glass === true || root.preview

  ShaderEffect {
    anchors.fill: parent
    visible: root.polished
    property real uW: width
    property real uH: height
    property real uRadius: root.radius
    property real uTintR: root.tint.r
    property real uTintG: root.tint.g
    property real uTintB: root.tint.b
    property real uTintA: root.tintAlpha
    property real uSheen: root.sheen
    property real uRim: root.rim
    property real uHover: root.hover
    property real uDepth: root.depth
    property real uChroma: root.chroma
    fragmentShader: Qt.resolvedUrl("../shaders/glass_surface.frag.qsb")
  }
  Rectangle {
    anchors.fill: parent
    visible: !root.polished
    radius: root.radius
    color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, Math.min(1, root.tintAlpha + root.hover * 0.035))
  }
}
