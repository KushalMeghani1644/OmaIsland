import QtQuick
import Quickshell
import qs.Commons
import "ui"
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null; property date clockDate: root?root.clockDate:new Date; Component.onCompleted: { if(island){island.launcherInput=launcherInput;island.launcherList=launcherList;if(island.launcherOpen)launcherInput.forceActiveFocus()} }
  Item { id: launcherView; anchors.fill: parent; z: 25; opacity: root.launcherOpen?1:0; visible: opacity>.01; Behavior on opacity { NumberAnimation { duration: Style.duration(130); easing.type: Easing.OutCubic } }
    Item { id: launcherHeader; x: 0; y: 0; width: parent.width; height: 58; IconBtn { id: launcherMenuBack; anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        visible: root.launcherMenuCanGoBack(); box: 30; glyph: "󰁍"; ink: root.dim; tip: strings.t("launcher.menuBack"); onHit: { root.backLauncherMenu();if(launcherInput)launcherInput.forceActiveFocus() } }
      G { id: launcherSearchGlyph; anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
        visible: !launcherMenuBack.visible; text: root.launcherMenuView?"󰍜":"󰍉"; color: root.launcherSearching?root.accent:root.fg; font.pixelSize: 20 }
      Row { id: launcherActions; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 4; IconBtn { visible: root.launcherQuery!==""; box: 26; glyph: "󰅖"; ink: root.dim; tip: strings.t("launcher.clear"); onHit: { root.setLauncherQuery("");if(launcherInput)launcherInput.forceActiveFocus() } }
        Rectangle { width: 36; height: 20; radius: 10; color: "transparent"
          GlassSurface { anchors.fill: parent; radius: 10; tintAlpha: launcherEsc.containsMouse ? 0.14 : 0.065; sheen: launcherEsc.containsMouse ? 0.94 : 0.68; rim: launcherEsc.containsMouse ? 0.96 : 0.72; hover: launcherEsc.containsMouse ? 1 : 0; depth: 0.88 }
          Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,launcherEsc.containsMouse ? 0.24 : 0.13) }
          T { anchors.centerIn: parent; text: "esc"; font.pixelSize: 9; color: root.dim }
          MouseArea { id: launcherEsc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeLauncher() } } }
      TextInput { id: launcherInput; anchors { left: launcherMenuBack.visible?launcherMenuBack.right:launcherSearchGlyph.right; leftMargin: launcherMenuBack.visible?8:13; right: launcherActions.left; rightMargin: 8
          verticalCenter: parent.verticalCenter }
        height: 34; verticalAlignment: TextInput.AlignVCenter; color: root.fg; selectionColor: root.accent; selectedTextColor: "#000000"; font.family: Style.font.family; font.pixelSize: 17; selectByMouse: true; clip: true; readOnly: root.confirmOpen
        focus: root.launcherOpen; onTextChanged: { if(root.launcherQuery!==text)root.setLauncherQuery(text) }
        Keys.onPressed: function(event){if(root.confirmOpen){root.handleConfirmKey(event);return}if(event.key===Qt.Key_Escape){if(root.launcherQuery!=="")root.setLauncherQuery("");else root.closeLauncher();event.accepted=true}else if(event.key===Qt.Key_Down){root.moveLauncher(1);event.accepted=true}else if(event.key===Qt.Key_Up){root.moveLauncher(-1);event.accepted=true}else if(event.key===Qt.Key_PageDown){root.moveLauncher(6);event.accepted=true}else if(event.key===Qt.Key_PageUp){root.moveLauncher(-6);event.accepted=true}else if((event.key===Qt.Key_Backspace||event.key===Qt.Key_Left)&&root.launcherQuery===""){root.backLauncherMenu();event.accepted=true}else if(event.key===Qt.Key_Tab){root.moveLauncher(event.modifiers&Qt.ShiftModifier?-1:1);event.accepted=true}else if(event.key===Qt.Key_Return||event.key===Qt.Key_Enter){root.activateLauncher();event.accepted=true}if(event.key===Qt.Key_Alt)root.launcherMenuAltHeld=true}
        Keys.onReleased: function(event){if(event.key===Qt.Key_Alt)root.launcherMenuAltHeld=false} }
      T { anchors.fill: launcherInput; verticalAlignment: Text.AlignVCenter; visible: !launcherInput.text&&!launcherInput.preeditText; text: root.launcherMenuView?root.launcherMenuTitle()+"…":strings.t("launcher.placeholder")
        color: root.dim; font.pixelSize: 17; elide: Text.ElideRight } }
    Rectangle { x: 16; y: 58; width: parent.width-32; height: 1; color: root.chip }
    ListView { id: launcherList; x: 8; y: 62; width: parent.width-16; height: Math.max(0,parent.height-62-30); model: root.launcherResults; spacing: 2; clip: true; boundsBehavior: Flickable.StopAtBounds; currentIndex: root.launcherIndex
      delegate: Rectangle { id: launcherRow; required property var modelData; required property int index; width: launcherList.width; height: 42; radius: 8; opacity: launcherRow.modelData.disabled?.46:1
        color: "transparent"
        GlassSurface { anchors.fill: parent; radius: 8; opacity: index===root.launcherIndex ? 1 : rowMouse.containsMouse ? 0.72 : 0; tintAlpha: index===root.launcherIndex ? 0.135 : 0.078; sheen: index===root.launcherIndex ? 0.88 : 0.66; rim: index===root.launcherIndex ? 0.96 : 0.72; depth: 0.85; Behavior on opacity { NumberAnimation { duration: Style.duration(100) } } }
        Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.width: index===root.launcherIndex?1:0; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.16) }
        Rectangle { anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
          width: 26; height: 26; radius: 7; color: "transparent"
          GlassSurface { anchors.fill: parent; radius: 7; tintAlpha: 0.065; sheen: 0.64; rim: 0.72; depth: 0.82 }
          Image { id: rowAppIcon; anchors.centerIn: parent; width: 18; height: 18; sourceSize: Qt.size(36,36); fillMode: Image.PreserveAspectFit
            asynchronous: true; visible: String(source||"").length>0&&status!==Image.Error; source: { var row=launcherRow.modelData;var iconName=row.appIcon||(row.kind==="app"?row.icon:"");if(!iconName)return"";var appLibrary=root.shell?root.shell.appLibrary:null;if(appLibrary&&typeof appLibrary.iconSource==="function")return appLibrary.iconSource(iconName);
            return Quickshell.iconPath(iconName,true) } }
          Text { anchors.centerIn: parent; visible: String(rowAppIcon.source||"").length===0||rowAppIcon.status===Image.Error; width: 36; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText; text: launcherRow.modelData.kind==="app"?"󰀻":launcherRow.modelData.glyph||"󰈔"; color: root.fg; font.family: launcherRow.modelData.iconFont||"JetBrainsMono Nerd Font"; font.pixelSize: 18 } }
        Column { anchors { left: parent.left; leftMargin: 44; right: root.launcherMenuView?launcherChevron.left:launcherKind.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
          spacing: 1; T { width: parent.width; text: launcherRow.modelData.title||""; elide: Text.ElideRight; color: root.fg; font.pixelSize: 13; font.bold: true }
          T { width: parent.width; text: launcherRow.modelData.subtitle||""; elide: Text.ElideRight; font.pixelSize: 10 } }
        T { id: launcherKind; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
          visible: !root.launcherMenuView
          text: launcherRow.modelData.kind==="app"?strings.t("launcher.application"):launcherRow.modelData.kind==="command"?strings.t("launcher.omarchy"):launcherRow.modelData.kind==="menu-entry"||launcherRow.modelData.kind==="menu-row"||launcherRow.modelData.kind==="menu-app"||launcherRow.modelData.kind==="menu-root"||launcherRow.modelData.kind==="menu-info"?strings.t("launcher.omarchyMenuType"):launcherRow.modelData.kind==="menu-back"?strings.t("launcher.menuBack"):launcherRow.modelData.kind==="folder"?strings.t("launcher.folder"):launcherRow.modelData.kind==="file"?strings.t("launcher.file"):strings.t("launcher.web")
          font.pixelSize: 9 }
        G { id: launcherChevron; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
          visible: root.launcherMenuView&&Number(launcherRow.modelData.childCount||0)>0; text: "›"; color: index===root.launcherIndex?root.fg:root.dim; font.pixelSize: 19 }
        MouseArea { id: rowMouse; anchors.fill: parent; enabled: !launcherRow.modelData.disabled&&launcherRow.modelData.kind!=="menu-info"; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onEntered: root.launcherIndex=launcherRow.index; onClicked: root.activateLauncherResult(launcherRow.modelData) } } }
    T { anchors.centerIn: launcherList; visible: root.launcherResults.length===0; text: strings.t("launcher.noResults"); font.pixelSize: 12 }
    Item { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 18; rightMargin: 18; bottomMargin: 8 }
      height: 20; T { anchors.verticalCenter: parent.verticalCenter; text: root.launcherMenuView?strings.t("launcher.menuHint"):strings.t("launcher.hint"); font.pixelSize: 10 }
      DialNumber { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: root.launcherSearching?strings.t("launcher.searching"):strings.t("launcher.results").arg(root.launcherResults.length); color: root.dim; font: Qt.font({ family: Style.font.family, pixelSize: 10 }) } } } }
