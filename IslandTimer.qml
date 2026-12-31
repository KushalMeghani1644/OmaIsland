import QtQuick
import Quickshell
import qs.Commons
import "ui"

Item {
  id: islandPart
  property var island: null
  property var root: island
  property var strings: root ? root.stringsObj : null

  readonly property bool active: !!(root && root.settingsMenuOpen && root.settingsFocus === "timer")
  readonly property string mode: root ? root.pomodoroMode : "focus"
  readonly property bool running: root ? root.pomodoroRunning : false
  readonly property int remainingSec: root ? root.pomodoroRemainingSec : 0
  readonly property int cycleDone: root ? root.pomodoroCycle : 0
  readonly property int totalFocus: root ? root.pomodoroTotalFocus : 0
  readonly property color modeColor: mode === "long" ? root.urgent : mode === "short" ? root.green : root.accent
  readonly property string modeLabel: mode === "long" ? "Long break" : mode === "short" ? "Short break" : "Focus"
  readonly property string stateLabel: running ? "Running" : (remainingSec > 0 ? "Paused" : "Ready")
  readonly property real totalEstimate: Math.max(remainingSec, mode === "short" ? 300 : mode === "long" ? 900 : 1500, 1)
  readonly property real progress: Math.max(0, Math.min(1, remainingSec / totalEstimate))

  opacity: active ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }

  function runAction(method) {
    Quickshell.execDetached(["omarchy-shell", "kushal.pomodoro", method])
    if (root && root.pomodoroRefreshSoon) root.pomodoroRefreshSoon()
  }

  Column {
    anchors.fill: parent
    anchors.margins: 16
    spacing: 12

    // Header: mode icon + title + cycle stats + close button.
    Item {
      width: parent.width
      height: 28

      Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Rectangle {
          width: 26
          height: 26
          radius: 13
          color: Qt.rgba(islandPart.modeColor.r, islandPart.modeColor.g, islandPart.modeColor.b, 0.18)
          anchors.verticalCenter: parent.verticalCenter
          G {
            anchors.centerIn: parent
            text: islandPart.mode === "short" ? "󰅶" : islandPart.mode === "long" ? "󰌪" : "󰔛"
            color: islandPart.modeColor
            font.pixelSize: 14
          }
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 1
          T {
            text: islandPart.modeLabel
            color: root.fg
            font.pixelSize: 14
            font.bold: true
          }
          T {
            text: islandPart.stateLabel + " · Cycle " + islandPart.cycleDone + " · Today " + islandPart.totalFocus
            color: root.dim
            font.pixelSize: 10
          }
        }
      }

      IconBtn {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        box: 26
        glyph: "󰅖"
        ink: root.dim
        tip: "Close"
        onHit: if (root) root.closeSettingsMenu()
      }
    }

    // Center ring with rolling DialNumber countdown.
    Item {
      width: parent.width
      height: 112

      Item {
        id: ringWrap
        width: 108
        height: 108
        anchors.centerIn: parent

        Canvas {
          id: timerArc
          anchors.fill: parent
          readonly property real frac: islandPart.progress
          readonly property color strokeColor: islandPart.modeColor
          onFracChanged: requestPaint()
          onStrokeColorChanged: requestPaint()
          Component.onCompleted: requestPaint()
          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var cx = width / 2, cy = height / 2, lw = 5, r = Math.min(cx, cy) - lw / 2 - 1
            ctx.lineWidth = lw
            ctx.lineCap = "round"
            ctx.beginPath()
            ctx.arc(cx, cy, r, 0, Math.PI * 2)
            ctx.strokeStyle = Qt.rgba(strokeColor.r, strokeColor.g, strokeColor.b, 0.16)
            ctx.stroke()
            if (frac > 0.002) {
              ctx.beginPath()
              ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * frac)
              ctx.strokeStyle = strokeColor
              ctx.stroke()
            }
          }
        }

        Column {
          anchors.centerIn: parent
          spacing: 1
          DialNumber {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root ? root.fmt(islandPart.remainingSec) : "0:00"
            color: root.fg
            font: Qt.font({ family: Style.font.family, pixelSize: 22, bold: true })
          }
          T {
            anchors.horizontalCenter: parent.horizontalCenter
            text: islandPart.running ? islandPart.modeLabel.toUpperCase() : "PAUSED"
            color: islandPart.modeColor
            font.pixelSize: 9
            font.bold: true
            font.letterSpacing: 0.8
          }
        }
      }
    }

    // Controls: Start/Pause, Reset, Skip.
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 10

      GlassButton {
        glyph: islandPart.running ? "󰏤" : "󰐊"
        label: islandPart.running ? "Pause" : "Start"
        active: true
        accent: islandPart.modeColor
        ink: root.fg
        box: 34
        onHit: islandPart.runAction(islandPart.running ? "pause" : "start")
      }
      GlassButton {
        glyph: "󰜉"
        label: "Reset"
        ink: root.fg
        box: 34
        onHit: islandPart.runAction("reset")
      }
      GlassButton {
        glyph: "󰒭"
        label: "Skip"
        ink: root.fg
        box: 34
        onHit: islandPart.runAction("skip")
      }
    }
  }
}
