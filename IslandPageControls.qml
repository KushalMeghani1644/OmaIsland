import QtQuick
import qs.Commons
import qs.Ui as Ui
import "ui"
import Quickshell
Item {
  id: islandPart
  property var island: null
  property var root: island
  property var strings: root ? root.stringsObj : null
  property date clockDate: root ? root.clockDate : new Date
  property int controlsTab: 0

  readonly property bool active: root && root.card1
  readonly property real contentTop: root ? root.pageTop : 14
  readonly property int sliderCount: 1 + (root && root.source !== null ? 1 : 0) + (root && root.brightnessAvailable ? 1 : 0)
  readonly property real slidersCardHeight: 20 + sliderCount * 28 + Math.max(0, sliderCount - 1) * 4
  readonly property var shortcutRows: [
    { glyph: "󰂚", label: strings.t("notifications.title"), action: "notifications" },
    { glyph: "󰅌", label: strings.t("clipboard.title"), action: "clipboard" },
    { glyph: root && root.weatherReport ? root.weatherReport.glyph : "󰖐", label: strings.t("weather.title"), action: "weather" },
    { glyph: "󰥔", label: strings.t("clocks.title"), action: "clocks" },
    { glyph: "󱚣", label: strings.t("agents.title"), action: "agents" },
    { glyph: "", label: strings.t("terminal.title"), action: "terminal" }
  ]

  opacity: active ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }

  function runShortcut(action) {
    if (!root) return
    if (action === "terminal") root.openTerminal()
    else if (action === "timer") root.openTimerMenu()
    else root.toggleSettingsMenu(action)
  }

  Column {
    x: 16
    y: islandPart.contentTop
    width: parent.width - 32
    spacing: 8

    // Audio controls for sound, microphone and display brightness.
    GlassCard {
      width: parent.width
      height: islandPart.slidersCardHeight
      radius: 18
      Column {
        x: 12
        y: 10
        width: parent.width - 24
        spacing: 4
        SliderRow {
          glyph: root.volGlyph()
          label: "Output"
          value: Math.max(0, root.vol)
          readout: root.muted ? "Muted" : Math.round(Math.max(0, root.vol) * 100) + "%"
          dimmed: root.muted
          chevron: root.hasBarEntry("omarchy.audio")
          tip: "Open audio panel"
          panelId: "omarchy.audio"
          onMoved: function(v) { if (root.sink && root.sink.audio) root.sink.audio.volume = v }
          onMute: root.toggleMute()
        }
        SliderRow {
          visible: root.source !== null
          glyph: root.micMuted ? "󰍭" : "󰍬"
          label: "Microphone"
          value: Math.max(0, root.micVol)
          readout: root.micMuted ? "Muted" : Math.round(Math.max(0, root.micVol) * 100) + "%"
          dimmed: root.micMuted
          chevron: root.hasBarEntry("omarchy.audio")
          tip: "Open audio panel"
          panelId: "omarchy.audio"
          onMoved: function(v) { if (root.source && root.source.audio) root.source.audio.volume = v }
          onMute: root.toggleMicMute()
        }
        SliderRow {
          visible: root.brightnessAvailable
          glyph: "󰃠"
          label: "Display"
          value: Math.max(0, root.brightVal)
          readout: Math.round(Math.max(0, root.brightVal) * 100) + "%"
          stepSize: .01
          live: false
          chevron: root.hasBarEntry("omarchy.monitor")
          tip: "Open display panel"
          panelId: "omarchy.monitor"
          onReleased: function(v) { Quickshell.execDetached(["omarchy-brightness-display", "--no-osd", Math.round(v * 100) + "%"]) }
        }
      }
    }

    // Bottom row: downloadable extension / bar-widget chips and tray apps,
    // with the three-dot button on the far right opening quick settings.
    Item {
      width: parent.width
      height: root.controlsFooterHeight
      Flow {
        x: 0
        y: 0
        width: parent.width - 34
        spacing: 6
        Repeater {
          model: root.footerPanels
          delegate: RoundChip {
            required property var modelData
            box: 26
            glyph: modelData.glyph
            tip: modelData.label + " panel"
            onHit: root.openPanel(modelData.id)
          }
        }
        Repeater {
          model: root.barWidgets
          delegate: RoundChip {
            required property var modelData
            box: 26
            glyph: modelData.glyph
            tip: modelData.label + (modelData.category !== "" ? " · " + modelData.category : "")
            onHit: root.openPanel(modelData.id)
          }
        }
        Repeater {
          model: root.trayVisibleItems
          delegate: Item {
            id: trayFooter
            required property var modelData
            width: 26
            height: 26
            GlassSurface {
              anchors.fill: parent
              radius: 9
              tintAlpha: trayFooterMouse.containsMouse ? 0.14 : 0.062
              sheen: trayFooterMouse.containsMouse ? 0.92 : 0.66
              rim: trayFooterMouse.containsMouse ? 0.96 : 0.72
              hover: trayFooterMouse.containsMouse ? 1 : 0
              depth: 0.85
            }
            Rectangle {
              anchors.fill: parent
              radius: 9
              color: "transparent"
              border.width: 1
              border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, trayFooterMouse.containsMouse ? 0.24 : 0.13)
            }
            TrayGlyph {
              anchors.centerIn: parent
              width: 16
              height: 16
              icon: trayFooter.modelData.icon
            }
            MouseArea {
              id: trayFooterMouse
              anchors.fill: parent
              acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onEntered: root.showTip(root.trayLabel(trayFooter.modelData), trayFooter)
              onExited: root.hideTip(trayFooter)
              onPressed: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                  root.openTrayMenu(trayFooter.modelData)
                  mouse.accepted = true
                }
              }
              onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) mouse.accepted = true
                else root.pressTrayItem(trayFooter.modelData, mouse.button)
              }
            }
          }
        }
        Item {
          visible: root.trayOverflow > 0
          width: 26
          height: 26
          GlassSurface {
            anchors.fill: parent
            radius: 9
            tintAlpha: overflowMouse.containsMouse ? 0.14 : 0.062
            sheen: overflowMouse.containsMouse ? 0.92 : 0.66
            rim: overflowMouse.containsMouse ? 0.96 : 0.72
            hover: overflowMouse.containsMouse ? 1 : 0
            depth: 0.85
          }
          Rectangle {
            anchors.fill: parent
            radius: 9
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, overflowMouse.containsMouse ? 0.24 : 0.13)
          }
          DialNumber {
            anchors.centerIn: parent
            text: "+" + root.trayOverflow
            color: root.dim
            font: Qt.font({ family: Style.font.family, pixelSize: 9 })
          }
          MouseArea {
            id: overflowMouse
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.showTip("More tray apps in the bar", parent)
            onExited: root.hideTip(parent)
          }
        }
      }
      RoundChip {
        x: parent.width - width
        y: 0
        box: 26
        glyph: "⋯"
        active: root.controlsMoreOpen
        activeFill: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, .28)
        ink: root.controlsMoreOpen ? root.accent : root.fg
        tip: strings.t("settings.quickSettings")
        onHit: root.controlsMoreOpen = !root.controlsMoreOpen
      }
    }

    // Inline accordion revealed by the three-dot button: system status
    // toggles (moved from the old page-0 footer) and shortcut links.
    GlassAccordion {
      width: parent.width
      expanded: root.controlsMoreOpen
      GlassTabs {
        width: parent.width
        trackHeight: 28
        tabs: [strings.t("settings.quickSettings"), strings.t("settings.shortcuts")]
        currentIndex: islandPart.controlsTab
        onSelected: function(index) { islandPart.controlsTab = index }
      }
      Grid {
        id: controlsStatusGrid
        width: parent.width
        height: 92
        columns: 2
        columnSpacing: 6
        rowSpacing: 4
        visible: islandPart.controlsTab === 0
        Repeater {
          model: root.statusItems
          delegate: GlassListRow {
            required property var modelData
            width: (controlsStatusGrid.width - controlsStatusGrid.columnSpacing) / 2
            glyph: modelData.glyph
            label: modelData.label
            toggle: true
            checked: modelData.on
            ink: modelData.urgent ? root.urgent : root.fg
            accent: modelData.urgent ? root.urgent : root.accent
            tip: modelData.label + (modelData.on ? " · on" : " · off")
            onToggled: root.pressStatus(modelData.kind)
          }
        }
      }
      Column {
        width: parent.width
        spacing: 4
        visible: islandPart.controlsTab === 1
        Grid {
          id: controlsShortcutGrid
          width: parent.width
          height: 92
          columns: 2
          columnSpacing: 6
          rowSpacing: 4
          Repeater {
            model: islandPart.shortcutRows
            delegate: GlassListRow {
              required property var modelData
              width: (controlsShortcutGrid.width - controlsShortcutGrid.columnSpacing) / 2
              glyph: modelData.glyph
              label: modelData.label
              showArrow: true
              tip: modelData.label
              onHit: islandPart.runShortcut(modelData.action)
            }
          }
        }
        GlassListRow {
          width: parent.width
          glyph: "󰔛"
          label: "Timer"
          showArrow: true
          tip: "Timer"
          onHit: islandPart.runShortcut("timer")
        }
      }
    }
  }
}
