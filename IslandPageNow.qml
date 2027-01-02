import QtQuick
import qs.Commons
import qs.Commons as Commons
import "ui"
Item {
  id: islandPart
  property var island: null
  property var root: island
  property var strings: root ? root.stringsObj : null
  property date clockDate: root ? root.clockDate : new Date

  readonly property bool active: root && root.card0
  readonly property real contentTop: root ? root.pageTop : 14
  readonly property bool hasMedia: root ? root.hasMedia : false

  opacity: active ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }

  function trackAction(action) {
    var p = root ? root.player : null
    if (!p) return
    if (action === "prev") p.previous()
    else if (action === "next") p.next()
    else p.togglePlaying()
  }

  // Now playing: artwork left, title / channel right, transport in a glass
  // Media controls button, full-width seek slider below.
  Column {
    x: 16
    y: islandPart.contentTop
    width: parent.width - 32
    spacing: 8
    visible: islandPart.hasMedia
    opacity: visible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }

    Item {
      width: parent.width
      height: 80

      Rectangle {
        id: art
        width: 80
        height: 80
        radius: 16
        color: root.chip
        clip: true
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, App.glass ? 0.14 : 0.06)

        G {
          anchors.centerIn: parent
          visible: artImage.status !== Image.Ready
          text: "󰎈"
          color: root.dim
          font.pixelSize: 26
        }
        Image {
          id: artImage
          anchors.fill: parent
          source: root.hasMedia ? (root.player.trackArtUrl || "") : ""
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          visible: status === Image.Ready
        }
      }

      Column {
        anchors {
          left: art.right
          leftMargin: 14
          right: parent.right
          rightMargin: 122
          top: parent.top
        }
        spacing: 1
        T {
          width: parent.width
          text: root.hasMedia ? (root.player.trackTitle || "") : ""
          elide: Text.ElideRight
          color: root.fg
          font.pixelSize: 15
          font.bold: true
        }
        T {
          width: parent.width
          text: root.hasMedia ? (root.player.trackArtist || "") : ""
          elide: Text.ElideRight
          font.pixelSize: 11
        }
        Row {
          spacing: 4
          anchors.topMargin: 2
          GlassButton {
            box: 24
            glyphSize: 12
            glyph: root.playing ? "󰏤" : "󰐊"
            tip: strings.t("media.controlsTip")
            active: root.playing
            accent: root.accent
            onHit: islandPart.trackAction("toggle")
          }
          IconBtn {
            box: 24
            glyph: "󰒮"
            tip: strings.t("media.previous")
            onHit: islandPart.trackAction("prev")
          }
          IconBtn {
            box: 24
            glyph: "󰒭"
            tip: strings.t("media.next")
            onHit: islandPart.trackAction("next")
          }
        }
      }
    }

    // Full-width seek slider with elapsed / duration above it.
    Item {
      width: parent.width
      height: 42

      Item {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 12
        DialNumber {
          id: posText
          anchors { left: parent.left; verticalCenter: parent.verticalCenter }
          text: root.fmt(root.pos)
          color: root.dim
          font: Qt.font({ family: Style.font.family, pixelSize: 10 })
        }
        DialNumber {
          id: lenText
          anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: root.fmt(root.len)
          color: root.dim
          font: Qt.font({ family: Style.font.family, pixelSize: 10 })
        }
      }
      GlassSlider {
        id: seekSlider
        x: 0
        y: 14
        width: parent.width
        height: 28
        value: Math.max(0, root.pos)
        minimum: 0
        maximum: Math.max(0.001, root.len)
        step: 1
        interactive: root.len > 0 && root.player !== null && root.player.canSeek
        fillColor: root.accent
        onReleased: function(v) {
          if (root.len > 0 && root.player && root.player.canSeek) root.seekTo(v)
        }
      }
    }
  }

  // No media: keep the friendly large clock above the tab bar.
  Item {
    anchors.fill: parent
    anchors.bottomMargin: root.tabReserve
    visible: !islandPart.hasMedia
    opacity: visible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }
    Column {
      anchors.centerIn: parent
      spacing: 2
      DialNumber {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatTime(root.clockDate, "h:mm:ss AP")
        color: root.fg
        font: Qt.font({ family: Style.font.family, pixelSize: 26, bold: true })
      }
      DialNumber {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(root.clockDate, "dddd, d MMMM")
        color: root.dim
        font: Qt.font({ family: Style.font.family, pixelSize: 13 })
      }
    }
  }
}
