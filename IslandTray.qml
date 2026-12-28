import QtQuick
import Quickshell
import qs.Commons
import "ui"
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null; property date clockDate: root?root.clockDate:new Date
  readonly property bool animate: Style.duration(1) > 0
  Component.onCompleted: { if(island)island.trayMenuList=trayMenuList }
  Item { x: 0; y: 0; width: parent.width; height: parent.height
    opacity: root.trayMenuOpen?1:0; visible: opacity>0
    scale: root.trayMenuOpen?1:0.95
    transformOrigin: Item.Top
    Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
    Behavior on scale { enabled: islandPart.animate; SpringAnimation { spring: 6.2; damping: 0.52; epsilon: 0.003 } }
    Item { x: 18; y: 12; width: parent.width-36; height: 32; Row { id: trayHeaderRow; anchors { left: parent.left; right: trayClose.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 8; IconBtn { id: trayBack; visible: root.trayMenuDepth>0; box: 24; glyph: "󰅁"; anchors.verticalCenter: parent.verticalCenter; onHit: root.leaveTraySubmenu() }
        T { width: trayHeaderRow.width-(root.trayMenuDepth>0?32:0); text: root.trayMenuTitle; elide: Text.ElideRight; color: root.fg; font.pixelSize: 13; font.bold: true } }
      IconBtn { id: trayClose; box: 24; glyph: "󰅖"; ink: root.dim; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        onHit: root.closeTrayMenu() } }
    Flickable { id: trayMenuList; x: 14; y: 50; width: parent.width-28; height: Math.max(0,parent.height-62); contentWidth: width; contentHeight: trayMenuColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height
      Column { id: trayMenuColumn; width: trayMenuList.width; spacing: 0
        Repeater {
          model: root.trayMenuRows()
          delegate: Item {
            id: trayRow
            required property var modelData
            required property int index
            width: trayMenuColumn.width; height: modelData.isSeparator?9:28
            property real reveal: 0
            opacity: (modelData.enabled?1:.45) * (root.trayMenuOpen ? reveal : 0)
            scale: trayEntryMouse.pressed && modelData.enabled ? 0.97 : 1.0
            transform: Translate { y: (1 - trayRow.reveal) * 6 }
            Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
            Behavior on reveal { NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic } }
            Behavior on scale { enabled: islandPart.animate; SpringAnimation { spring: 8.0; damping: 0.52; epsilon: 0.002 } }
            Timer {
              interval: islandPart.animate ? Math.min(trayRow.index, 7) * 24 + 20 : 0
              running: root.trayMenuOpen
              onTriggered: trayRow.reveal = 1
            }
            Component.onCompleted: if (root.trayMenuOpen && !islandPart.animate) reveal = 1
            Rectangle {
              visible: modelData.isSeparator; anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
              height: 1; color: root.dim; opacity: .25 }
            Rectangle { visible: !modelData.isSeparator; anchors.fill: parent; radius: 7; color: "transparent"
              GlassSurface { anchors.fill: parent; radius: 7; tint: Qt.rgba(0.90,0.93,1.0,1); opacity: trayEntryMouse.containsMouse&&modelData.enabled ? 1 : 0; tintAlpha: 0.13; sheen: 0.94; rim: 1.02; hover: 1; depth: 0.85; Behavior on opacity { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } } } }
            G { visible: !modelData.isSeparator&&modelData.buttonType!==QsMenuButtonType.None; width: 18; anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
              horizontalAlignment: Text.AlignHCenter; text: modelData.checkState===Qt.Checked?"󰄬":""; font.pixelSize: 11 }
            Image { id: trayEntryIcon; visible: !modelData.isSeparator&&String(modelData.icon||"")!==""; anchors { left: parent.left; leftMargin: 24; verticalCenter: parent.verticalCenter }
              width: 15; height: 15; fillMode: Image.PreserveAspectFit; sourceSize.width: 30; sourceSize.height: 30; source: String(modelData.icon||"") }
            T { visible: !modelData.isSeparator; anchors { left: parent.left; leftMargin: trayEntryIcon.visible?46:modelData.buttonType!==QsMenuButtonType.None?26:12; right: traySubmenuGlyph.left; rightMargin: 8
                verticalCenter: parent.verticalCenter }
              text: modelData.text; elide: Text.ElideRight; color: root.fg; font.pixelSize: 11 }
            G { id: traySubmenuGlyph; visible: !modelData.isSeparator&&modelData.hasChildren; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
              text: "󰅂"; color: root.dim; font.pixelSize: 11 }
            MouseArea { id: trayEntryMouse; anchors.fill: parent; hoverEnabled: true; enabled: !modelData.isSeparator&&modelData.enabled; cursorShape: enabled?Qt.PointingHandCursor:Qt.ArrowCursor; onClicked: root.triggerTrayEntry(modelData) } } } } } } }
