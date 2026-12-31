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

  readonly property var chars: {
    var s = String(dial.text === undefined || dial.text === null ? "" : dial.text)
    var out = []
    for (var i = 0; i < s.length; i++) out.push(s.charAt(i))
    return out
  }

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
    spacing: 0

    Repeater {
      model: dial.chars.length
      delegate: Item {
        id: slot
        required property int index
        readonly property string targetChar: index < dial.chars.length ? dial.chars[index] : ""
        readonly property bool isDigit: targetChar >= "0" && targetChar <= "9"

        property string currentChar: targetChar
        property string prevChar: targetChar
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

        onTargetCharChanged: {
          if (targetChar === currentChar) return
          if (!isDigit || !(currentChar >= "0" && currentChar <= "9") || Style.duration(1) <= 0) {
            prevChar = targetChar
            currentChar = targetChar
            progress = 1
            return
          }
          var fromN = parseInt(currentChar, 10)
          var toN = parseInt(targetChar, 10)
          var diff = toN - fromN
          if (diff > 5) diff -= 10
          else if (diff < -5) diff += 10
          direction = diff >= 0 ? 1 : -1
          prevChar = currentChar
          currentChar = targetChar
          rollAnim.stop()
          progress = 0
          rollAnim.start()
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
          visible: slot.progress < 1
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
