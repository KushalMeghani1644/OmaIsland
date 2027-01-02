import QtQuick
import qs.Commons
import "ui"
Item {
  id: islandPart
  property var island: null
  property var root: island
  property var strings: root ? root.stringsObj : null
  property string pendingHoverKey: ""
  property var cardRegistry: ({})
  property var stackCardRegistry: ({})

  Component.onCompleted: {
    if (island) {
      island.notificationInput = notificationInput
      island.notificationMenuList = notificationList
    }
  }

  function registerCard(key, item) {
    if (!key || !item) return
    cardRegistry[String(key)] = item
  }

  function unregisterCard(key, item) {
    if (!key) return
    var k = String(key)
    if (cardRegistry[k] === item) delete cardRegistry[k]
  }

  function registerStackCard(groupKey, item) {
    if (!groupKey || !item) return
    stackCardRegistry[String(groupKey)] = item
  }

  function unregisterStackCard(groupKey, item) {
    if (!groupKey) return
    var k = String(groupKey)
    if (stackCardRegistry[k] === item) delete stackCardRegistry[k]
  }

  function burstClipFor(pt, bh) {
    if (!notificationList || !burstLayer) return null
    var listPos = notificationList.mapToItem(burstLayer, 0, 0)
    var viewTop = listPos.y
    var viewBottom = listPos.y + notificationList.height
    if (pt.y + bh <= viewTop + 0.5 || pt.y >= viewBottom - 0.5) return null
    var top = Math.max(0, viewTop)
    var bottom = Math.min(burstLayer.height, viewBottom)
    if (bottom - top < 2) return null
    return { left: 0, top: top, right: burstLayer.width, bottom: bottom }
  }

  function spawnFallbackBurst() {
    if (!burstLayer || !notificationList || Style.duration(100) <= 0) return
    var listPos = notificationList.mapToItem(burstLayer, 0, 0)
    var bw = Math.max(160, notificationList.width - 24)
    var bh = 86
    var bx = listPos.x + 12
    var by = listPos.y + Math.max(8, (notificationList.height - bh) / 2)
    var clip = burstClipFor({ x: bx, y: by }, bh)
    if (!clip) return
    spawnDissolveSlide(bx, by, bw, bh, null, 0, clip)
  }

  function spawnDissolveSlide(bx, by, bw, bh, rowObj, baseDelay, clipRect) {
    if (!burstLayer || Style.duration(100) <= 0) return
    if (bw <= 0 || bh <= 0) return
    var clip = clipRect || burstClipFor({ x: bx, y: by }, bh)
    if (!clip) return
    var seed = Math.random() * 100.0 + 1.0
    var rowSummary = rowObj ? String(rowObj.summary || rowObj.app || "") : ""
    var rowBody = rowObj ? String(rowObj.bodyLine || rowObj.body || "") : ""
    var rowApp = rowObj ? String(rowObj.app || "") : ""
    var rowMetaParts = []
    if (rowApp !== "") rowMetaParts.push(rowApp)
    var rowWhen = rowObj ? String(rowObj.closedText || rowObj.timeText || "") : ""
    if (rowWhen !== "") rowMetaParts.push(rowWhen)
    var rowGlyph = rowObj && rowObj.glyph ? String(rowObj.glyph) : (rowApp !== "" ? rowApp.charAt(0).toUpperCase() : "󰂚")
    var rowIcon = root && rowObj ? root.notificationRowIconSource(rowObj) : ""
    var rowDeeds = rowObj && rowObj.deeds ? rowObj.deeds : []
    var rowUrgent = !!(rowObj && Number(rowObj.urgency) === 2)

    dissolveComponent.createObject(burstLayer, {
      startX: bx,
      startY: by,
      fullW: bw,
      fullH: bh,
      clipL: clip.left,
      clipT: clip.top,
      clipR: clip.right,
      clipB: clip.bottom,
      delay: Math.max(0, Math.round(baseDelay)),
      dur: Math.max(260, Style.duration(680)),
      seedVal: seed,
      gSummary: rowSummary,
      gMeta: rowMetaParts.join(" · "),
      gBody: rowBody,
      gGlyph: rowGlyph,
      gIcon: rowIcon,
      gDeeds: rowDeeds,
      gUrgent: rowUrgent
    })
  }

  function visibleOnBurst(item) {
    if (!item || !burstLayer) return false
    var node = item
    while (node && node !== islandPart) {
      if (!node.visible || node.opacity < 0.2) return false
      node = node.parent
    }
    return node === islandPart
  }

  function spawnDeleteBurst(key) {
    if (!burstLayer || Style.duration(100) <= 0) return
    var item = cardRegistry[String(key || "")]
    if (item && visibleOnBurst(item) && item.width > 0 && item.height > 0) {
      var pt = item.mapToItem(burstLayer, 0, 0)
      var clip = burstClipFor(pt, item.height)
      if (clip) {
        spawnDissolveSlide(pt.x, pt.y, item.width, item.height, item.row, 0, clip)
        return
      }
    }
    spawnFallbackBurst()
  }

  function spawnClearBurst() {
    if (!burstLayer || Style.duration(100) <= 0) return
    var targets = []
    var seen = ({})
    var mapList = [cardRegistry, stackCardRegistry]
    for (var m = 0; m < mapList.length; m++) {
      var map = mapList[m]
      for (var k in map) {
        var item = map[k]
        if (!item || item.live === true || !visibleOnBurst(item) || item.width <= 0 || item.height <= 0) continue
        var pt = item.mapToItem(burstLayer, 0, 0)
        var clip = burstClipFor(pt, item.height)
        if (!clip) continue
        var sig = Math.round(pt.y / 8) + ":" + Math.round(pt.x / 8)
        if (seen[sig]) continue
        seen[sig] = true
        targets.push({ x: pt.x, y: pt.y, w: item.width, h: item.height, row: item.row, clip: clip })
      }
    }
    targets.sort(function(a, b) { return a.y - b.y })
    if (targets.length === 0) {
      spawnFallbackBurst()
      return
    }
    var limit = Math.min(targets.length, 4)
    for (var i = 0; i < limit; i++) {
      var t = targets[i]
      spawnDissolveSlide(t.x, t.y, t.w, t.h, t.row, i * 70, t.clip)
    }
  }

  Connections {
    target: root
    function onNotificationDeleteBurst(key) { islandPart.spawnDeleteBurst(key) }
    function onNotificationClearBurst() { islandPart.spawnClearBurst() }
    function onConfirmOpenChanged() {
      if (root.confirmOpen) {
        hoverExpandTimer.stop()
        islandPart.pendingHoverKey = ""
      }
    }
  }

  Component {
    id: dissolveComponent
    Item {
      id: dissolve
      property real startX: 0
      property real startY: 0
      property real fullW: 400
      property real fullH: 90
      property real clipL: 0
      property real clipT: 0
      property real clipR: 99999
      property real clipB: 99999
      property real padLeft: 10
      property real padRight: 210
      property real padTop: 28
      property real padBottom: 28
      property int delay: 0
      property int dur: 680
      property real seedVal: 1.0
      property string gSummary: ""
      property string gMeta: ""
      property string gBody: ""
      property string gGlyph: "󰂚"
      property string gIcon: ""
      property var gDeeds: []
      property bool gUrgent: false
      property real uProgress: 0

      x: startX - padLeft
      y: startY - padTop
      width: fullW + padLeft + padRight
      height: fullH + padTop + padBottom

      // Pixel-faithful card snapshot rendered once into a GPU texture
      Rectangle {
        id: cardSnapshot
        x: dissolve.padLeft
        y: dissolve.padTop
        width: dissolve.fullW
        height: dissolve.fullH
        radius: 12
        color: Qt.rgba(0.035, 0.046, 0.068, 0.20)
        border.width: 1
        border.color: dissolve.gUrgent
          ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.45)
          : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)

        Column {
          x: 12
          y: 11
          width: parent.width - 24
          spacing: 7
          Item {
            width: parent.width
            height: 34
            Rectangle {
              width: 34
              height: 34
              radius: 10
              color: "transparent"
              anchors.verticalCenter: parent.verticalCenter
              GlassSurface {
                anchors.fill: parent; radius: 10
                tintAlpha: 0.070; sheen: 0.66; rim: 0.72; depth: 0.85
              }
              Image {
                id: snapIconImg
                anchors.centerIn: parent
                width: 22
                height: 22
                source: dissolve.gIcon
                sourceSize: Qt.size(44, 44)
                fillMode: Image.PreserveAspectFit
                visible: status === Image.Ready
                smooth: true
              }
              G {
                visible: snapIconImg.status !== Image.Ready
                anchors.centerIn: parent
                text: dissolve.gGlyph
                color: dissolve.gUrgent ? root.urgent : root.fg
                font.pixelSize: 15
              }
            }
            Column {
              anchors { left: parent.left; leftMargin: 44; right: parent.right; verticalCenter: parent.verticalCenter }
              spacing: 2
              T {
                width: parent.width
                text: dissolve.gSummary
                elide: Text.ElideRight
                color: root.fg
                font.pixelSize: 12
                font.bold: true
              }
              T {
                width: parent.width
                visible: text !== ""
                text: dissolve.gMeta
                elide: Text.ElideRight
                color: root.dim
                font.pixelSize: 10
              }
            }
          }
          T {
            width: parent.width
            visible: text !== ""
            text: dissolve.gBody
            color: root.fg
            opacity: 0.82
            font.pixelSize: 11
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
          }
          Flow {
            visible: dissolve.gDeeds && dissolve.gDeeds.length > 0
            width: parent.width
            spacing: 6
            Repeater {
              model: dissolve.gDeeds ? dissolve.gDeeds : []
              delegate: Rectangle {
                required property var modelData
                width: snapDeedText.implicitWidth + 22
                height: 26
                radius: 13
                color: modelData.kind === "action" || modelData.kind === "code"
                  ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.84)
                  : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
                border.width: modelData.kind === "action" || modelData.kind === "code" ? 0 : 1
                border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.16)
                T {
                  id: snapDeedText
                  anchors.centerIn: parent
                  text: String(modelData.label || "")
                  color: modelData.kind === "action" || modelData.kind === "code" ? "#000000" : root.fg
                  font.pixelSize: 10
                  font.bold: modelData.kind === "action" || modelData.kind === "code"
                }
              }
            }
          }
        }
      }

      ShaderEffectSource {
        id: cardTex
        sourceItem: cardSnapshot
        hideSource: true
        live: true
        smooth: true
        textureSize: Qt.size(Math.max(2, Math.round(dissolve.fullW * 2)), Math.max(2, Math.round(dissolve.fullH * 2)))
      }

      ShaderEffect {
        id: dissolveEffect
        anchors.fill: parent
        property variant uSource: cardTex
        property real uProgress: dissolve.uProgress
        property real uCardW: dissolve.fullW
        property real uCardH: dissolve.fullH
        property real uTotalW: dissolve.width
        property real uTotalH: dissolve.height
        property real uPadLeft: dissolve.padLeft
        property real uPadTop: dissolve.padTop
        property real uClipL: dissolve.clipL - dissolve.x
        property real uClipT: dissolve.clipT - dissolve.y
        property real uClipR: dissolve.clipR - dissolve.x
        property real uClipB: dissolve.clipB - dissolve.y
        property real uSeed: dissolve.seedVal
        property color uAccent: root.accent
        fragmentShader: Qt.resolvedUrl("shaders/notif_dissolve.frag.qsb")
      }

      SequentialAnimation {
        running: true
        PauseAnimation { duration: dissolve.delay }
        NumberAnimation {
          target: dissolve
          property: "uProgress"
          from: 0
          to: 1
          duration: dissolve.dur
          easing.type: Easing.Linear
        }
        onFinished: dissolve.destroy()
      }
    }
  }

  Timer {
    id: hoverExpandTimer
    interval: 180
    repeat: false
    onTriggered: {
      if (islandPart.pendingHoverKey !== "" && root && !root.confirmOpen && root.settingsMenuOpen && root.settingsFocus === "notifications") {
        root.expandNotificationGroup(islandPart.pendingHoverKey)
      }
      islandPart.pendingHoverKey = ""
    }
  }

  component DeedButton: Rectangle {
    id: deedBtn
    property string label: ""
    property bool primary: false
    property bool danger: false
    signal hit
    width: deedLabel.width + 22
    height: 26
    radius: 13
    color: "transparent"
    border.width: 0
    scale: deedMouse.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(80) } }
    GlassSurface {
      anchors.fill: parent; radius: deedBtn.radius
      tint: deedBtn.primary ? root.accent : deedBtn.danger ? root.urgent : Qt.rgba(0.78, 0.86, 1.0, 1)
      tintAlpha: deedBtn.primary ? (deedMouse.containsMouse ? 0.56 : 0.42) : (deedMouse.containsMouse ? 0.20 : 0.105)
      sheen: deedMouse.containsMouse ? 1.10 : 0.92
      rim: deedMouse.containsMouse ? 1.08 : 0.94
      hover: deedMouse.containsMouse ? 1 : 0; depth: 0.90
    }
    Rectangle {
      anchors.fill: parent; radius: deedBtn.radius; color: "transparent"; border.width: 1
      border.color: deedBtn.primary
        ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, deedMouse.containsMouse ? 0.70 : 0.50)
        : deedBtn.danger ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.48) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, deedMouse.containsMouse ? 0.24 : 0.14)
    }
    T {
      id: deedLabel
      anchors.centerIn: parent
      width: Math.min(implicitWidth, 168)
      elide: Text.ElideRight
      text: deedBtn.label
      color: deedBtn.primary ? "#ffffff" : deedBtn.danger ? root.urgent : root.fg
      font.pixelSize: 10
      font.bold: deedBtn.primary
    }
    MouseArea {
      id: deedMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: deedBtn.hit()
    }
  }

  component NotifCard: Rectangle {
    id: card
    property var row: null
    property bool live: false
    property bool showGroupToggle: false
    property int stackCount: 0
    property bool stackedLook: false
    property string trackKey: ""
    property string trackStackKey: ""
    readonly property string iconSource: root && card.row ? root.notificationRowIconSource(card.row) : ""
    readonly property bool isUrgent: card.row && Number(card.row.urgency) === 2
    readonly property string metaText: {
      if (!card.row) return ""
      var parts = []
      var app = String(card.row.app || "")
      if (app !== "") parts.push(app)
      var when = card.live ? String(card.row.timeText || "") : String(card.row.closedText || card.row.timeText || "")
      if (when !== "") parts.push(when)
      if (!card.live && String(card.row.closed_reason || "") === "silenced") parts.push(strings.t("notifications.silenced"))
      return parts.join(" · ")
    }
    signal invokeDeed(int index)
    signal activateRow()
    signal dismissRow()
    signal deleteRow()
    signal toggleGroup()

    Component.onCompleted: {
      if (card.trackKey !== "") islandPart.registerCard(card.trackKey, card)
      if (card.trackStackKey !== "") islandPart.registerStackCard(card.trackStackKey, card)
    }
    onTrackKeyChanged: {
      if (card.trackKey !== "") islandPart.registerCard(card.trackKey, card)
    }
    onTrackStackKeyChanged: {
      if (card.trackStackKey !== "") islandPart.registerStackCard(card.trackStackKey, card)
    }
    Component.onDestruction: {
      if (card.trackKey !== "") islandPart.unregisterCard(card.trackKey, card)
      if (card.trackStackKey !== "") islandPart.unregisterStackCard(card.trackStackKey, card)
    }

    width: parent ? parent.width : 0
    height: cardBody.implicitHeight + 22
    radius: 12
    color: "transparent"
    border.width: 0

    GlassSurface {
      anchors.fill: parent; radius: card.radius
      tint: card.isUrgent ? root.urgent : Qt.rgba(0.78, 0.86, 1.0, 1)
      tintAlpha: card.isUrgent ? (cardHover.hovered ? 0.22 : 0.15) : (cardHover.hovered ? 0.135 : card.stackedLook ? 0.095 : 0.070)
      sheen: cardHover.hovered ? 1.0 : 0.76
      rim: cardHover.hovered ? 1.0 : 0.80
      hover: cardHover.hovered ? 1 : 0; depth: 0.90
    }
    Rectangle {
      anchors.fill: parent; radius: card.radius; color: "transparent"; border.width: 1
      border.color: card.isUrgent
        ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.45)
        : cardHover.hovered
          ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.20)
          : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, card.stackedLook ? 0.15 : 0.085)
    }

    HoverHandler { id: cardHover }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton
      hoverEnabled: true
      cursorShape: card.showGroupToggle || card.live ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: {
        if (card.showGroupToggle) card.toggleGroup()
        else if (card.live) card.activateRow()
      }
    }

    Column {
      id: cardBody
      x: 12
      y: 11
      width: parent.width - 24
      spacing: 7

      Item {
        width: parent.width
        height: Math.max(34, titleColumn.implicitHeight)

        Rectangle {
          width: 34
          height: 34
          radius: 10
          color: "transparent"
          anchors.verticalCenter: parent.verticalCenter
          GlassSurface {
            anchors.fill: parent; radius: 10
            tintAlpha: 0.070; sheen: 0.66; rim: 0.72; depth: 0.85
          }
          Image {
            id: cardIconImg
            anchors.centerIn: parent
            width: 22
            height: 22
            source: card.iconSource
            sourceSize: Qt.size(44, 44)
            fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready
            smooth: true
          }
          G {
            visible: cardIconImg.status !== Image.Ready
            anchors.centerIn: parent
            text: card.row && card.row.glyph ? card.row.glyph : (card.row && card.row.app ? String(card.row.app).charAt(0).toUpperCase() : "󰂚")
            color: card.isUrgent ? root.urgent : root.fg
            font.pixelSize: card.row && card.row.glyph ? 17 : 15
            font.bold: !(card.row && card.row.glyph)
          }
        }

        Column {
          id: titleColumn
          anchors {
            left: parent.left
            leftMargin: 44
            right: titleActions.left
            rightMargin: 8
            verticalCenter: parent.verticalCenter
          }
          spacing: 2

          T {
            width: parent.width
            text: card.row ? (card.row.summary || card.row.app || strings.t("notifications.title")) : ""
            elide: Text.ElideRight
            color: root.fg
            font.pixelSize: 12
            font.bold: true
          }

          Row {
            width: parent.width
            spacing: 6
            T {
              width: Math.min(implicitWidth, Math.max(40, parent.width - (urgentTag.visible ? urgentTag.implicitWidth + 6 : 0)))
              text: card.metaText
              elide: Text.ElideRight
              color: root.dim
              font.pixelSize: 10
            }
            T {
              id: urgentTag
              visible: card.isUrgent
              text: strings.t("notifications.urgent")
              color: root.urgent
              font.pixelSize: 10
              font.bold: true
            }
          }
        }

        Row {
          id: titleActions
          anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          spacing: 4

          Rectangle {
            visible: card.stackCount > 1 && card.stackedLook
            width: moreBadgeText.implicitWidth + 12
            height: 20
            radius: 10
            color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
            border.width: 1
            border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.30)
            anchors.verticalCenter: parent.verticalCenter
            DialNumber {
              id: moreBadgeText
              anchors.centerIn: parent
              text: "+" + String(card.stackCount - 1)
              color: root.accent
              font: Qt.font({ family: Style.font.family, pixelSize: 9, bold: true })
            }
          }

          IconBtn {
            visible: card.live
            box: 24
            glyph: "󰅖"
            ink: root.dim
            tip: strings.t("notifications.dismiss")
            anchors.verticalCenter: parent.verticalCenter
            onHit: card.dismissRow()
          }

          IconBtn {
            visible: !card.live && !card.showGroupToggle && cardHover.hovered
            box: 24
            glyph: "󰆴"
            ink: root.dim
            tip: strings.t("notifications.deleteTip")
            anchors.verticalCenter: parent.verticalCenter
            onHit: card.deleteRow()
          }
        }
      }

      T {
        width: parent.width
        visible: text !== ""
        text: card.row ? (card.row.bodyLine || card.row.body || "") : ""
        color: root.fg
        opacity: 0.82
        font.pixelSize: 11
        wrapMode: Text.Wrap
        maximumLineCount: card.stackedLook ? 2 : 4
        elide: Text.ElideRight
      }

      Flow {
        visible: card.row && card.row.deeds && card.row.deeds.length > 0
        width: parent.width
        spacing: 6
        Repeater {
          model: card.row && card.row.deeds ? card.row.deeds : []
          delegate: DeedButton {
            required property var modelData
            label: String(modelData.label || "")
            primary: modelData.kind === "action" || modelData.kind === "code"
            onHit: card.invokeDeed(Number(modelData.index))
          }
        }
      }
    }
  }

  Item {
    anchors.fill: parent
    opacity: root.settingsMenuOpen && root.settingsFocus === "notifications" ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }

    // Header
    Item {
      x: 20
      y: 16
      width: parent.width - 40
      height: 36

      G {
        id: notifGlyph
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: root.settingsGlyph
        font.pixelSize: 23
      }

      Row {
        id: notifHeaderActions
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 6

        RoundChip {
          box: 28
          glyph: root.notificationDnd ? "󰂛" : "󰂚"
          active: root.notificationDnd
          activeFill: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
          ink: root.notificationDnd ? root.accent : root.dim
          tip: root.notificationDnd ? strings.t("notifications.dndOn") : strings.t("notifications.dndOff")
          anchors.verticalCenter: parent.verticalCenter
          onHit: root.toggleNotificationDnd()
        }

        IconBtn {
          visible: root.notificationHistory.length > 0
          box: 28
          glyph: "󰆴"
          ink: root.dim
          tip: strings.t("notifications.clear")
          anchors.verticalCenter: parent.verticalCenter
          onHit: root.requestNotificationClear()
        }

        IconBtn {
          box: 28
          glyph: "󰅖"
          ink: root.dim
          anchors.verticalCenter: parent.verticalCenter
          onHit: root.closeSettingsMenu()
        }
      }

      Column {
        anchors {
          left: notifGlyph.right
          leftMargin: 12
          right: notifHeaderActions.left
          rightMargin: 12
          verticalCenter: parent.verticalCenter
        }
        spacing: 1

        T {
          width: parent.width
          text: root.settingsTitle
          elide: Text.ElideRight
          color: root.fg
          font.pixelSize: 15
          font.bold: true
        }

        T {
          width: parent.width
          text: root.settingsStatus
          elide: Text.ElideRight
          color: root.dim
          font.pixelSize: 11
        }
      }
    }

    // Search
    Rectangle {
      id: searchBox
      x: 20
      y: 60
      width: parent.width - 40
      height: 34
      radius: 10
      color: "transparent"
      border.width: 0
      GlassSurface {
        anchors.fill: parent; radius: searchBox.radius
        tintAlpha: notificationInput.activeFocus ? 0.10 : 0.060
        sheen: notificationInput.activeFocus ? 0.95 : 0.68
        rim: notificationInput.activeFocus ? 1.05 : 0.72
        hover: notificationInput.activeFocus ? 1 : 0; depth: 0.8
      }
      Rectangle {
        anchors.fill: parent; radius: searchBox.radius; color: "transparent"; border.width: 1
        border.color: notificationInput.activeFocus ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.50) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.10)
      }

      G {
        id: searchGlyph
        anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter }
        text: "󰍉"
        color: root.dim
        font.pixelSize: 15
      }

      TextInput {
        id: notificationInput
        anchors {
          left: searchGlyph.right
          leftMargin: 8
          right: searchClear.left
          rightMargin: 6
          verticalCenter: parent.verticalCenter
        }
        height: 28
        verticalAlignment: TextInput.AlignVCenter
        color: root.fg
        selectionColor: root.accent
        selectedTextColor: "#000000"
        font.family: Style.font.family
        font.pixelSize: 12
        selectByMouse: true
        clip: true
        readOnly: root.confirmOpen
        focus: root.settingsMenuOpen && root.settingsFocus === "notifications"
        onTextChanged: { if (root.notificationQuery !== text) root.setNotificationQuery(text) }
        Keys.onPressed: function(event) { root.handleNotificationKey(event) }
      }

      T {
        anchors.fill: notificationInput
        verticalAlignment: Text.AlignVCenter
        visible: !notificationInput.text && !notificationInput.preeditText
        text: strings.t("notifications.search")
        color: root.dim
        font.pixelSize: 12
        elide: Text.ElideRight
      }

      IconBtn {
        id: searchClear
        visible: root.notificationQuery !== ""
        box: 26
        glyph: "󰅖"
        ink: root.dim
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        onHit: {
          root.setNotificationQuery("")
          if (notificationInput) notificationInput.forceActiveFocus()
        }
      }
    }

    // List body
    Item {
      id: bodyArea
      x: 20
      y: 104
      width: parent.width - 40
      height: parent.height - 120

      Flickable {
        id: notificationList
        anchors { fill: parent; rightMargin: scrollBar.visible ? 8 : 0 }
        contentWidth: width
        contentHeight: listColumn.implicitHeight + 6
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Column {
          id: listColumn
          width: notificationList.width
          spacing: 10

          // Live section
          Item {
            width: parent.width
            height: liveHeader.implicitHeight
            visible: root.notificationLiveRows.length > 0
            T {
              id: liveHeader
              width: parent.width
              text: strings.t("notifications.liveHeader")
              color: root.dim
              font.pixelSize: 9
              font.bold: true
              font.letterSpacing: 1.1
            }
          }

          Repeater {
            model: root.notificationLiveRows
            delegate: NotifCard {
              required property var modelData
              row: modelData
              live: true
              trackKey: String(modelData.key || "")
              onInvokeDeed: function(index) { root.invokeLiveNotification(modelData.key, index) }
              onActivateRow: root.activateLiveNotification(modelData.key)
              onDismissRow: root.dismissLiveNotification(modelData.key)
            }
          }

          // History section
          Item {
            width: parent.width
            height: histHeader.implicitHeight
            visible: root.notificationHistoryGroups.length > 0
            T {
              id: histHeader
              width: parent.width
              text: strings.t("notifications.historyHeader")
              color: root.dim
              font.pixelSize: 9
              font.bold: true
              font.letterSpacing: 1.1
            }
          }

          Repeater {
            model: root.notificationHistoryGroups
            delegate: Item {
              id: groupItem
              required property var modelData
              property var group: modelData
              readonly property bool isMulti: group.count > 1
              readonly property bool isSearching: root.notificationQuery.trim() !== ""
              readonly property bool isPinned: (root.notificationExpanded || []).indexOf(group.key) >= 0
              readonly property bool isHoveredOpen: isMulti && root.notificationHoverGroup === group.key && root.notificationSuppressedHoverGroup !== group.key
              readonly property bool isExpanded: !isMulti || isSearching || isPinned || isHoveredOpen
              readonly property string groupIconSource: root ? root.notificationRowIconSource(group.displayRows.length > 0 ? group.displayRows[0] : group) : ""

              width: listColumn.width
              height: groupColumn.implicitHeight

              HoverHandler {
                id: groupHover
                enabled: groupItem.isMulti && !groupItem.isSearching && !root.confirmOpen
                onHoveredChanged: {
                  if (root.confirmOpen) return
                  if (hovered) {
                    if (!groupItem.isPinned && !toggleBtnMouse.containsMouse && root.notificationSuppressedHoverGroup !== groupItem.group.key) {
                      islandPart.pendingHoverKey = groupItem.group.key
                      hoverExpandTimer.restart()
                    }
                  } else {
                    if (islandPart.pendingHoverKey === groupItem.group.key) {
                      hoverExpandTimer.stop()
                      islandPart.pendingHoverKey = ""
                    }
                    // Only clear suppression on leave; keep expanded stacks open until the user clicks Collapse.
                    root.clearNotificationHoverGroup(groupItem.group.key)
                  }
                }
              }

              Column {
                id: groupColumn
                width: parent.width
                spacing: 6

                // Stack header — shown only for multi-notification stacks
                Rectangle {
                  visible: groupItem.isMulti
                  width: parent.width
                  height: 30
                  radius: 8
                  color: groupHeaderMouse.containsMouse ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06) : "transparent"

                  MouseArea {
                    id: groupHeaderMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                      if (islandPart.pendingHoverKey === groupItem.group.key) {
                        hoverExpandTimer.stop()
                        islandPart.pendingHoverKey = ""
                      }
                      root.toggleNotificationGroup(groupItem.group.key, groupItem.isExpanded)
                    }
                  }

                  Row {
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Item {
                      width: 16
                      height: 16
                      anchors.verticalCenter: parent.verticalCenter
                      Image {
                        id: groupIconImg
                        anchors.fill: parent
                        source: groupItem.groupIconSource
                        sourceSize: Qt.size(32, 32)
                        fillMode: Image.PreserveAspectFit
                        visible: status === Image.Ready
                        smooth: true
                      }
                      G {
                        visible: groupIconImg.status !== Image.Ready
                        anchors.centerIn: parent
                        text: groupItem.group.glyph !== "" ? groupItem.group.glyph : "󰂚"
                        color: root.dim
                        font.pixelSize: 13
                      }
                    }

                    T {
                      text: groupItem.group.app || groupItem.group.source || strings.t("notifications.title")
                      color: root.fg
                      font.pixelSize: 12
                      font.bold: true
                      anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                      width: groupBadge.implicitWidth + 12
                      height: 18
                      radius: 9
                      color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.11)
                      anchors.verticalCenter: parent.verticalCenter
                      DialNumber {
                        id: groupBadge
                        anchors.centerIn: parent
                        text: String(groupItem.group.count)
                        color: root.fg
                        font: Qt.font({ family: Style.font.family, pixelSize: 10, bold: true })
                      }
                    }
                  }

                  // Explicit Show all / Collapse pill button
                  Rectangle {
                    visible: !groupItem.isSearching
                    anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
                    width: toggleRow.implicitWidth + 16
                    height: 24
                    radius: 12
                    color: "transparent"
                    border.width: 0
                    GlassSurface {
                      anchors.fill: parent; radius: 12
                      tintAlpha: toggleBtnMouse.containsMouse ? 0.125 : 0.060
                      sheen: toggleBtnMouse.containsMouse ? 0.95 : 0.68
                      rim: toggleBtnMouse.containsMouse ? 0.95 : 0.72
                      hover: toggleBtnMouse.containsMouse ? 1 : 0; depth: 0.85
                    }
                    Rectangle {
                      anchors.fill: parent; radius: 12; color: "transparent"; border.width: 1
                      border.color: toggleBtnMouse.containsMouse ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.22) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)
                    }

                    Row {
                      id: toggleRow
                      anchors.centerIn: parent
                      spacing: 4
                      T {
                        text: groupItem.isExpanded ? strings.t("notifications.collapse") : strings.t("notifications.expand")
                        color: root.fg
                        font.pixelSize: 10
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                      }
                      G {
                        text: "󰅀"
                        color: root.dim
                        font.pixelSize: 12
                        anchors.verticalCenter: parent.verticalCenter
                        rotation: groupItem.isExpanded ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }
                      }
                    }

                    MouseArea {
                      id: toggleBtnMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onEntered: {
                        if (islandPart.pendingHoverKey === groupItem.group.key) {
                          hoverExpandTimer.stop()
                          islandPart.pendingHoverKey = ""
                        }
                      }
                      onClicked: {
                        if (islandPart.pendingHoverKey === groupItem.group.key) {
                          hoverExpandTimer.stop()
                          islandPart.pendingHoverKey = ""
                        }
                        root.toggleNotificationGroup(groupItem.group.key, groupItem.isExpanded)
                      }
                    }
                  }
                }

                // Animated stack body (crossfades and smoothly resizes between deck and expanded fan-out)
                Item {
                  id: stackBody
                  width: parent.width
                  height: groupItem.isExpanded ? expandedRow.implicitHeight : collapsedDeck.implicitHeight
                  clip: true
                  Behavior on height {
                    NumberAnimation { duration: Style.duration(230); easing.type: Easing.OutCubic }
                  }

                  // Expanded stack (or single notification)
                  Item {
                    id: expandedRow
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    implicitHeight: expandedColumn.implicitHeight
                    y: groupItem.isExpanded ? 0 : -10
                    opacity: groupItem.isExpanded ? 1 : 0
                    enabled: groupItem.isExpanded
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }

                    Rectangle {
                      visible: groupItem.isMulti
                      x: 5
                      y: 4
                      width: 2
                      height: Math.max(0, expandedColumn.implicitHeight - 8)
                      radius: 1
                      color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
                    }

                    Column {
                      id: expandedColumn
                      x: groupItem.isMulti ? 15 : 0
                      width: parent.width - (groupItem.isMulti ? 15 : 0)
                      spacing: 7
                      Repeater {
                        model: groupItem.group.displayRows
                        delegate: NotifCard {
                          required property var modelData
                          required property int index
                          row: modelData
                          live: false
                          trackKey: String(modelData.key || "")
                          opacity: groupItem.isExpanded ? 1 : 0
                          transform: Translate {
                            y: groupItem.isExpanded ? 0 : -Math.min(index, 4) * 14
                            Behavior on y {
                              NumberAnimation {
                                duration: Style.duration(200 + Math.min(index, 4) * 35)
                                easing.type: Easing.OutCubic
                              }
                            }
                          }
                          Behavior on opacity {
                            NumberAnimation {
                              duration: Style.duration(180 + Math.min(index, 4) * 35)
                              easing.type: Easing.OutCubic
                            }
                          }
                          onInvokeDeed: function(idx) { root.invokeHistoryNotification(modelData.key, idx) }
                          onDeleteRow: root.requestNotificationDelete(modelData.key)
                          onActivateRow: { if (modelData.deeds && modelData.deeds.length > 0) root.invokeHistoryNotification(modelData.key, 0) }
                        }
                      }
                    }
                  }

                  // Collapsed stacked deck preview
                  Item {
                    id: collapsedDeck
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    implicitHeight: groupItem.isMulti ? collapsedCard.height + (groupItem.group.count > 2 ? 16 : 9) : 0
                    opacity: groupItem.isMulti && !groupItem.isExpanded ? 1 : 0
                    scale: groupItem.isMulti && !groupItem.isExpanded ? 1 : 0.97
                    enabled: groupItem.isMulti && !groupItem.isExpanded
                    visible: groupItem.isMulti && opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

                    // 3rd card peeking beneath
                    Item {
                      visible: groupItem.group.count > 2
                      z: 1
                      x: 20
                      y: collapsedCard.height
                      width: Math.max(0, parent.width - 40)
                      height: 16
                      clip: true
                      Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 24; radius: 12; color: "transparent"
                        GlassSurface {
                          anchors.fill: parent; radius: 12
                          tint: Qt.rgba(0.34, 0.40, 0.52, 1)
                          tintAlpha: 0.32; sheen: 0.44; rim: 0.62; depth: 1.0
                        }
                        Rectangle {
                          anchors.fill: parent; radius: 12; color: "transparent"; border.width: 1
                          border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.15)
                        }
                      }
                    }

                    // 2nd card peeking beneath
                    Item {
                      visible: groupItem.group.count > 1
                      z: 2
                      x: 10
                      y: collapsedCard.height
                      width: Math.max(0, parent.width - 20)
                      height: 9
                      clip: true
                      Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 24; radius: 12; color: "transparent"
                        GlassSurface {
                          anchors.fill: parent; radius: 12
                          tint: Qt.rgba(0.34, 0.40, 0.52, 1)
                          tintAlpha: 0.40; sheen: 0.56; rim: 0.78; depth: 1.05
                        }
                        Rectangle {
                          anchors.fill: parent; radius: 12; color: "transparent"; border.width: 1
                          border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)
                        }
                      }
                    }

                    NotifCard {
                      id: collapsedCard
                      z: 3
                      width: parent.width
                      row: groupItem.group.displayRows.length > 0 ? groupItem.group.displayRows[0] : null
                      showGroupToggle: true
                      stackCount: groupItem.group.count
                      stackedLook: true
                      trackStackKey: String(groupItem.group.key || "")
                      onActivateRow: {
                        if (islandPart.pendingHoverKey === groupItem.group.key) {
                          hoverExpandTimer.stop()
                          islandPart.pendingHoverKey = ""
                        }
                        root.toggleNotificationGroup(groupItem.group.key, false)
                      }
                      onToggleGroup: {
                        if (islandPart.pendingHoverKey === groupItem.group.key) {
                          hoverExpandTimer.stop()
                          islandPart.pendingHoverKey = ""
                        }
                        root.toggleNotificationGroup(groupItem.group.key, false)
                      }
                      onInvokeDeed: function(idx) {
                        if (groupItem.group.displayRows.length > 0) {
                          root.invokeHistoryNotification(groupItem.group.displayRows[0].key, idx)
                        }
                      }
                    }
                  }
                }
              }
            }
          }

          // Empty state
          Item {
            width: parent.width
            height: emptyState.implicitHeight
            readonly property bool emptyActive: root.notificationLiveRows.length === 0 && root.notificationHistoryGroups.length === 0
            visible: emptyActive || opacity > 0.01
            opacity: emptyActive ? 1 : 0
            scale: emptyActive ? 1 : 0.92
            Behavior on opacity {
              SequentialAnimation {
                PauseAnimation { duration: Style.duration(120) }
                NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic }
              }
            }
            Behavior on scale {
              NumberAnimation { duration: Style.duration(300); easing.type: Easing.OutCubic }
            }
            Column {
              id: emptyState
              width: parent.width
              spacing: 10
              topPadding: 72
              G {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "󰂚"
                color: root.accent
                opacity: 0.8
                font.pixelSize: 34
              }
              T {
                width: parent.width - 48
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: root.notificationEmptyText
                color: root.fg
                opacity: 0.72
                font.pixelSize: 12
                wrapMode: Text.WordWrap
              }
            }
          }
        }
      }

      // Subtle scrollbar indicator
      Rectangle {
        id: scrollBar
        visible: notificationList.contentHeight > notificationList.height + 2
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 3
        radius: 1.5
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08)
        Rectangle {
          width: parent.width
          radius: parent.radius
          color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.28)
          height: Math.max(24, parent.height * (notificationList.height / Math.max(1, notificationList.contentHeight)))
          y: Math.min(
            parent.height - height,
            Math.max(0, (notificationList.contentY / Math.max(1, notificationList.contentHeight - notificationList.height)) * (parent.height - height))
          )
        }
      }

      // Overlay layer for playful dot-dissolve burst particles
      Item {
        id: burstLayer
        anchors.fill: parent
        z: 50
        enabled: false
        clip: false
      }
    }
  }
}
