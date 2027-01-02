import QtQuick
import qs.Commons
import "."

// Rolling circular-dial readout: numeric digits slide vertically up/down like
// a mechanical drum wheel while static characters stay locked on the baseline.
Item {
  id: dial
  property string text: ""
  property color color: Theme.fg
  property font font: Qt.font({ family: Style.font.family, pixelSize: 12 })
  property int horizontalAlignment: Text.AlignLeft
  clip: true

  property var _chars: []
  property var _oldChars: []
  property int _shift: 0
  property int _tick: 0
  property string _lastText: ""
  signal syncRequested()
  property bool _ready: false

  function _split(value) {
    var s = String(value === undefined || value === null ? "" : value)
    var out = []
    for (var i = 0; i < s.length; i++) out.push(s.charAt(i))
    return out
  }

  // Find the best positional overlap between two strings of different length
  // so static characters (":", "%", " AM", ...) stay put and only the digits
  // that actually changed roll.
  function _alignShift(oldChars, nextChars) {
    var oldLen = oldChars.length
    var nextLen = nextChars.length
    if (oldLen === 0 || nextLen === 0) return oldLen - nextLen
    if (oldLen === nextLen) return 0
    var rightShift = oldLen - nextLen
    var bestShift = rightShift
    var bestScore = -1
    var bestDistance = Infinity
    var minShift = -(nextLen - 1)
    var maxShift = oldLen - 1
    for (var shift = minShift; shift <= maxShift; shift++) {
      var score = 0
      for (var j = 0; j < nextLen; j++) {
        var oi = j + shift
        if (oi < 0 || oi >= oldLen) continue
        var a = oldChars[oi]
        var b = nextChars[j]
        if (a !== b) continue
        var isDigit = b >= "0" && b <= "9"
        score += isDigit ? 2 : 3
      }
      var distance = Math.abs(shift - rightShift)
      if (score > bestScore || (score === bestScore && distance < bestDistance)) {
        bestScore = score
        bestShift = shift
        bestDistance = distance
      }
    }
    return bestShift
  }

  function _applyInitial() {
    if (_ready) return
    var now = String(dial.text === undefined || dial.text === null ? "" : dial.text)
    _chars = _split(now)
    _oldChars = _chars.slice()
    _shift = 0
    _lastText = now
    _ready = true
    _tick++
    syncRequested()
  }

  function _update() {
    if (!_ready) return
    var now = String(dial.text === undefined || dial.text === null ? "" : dial.text)
    if (now === _lastText) return
    var nextChars = _split(now)
    var oldChars = _split(_lastText)
    _shift = _alignShift(oldChars, nextChars)
    _oldChars = oldChars
    _chars = nextChars
    _lastText = now
    _tick++
    syncRequested()
  }

  function targetCharAt(index) {
    return index >= 0 && index < _chars.length ? _chars[index] : ""
  }

  function oldCharAt(index) {
    var oi = index + _shift
    return oi >= 0 && oi < _oldChars.length ? _oldChars[oi] : ""
  }

  onTextChanged: _update()
  Component.onCompleted: _applyInitial()

  TextMetrics {
    id: digitMetrics
    font: dial.font
    text: "0"
  }

  implicitWidth: row.implicitWidth
  implicitHeight: Math.ceil(digitMetrics.height)
  width: implicitWidth
  height: implicitHeight

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    x: dial.horizontalAlignment === Text.AlignRight
      ? dial.width - row.implicitWidth
      : dial.horizontalAlignment === Text.AlignHCenter
        ? (dial.width - row.implicitWidth) / 2
        : 0
    spacing: 0

    Repeater {
      model: dial._chars.length
      delegate: Item {
        id: slot
        required property int index
        readonly property string targetChar: index < dial._chars.length ? dial._chars[index] : ""
        readonly property bool isDigit: targetChar >= "0" && targetChar <= "9"

        property string currentChar: ""
        property string prevChar: ""
        property int direction: 1
        property real progress: 1

        TextMetrics {
          id: charMetrics
          font: dial.font
          text: slot.isDigit ? "0" : slot.targetChar
        }

        width: Math.max(slot.isDigit ? Math.ceil(digitMetrics.advanceWidth) : 0, Math.ceil(charMetrics.advanceWidth))
        height: Math.ceil(digitMetrics.height)
        clip: true

        NumberAnimation {
          id: rollAnim
          target: slot
          property: "progress"
          from: 0
          to: 1
          duration: Style.duration(220)
          easing.type: Easing.OutCubic
        }

        function sync() {
          var target = dial.targetCharAt(index)
          if (!dial._ready) {
            prevChar = target
            currentChar = target
            progress = 1
            rollAnim.stop()
            return
          }
          var old = dial.oldCharAt(index)
          var targetDigit = target >= "0" && target <= "9"
          var oldDigit = old >= "0" && old <= "9"
          if (!targetDigit || Style.duration(1) <= 0) {
            prevChar = target
            currentChar = target
            progress = 1
            rollAnim.stop()
            return
          }
          if (oldDigit) {
            if (old === target) {
              // Keep an already-running roll for this target alive.
              if (slot.currentChar === target && slot.progress < 1) return
              prevChar = target
              currentChar = target
              progress = 1
              rollAnim.stop()
              return
            }
            var fromN = parseInt(old, 10)
            var toN = parseInt(target, 10)
            var diff = toN - fromN
            if (diff > 5) diff -= 10
            else if (diff < -5) diff += 10
            direction = diff >= 0 ? 1 : -1
            prevChar = old
            currentChar = target
            rollAnim.stop()
            progress = 0
            rollAnim.start()
            return
          }
          // A new leading digit rolls into the dial as the number grows.
          if (old === "" && dial._oldChars.length > 0) {
            direction = 1
            prevChar = ""
            currentChar = target
            rollAnim.stop()
            progress = 0
            rollAnim.start()
            return
          }
          prevChar = target
          currentChar = target
          progress = 1
          rollAnim.stop()
        }

        Component.onCompleted: sync()
        Connections {
          target: dial
          function onSyncRequested() { slot.sync() }
        }

        // Outgoing digit rolls smoothly away like a circular drum.
        Text {
          width: slot.width
          height: slot.height
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          textFormat: Text.PlainText
          font: dial.font
          color: dial.color
          text: slot.prevChar
          visible: slot.progress < 1 && slot.prevChar !== ""
          y: -slot.direction * slot.progress * slot.height * 0.92
          opacity: Math.max(0, 1 - slot.progress * 1.15)
        }

        // Incoming digit rolls smoothly into place.
        Text {
          width: slot.width
          height: slot.height
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          textFormat: Text.PlainText
          font: dial.font
          color: dial.color
          text: slot.currentChar
          y: slot.direction * (1 - slot.progress) * slot.height * 0.92
          opacity: Math.min(1, 0.25 + slot.progress * 0.75)
        }
      }
    }
  }
}
