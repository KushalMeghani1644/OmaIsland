import QtQuick

// Modern Apple-style Liquid Glass surface for the island pill.
//
// Pass 1 (foreground: false, under content): samples the live offscreen
// GlassBackdrop texture with curved-lens bezel refraction, real wavelength
// chromatic dispersion, crisp liquid edges, subtle adaptive center frost, and
// interactive press glow.
//
// Pass 2 (foreground: true, over content): razor-thin cursor-reactive specular
// rim, opposite echo bounce, delicate dark outer micro-hairline, and edge
// press sheen.
Item {
  id: root
  property real radius: 0
  property color tint: Qt.rgba(0.055, 0.062, 0.078, 1)
  property real tintAlpha: 0.24
  property bool foreground: false
  property real sheen: 1
  property real chroma: 0.55
  property var backdrop: null
  property rect backdropRect: Qt.rect(0, 0, 1, 1)
  property bool hasBackdrop: false
  property real pointerX: 0.5
  property real pointerY: 0.0
  property real pointerActive: 0
  property real glowX: 0.5
  property real glowY: 0.5
  property real glowAmount: 0
  property real flex: 0
  property real expandedAmount: 0

  ShaderEffect {
    anchors.fill: parent
    property var uBackdrop: root.backdrop
    property real uW: width
    property real uH: height
    property real uRadius: root.radius
    property real uTintR: root.tint.r
    property real uTintG: root.tint.g
    property real uTintB: root.tint.b
    property real uTintA: root.tintAlpha
    property real uForeground: root.foreground ? 1 : 0
    property real uSheen: root.sheen
    property real uChroma: root.chroma
    property real uRectX: root.backdropRect.x
    property real uRectY: root.backdropRect.y
    property real uRectW: Math.max(0.0001, root.backdropRect.width)
    property real uRectH: Math.max(0.0001, root.backdropRect.height)
    property real uHasBackdrop: root.hasBackdrop && root.backdrop !== null ? 1 : 0
    property real uPointerX: root.pointerX
    property real uPointerY: root.pointerY
    property real uPointerActive: root.pointerActive
    property real uGlowX: root.glowX
    property real uGlowY: root.glowY
    property real uGlowAmount: root.glowAmount
    property real uFlex: root.flex
    property real uExpanded: root.expandedAmount
    fragmentShader: Qt.resolvedUrl("shaders/liquid_glass.frag.qsb")
  }
}
