import QtQuick
import QtQuick.Effects
import qs.Commons
import "ui"

Item {
  id: islandPart
  property var island: null
  property var root: island
  property var strings: root ? root.stringsObj : null
  property date clockDate: root ? root.clockDate : new Date

  // Leave the shared bottom tab bar clear on the live lyrics page.
  readonly property real bottomReserve: root && root.tabReserve !== undefined ? root.tabReserve : 70

  Item {
    id: contentArea
    anchors.fill: parent
    anchors.bottomMargin: islandPart.bottomReserve
    opacity: root && root.card3 ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }

    T {
      x: 18
      y: 12
      width: parent.width - 36
      text: root.lyricNudge !== ""
        ? "Lyrics sync · " + root.lyricNudge
        : root.hasMedia
          ? (root.player.trackArtist !== ""
              ? root.player.trackArtist + " — " + root.player.trackTitle
              : root.player.trackTitle)
          : ""
      color: root.lyricNudge !== "" ? root.accent : root.dim
      elide: Text.ElideRight
      font.pixelSize: 11
    }

    Item {
      id: lyricCard
      x: 18
      y: 30
      width: parent.width - 36
      height: Math.max(24, parent.height - y)
      clip: true
      visible: root.hasSyncedLines

      readonly property real lineH: 34

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        onEntered: { if (root.hasSyncedLines) root.showTip("Scroll to nudge sync · click a line to seek", parent) }
        onExited: root.hideTip(parent)
        onWheel: function(wheel) {
          if (wheel.angleDelta.y !== 0) root.nudgeLyrics(wheel.angleDelta.y > 0 ? 0.25 : -0.25)
          wheel.accepted = true
        }
      }

      Column {
        width: parent.width
        spacing: 4
        y: lyricCard.height / 2 - lyricCard.lineH / 2 - root.lyricIndex * (lyricCard.lineH + spacing)
        Behavior on y { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }

        Repeater {
          model: root.hasSyncedLines ? root.lyrics.lines : []
          delegate: Item {
            id: lineDelegate
            required property int index
            required property var modelData
            readonly property int dist: Math.abs(index - root.lyricIndex)
            readonly property bool current: dist === 0
            width: parent ? parent.width : 0
            height: lyricCard.lineH

            Item {
              x: -10
              y: -10
              width: lineDelegate.width + 20
              height: lineDelegate.height + 20
              visible: lineDelegate.current
              T {
                x: 10
                y: 10
                width: lineDelegate.width
                height: lineDelegate.height
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.RichText
                text: lineDelegate.current ? root.lyricGlowHtml(lineDelegate.modelData) : ""
                font.pixelSize: 14
                font.bold: true
                opacity: 1
                layer.enabled: lineDelegate.current && text !== ""
                layer.effect: MultiEffect {
                  blurEnabled: true
                  blur: 0.7
                  blurMax: 20
                  brightness: 0.3
                }
              }
            }

            T {
              anchors.fill: parent
              verticalAlignment: Text.AlignVCenter
              wrapMode: Text.WrapAtWordBoundaryOrAnywhere
              maximumLineCount: 2
              textFormat: lineDelegate.current ? Text.RichText : Text.PlainText
              text: lineDelegate.current ? root.lyricHtml(lineDelegate.modelData) : lineDelegate.modelData.text
              elide: Text.ElideRight
              color: lineDelegate.current ? root.fg : root.dim
              opacity: lineDelegate.current ? 1 : Math.max(0.3, 0.85 - lineDelegate.dist * 0.2)
              font.pixelSize: lineDelegate.current ? 14 : 12
              font.bold: lineDelegate.current
            }

            MouseArea {
              anchors.fill: parent
              onClicked: root.seekTo(lineDelegate.modelData.time)
              onWheel: function(wheel) {
                if (wheel.angleDelta.y !== 0) root.nudgeLyrics(wheel.angleDelta.y > 0 ? 0.25 : -0.25)
                wheel.accepted = true
              }
            }
          }
        }
      }
    }

    T {
      x: 18
      y: 30
      width: parent.width - 36
      height: Math.max(24, parent.height - y)
      visible: !root.hasSyncedLines && root.hasPlainLines
      text: root.lyrics ? root.lyrics.plain : ""
      wrapMode: Text.Wrap
      color: root.fg
    }

    T {
      anchors.centerIn: parent
      visible: !root.hasSyncedLines && !root.hasPlainLines
      text: !root.hasMedia
        ? "Nothing playing"
        : root.lyrics && root.lyrics.instrumental
          ? "Instrumental"
          : root.lyrics
            ? "No lyrics found"
            : "Looking up lyrics…"
      font.pixelSize: 13
    }
  }
}
