import QtQuick
import qs.Commons
import "."

// Liquid Glass button: swells softly under the pointer, presses in, and can be
// pulled out after the finger like gel before springing back (GlassButton's
// pull behaviour). In the opaque pill it falls back to a tinted flat pill.
Item {
  id: root
  property string glyph: ""
  property string label: ""
  property string tip: ""
  property color ink: Theme.fg
  property color accent: Theme.accent
  property bool active: false
  property bool pull: true
  property int box: 28
  property int glyphSize: 14
  signal hit()

  readonly property bool showLabel: label !== ""
  readonly property bool animate: Style.duration(1) > 0
  property real pulledX: 0
  property real pulledY: 0
  property bool wasDragged: false
  property real pressX: 0
  property real pressY: 0

  implicitWidth: showLabel ? Math.max(box, content.implicitWidth + 22) : box
  implicitHeight: box
  width: implicitWidth
  height: implicitHeight

  Item {
    id: body
    anchors.fill: parent
    x: root.pulledX
    y: root.pulledY
    scale: buttonMouse.pressed ? 0.94 : (buttonMouse.containsMouse ? 1.045 : 1.0)
    transform: Scale {
      origin.x: body.width / 2
      origin.y: body.height / 2
      xScale: 1 + Math.min(0.20, Math.abs(root.pulledX) / Math.max(40, root.width) * 0.35)
      yScale: 1 + Math.min(0.34, Math.abs(root.pulledY) / Math.max(20, root.height) * 0.55)
    }
    Behavior on x { enabled: root.animate && !buttonMouse.pressed; SpringAnimation { spring: 7.0; damping: 0.42; epsilon: 0.2 } }
    Behavior on y { enabled: root.animate && !buttonMouse.pressed; SpringAnimation { spring: 6.2; damping: 0.40; epsilon: 0.2 } }
    Behavior on scale { enabled: root.animate; SpringAnimation { spring: 7.4; damping: 0.46; epsilon: 0.002 } }

    GlassSurface {
      anchors.fill: parent
      radius: height / 2
      tint: root.active ? root.accent : Qt.rgba(0.90, 0.93, 1.0, 1)
      tintAlpha: root.active ? 0.34 : (buttonMouse.pressed ? 0.17 : buttonMouse.containsMouse ? 0.115 : 0.068)
      sheen: buttonMouse.containsMouse ? 1.08 : 0.76
      rim: buttonMouse.containsMouse ? 1.12 : 0.82
      hover: buttonMouse.containsMouse ? 1 : 0
      depth: 0.88
      chroma: root.active ? 0.24 : 0
    }
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: "transparent"
      border.width: 1
      border.color: root.active
        ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.62)
        : Qt.rgba(1, 1, 1, buttonMouse.containsMouse ? 0.22 : 0.10)
    }
    Row {
      id: content
      anchors.centerIn: parent
      spacing: 5
      readonly property real contentWidth: implicitWidth
      G {
        visible: root.glyph !== ""
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        color: root.ink
        font.pixelSize: root.glyphSize
      }
      T {
        visible: root.showLabel
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: root.ink
        font.pixelSize: 10
        font.bold: true
      }
    }
  }

  MouseArea {
    id: buttonMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton
    onEntered: { if (root.tip !== "" && App.root) App.root.showTip(root.tip, root) }
    onExited: { if (App.root) App.root.hideTip(root) }
    onPressed: function(mouse) {
      root.wasDragged = false
      root.pressX = mouse.x
      root.pressY = mouse.y
      root.pulledX = 0
      root.pulledY = 0
    }
    onPositionChanged: function(mouse) {
      if (!root.pull || !pressed) return
      var dx = mouse.x - root.pressX
      var dy = mouse.y - root.pressY
      if (Math.abs(dx) > 3 || Math.abs(dy) > 3) root.wasDragged = true
      if (root.wasDragged) {
        root.pulledX = Math.max(-22, Math.min(22, dx * 0.7))
        root.pulledY = Math.max(-16, Math.min(16, dy * 0.7))
      }
    }
    onReleased: {
      root.pulledX = 0
      root.pulledY = 0
    }
    onCanceled: {
      root.pulledX = 0
      root.pulledY = 0
      root.wasDragged = false
    }
    onClicked: {
      if (root.wasDragged) {
        root.wasDragged = false
        return
      }
      root.hit()
    }
  }
}
