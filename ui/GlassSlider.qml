import QtQuick
import qs.Commons
import "."

// Liquid-glass range slider ported from the liquid-glass kit's RangeSlider.
// The thumb rests as a crisp capsule and, while held, springs out of phase
// (X faster than Y) into a wider refracting glass lens that follows the drag
// with gel-like velocity stretch. The filled rail carries the accent colour.
Item {
  id: slider
  property real value: 0
  property real minimum: 0
  property real maximum: 1
  property real step: .05
  property bool integer: false
  property bool dragging: false
  property bool interactive: true
  property bool dimmed: false
  property real liveValue: value
  property color fillColor: Qt.rgba(0.188, 0.533, 0.929, 1)
  property color trackTint: Qt.rgba(0.06, 0.08, 0.12, 1)
  property real velocity: 0
  property real lastDragX: 0
  readonly property bool animate: Style.duration(1) > 0
  signal moved(real value)
  signal released(real value)
  signal rightClicked()

  implicitWidth: 200
  implicitHeight: 28
  onValueChanged: if (!dragging) liveValue = value
  readonly property real range: Math.max(0.0001, maximum - minimum)
  readonly property real progress: Math.max(0, Math.min(1, (liveValue - minimum) / range))
  readonly property bool hot: mouseArea.containsMouse || dragging
  readonly property bool grabbed: dragging
  readonly property real trackHeight: 6
  readonly property real trackLeft: 6
  readonly property real trackWidth: Math.max(0, width - trackLeft * 2)
  readonly property real stretchX: Math.min(0.24, Math.abs(velocity) * 0.018)

  function trackX(fraction) {
    return trackLeft + trackWidth * fraction
  }
  function beginControlDrag() {
    if (App.root) App.root.controlDragging = true
  }
  function endControlDrag() {
    if (App.root) App.root.controlDragging = false
  }
  Component.onDestruction: endControlDrag()

  Timer {
    id: velDecay
    interval: 16
    repeat: slider.dragging && Math.abs(slider.velocity) > 0.05
    onTriggered: slider.velocity *= 0.72
  }

  // Glass rail: frosted neutral track that focuses under the pointer.
  Item {
    id: track
    x: slider.trackLeft
    width: slider.trackWidth
    height: slider.trackHeight
    anchors.verticalCenter: parent.verticalCenter
    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: App.glass ? Qt.rgba(1, 1, 1, slider.hot ? 0.18 : 0.13) : Qt.rgba(0.075, 0.085, 0.11, 0.86)
      Behavior on color { ColorAnimation { duration: Style.duration(140) } }
      Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, App.glass ? 0.08 : 0.0)
      }
    }
  }

  // Bright filled portion ending at the thumb centre.
  Rectangle {
    id: fill
    anchors.verticalCenter: track.verticalCenter
    anchors.left: track.left
    height: track.height
    radius: track.height / 2
    color: slider.dimmed ? Qt.rgba(0.52, 0.56, 0.62, 0.9) : slider.fillColor
    width: Math.max(0, track.width * slider.progress)
    visible: width > 0.5 && slider.progress > 0.001
    Rectangle {
      anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 1; leftMargin: 2; rightMargin: 2 }
      height: 1
      radius: 0.5
      color: Qt.rgba(1, 1, 1, slider.dimmed ? 0.10 : 0.28)
    }
    Behavior on width { enabled: !slider.dragging && slider.animate; SpringAnimation { spring: 6.5; damping: 0.68; epsilon: 0.3 } }
    Behavior on color { ColorAnimation { duration: Style.duration(120) } }
  }

  // Thumb -> held glass lens. Press spring: omega 16, zeta .6;
  // HoverX/Y use out-of-phase omega 17/zeta .42 and omega 12/zeta .34.
  Item {
    id: knob
    height: slider.grabbed ? 26 : 19
    width: slider.grabbed ? 48 : 30
    anchors.verticalCenter: parent.verticalCenter
    x: slider.trackX(slider.progress) - width / 2
    scale: slider.hot && !slider.grabbed ? 1.06 : 1.0
    transform: Scale {
      origin.x: knob.width / 2
      origin.y: knob.height / 2
      xScale: 1 + slider.stretchX
      yScale: 1 - slider.stretchX * 0.42
      Behavior on xScale { enabled: slider.animate; SpringAnimation { spring: 8.5; damping: 0.46; epsilon: 0.002 } }
      Behavior on yScale { enabled: slider.animate; SpringAnimation { spring: 8.5; damping: 0.46; epsilon: 0.002 } }
    }
    Behavior on width { enabled: slider.animate; SpringAnimation { spring: 6.4; damping: 0.44; epsilon: 0.25 } }
    Behavior on height { enabled: slider.animate; SpringAnimation { spring: 4.8; damping: 0.38; epsilon: 0.25 } }
    Behavior on x { enabled: !slider.dragging && slider.animate; SpringAnimation { spring: 6.5; damping: 0.68; epsilon: 0.3 } }
    Behavior on scale { enabled: slider.animate; SpringAnimation { spring: 7.2; damping: 0.50; epsilon: 0.003 } }

    // Soft contact shadow under the capsule.
    Rectangle {
      anchors.centerIn: parent
      anchors.verticalCenterOffset: slider.grabbed ? 2 : 1
      width: parent.width - 1
      height: parent.height
      radius: height / 2
      color: Qt.rgba(0, 0, 0, slider.grabbed ? 0.34 : 0.24)
      Behavior on color { ColorAnimation { duration: Style.duration(120) } }
    }
    // Crisp frosted capsule at rest.
    Rectangle {
      id: restKnob
      anchors.fill: parent
      radius: height / 2
      color: Qt.rgba(0.95, 0.96, 0.98, 0.94)
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.72)
      opacity: slider.grabbed ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
    }
    // Clear refracting liquid-glass lens while held.
    GlassSurface {
      anchors.fill: parent
      radius: height / 2
      preview: slider.grabbed
      tint: Qt.rgba(0.92, 0.95, 1.0, 1)
      tintAlpha: 0.14
      sheen: 1.1
      rim: 1.32
      hover: 1
      depth: 0.95
      chroma: 0.42
      opacity: slider.grabbed ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    enabled: slider.interactive
    hoverEnabled: true
    preventStealing: true
    cursorShape: slider.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    function valueFromX(x) {
      if (slider.trackWidth <= 0) return slider.minimum
      var fraction = Math.max(0, Math.min(1, (x - slider.trackLeft) / slider.trackWidth))
      var raw = slider.minimum + fraction * slider.range
      if (slider.integer) raw = Math.round(raw)
      else raw = slider.minimum + Math.round((raw - slider.minimum) / slider.step) * slider.step
      return Math.max(slider.minimum, Math.min(slider.maximum, raw))
    }
    onPressed: function(mouse) {
      if (mouse.button !== Qt.LeftButton) return
      slider.dragging = true
      slider.beginControlDrag()
      slider.lastDragX = mouse.x
      slider.velocity = 0
      var next = valueFromX(mouse.x)
      slider.liveValue = next
      slider.moved(next)
    }
    onClicked: function(mouse) {
      if (mouse.button === Qt.RightButton) slider.rightClicked()
    }
    onPositionChanged: function(mouse) {
      if (!slider.dragging) return
      slider.velocity = mouse.x - slider.lastDragX
      slider.lastDragX = mouse.x
      var next = valueFromX(mouse.x)
      slider.liveValue = next
      slider.moved(next)
    }
    onReleased: function(mouse) {
      if (mouse.button !== Qt.LeftButton) return
      slider.dragging = false
      slider.endControlDrag()
      slider.velocity = 0
      slider.released(slider.liveValue)
      slider.liveValue = slider.value
    }
    onCanceled: {
      slider.endControlDrag()
      if (!slider.dragging) return
      slider.dragging = false
      slider.velocity = 0
      slider.liveValue = slider.value
    }
    onWheel: function(wheel) {
      if (!slider.interactive || wheel.angleDelta.y === 0) return
      wheel.accepted = true
      var delta = wheel.angleDelta.y > 0 ? slider.step : -slider.step
      var next = Math.max(slider.minimum, Math.min(slider.maximum, slider.liveValue + delta))
      if (slider.integer) next = Math.round(next)
      slider.liveValue = next
      slider.moved(next)
      slider.released(next)
    }
  }
}
