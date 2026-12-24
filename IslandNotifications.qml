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

  function dotColor(index) {
    if (!root) return "#ffffff"
    var pick = index % 6
    if (pick === 0 || pick === 3) return root.accent
    if (pick === 1 || pick === 4) return Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.90)
    if (pick === 2) return Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.58)
    return Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.88)
  }

  function spawnDissolveSlide(bx, by, bw, bh, rowObj, baseDelay) {
    if (!burstLayer || Style.duration(100) <= 0) return
    if (bw <= 0 || bh <= 0) return
    var topY = Math.max(-6, by)
    var botY = Math.min(burstLayer.height + 6, by + bh)
    var visH = botY - topY
    if (visH <= 8) return

    var sweepDur = Math.max(160, Style.duration(360))
    var slideDist = bw * 0.36
    var wipeDist = bw * 0.92
    var rowSummary = rowObj ? String(rowObj.summary || rowObj.app || "") : ""
    var rowBody = rowObj ? String(rowObj.bodyLine || rowObj.body || "") : ""
    var rowApp = rowObj ? String(rowObj.app || "") : ""
    var rowGlyph = rowObj && rowObj.glyph ? String(rowObj.glyph) : (rowApp !== "" ? rowApp.charAt(0).toUpperCase() : "󰂚")
    var rowIcon = root && rowObj ? root.notificationRowIconSource(rowObj) : ""

    ghostComponent.createObject(burstLayer, {
      startX: bx,
      y: by,
      fullW: bw,
      fullH: bh,
      slideDist: slideDist,
      wipeDist: wipeDist,
      delay: Math.max(0, Math.round(baseDelay)),
      dur: sweepDur,
      gSummary: rowSummary,
      gBody: rowBody,
      gGlyph: rowGlyph,
      gIcon: rowIcon
    })

    // Emit dots directly from the moving disintegration seam so they peel off as the card slides right.
    var cols = 10
    var rows = bh > 96 ? 5 : 4
    for (var c = 0; c < cols; c++) {
      var fracX = c / Math.max(1, cols - 1)
      var seamX = bx + fracX * slideDist + fracX * wipeDist
      var emitDelay = Math.max(0, Math.round(baseDelay + fracX * 260))
      for (var r = 0; r < rows; r++) {
        var fracY = rows > 1 ? r / (rows - 1) : 0.5
        var py = topY + 7 + fracY * Math.max(10, visH - 14) + (Math.random() - 0.5) * 10
        var px = seamX + (Math.random() - 0.5) * 16
        var sz = 2.8 + Math.random() * 4.2
        var dx = 64 + Math.random() * 125
        var dy = (fracY - 0.5) * 26 + (Math.random() - 0.5) * 18
        var dotDelay = emitDelay + Math.round(Math.random() * 40)
        var dotDur = Math.max(150, Style.duration(Math.round(340 + Math.random() * 190)))
        dotComponent.createObject(burstLayer, {
          x: px - sz / 2,
          y: py - sz / 2,
          size: sz,
          dotFill: dotColor(c + r * 3),
          dx: dx,
          dy: dy,
          delay: dotDelay,
          dur: dotDur
        })
      }
    }
  }

  function spawnDeleteBurst(key) {
    if (!burstLayer || Style.duration(100) <= 0) return
    var item = cardRegistry[String(key || "")]
    if (item && item.visible && item.width > 0 && item.height > 0) {
      var pt = item.mapToItem(burstLayer, 0, 0)
      spawnDissolveSlide(pt.x, pt.y, item.width, item.height, item.row, 0)
      return
    }
    spawnDissolveSlide(12, Math.max(12, burstLayer.height * 0.25), Math.max(160, burstLayer.width - 24), 86, null, 0)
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
        if (!item || !item.visible || item.opacity < 0.2 || item.width <= 0 || item.height <= 0) continue
        var pt = item.mapToItem(burstLayer, 0, 0)
        if (pt.y + item.height < 0 || pt.y > burstLayer.height) continue
        var sig = Math.round(pt.y / 8) + ":" + Math.round(pt.x / 8)
        if (seen[sig]) continue
        seen[sig] = true
        targets.push({ x: pt.x, y: pt.y, w: item.width, h: item.height, row: item.row })
      }
    }
    targets.sort(function(a, b) { return a.y - b.y })
    if (targets.length === 0) {
      spawnDissolveSlide(12, Math.max(12, burstLayer.height * 0.2), Math.max(160, burstLayer.width - 24), 92, null, 0)
      return
    }
    var limit = Math.min(targets.length, 4)
    for (var i = 0; i < limit; i++) {
      var t = targets[i]
      spawnDissolveSlide(t.x, t.y, t.w, t.h, t.row, i * 65)
    }
  }

  Connections {
    target: root
    function onNotificationDeleteBurst(key) { islandPart.spawnDeleteBurst(key) }
    function onNotificationClearBurst() { islandPart.spawnClearBurst() }
  }

  Component {
    id: ghostComponent
    Item {
      id: ghost
      property real startX: 0
      property real fullW: 320
      property real fullH: 80
      property real slideDist: 110
      property real wipeDist: 280
      property int delay: 0
      property int dur: 360
      property string gSummary: ""
      property string gBody: ""
      property string gGlyph: "󰂚"
      property string gIcon: ""
      property real progress: 0

      x: startX + progress * slideDist + progress * wipeDist
      width: Math.max(0, fullW - progress * wipeDist)
      height: fullH
      clip: true
      opacity: Math.max(0, 1 - progress * 0.92)

      SequentialAnimation {
        running: true
        PauseAnimation { duration: ghost.delay }
        NumberAnimation {
          target: ghost
          property: "progress"
          from: 0
          to: 1
          duration: ghost.dur
          easing.type: Easing.OutCubic
        }
        onFinished: ghost.destroy()
      }

      Rectangle {
        x: -ghost.progress * ghost.wipeDist
        width: ghost.fullW
        height: ghost.fullH
        radius: 12
        color: Qt.tint(root.surfaceColor, Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06))
        border.width: 1
        border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.32)

        Row {
          x: 12
          y: 12
          width: parent.width - 24
          spacing: 10
          Rectangle {
            width: 34
            height: 34
            radius: 10
            color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08)
            Image {
              id: ghostIconImg
              anchors.centerIn: parent
              width: 22
              height: 22
              source: ghost.gIcon
              sourceSize: Qt.size(44, 44)
              fillMode: Image.PreserveAspectFit
              visible: status === Image.Ready
              smooth: true
            }
            G {
              visible: ghostIconImg.status !== Image.Ready
              anchors.centerIn: parent
              text: ghost.gGlyph
              color: root.fg
              font.pixelSize: 15
            }
          }
          Column {
            width: Math.max(0, parent.width - 48)
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter
            T {
              width: parent.width
              text: ghost.gSummary
              color: root.fg
              font.pixelSize: 12
              font.bold: true
              elide: Text.ElideRight
            }
            T {
              width: parent.width
              visible: text !== ""
              text: ghost.gBody
              color: root.fg
              opacity: 0.72
              font.pixelSize: 11
              elide: Text.ElideRight
            }
          }
        }
      }
    }
  }

  Component {
    id: dotComponent
    Rectangle {
      id: dot
      property real size: 5
      property color dotFill: "#ffffff"
      property real dx: 90
      property real dy: 0
      property int delay: 0
      property int dur: 420
      width: size
      height: size
      radius: size / 2
      color: dotFill
      opacity: 0
      scale: 0.6
      antialiasing: true
      SequentialAnimation {
        running: true
        PauseAnimation { duration: dot.delay }
        ParallelAnimation {
          NumberAnimation { target: dot; property: "x"; to: dot.x + dot.dx; duration: dot.dur; easing.type: Easing.OutCubic }
          NumberAnimation { target: dot; property: "y"; to: dot.y + dot.dy; duration: dot.dur; easing.type: Easing.OutCubic }
          SequentialAnimation {
            NumberAnimation { target: dot; property: "opacity"; to: 0.96; duration: Math.min(70, Math.round(dot.dur * 0.2)); easing.type: Easing.OutCubic }
            NumberAnimation { target: dot; property: "opacity"; to: 0; duration: Math.max(80, Math.round(dot.dur * 0.8)); easing.type: Easing.InCubic }
          }
          SequentialAnimation {
            NumberAnimation { target: dot; property: "scale"; to: 1.08; duration: Math.min(80, Math.round(dot.dur * 0.22)); easing.type: Easing.OutCubic }
            NumberAnimation { target: dot; property: "scale"; to: 0.08; duration: Math.max(80, Math.round(dot.dur * 0.78)); easing.type: Easing.OutCubic }
          }
        }
        onFinished: dot.destroy()
      }
    }
  }

  Timer {
    id: hoverExpandTimer
    interval: 160
    repeat: false
    onTriggered: {
      if (islandPart.pendingHoverKey !== "" && root && root.settingsMenuOpen && root.settingsFocus === "notifications") {
        root.setNotificationHoverGroup(islandPart.pendingHoverKey)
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
    color: deedMouse.containsMouse
      ? (deedBtn.primary ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.96) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14))
      : deedBtn.primary ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.84) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
    border.width: deedBtn.primary ? 0 : 1
    border.color: deedBtn.danger ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.42) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.16)
    scale: deedMouse.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(80) } }
    T {
      id: deedLabel
      anchors.centerIn: parent
      width: Math.min(implicitWidth, 168)
      elide: Text.ElideRight
      text: deedBtn.label
      color: deedBtn.primary ? "#000000" : deedBtn.danger ? root.urgent : root.fg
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
      if (!card.live && String(card.row.closed_reason || "") === "silenced") parts.push("silenced")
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
    color: cardHover.hovered
      ? Qt.tint(root.surfaceColor, Qt.rgba(root.fg.r, root.fg.g, root.fg.b, card.stackedLook ? 0.11 : 0.09))
      : Qt.tint(root.surfaceColor, Qt.rgba(root.fg.r, root.fg.g, root.fg.b, card.stackedLook ? 0.075 : 0.05))
    border.width: 1
    border.color: card.isUrgent
      ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.45)
      : cardHover.hovered
        ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.20)
        : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, card.stackedLook ? 0.16 : 0.10)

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
          color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08)
          anchors.verticalCenter: parent.verticalCenter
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
            T {
              id: moreBadgeText
              anchors.centerIn: parent
              text: "+" + String(card.stackCount - 1)
              color: root.accent
              font.pixelSize: 9
              font.bold: true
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
      color: root.chip
      border.width: 1
      border.color: notificationInput.activeFocus ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.50) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08)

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
                enabled: groupItem.isMulti && !groupItem.isSearching
                onHoveredChanged: {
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
                      T {
                        id: groupBadge
                        anchors.centerIn: parent
                        text: String(groupItem.group.count)
                        color: root.fg
                        font.pixelSize: 10
                        font.bold: true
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
                    color: toggleBtnMouse.containsMouse ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.13) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.07)
                    border.width: 1
                    border.color: toggleBtnMouse.containsMouse ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.22) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)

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
                    Rectangle {
                      visible: groupItem.group.count > 2
                      z: 1
                      x: 20
                      y: groupItem.isExpanded ? Math.max(0, collapsedCard.height - 22) : collapsedCard.height - 6
                      width: Math.max(0, parent.width - 40)
                      height: 22
                      radius: 11
                      color: Qt.tint(root.surfaceColor, Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.03))
                      border.width: 1
                      border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.13)
                      Behavior on y { NumberAnimation { duration: Style.duration(190); easing.type: Easing.OutCubic } }
                    }

                    // 2nd card peeking beneath
                    Rectangle {
                      visible: groupItem.group.count > 1
                      z: 2
                      x: 10
                      y: groupItem.isExpanded ? Math.max(0, collapsedCard.height - 24) : collapsedCard.height - 13
                      width: Math.max(0, parent.width - 20)
                      height: 22
                      radius: 11
                      color: Qt.tint(root.surfaceColor, Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.055))
                      border.width: 1
                      border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)
                      Behavior on y { NumberAnimation { duration: Style.duration(190); easing.type: Easing.OutCubic } }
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
