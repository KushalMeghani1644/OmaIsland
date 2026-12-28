import QtQuick
import qs.Commons
import "ui"
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null
  readonly property var activeRow: root?root.clipboardActiveRow:null
  readonly property bool activeHasImage: activeRow!==null&&activeRow.previewImage!==undefined&&activeRow.previewImage!==""
  Component.onCompleted: { if(island){island.clipboardInput=clipboardInput;island.clipboardList=clipboardList} }
  component ClipAction: Rectangle { id: actionBtn; property string label: ""; property bool primary: false; property bool danger: false; property bool active: true; signal hit
    width: actionLabel.implicitWidth+18; height: 24; radius: 12
    color: "transparent"; opacity: actionBtn.active?1:.35
    GlassSurface {
      anchors.fill: parent; radius: actionBtn.radius
      tint: actionBtn.primary ? root.accent : actionBtn.danger ? root.urgent : Qt.rgba(0.80,0.88,1.0,1)
      tintAlpha: actionBtn.primary ? (actionMouse.containsMouse ? 0.54 : 0.40) : (actionMouse.containsMouse ? (actionBtn.danger ? 0.20 : 0.14) : 0.070)
      sheen: actionMouse.containsMouse ? 1.06 : 0.88; rim: actionMouse.containsMouse ? 1.06 : 0.92
      hover: actionMouse.containsMouse ? 1 : 0; depth: 0.88
    }
    Rectangle { anchors.fill: parent; radius: actionBtn.radius; color: "transparent"; border.width: 1
      border.color: actionBtn.primary ? Qt.rgba(root.accent.r,root.accent.g,root.accent.b, actionMouse.containsMouse ? 0.70 : 0.50) : actionBtn.danger ? Qt.rgba(root.urgent.r,root.urgent.g,root.urgent.b,.48) : Qt.rgba(root.fg.r,root.fg.g,root.fg.b, actionMouse.containsMouse ? 0.24 : 0.14) }
    T { id: actionLabel; anchors.centerIn: parent; text: actionBtn.label; color: actionBtn.primary?"#ffffff":actionBtn.danger?root.urgent:root.fg; font.pixelSize: 10; font.bold: actionBtn.primary }
    MouseArea { id: actionMouse; anchors.fill: parent; hoverEnabled: true; enabled: actionBtn.active; cursorShape: Qt.PointingHandCursor; onClicked: actionBtn.hit() } }
  Item { anchors.fill: parent; opacity: root.settingsMenuOpen&&root.settingsFocus==="clipboard"?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }
    Item { x: 18; y: 12; width: parent.width-36; height: 32
      G { id: clipboardGlyph; anchors { left: parent.left; verticalCenter: parent.verticalCenter } text: root.settingsGlyph; font.pixelSize: 22 }
      Row { id: clipboardHeaderActions; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
        IconBtn { visible: root.clipboardHistory.length>0; box: 24; glyph: "󰆴"; ink: root.dim; tip: strings.t("clipboard.clearHistory"); anchors.verticalCenter: parent.verticalCenter; onHit: root.requestClipboardClear() }
        IconBtn { box: 24; glyph: "󰅖"; ink: root.dim; anchors.verticalCenter: parent.verticalCenter; onHit: root.closeSettingsMenu() } }
      Column { anchors { left: clipboardGlyph.right; leftMargin: 10; right: clipboardHeaderActions.left; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 1
        T { width: parent.width; text: root.settingsTitle; elide: Text.ElideRight; color: root.fg; font.pixelSize: 13; font.bold: true }
        T { width: parent.width; text: root.settingsStatus; elide: Text.ElideRight; font.pixelSize: 10 } } }
    Rectangle { id: searchBox; x: 18; y: 46; width: parent.width-36; height: 26; radius: 8; color: "transparent"
      GlassSurface { anchors.fill: parent; radius: 8; tintAlpha: clipboardInput.activeFocus ? 0.105 : 0.062; sheen: clipboardInput.activeFocus ? 0.92 : 0.68; rim: clipboardInput.activeFocus ? 0.96 : 0.72; depth: 0.85 }
      Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.width: 1; border.color: clipboardInput.activeFocus?Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.55):Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.13) }
      G { id: searchGlyph; anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter } text: "󰍉"; color: root.dim; font.pixelSize: 14 }
      TextInput { id: clipboardInput; anchors { left: searchGlyph.right; leftMargin: 6; right: searchClear.left; rightMargin: 4; verticalCenter: parent.verticalCenter } height: 24
        verticalAlignment: TextInput.AlignVCenter; color: root.fg; selectionColor: root.accent; selectedTextColor: "#000000"; font.family: Style.font.family; font.pixelSize: 11; selectByMouse: true; clip: true; readOnly: root.confirmOpen
        focus: root.settingsMenuOpen&&root.settingsFocus==="clipboard"
        onTextChanged: { if(root.clipboardQuery!==text)root.setClipboardQuery(text) }
        Keys.onPressed: function(event){ root.handleClipboardKey(event) } }
      T { anchors.fill: clipboardInput; verticalAlignment: Text.AlignVCenter; visible: !clipboardInput.text&&!clipboardInput.preeditText; text: strings.t("clipboard.search")
        color: root.dim; font.pixelSize: 11; elide: Text.ElideRight }
      IconBtn { id: searchClear; visible: root.clipboardQuery!==""; box: 22; glyph: "󰅖"; ink: root.dim; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
        onHit: { root.setClipboardQuery("");if(clipboardInput)clipboardInput.forceActiveFocus() } } }
    Item { id: bodyArea; x: 18; y: 78; width: parent.width-36; height: 126
      ListView { id: clipboardList; width: Math.floor((parent.width-12)/2); height: parent.height; model: root.clipboardRows; spacing: 2; clip: true; boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle { id: clipRow; required property var modelData; required property int index; width: clipboardList.width; height: 30; radius: 7
          color: "transparent"
          GlassSurface { anchors.fill: parent; radius: 7; opacity: index===root.clipboardSelected ? 1 : clipRowMouse.containsMouse ? 0.72 : 0; tintAlpha: index===root.clipboardSelected ? 0.13 : 0.075; sheen: index===root.clipboardSelected ? 0.86 : 0.66; rim: index===root.clipboardSelected ? 0.94 : 0.72; depth: 0.85; Behavior on opacity { NumberAnimation { duration: Style.duration(100) } } }
          Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border.width: index===root.clipboardSelected?1:0; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.16) }
          Item { id: rowLead; anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter } width: 20; height: 20
            Rectangle { anchors.fill: parent; radius: 4; color: "transparent"; visible: clipRow.modelData.previewImage===""
              GlassSurface { anchors.fill: parent; radius: 4; tintAlpha: 0.07; sheen: 0.62; rim: 0.70; depth: 0.8 }
              G { anchors.centerIn: parent; text: clipRow.modelData.entryType==="image"?"󰋩":clipRow.modelData.entryType==="file"?"󰈔":"󰅌"; color: root.dim; font.pixelSize: 11 } }
            Rectangle { anchors.fill: parent; radius: 4; color: root.chip; clip: true; visible: clipRow.modelData.previewImage!==""
              Image { anchors.fill: parent; source: clipRow.modelData.previewImage!==""?root.clipboardFileUrl(clipRow.modelData.previewImage):""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(40,40) } } }
          T { anchors { left: rowLead.right; leftMargin: 7; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } text: clipRow.modelData.previewText; elide: Text.ElideRight
            color: root.fg; font.pixelSize: 11; opacity: clipRow.modelData.entryType==="file"||clipRow.modelData.entryType==="image"?.78:1 }
          MouseArea { id: clipRowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { root.selectClipboard(index);if(clipboardInput)clipboardInput.forceActiveFocus() }
            onDoubleClicked: { root.selectClipboard(index);root.pasteClipboardRow() } } } }
      Rectangle { x: clipboardList.width+6; y: 2; width: 1; height: parent.height-4; color: root.dim; opacity: .18 }
      Item { id: previewPane; x: clipboardList.width+12; width: parent.width-x; height: parent.height
        readonly property var row: islandPart.activeRow
        Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; visible: islandPart.activeHasImage&&previewImage.status!==Image.Error; clip: true
          GlassSurface { anchors.fill: parent; radius: 7; tintAlpha: 0.055; sheen: 0.60; rim: 0.72; depth: 0.85 }
          Image { id: previewImage; anchors.fill: parent; anchors.margins: 4; source: islandPart.activeHasImage&&islandPart.activeRow?root.clipboardFileUrl(islandPart.activeRow.previewImage):""; fillMode: Image.PreserveAspectFit; asynchronous: true; smooth: true; cache: false } }
        Flickable { id: previewFlick; visible: previewPane.row!==null&&(!islandPart.activeHasImage||previewImage.status===Image.Error); anchors.fill: parent; contentWidth: width; contentHeight: previewTextItem.implicitHeight
          clip: true; boundsBehavior: Flickable.StopAtBounds; flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height
          T { id: previewTextItem; width: previewFlick.width; text: previewPane.row?(previewPane.row.fullText!==""?previewPane.row.fullText:previewPane.row.previewText):""; color: root.fg; font.pixelSize: 11; wrapMode: Text.WrapAnywhere; onTextChanged: previewFlick.contentY=0 } } }
      Column { anchors.centerIn: parent; width: parent.width-24; spacing: 6; visible: root.clipboardRows.length===0
        G { anchors.horizontalCenter: parent.horizontalCenter; text: "󰅌"; color: root.accent; opacity: .8; font.pixelSize: 26 }
        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.clipboardEmptyText; color: root.fg; opacity: .72; font.pixelSize: 11; wrapMode: Text.WordWrap } } }
    Item { x: 18; y: 210; width: parent.width-36; height: 24
      T { anchors { left: parent.left; right: footerActions.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: islandPart.activeRow?islandPart.activeRow.detailText:""; elide: Text.ElideRight; font.pixelSize: 9 }
      Row { id: footerActions; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
        ClipAction { label: strings.t("clipboard.paste"); primary: true; active: islandPart.activeRow!==null; onHit: root.pasteClipboardRow() }
        ClipAction { label: strings.t("clipboard.copy"); active: islandPart.activeRow!==null; onHit: root.copyClipboardRow() }
        ClipAction { label: strings.t("clipboard.open"); active: islandPart.activeRow!==null; onHit: root.openClipboardRow() }
        ClipAction { label: strings.t("clipboard.delete"); danger: true; active: islandPart.activeRow!==null; onHit: root.deleteClipboardRow() } } } }
  }
