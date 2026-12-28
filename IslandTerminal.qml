import QtQuick
import qs.Commons
import "ui"
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null; property date clockDate: root?root.clockDate:new Date; Component.onCompleted: { if(island){island.terminalFocus=terminalFocus;if(island.terminalOpen)terminalFocus.forceActiveFocus()} }
  Connections { target: island; function onTerminalConfirmChanged() { if(!island)return;if(island.terminalConfirm){terminalFocus.scale=.97;terminalConfirmSpring.restart()}else terminalFocus.scale=1 } }
  Item { id: terminalView; anchors.fill: parent; z: 25; opacity: root.terminalOpen?1:0; visible: opacity>.01; Behavior on opacity { NumberAnimation { duration: Style.duration(130); easing.type: Easing.OutCubic } }
    FocusScope { id: terminalFocus; anchors.fill: parent; focus: root.terminalOpen; Keys.onPressed: function(event){root.terminalKeyPressed(event)}; SpringAnimation {
        id: terminalConfirmSpring; target: terminalFocus; property: "scale"; to: 1; spring: 4.8; damping: .45; epsilon: .005 }
      Rectangle { x: 0; y: 0; width: parent.width; height: root.terminalHeaderHeight; color: "transparent"; Rectangle { anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
          width: 30; height: 30; radius: 9; color: "transparent"
          GlassSurface { anchors.fill: parent; radius: 9; tint: root.terminalRunning ? root.accent : Qt.rgba(0.80,0.88,1.0,1); tintAlpha: root.terminalRunning ? 0.20 : 0.062; sheen: root.terminalRunning ? 0.94 : 0.66; rim: root.terminalRunning ? 1.0 : 0.72; depth: 0.85 }
          Rectangle { anchors.fill: parent; radius: 9; color: "transparent"; border.width: 1; border.color: root.terminalRunning ? Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.48) : Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.13) }
          G { anchors.centerIn: parent; text: ""; color: root.terminalRunning?root.accent:root.dim; font.pixelSize: 19 } }
        Column { anchors { left: parent.left; leftMargin: 54; verticalCenter: parent.verticalCenter; right: terminalActions.left; rightMargin: 8 }
          spacing: 1; T { text: strings.t("terminal.title"); color: root.fg; font.pixelSize: 13; font.bold: true }
          Row { spacing: 5; Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 5; height: 5; radius: 2.5; color: root.terminalError!==""?root.urgent:root.terminalRunning?root.green:root.dim; SequentialAnimation on opacity {
                running: root.terminalRunning&&root.terminalError===""; loops: Animation.Infinite; NumberAnimation { to: .35; duration: 780; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 780; easing.type: Easing.InOutSine } } }
            T { width: Math.max(80,root.terminalWidth-320)
              text: root.terminalError!==""?root.terminalError:root.terminalConfirm?strings.t("terminal.choose"):root.terminalStatus+(root.terminalBackgroundCount>0?" · "+root.terminalBackgroundCount+" background":"")
              color: root.terminalError!==""?root.urgent:root.dim; font.pixelSize: 9; elide: Text.ElideRight } } }
        Row { id: terminalActions; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
          spacing: 4; IconBtn { box: 26; glyph: "󰆏"; ink: root.dim; tip: strings.t("terminal.copy"); onHit: root.terminalCopy() }
          IconBtn { box: 26; glyph: "󰅖"; ink: root.dim; tip: strings.t("terminal.clear"); onHit: root.clearTerminal() }
          IconBtn { visible: root.terminalRunning; box: 26; glyph: "󰜺"; ink: root.orange; tip: strings.t("terminal.cancel"); onHit: root.cancelTerminal() }
          IconBtn { box: 26; glyph: "󰆴"; ink: root.dim; tip: strings.t("terminal.kill"); onHit: root.requestTerminalKill() }
          Rectangle { width: 36; height: 20; radius: 10; color: "transparent"
            GlassSurface { anchors.fill: parent; radius: 10; tintAlpha: terminalEscMouse.containsMouse ? 0.14 : 0.065; sheen: terminalEscMouse.containsMouse ? 0.94 : 0.68; rim: terminalEscMouse.containsMouse ? 0.96 : 0.72; hover: terminalEscMouse.containsMouse ? 1 : 0; depth: 0.88 }
            Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,terminalEscMouse.containsMouse ? 0.24 : 0.13) }
            T { anchors.centerIn: parent; text: "esc"; font.pixelSize: 9; color: root.dim }
            MouseArea { id: terminalEscMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeTerminal() } } } }
      Rectangle { x: 18; y: root.terminalHeaderHeight-4; width: parent.width-36; height: 1; color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,App.glass?.10:.12) }
      Rectangle { id: terminalBody; x: root.terminalMargin; y: root.terminalHeaderHeight; width: root.terminalBodyWidth; height: root.terminalBodyHeight; radius: 14; color: App.glass?"transparent":"#07090d"; border.width: 1; border.color: Qt.rgba(1,1,1,App.glass?.12:0); clip: true
        GlassSurface { visible: App.glass; anchors.fill: parent; radius: terminalBody.radius; tint: Qt.rgba(0.025,0.030,0.040,1); tintAlpha: 0.58; sheen: 0.52; rim: 0.72; depth: 0.95; chroma: 0.18 }
        Item {
          anchors.fill: parent; opacity: root.terminalDimmed?.22:1; Behavior on opacity { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
          Repeater { model: root.terminalRows; delegate: Item { required property int index; x: 0; y: index*root.terminalCellH; width: terminalBody.width; height: root.terminalCellH; Repeater {
                model: root.terminalRowsBackground[index]||[]; delegate: Rectangle { required property var modelData; x: modelData.x*root.terminalCellW; y: 0; width: modelData.w*root.terminalCellW; height: root.terminalCellH
                  color: modelData["c"] } }
              Text { width: parent.width; height: parent.height; text: root.terminalRowsHtml[index]||""; textFormat: Text.RichText; wrapMode: Text.NoWrap; clip: true; verticalAlignment: Text.AlignVCenter; font.family: Style.font.family
                font.pixelSize: root.terminalFontSize; renderType: Text.NativeRendering } } } }
        Item { id: terminalMenuLayer; readonly property var menu: root.terminalMenu!==null?root.terminalMenu:root.terminalMenuLast; readonly property var items: menu&&Array.isArray(menu.items)?menu.items:[]
          readonly property int selected: menu&&items.length>0?Math.max(0,Math.min(items.length-1,Number(menu.selected)||0)):-1; readonly property var current: selected>=0?items[selected]:null
          readonly property color selectionColor: current&&current.tone==="danger"?root.urgent:root.accent; readonly property int rowHeight: 46; anchors.fill: parent; z: 6; visible: opacity>.001; opacity: root.terminalMenu!==null?1:0
          Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
          MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: { } }
          Rectangle { id: terminalMenuCard; anchors.centerIn: parent; width: Math.min(520,parent.width-44); height: terminalMenuContent.height+28; radius: 14; color: "transparent"
            GlassSurface { anchors.fill: parent; radius: 14; tint: Qt.rgba(0.08, 0.10, 0.13, 1); tintAlpha: 0.76; sheen: 0.76; rim: 1.04; depth: 1.05 }
            Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.19) }
            scale: root.terminalMenu!==null?1:.96; transformOrigin: Item.Center; Behavior on scale { SpringAnimation {
                spring: 4.6; damping: .6 } }
            Column { id: terminalMenuContent; x: 18; y: 14; width: parent.width-36; spacing: 0; Item { width: parent.width; height: 18; T {
                  anchors.verticalCenter: parent.verticalCenter; text: terminalMenuLayer.menu?String(terminalMenuLayer.menu.title||""):""; color: root.accent; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: .4 } }
              Item { width: parent.width; height: 24; Row { anchors.verticalCenter: parent.verticalCenter; spacing: 8; T {
                    text: terminalMenuLayer.menu?String(terminalMenuLayer.menu.shell||""):""; color: root.fg; font.pixelSize: 12; font.weight: Font.DemiBold }
                  T { width: Math.max(40,Math.min(implicitWidth,terminalMenuCard.width-160)); text: terminalMenuLayer.menu?String(terminalMenuLayer.menu.cwd||""):""; color: root.dim; font.pixelSize: 11; elide: Text.ElideMiddle } } }
              Item { width: parent.width; height: 22; Row { anchors.verticalCenter: parent.verticalCenter; spacing: 7; Rectangle { width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter
                    color: terminalMenuLayer.menu&&terminalMenuLayer.menu.state==="running"?root.green:terminalMenuLayer.menu&&terminalMenuLayer.menu.state==="shell idle"?root.dim:root.urgent }
                  T { anchors.verticalCenter: parent.verticalCenter; text: { var menu=terminalMenuLayer.menu;if(!menu)return"";var parts=[];if(Array.isArray(menu.commands)&&menu.commands.length>0)parts.push(menu.commands.join(" · "));if(menu.state!=="running")parts.push(String(menu.state||"shell idle"));
                    else if(parts.length===0)parts.push("running");if(Number(menu.elapsed)>0)parts.push(root.fmt(Number(menu.elapsed)));return parts.join("  ·  ") }
                    color: root.dim; font.pixelSize: 11 } } }
              Item { width: parent.width; height: 12 }
              Rectangle { width: parent.width; height: 1; color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.08) }
              Item { width: parent.width; height: terminalMenuLayer.rowHeight*Math.max(1,terminalMenuLayer.items.length); Rectangle { id: terminalMenuHighlight; visible: terminalMenuLayer.selected>=0; x: 0
                  y: terminalMenuLayer.selected*terminalMenuLayer.rowHeight; width: parent.width; height: terminalMenuLayer.rowHeight; radius: 7; color: "transparent"
                  GlassSurface { anchors.fill: parent; radius: 7; tint: terminalMenuLayer.selectionColor; tintAlpha: 0.46; sheen: 0.82; rim: 0.98; hover: 1; depth: 0.85; chroma: 0.22 }
                  Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border.width: 1; border.color: Qt.rgba(terminalMenuLayer.selectionColor.r,terminalMenuLayer.selectionColor.g,terminalMenuLayer.selectionColor.b,.62) } }
                Repeater { model: terminalMenuLayer.items; delegate: Item { id: terminalMenuRow; required property int index; required property var modelData; y: index*terminalMenuLayer.rowHeight; width: parent.width
                    height: terminalMenuLayer.rowHeight; readonly property bool active: terminalMenuLayer.selected===index; readonly property bool danger: modelData&&modelData.tone==="danger"; MouseArea {
                      anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if(terminalMenuRow.active)root.terminalSend({type:"menu-choose",value:terminalMenuRow.modelData.value});else root.terminalSend({type:"menu-select",value:terminalMenuRow.modelData.value}
                      ) }
                      onEntered: { if(!terminalMenuRow.active)root.terminalSend({type:"menu-select",value:terminalMenuRow.modelData.value}) } }
                    T { x: 14; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -7; text: terminalMenuRow.modelData?String(terminalMenuRow.modelData.label||""):""
                      color: terminalMenuRow.active?"#ffffff":terminalMenuRow.danger?root.urgent:root.fg; font.pixelSize: 13; font.weight: terminalMenuRow.active?Font.DemiBold:Font.Medium }
                    T { x: 14; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 8; text: terminalMenuRow.modelData?String(terminalMenuRow.modelData.detail||""):""
                      color: terminalMenuRow.active?Qt.rgba(1,1,1,.80):root.dim; font.pixelSize: 11 }
                    Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                      anchors.rightMargin: 12; width: terminalMenuHint.width+12; height: 18; radius: 5; color: terminalMenuRow.active?Qt.rgba(1,1,1,.14):"transparent"
                      GlassSurface { anchors.fill: parent; radius: 5; tintAlpha: terminalMenuRow.active ? 0.10 : 0.050; sheen: 0.62; rim: 0.66; depth: 0.8 }
                      T { id: terminalMenuHint; anchors.centerIn: parent; text: terminalMenuRow.modelData?String(terminalMenuRow.modelData.hint||""):""; color: terminalMenuRow.active?"#ffffff":root.dim; font.pixelSize: 10 } } } } }
              Item { width: parent.width; height: 14 }
              Rectangle { width: parent.width; height: 1; color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.08) }
              Item { width: parent.width; height: 34; Row { anchors.centerIn: parent; spacing: 16; Row { spacing: 5; Rectangle { width: 27; height: 18; radius: 6; color: "transparent"
                      GlassSurface { anchors.fill: parent; radius: 6; tintAlpha: 0.060; sheen: 0.64; rim: 0.70; depth: 0.80 }
                      Rectangle { anchors.fill: parent; radius: 6; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.11) }
                      T { anchors.centerIn: parent; text: "↑↓"; color: root.fg; font.pixelSize: 10 } }
                    T { anchors.verticalCenter: parent.verticalCenter; text: "move"; color: root.dim; font.pixelSize: 10 } }
                  T { anchors.verticalCenter: parent.verticalCenter; text: "·"; color: root.dim; font.pixelSize: 11 }
                  Row { spacing: 5; Rectangle { width: 42; height: 18; radius: 6; color: "transparent"
                      GlassSurface { anchors.fill: parent; radius: 6; tintAlpha: 0.060; sheen: 0.64; rim: 0.70; depth: 0.80 }
                      Rectangle { anchors.fill: parent; radius: 6; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.11) }
                      T { anchors.centerIn: parent; text: "enter"; color: root.fg; font.pixelSize: 10 } }
                    T { anchors.verticalCenter: parent.verticalCenter; text: "choose"; color: root.dim; font.pixelSize: 10 } }
                  T { anchors.verticalCenter: parent.verticalCenter; text: "·"; color: root.dim; font.pixelSize: 11 }
                  Row { spacing: 5; Rectangle { width: 28; height: 18; radius: 6; color: "transparent"
                      GlassSurface { anchors.fill: parent; radius: 6; tintAlpha: 0.060; sheen: 0.64; rim: 0.70; depth: 0.80 }
                      Rectangle { anchors.fill: parent; radius: 6; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.11) }
                      T { anchors.centerIn: parent; text: "esc"; color: root.fg; font.pixelSize: 10 } }
                    T { anchors.verticalCenter: parent.verticalCenter; text: "back"; color: root.dim; font.pixelSize: 10 } } } } } } }
        Rectangle {
          visible: !root.terminalConfirm&&root.terminalCursor!==null&&root.terminalCursor.x>=0&&root.terminalCursor.x<root.terminalColumns&&root.terminalCursor.y>=0&&root.terminalCursor.y<root.terminalRows
          x: root.terminalCursor?Number(root.terminalCursor.x)*root.terminalCellW:0; y: root.terminalCursor?Number(root.terminalCursor.y)*root.terminalCellH:0; width: root.terminalCellW; height: root.terminalCellH; color: root.accent
          opacity: .28; z: 5; SequentialAnimation on opacity { running: visible; loops: Animation.Infinite; NumberAnimation { to: .06; duration: 620; easing.type: Easing.InOutSine }
            NumberAnimation { to: .3; duration: 620; easing.type: Easing.InOutSine } } }
        MouseArea { anchors.fill: parent; hoverEnabled: false; onClicked: terminalFocus.forceActiveFocus() } }
      Row { id: terminalFooter; x: root.terminalMargin; y: root.terminalHeight-root.terminalFooterHeight-root.terminalMargin/2; width: root.terminalBodyWidth; height: root.terminalFooterHeight; spacing: 8; Repeater {
          model: [{key:"Esc",value:"menu"},{key:"Ctrl+C",value:"stop"},{key:"Ctrl+Shift+C",value:"copy"},{key:"Ctrl+V",value:"paste"},{key:"Ctrl+Shift+Q",value:"hide"}]; delegate: Row {
            id: shortcutCell; required property var modelData; spacing: 3; T { text: shortcutCell.modelData.key; color: root.accent; font.pixelSize: 9 }
            T { text: shortcutCell.modelData.value; color: root.dim; font.pixelSize: 9 } } } } } } }
