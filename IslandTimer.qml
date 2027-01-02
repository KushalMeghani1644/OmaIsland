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
  readonly property int focusMinutes: root ? Math.max(1, root.pomodoroFocusMinutes) : 25
  readonly property int shortMinutes: root ? Math.max(1, root.pomodoroShortMinutes) : 5
  readonly property int longMinutes: root ? Math.max(1, root.pomodoroLongMinutes) : 15
  readonly property int backendTotalSec: root ? Math.max(0, root.pomodoroTotalSec) : 0
  readonly property int totalSec: {
    if (backendTotalSec > 0) return backendTotalSec
    var minutes = mode === "short" ? shortMinutes : mode === "long" ? longMinutes : focusMinutes
    return Math.max(remainingSec, minutes * 60, 1)
  }
  readonly property int sessionMinutes: Math.max(1, Math.round(totalSec / 60))
  readonly property real progress: totalSec > 0 ? Math.max(0, Math.min(1, remainingSec / totalSec)) : 0
  readonly property color modeColor: mode === "long" ? root.urgent : mode === "short" ? root.green : root.accent
  readonly property string modeLabel: mode === "long" ? "Long break" : mode === "short" ? "Short break" : "Focus"
  readonly property string stateLabel: running ? "Running" : (remainingSec >= totalSec ? "Ready" : "Paused")
  readonly property var modeTabs: [
    { label: "Focus " + (mode === "focus" ? sessionMinutes : focusMinutes) + "m", value: "focus" },
    { label: "Short " + (mode === "short" ? sessionMinutes : shortMinutes) + "m", value: "short" },
    { label: "Long " + (mode === "long" ? sessionMinutes : longMinutes) + "m", value: "long" }
  ]
  readonly property int modeIndex: mode === "short" ? 1 : mode === "long" ? 2 : 0
  readonly property var presets: [5, 15, 25, 45, 60, 90]

  opacity: active ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }

  function runAction(method, arg) {
    var cmd = ["omarchy-shell", "kushal.pomodoro", method]
    if (arg !== undefined && arg !== null && String(arg) !== "") cmd.push(String(arg))
    Quickshell.execDetached(cmd)
    if (root && root.pomodoroRefreshSoon) root.pomodoroRefreshSoon()
  }

  Column {
    anchors.fill: parent
    anchors.margins: 16
    spacing: 10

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
          DialNumber {
            text: islandPart.stateLabel + " · Cycle " + islandPart.cycleDone + " · Today " + islandPart.totalFocus
            color: root.dim
            font: Qt.font({ family: Style.font.family, pixelSize: 10 })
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

    // Center ring with rolling DialNumber countdown, flanked by adjust buttons.
    Item {
      width: parent.width
      height: 104

      Row {
        anchors.centerIn: parent
        spacing: 16

        GlassButton {
          anchors.verticalCenter: parent.verticalCenter
          glyph: "−"
          ink: root.fg
          box: 34
          glyphSize: 18
          tip: "Subtract 1 minute"
          onHit: islandPart.runAction("adjust", -1)
        }

        Item {
          id: ringWrap
          width: 100
          height: 100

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
              text: islandPart.stateLabel.toUpperCase()
              color: islandPart.modeColor
              font.pixelSize: 9
              font.bold: true
              font.letterSpacing: 0.8
            }
          }
        }

        GlassButton {
          anchors.verticalCenter: parent.verticalCenter
          glyph: "+"
          ink: root.fg
          box: 34
          glyphSize: 18
          tip: "Add 1 minute"
          onHit: islandPart.runAction("adjust", 1)
        }
      }
    }

    // Transport: Start/Pause, Reset, Skip.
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

    // Start a fresh focus timer from a preset length.
    Column {
      width: parent.width
      spacing: 5

      T {
        text: "NEW TIMER"
        color: root.dim
        font.pixelSize: 9
        font.bold: true
        font.letterSpacing: 0.8
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6

        Repeater {
          model: islandPart.presets
          delegate: GlassButton {
            required property int modelData
            label: modelData + "m"
            ink: root.fg
            box: 30
            tip: "Start a fresh " + modelData + " minute focus timer"
            onHit: islandPart.runAction("newTimer", modelData)
          }
        }
      }
    }

    // Switch between focus and break modes.
    GlassTabs {
      width: parent.width
      trackHeight: 30
      tabs: islandPart.modeTabs
      currentIndex: islandPart.modeIndex
      onSelected: function(index) {
        if (islandPart.modeTabs[index]) islandPart.runAction("setMode", islandPart.modeTabs[index].value)
      }
    }
  }
}
