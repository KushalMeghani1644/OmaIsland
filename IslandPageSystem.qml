import QtQuick
import qs.Commons
import "ui"

Item {
  id: islandPart
  property var island: null
  property var root: island
  property var strings: root ? root.stringsObj : null
  property date clockDate: root ? root.clockDate : new Date

  readonly property bool active: root && root.card2
  readonly property real contentTop: root ? root.pageTop : 14

  readonly property var actionChips: [
    { glyph: "󰈊", label: strings.t("system.colorPicker"), action: "colorPicker" },
    { glyph: "󱚣", label: strings.t("system.aiUsage"), action: "agents" },
    { glyph: "󰍛", label: strings.t("system.systemViewer"), action: "system" },
    { glyph: "󰹑", label: strings.t("system.screenshot"), action: "screenshot" },
    { glyph: "󰌾", label: strings.t("system.lock"), action: "lock" },
    { glyph: "󰅌", label: strings.t("system.clipboardHistory"), action: "clipboard" }
  ]

  // Overflow rows: the remaining tools plus the few status toggles that did
  // not live on the Audio card's Quick settings tab.
  readonly property var moreRows: {
    var rows = [
      { glyph: "󰞅", label: strings.t("system.emoji"), action: "emoji" },
      { glyph: "󰊄", label: strings.t("system.copyText"), action: "copyText" },
      { glyph: "󰋊", label: strings.t("system.storage"), action: "storage" }
    ]
    var items = root ? (root.statusItems || []) : []
    var picked = ["dnd", "night", "awake", "rec"]
    for (var i = 0; i < picked.length; i++) {
      for (var j = 0; j < items.length; j++) {
        if (items[j].kind === picked[i]) {
          rows.push({
            glyph: items[j].glyph,
            label: items[j].label,
            toggle: true,
            kind: items[j].kind,
            on: items[j].on,
            urgent: items[j].urgent
          })
          break
        }
      }
    }
    return rows
  }

  opacity: active ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }

  function runAction(action) {
    if (!root) return
    if (action === "colorPicker") root.launch(["hyprpicker", "-a"])
    else if (action === "agents") root.toggleSettingsMenu("agents")
    else if (action === "system") root.toggleSettingsMenu("system")
    else if (action === "screenshot") root.launch(["omarchy", "capture", "screenshot"])
    else if (action === "lock") root.launch(["omarchy", "system", "lock"])
    else if (action === "clipboard") root.toggleSettingsMenu("clipboard")
    else if (action === "emoji") root.launch(["omarchy", "menu", "emoji"])
    else if (action === "copyText") root.launch(["omarchy", "capture", "text"])
    else if (action === "storage") root.toggleSettingsMenu("storage")
  }

  // Top row: the six frequent shortcuts, then the three-dot overflow button.
  Item {
    id: topRow
    x: 16
    y: islandPart.contentTop
    width: parent.width - 32
    height: 36

    Row {
      anchors.centerIn: parent
      spacing: 10
      Repeater {
        model: islandPart.actionChips
        delegate: GlassButton {
          required property var modelData
          box: 32
          glyphSize: 18
          glyph: modelData.glyph
          tip: modelData.label
          onHit: islandPart.runAction(modelData.action)
        }
      }
      GlassButton {
        box: 32
        glyphSize: 20
        glyph: "⋯"
        active: root.systemMoreOpen
        accent: root.accent
        tip: strings.t("system.more")
        onHit: root.systemMoreOpen = !root.systemMoreOpen
      }
    }
  }

  // "All the system statistics" card: CPU, RAM, temperature and network.
  GlassCard {
    id: statsCard
    x: 16
    y: topRow.y + topRow.height + 8
    width: parent.width - 32
    height: 100
    radius: 18
    tintAlpha: 0.052
    sheen: 0.70
    rim: 0.78
    depth: 0.9

    Item {
      id: statRow
      x: 12
      y: 10
      width: parent.width - 24
      height: parent.height - 20

      Row {
        anchors.fill: parent
        spacing: 12

        Item {
          id: statCpu
          width: (statRow.width - 36) / 4
          height: parent.height

          Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: 10
            color: root.chip
            opacity: statCpuMouse.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
          }
          T { x: 0; y: 0; text: strings.t("system.cpu"); font.pixelSize: 10 }
          DialNumber {
            anchors.right: parent.right
            anchors.top: parent.top
            text: Math.round(root.cpuNow * 100) + "%"
            color: root.fg
            font: Qt.font({ family: Style.font.family, pixelSize: 11, bold: true })
          }
          Row {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 42
            spacing: 1
            Repeater {
              model: root.histLen
              delegate: Rectangle {
                required property int index
                readonly property real v: {
                  var i = index - (root.histLen - root.cpuHist.length)
                  return i >= 0 ? root.cpuHist[i] : 0
                }
                width: (parent.width - (root.histLen - 1)) / root.histLen
                height: Math.max(2, Math.min(42, v * 42))
                anchors.bottom: parent.bottom
                radius: 1
                color: v > .8 ? root.urgent : root.accent
                opacity: v > 0 ? 1 : .25
              }
            }
          }
          MouseArea {
            id: statCpuMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.showTip(strings.t("system.title"), statCpu)
            onExited: root.hideTip(statCpu)
            onClicked: root.toggleSettingsMenu("system")
          }
        }

        Item {
          id: statRam
          width: (statRow.width - 36) / 4
          height: parent.height

          Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: 10
            color: root.chip
            opacity: statRamMouse.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
          }
          T { x: 0; y: 0; text: strings.t("system.memory"); font.pixelSize: 10 }
          DialNumber {
            anchors.right: parent.right
            anchors.top: parent.top
            text: root.memNow + "%"
            color: root.fg
            font: Qt.font({ family: Style.font.family, pixelSize: 11, bold: true })
          }
          Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 12 }
            height: 8
            radius: 4
            color: root.chip
            Rectangle {
              height: parent.height
              radius: 4
              color: root.memNow > 85 ? root.urgent : root.accent
              width: parent.width * root.memNow / 100
              Behavior on width { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
            }
          }
          MouseArea {
            id: statRamMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.showTip(strings.t("system.title"), statRam)
            onExited: root.hideTip(statRam)
            onClicked: root.toggleSettingsMenu("system")
          }
        }

        Item {
          id: statTemp
          width: (statRow.width - 36) / 4
          height: parent.height

          Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: 10
            color: root.chip
            opacity: statTempMouse.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
          }
          T { x: 0; y: 0; text: strings.t("system.temperature"); font.pixelSize: 10 }
          DialNumber {
            anchors.right: parent.right
            anchors.top: parent.top
            text: root.tempNow >= 0 ? root.tempNow.toFixed(1) + "°C" : "—"
            color: root.tempNow >= 85 ? root.urgent : root.tempNow >= 72 ? root.orange : root.fg
            font: Qt.font({ family: Style.font.family, pixelSize: 11, bold: true })
          }
          Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 12 }
            height: 8
            radius: 4
            color: root.chip
            Rectangle {
              height: parent.height
              radius: 4
              color: root.tempNow >= 85 ? root.urgent : root.tempNow >= 72 ? root.orange : root.accent
              width: parent.width * Math.max(0, Math.min(1, Math.max(0, root.tempNow) / 100))
              Behavior on width { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
            }
          }
          MouseArea {
            id: statTempMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.showTip(strings.t("system.title") + (root.tempLabel !== "" ? " · " + root.tempLabel : ""), statTemp)
            onExited: root.hideTip(statTemp)
            onClicked: root.toggleSettingsMenu("system")
          }
        }

        Item {
          id: statNet
          width: (statRow.width - 36) / 4
          height: parent.height

          Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: 10
            color: root.chip
            opacity: statNetMouse.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
          }
          T { x: 0; y: 0; text: "NET"; font.pixelSize: 10 }
          Column {
            anchors { right: parent.right; bottom: parent.bottom }
            spacing: 3
            DialNumber { anchors.right: parent.right; text: "↓ " + root.rate(root.rxRate); color: root.fg; font: Qt.font({ family: Style.font.family, pixelSize: 10 }) }
            DialNumber { anchors.right: parent.right; text: "↑ " + root.rate(root.txRate); color: root.dim; font: Qt.font({ family: Style.font.family, pixelSize: 10 }) }
          }
          MouseArea {
            id: statNetMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.showTip(strings.t("system.title"), statNet)
            onExited: root.hideTip(statNet)
            onClicked: root.toggleSettingsMenu("system")
          }
        }
      }
    }
  }

  // Bottom card: pill opacity and the Liquid Glass switch.
  GlassCard {
    id: controlsCard
    x: 16
    y: statsCard.y + statsCard.height + 8
    width: parent.width - 32
    height: 72
    radius: 18
    tintAlpha: 0.052
    sheen: 0.70
    rim: 0.78
    depth: 0.9

    SliderRow {
      id: opacityRow
      x: 10
      y: 8
      width: parent.width - 20
      height: 28
      glyph: "󰧟"
      label: strings.t("appearance.opacity")
      value: Math.max(.3, Math.min(1, root.bodyOpacity))
      minimum: .3
      maximum: 1
      stepSize: .01
      readout: Math.round(root.bodyOpacity * 100) + "%"
      dimmed: root.liquidGlassEnabled
      locked: root.liquidGlassEnabled
      rowTip: root.liquidGlassEnabled ? strings.t("appearance.opacityLockedTip") : strings.t("appearance.opacityTip")
      onMoved: function(v) {
        if (!root.liquidGlassEnabled) root.dragOpacity = v
      }
      onReleased: function(v) {
        if (!root.liquidGlassEnabled) {
          root.dragOpacity = v
          root.saveOpacity(v)
        }
      }
    }

    Item {
      id: liquidRow
      x: 10
      y: 40
      width: parent.width - 20
      height: 28

      G {
        x: 0
        width: 22
        anchors.verticalCenter: parent.verticalCenter
        text: "󰆧"
        color: root.fg
        font.pixelSize: 15
      }
      T {
        x: 30
        anchors.verticalCenter: parent.verticalCenter
        text: strings.t("appearance.liquidGlass")
        color: root.fg
        font.pixelSize: 10
      }
      T {
        anchors { right: liquidToggle.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: root.liquidGlassEnabled ? strings.t("appearance.liquidGlassOn") : strings.t("appearance.liquidGlassOff")
        color: root.liquidGlassEnabled ? root.accent : root.dim
        font.pixelSize: 9
      }
      TogglePill {
        id: liquidToggle
        z: 2
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        checked: root.liquidGlassEnabled
        accentColor: root.accent
        ink: root.fg
        onToggled: root.toggleLiquidGlass()
      }
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.showTip(strings.t("appearance.liquidGlassTip"), liquidRow)
        onExited: root.hideTip(liquidRow)
        onClicked: liquidToggle.activate()
      }
    }
  }

  // Three-dot accordion with the remaining tools and status toggles.
  GlassAccordion {
    id: moreAccordion
    x: 16
    y: controlsCard.y + controlsCard.height + 8
    width: parent.width - 32
    expanded: root.systemMoreOpen

    Grid {
      id: systemMoreGrid
      width: parent.width
      height: 124
      columns: 2
      columnSpacing: 6
      rowSpacing: 4

      Repeater {
        model: islandPart.moreRows
        delegate: GlassListRow {
          required property var modelData
          width: (systemMoreGrid.width - systemMoreGrid.columnSpacing) / 2
          glyph: modelData.glyph
          label: modelData.label
          toggle: modelData.toggle === true
          checked: modelData.on === true
          showArrow: modelData.toggle !== true
          active: modelData.urgent === true && modelData.on === true
          ink: modelData.urgent === true && modelData.on === true ? root.urgent : root.fg
          accent: modelData.urgent === true && modelData.on === true ? root.urgent : root.accent
          tip: modelData.label
          onToggled: root.pressStatus(modelData.kind)
          onHit: islandPart.runAction(modelData.action)
        }
      }
    }
  }
}
