import QtQuick
import qs.Commons
import "ui"
import "SystemModel.js" as SystemModel

Item {
  id: islandPart
  property var island: null
  property var root: island
  property var strings: root ? root.stringsObj : null

  readonly property var summary: root && root.storageSummary ? root.storageSummary : ({
    total: 0, used: 0, available: 0, percent: 0,
    mountCount: 0, filesystemCount: 0, warningCount: 0,
    swap: { total: 0, used: 0, free: 0, percent: 0 }
  })
  readonly property var swap: summary.swap ? summary.swap : ({ total: 0, used: 0, free: 0, percent: 0 })
  readonly property bool hasMounts: root && root.storageMounts.length > 0
  readonly property string emptyGlyph: !root ? "󰋊" : root.storageError !== "" ? "󰀪" : root.storageLoading ? "󰑓" : "󰋊"
  readonly property string emptyText: !root ? "" : root.storageError !== "" ? root.storageError : root.storageLoading ? strings.t("storage.loading") : strings.t("storage.empty")
  readonly property color emptyColor: root && root.storageError !== "" ? root.urgent : root ? root.accent : Theme.accent

  Component.onCompleted: {
    if (island) island.storageList = storageList
  }

  function levelColor(percent) {
    var level = SystemModel.storageLevel(percent)
    return level === "critical" ? root.urgent : level === "warning" ? root.orange : root.accent
  }

  component StorageBadge: Rectangle {
    id: badge
    property string label: ""
    property color tintColor: root.accent
    width: badgeLabel.implicitWidth + 12
    height: 15
    radius: 7.5
    color: "transparent"
    GlassSurface {
      anchors.fill: parent
      radius: badge.radius
      tint: badge.tintColor
      tintAlpha: 0.16
      sheen: 0.84
      rim: 0.86
      depth: 0.82
    }
    Rectangle {
      anchors.fill: parent
      radius: badge.radius
      color: "transparent"
      border.width: 1
      border.color: Qt.rgba(badge.tintColor.r, badge.tintColor.g, badge.tintColor.b, 0.42)
    }
    T {
      id: badgeLabel
      anchors.centerIn: parent
      text: badge.label
      color: badge.tintColor
      font.pixelSize: 7
      font.bold: true
    }
  }

  Item {
    anchors.fill: parent
    opacity: root && root.settingsMenuOpen && root.settingsFocus === "storage" ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }

    // Header: glyph, title/status and refresh/close actions.
    Item {
      x: 18
      y: 12
      width: parent.width - 36
      height: 32
      G {
        id: storageGlyph
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: root.settingsGlyph
        font.pixelSize: 22
      }
      Row {
        id: storageHeaderActions
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 6
        IconBtn {
          box: 24
          glyph: "󰑓"
          ink: root.storageLoading ? root.accent : root.dim
          tip: strings.t("storage.refresh")
          anchors.verticalCenter: parent.verticalCenter
          onHit: root.refreshStorage()
        }
        IconBtn {
          box: 24
          glyph: "󰅖"
          ink: root.dim
          anchors.verticalCenter: parent.verticalCenter
          onHit: root.closeSettingsMenu()
        }
      }
      Column {
        anchors {
          left: storageGlyph.right
          leftMargin: 10
          right: storageHeaderActions.left
          rightMargin: 12
          verticalCenter: parent.verticalCenter
        }
        spacing: 1
        T {
          width: parent.width
          text: root.settingsTitle
          elide: Text.ElideRight
          color: root.fg
          font.pixelSize: 13
          font.bold: true
        }
        T {
          width: parent.width
          text: root.settingsStatus
          elide: Text.ElideRight
          font.pixelSize: 10
        }
      }
    }

    Item {
      id: bodyArea
      x: 18
      y: 46
      width: parent.width - 36
      height: 296

      GlassCard {
        id: summaryCard
        visible: islandPart.hasMounts
        width: parent.width
        height: 84
        radius: 14
        tintAlpha: 0.052
        sheen: 0.70
        rim: 0.78
        depth: 0.9

        T {
          x: 12
          y: 8
          text: strings.t("storage.usageLabel")
          font.pixelSize: 8
          font.letterSpacing: .5
        }
        DialNumber {
          anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 8 }
          text: strings.tn("storage.filesystems", islandPart.summary.filesystemCount).arg(islandPart.summary.filesystemCount)
            + " · " + strings.tn("storage.count", islandPart.summary.mountCount).arg(islandPart.summary.mountCount)
          color: root.dim
          font: Qt.font({ family: Style.font.family, pixelSize: 8 })
        }
        DialNumber {
          x: 12
          y: 23
          width: 72
          height: 30
          text: Math.round(islandPart.summary.percent) + "%"
          color: islandPart.levelColor(islandPart.summary.percent)
          font: Qt.font({ family: Style.font.family, pixelSize: 24, bold: true })
        }
        DialNumber {
          x: 84
          y: 21
          width: parent.width - 96
          text: SystemModel.formatStorageSize(islandPart.summary.used) + " " + strings.t("storage.used")
            + " · " + SystemModel.formatStorageSize(islandPart.summary.total) + " " + strings.t("storage.total")
            + " · " + SystemModel.formatStorageSize(islandPart.summary.available) + " " + strings.t("storage.free")
          color: root.fg
          font: Qt.font({ family: Style.font.family, pixelSize: 9 })
        }
        DialNumber {
          x: 84
          y: 37
          width: parent.width - 96
          text: islandPart.swap.total > 0
            ? strings.t("storage.swap") + " " + Math.round(islandPart.swap.percent) + "% · "
              + SystemModel.formatStorageSize(islandPart.swap.used) + " / " + SystemModel.formatStorageSize(islandPart.swap.total)
            : strings.t("storage.swap") + " · " + strings.t("storage.noSwap")
          color: islandPart.swap.total > 0 ? islandPart.levelColor(islandPart.swap.percent) : root.dim
          font: Qt.font({ family: Style.font.family, pixelSize: 8 })
        }
        Rectangle {
          x: 12
          y: 62
          width: parent.width - 24
          height: 8
          radius: 4
          color: root.chip
          Rectangle {
            height: parent.height
            radius: 4
            width: parent.width * Math.max(0, Math.min(1, (Number(islandPart.summary.percent) || 0) / 100))
            color: islandPart.levelColor(islandPart.summary.percent)
            Behavior on width { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
          }
        }
      }

      ListView {
        id: storageList
        visible: islandPart.hasMounts
        anchors {
          top: summaryCard.bottom
          topMargin: 8
          left: parent.left
          right: parent.right
          bottom: parent.bottom
        }
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: root ? root.storageMounts : []
        delegate: Rectangle {
          id: storageRow
          required property var modelData
          required property int index
          readonly property var mount: modelData
          readonly property string level: SystemModel.storageLevel(mount.percent)
          readonly property real fraction: Math.max(0, Math.min(1, (Number(mount.percent) || 0) / 100))
          readonly property color barColor: level === "critical" ? root.urgent : level === "warning" ? root.orange : root.accent
          width: storageList.width
          height: 66
          radius: 9
          color: "transparent"

          GlassSurface {
            anchors.fill: parent
            radius: storageRow.radius
            opacity: index === root.storageSelected ? 1 : rowMouse.containsMouse ? 0.72 : 0.35
            tintAlpha: index === root.storageSelected ? 0.13 : 0.07
            sheen: index === root.storageSelected ? 0.88 : 0.72
            rim: index === root.storageSelected ? 0.96 : 0.78
            depth: 0.86
            Behavior on opacity { NumberAnimation { duration: Style.duration(100) } }
          }
          Rectangle {
            anchors.fill: parent
            radius: storageRow.radius
            color: "transparent"
            border.width: 1
            border.color: index === root.storageSelected
              ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.46)
              : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08)
          }

          T {
            id: mountLabel
            anchors {
              left: parent.left
              leftMargin: 12
              right: percentRow.left
              rightMargin: 8
              top: parent.top
              topMargin: 6
            }
            text: storageRow.mount.mount
            elide: Text.ElideRight
            color: root.fg
            font.pixelSize: 11
            font.bold: true
          }
          Row {
            id: percentRow
            anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 4 }
            spacing: 4
            G {
              visible: storageRow.level !== "ok"
              anchors.verticalCenter: parent.verticalCenter
              text: "󰀪"
              color: storageRow.barColor
              font.pixelSize: 12
            }
            DialNumber {
              anchors.verticalCenter: parent.verticalCenter
              text: Math.round(storageRow.mount.percent) + "%"
              color: storageRow.barColor
              font: Qt.font({ family: Style.font.family, pixelSize: 12, bold: true })
            }
          }
          T {
            id: deviceLabel
            anchors {
              left: parent.left
              leftMargin: 12
              right: badgeRow.left
              rightMargin: 8
              top: mountLabel.bottom
              topMargin: 2
            }
            text: storageRow.mount.device + " · " + storageRow.mount.type
            elide: Text.ElideRight
            font.pixelSize: 9
          }
          Row {
            id: badgeRow
            anchors { right: parent.right; rightMargin: 12; top: mountLabel.bottom; topMargin: 1 }
            spacing: 4
            StorageBadge {
              visible: storageRow.mount.readOnly === true
              label: strings.t("storage.readOnly")
              tintColor: root.orange
            }
            StorageBadge {
              visible: storageRow.mount.removable === true
              label: strings.t("storage.removable")
              tintColor: root.accent
            }
          }
          Rectangle {
            anchors {
              left: parent.left
              leftMargin: 12
              right: parent.right
              rightMargin: 12
              top: deviceLabel.bottom
              topMargin: 5
            }
            height: 6
            radius: 3
            color: root.chip
            Rectangle {
              height: parent.height
              radius: 3
              width: parent.width * storageRow.fraction
              color: storageRow.barColor
              Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
            }
          }
          DialNumber {
            id: capacityLabel
            x: 12
            width: Math.max(0, parent.width - 24 - inodeLabel.width - 10)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            text: SystemModel.formatStorageSize(storageRow.mount.used) + " / " + SystemModel.formatStorageSize(storageRow.mount.total)
              + " · " + SystemModel.formatStorageSize(storageRow.mount.available) + " " + strings.t("storage.free")
            color: root.dim
            font: Qt.font({ family: Style.font.family, pixelSize: 8 })
          }
          DialNumber {
            id: inodeLabel
            anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 6 }
            text: storageRow.mount.inodes
              ? strings.t("storage.inodes") + " " + Math.round(storageRow.mount.inodes.percent) + "%"
              : strings.t("storage.noInodes")
            color: storageRow.mount.inodes ? islandPart.levelColor(storageRow.mount.inodes.percent) : root.dim
            font: Qt.font({ family: Style.font.family, pixelSize: 8 })
          }
          MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.selectStorage(index)
              if (root.keyCatcherRef) root.keyCatcherRef.forceActiveFocus()
            }
          }
        }
      }

      Column {
        anchors.centerIn: parent
        width: parent.width - 48
        spacing: 8
        visible: !islandPart.hasMounts
        G {
          anchors.horizontalCenter: parent.horizontalCenter
          text: islandPart.emptyGlyph
          color: islandPart.emptyColor
          opacity: .85
          font.pixelSize: 30
        }
        T {
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: islandPart.emptyText
          color: root.fg
          opacity: .74
          font.pixelSize: 11
          wrapMode: Text.WordWrap
        }
      }
    }

    T {
      x: 18
      y: 348
      width: parent.width - 36
      height: 24
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: strings.t("storage.hint")
      wrapMode: Text.WordWrap
      maximumLineCount: 2
      elide: Text.ElideRight
      lineHeight: 1.05
      font.pixelSize: 8
      opacity: .65
    }
  }
}
