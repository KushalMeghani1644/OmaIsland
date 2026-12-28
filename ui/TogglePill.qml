import QtQuick
import qs.Commons
import "."

// Bouncy Apple Liquid Glass on/off capsule (Wi-Fi, Bluetooth, toggles).
// At rest the thumb is a crisp light capsule; pressing, clicking or grabbing
// and dragging it swells it with out-of-phase liquid springs into a clear
// refracting glass lens that follows the cursor across the rail before
// committing, or springs back if released on the same side.
Item {
  id: root
  property bool checked: false
  property color accentColor: Qt.rgba(0.188, 0.533, 0.929, 1)
  property color ink: Theme.fg
  signal toggled()
  readonly property alias containsMouse: mouse.containsMouse
  readonly property bool busy: sliding || awaiting
  readonly property bool animate: Style.duration(1) > 0
  property bool interactive: true
  property bool optimistic: false
  property bool pendingValue: false
  property bool sliding: false
  property bool awaiting: false
  property real slidePos: 0
  readonly property bool shownChecked: optimistic ? pendingValue : checked

  // Press/drag state: the knob tracks the pointer in glass before committing.
  property bool dragging: false
  property bool didDrag: false
  property bool pressValid: false
  property real pressX: 0
  property real dragPos: 0
  readonly property bool pressedActive: mouse.pressed && pressValid && !busy
  readonly property bool glassActive: sliding || awaiting || pressedActive
  readonly property real knobPos: dragging ? dragPos : slidePos
  readonly property bool shownOn: dragging ? dragPos >= 0.5 : shownChecked

  implicitWidth: 44
  implicitHeight: 26
  opacity: enabled ? 1 : 0.45
  Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }

  readonly property real knobRestW: 22
  readonly property real knobRestH: 14
  readonly property real knobW: glassActive ? 32 : knobRestW
  readonly property real knobH: glassActive ? 22 : knobRestH
  readonly property real knobCenterX: track.x + 2 + knobRestW / 2 + knobPos * (track.width - 4 - knobRestW)

  Component.onCompleted: slidePos = checked ? 1 : 0
  Component.onDestruction: endControlDrag()

  function beginControlDrag() {
    if (App.root) App.root.controlDragging = true
  }
  function endControlDrag() {
    if (App.root) App.root.controlDragging = false
  }

  function activate() {
    if (!root.enabled || root.busy) return;
    watchdog.stop();
    root.pendingValue = !root.checked;
    root.optimistic = true;
    root.awaiting = false;
    root.sliding = true;
    var target = root.pendingValue ? 1 : 0;
    if (!root.animate) {
      root.slidePos = target;
      Qt.callLater(root.finishSlide);
    } else {
      slideAnim.stop();
      slideAnim.from = root.slidePos;
      slideAnim.to = target;
      slideAnim.start();
    }
  }

  // Release a dragged knob: commit to the side under the cursor, or spring
  // back when released where it started.
  function commitDrag(pos) {
    var p = Math.max(0, Math.min(1, pos))
    var value = p >= 0.5
    var current = root.shownChecked
    root.dragPos = p
    root.slidePos = p
    slideAnim.stop()
    root.awaiting = false
    if (!root.animate) {
      if (value !== current) {
        root.pendingValue = value
        root.optimistic = true
        root.sliding = true
        root.slidePos = value ? 1 : 0
        Qt.callLater(root.finishSlide)
      } else {
        root.optimistic = false
        root.sliding = false
        root.slidePos = current ? 1 : 0
      }
      return
    }
    root.sliding = true
    if (value !== current) {
      root.pendingValue = value
      root.optimistic = true
    } else {
      root.optimistic = false
    }
    slideAnim.from = p
    slideAnim.to = value ? 1 : 0
    slideAnim.start()
  }

  function finishSlide() {
    if (!root.sliding) return;
    root.sliding = false;
    if (root.optimistic && root.checked !== root.pendingValue) {
      root.awaiting = true;
      root.toggled();
      if (root.optimistic) watchdog.restart();
    } else {
      root.optimistic = false;
      root.awaiting = false;
      root.slidePos = root.checked ? 1 : 0;
      watchdog.stop();
    }
  }

  function resetToggle() {
    watchdog.stop();
    slideAnim.stop();
    root.optimistic = false;
    root.sliding = false;
    root.awaiting = false;
    root.dragPos = root.checked ? 1 : 0;
    root.slidePos = root.checked ? 1 : 0;
  }

  onCheckedChanged: {
    if (root.optimistic && root.checked === root.pendingValue) {
      watchdog.stop();
      slideAnim.stop();
      root.optimistic = false;
      root.sliding = false;
      root.awaiting = false;
      root.slidePos = root.checked ? 1 : 0;
    } else if (!root.optimistic && !root.sliding && !root.awaiting) {
      root.slidePos = root.checked ? 1 : 0;
    }
  }
  onEnabledChanged: {
    if (!root.enabled) {
      if (root.pressValid) endControlDrag();
      root.pressValid = false;
      root.didDrag = false;
      root.dragging = false;
    }
  }

  // Springy elastic travel across the rail with gentle overshoot.
  NumberAnimation {
    id: slideAnim
    target: root
    property: "slidePos"
    duration: 300
    easing.type: Easing.OutBack
    easing.overshoot: 1.35
    onFinished: root.finishSlide()
  }
  Timer {
    id: watchdog; interval: 3000; repeat: false
    onTriggered: root.resetToggle()
  }

  Rectangle {
    id: track; x: 3; y: 3; width: 38; height: 20; radius: height / 2
    color: root.shownOn
      ? root.accentColor
      : (mouse.containsMouse
        ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, App.glass ? 0.22 : 0.20)
        : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, App.glass ? 0.14 : 0.14))
    border.width: 1
    border.color: root.shownOn ? Qt.rgba(0.60, 0.80, 1.0, 0.85) : Qt.rgba(1, 1, 1, App.glass ? 0.20 : 0.16)
    Behavior on color { ColorAnimation { duration: Style.duration(160) } }
    Behavior on border.color { ColorAnimation { duration: Style.duration(160) } }
  }

  Item {
    id: knob
    y: (root.height - height) / 2
    width: root.knobW; height: root.knobH
    x: root.knobCenterX - width / 2
    scale: mouse.containsMouse && !root.glassActive && !root.busy ? 1.07 : 1
    Behavior on width { enabled: root.animate; SpringAnimation { spring: 6.4; damping: 0.44; epsilon: 0.2 } }
    Behavior on height { enabled: root.animate; SpringAnimation { spring: 4.9; damping: 0.38; epsilon: 0.2 } }
    Behavior on x { enabled: !root.sliding && !root.dragging && root.animate; SpringAnimation { spring: 6.8; damping: 0.56; epsilon: 0.2 } }
    Behavior on scale { enabled: root.animate; SpringAnimation { spring: 7.4; damping: 0.48; epsilon: 0.003 } }

    Rectangle {
      id: whiteKnob; anchors.fill: parent; radius: height / 2
      color: Qt.rgba(0.95, 0.96, 0.98, 0.95)
      border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.7)
      opacity: root.glassActive ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
    }
    GlassSurface {
      anchors.fill: parent; radius: height / 2; preview: root.glassActive
      tint: Qt.rgba(0.92, 0.95, 1.0, 1); tintAlpha: 0.14; sheen: 1.1; rim: 1.32; hover: 1; depth: 0.95; chroma: 0.42
      opacity: root.glassActive ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
    }
  }

  MouseArea {
    id: mouse; anchors.fill: parent; enabled: root.enabled && root.interactive; hoverEnabled: true
    preventStealing: true
    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onPressed: function(ev) {
      if (!root.enabled || !root.interactive || root.busy) {
        root.pressValid = false
        return
      }
      root.pressValid = true
      root.didDrag = false
      root.dragging = false
      root.pressX = ev.x
      root.dragPos = root.shownChecked ? 1 : 0
      root.beginControlDrag()
    }
    onPositionChanged: function(ev) {
      if (!mouse.pressed || !root.pressValid) return
      if (!root.dragging) {
        if (Math.abs(ev.x - root.pressX) < 3) return
        root.dragging = true
        root.didDrag = true
      }
      var minX = track.x + 2 + root.knobRestW / 2
      var maxX = track.x + track.width - 2 - root.knobRestW / 2
      var frac = (ev.x - minX) / Math.max(1, maxX - minX)
      root.dragPos = Math.max(0, Math.min(1, frac))
    }
    onReleased: function(ev) {
      if (!root.pressValid) return
      var wasDrag = root.didDrag
      var pos = root.dragPos
      root.pressValid = false
      root.didDrag = false
      root.endControlDrag()
      root.dragging = false
      if (wasDrag) {
        root.commitDrag(pos)
      } else if (mouse.containsMouse) {
        root.activate()
      }
    }
    onCanceled: {
      var wasActive = root.pressValid
      root.pressValid = false
      root.didDrag = false
      root.dragging = false
      root.dragPos = root.shownChecked ? 1 : 0
      if (wasActive) root.endControlDrag()
    }
  }
}
