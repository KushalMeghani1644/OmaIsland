import QtQuick
import qs.Commons
import "ui"
import "SystemModel.js" as SystemModel
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null
  readonly property var activeRow: root?root.systemActiveRow:null
  readonly property bool hasActive: activeRow!==null&&activeRow!==undefined
  readonly property bool activeProtected: hasActive&&activeRow.protected===true
  readonly property bool canKill: hasActive&&!activeProtected
  readonly property string emptyText: !root?"":root.systemError!==""?root.systemError:root.systemLoading&&root.systemProcesses.length===0?strings.t("system.loading"):root.systemQuery.trim()!==""?strings.t("system.noMatches").arg(root.systemQuery):strings.t("system.noProcesses")
  readonly property string detailText: { if(!root)return"";if(hasActive){var parts=[SystemModel.processLabel(activeRow),strings.t("system.pid").arg(activeRow.pid)];if(activeProtected)parts.push(strings.t("system.protected"));return parts.join(" · ")}return root.systemLoading?strings.t("system.loading"):"" }
  Component.onCompleted: { if(island){island.systemInput=systemInput;island.systemList=processList} }
  function rowGlyph(row) { if(!row)return "󰒋";if(!row.isApp)return "󰒋";var text=String((row.appClass||"")+" "+(row.appTitle||"")+" "+(row.comm||"")).toLowerCase();if(/firefox|chrome|chromium|brave|zen|edge|browser|webkit/.test(text))return "󰖟";if(/kitty|alacritty|foot|ghostty|terminal|term|console/.test(text))return "󰞷";if(/spotify|music|mpv|vlc|audio/.test(text))return "󰓇";return "󰣆" }
  component SysPill: Rectangle { id: pillBtn; property string label: ""; property string tipText: ""; property bool active: false; signal hit
    width: labelText.implicitWidth+18; height: 26; radius: 9
    color: "transparent"
    GlassSurface { anchors.fill: parent; radius: pillBtn.radius
      tint: pillBtn.active ? root.accent : Qt.rgba(0.80,0.88,1.0,1)
      tintAlpha: pillBtn.active ? 0.24 : (pillMouse.containsMouse ? 0.13 : 0.065)
      sheen: pillBtn.active ? 1.02 : pillMouse.containsMouse ? 0.94 : 0.68
      rim: pillBtn.active ? 1.06 : pillMouse.containsMouse ? 0.96 : 0.72
      hover: pillMouse.containsMouse ? 1 : 0; depth: 0.88 }
    Rectangle { anchors.fill: parent; radius: pillBtn.radius; color: "transparent"; border.width: 1; border.color: pillBtn.active?Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.58):Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.13) }
    T { id: labelText; anchors.centerIn: parent; text: pillBtn.label; color: pillBtn.active?root.accent:root.fg; font.pixelSize: 9; font.bold: pillBtn.active }
    MouseArea { id: pillMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      onEntered: { if(pillBtn.tipText!=="")root.showTip(pillBtn.tipText,pillBtn) }
      onExited: root.hideTip(pillBtn)
      onClicked: pillBtn.hit() } }
  component SysAction: Rectangle { id: actionBtn; property string label: ""; property bool primary: false; property bool danger: false; property bool active: true; signal hit
    width: actionLabel.implicitWidth+18; height: 24; radius: 12
    color: "transparent"; opacity: actionBtn.active?1:.35
    GlassSurface {
      anchors.fill: parent; radius: actionBtn.radius
      tint: actionBtn.danger ? root.urgent : actionBtn.primary ? root.accent : Qt.rgba(0.80,0.88,1.0,1)
      tintAlpha: actionBtn.primary ? (actionMouse.containsMouse ? 0.54 : 0.40) : (actionMouse.containsMouse ? (actionBtn.danger ? 0.20 : 0.14) : 0.070)
      sheen: actionMouse.containsMouse ? 1.06 : 0.88; rim: actionMouse.containsMouse ? 1.06 : 0.92
      hover: actionMouse.containsMouse ? 1 : 0; depth: 0.88
    }
    Rectangle { anchors.fill: parent; radius: actionBtn.radius; color: "transparent"; border.width: 1
      border.color: actionBtn.primary ? Qt.rgba((actionBtn.danger?root.urgent:root.accent).r,(actionBtn.danger?root.urgent:root.accent).g,(actionBtn.danger?root.urgent:root.accent).b, actionMouse.containsMouse ? 0.72 : 0.52) : actionBtn.danger ? Qt.rgba(root.urgent.r,root.urgent.g,root.urgent.b,.48) : Qt.rgba(root.fg.r,root.fg.g,root.fg.b, actionMouse.containsMouse ? 0.24 : 0.14) }
    T { id: actionLabel; anchors.centerIn: parent; text: actionBtn.label; color: actionBtn.primary?"#ffffff":actionBtn.danger?root.urgent:root.fg; font.pixelSize: 10; font.bold: actionBtn.primary }
    MouseArea { id: actionMouse; anchors.fill: parent; hoverEnabled: true; enabled: actionBtn.active; cursorShape: Qt.PointingHandCursor; onClicked: actionBtn.hit() } }
  component MetricTile: Rectangle { id: tile; property string label: ""; property string value: ""; property string sub: ""; property real fraction: 0; property color barColor: root.accent; property color valueColor: root.fg
    height: 44; radius: 9; color: "transparent"
    GlassSurface { anchors.fill: parent; radius: tile.radius; tintAlpha: 0.062; sheen: 0.72; rim: 0.80; depth: 0.88 }
    Rectangle { anchors.fill: parent; radius: tile.radius; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.11) }
    T { anchors { left: parent.left; leftMargin: 8; top: parent.top; topMargin: 5 } text: tile.label; font.pixelSize: 8; font.letterSpacing: .5 }
    DialNumber { anchors { right: parent.right; rightMargin: 8; top: parent.top; topMargin: 3 } text: tile.value; color: tile.valueColor; font: Qt.font({ family: Style.font.family, pixelSize: 13, bold: true }) }
    DialNumber { x: 8; y: 21; width: parent.width - 16; text: tile.sub; color: root.dim; font: Qt.font({ family: Style.font.family, pixelSize: 8 }) }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 6 } height: 3; radius: 1.5; color: root.chip
      Rectangle { width: parent.width*Math.max(0,Math.min(1,tile.fraction)); height: parent.height; radius: 1.5; color: tile.barColor
        Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } } } } }
  Item { anchors.fill: parent; opacity: root.settingsMenuOpen&&root.settingsFocus==="system"?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }
    Item { x: 18; y: 12; width: parent.width-36; height: 32
      G { id: systemGlyphText; anchors { left: parent.left; verticalCenter: parent.verticalCenter } text: root.settingsGlyph; font.pixelSize: 22 }
      Row { id: systemHeaderActions; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
        IconBtn { box: 24; glyph: root.systemPaused?"󰐊":"󰏤"; ink: root.systemPaused?root.accent:root.dim; tip: root.systemPaused?strings.t("system.resume"):strings.t("system.pause"); anchors.verticalCenter: parent.verticalCenter
          onHit: { root.toggleSystemPause();if(root.systemInput)root.systemInput.forceActiveFocus() } }
        IconBtn { box: 24; glyph: "󰑓"; ink: root.systemLoading?root.accent:root.dim; tip: strings.t("system.refresh"); anchors.verticalCenter: parent.verticalCenter
          onHit: { root.refreshSystem();if(root.systemInput)root.systemInput.forceActiveFocus() } }
        IconBtn { box: 24; glyph: "󰅖"; ink: root.dim; anchors.verticalCenter: parent.verticalCenter; onHit: root.closeSettingsMenu() } }
      Column { anchors { left: systemGlyphText.right; leftMargin: 10; right: systemHeaderActions.left; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 1
        T { width: parent.width; text: root.settingsTitle; elide: Text.ElideRight; color: root.fg; font.pixelSize: 13; font.bold: true }
        T { width: parent.width; text: root.settingsStatus; elide: Text.ElideRight; font.pixelSize: 10 } } }
    Row { x: 18; y: 46; width: parent.width-36; height: 44; spacing: 6
      MetricTile { width: (parent.width-18)/4; label: strings.t("system.cpu"); value: Math.round(Math.max(0,Math.min(1,root.cpuNow))*100)+"%"
        sub: root.systemSnapshot?(root.systemSnapshot.cores+(root.systemSnapshot.cores===1?" core":" cores")):""; fraction: Math.max(0,Math.min(1,root.cpuNow))
        barColor: root.cpuNow>.85?root.urgent:root.accent; valueColor: root.cpuNow>.85?root.urgent:root.fg }
      MetricTile { width: (parent.width-18)/4; label: strings.t("system.memory"); value: root.memNow+"%"
        sub: root.systemSnapshot?SystemModel.formatMemoryShort(root.systemSnapshot.mem.used)+" / "+SystemModel.formatMemoryShort(root.systemSnapshot.mem.total):""; fraction: root.memNow/100
        barColor: root.memNow>85?root.urgent:root.accent; valueColor: root.memNow>85?root.urgent:root.fg }
      MetricTile { width: (parent.width-18)/4; label: strings.t("system.temperature"); value: root.tempNow>=0?root.tempNow.toFixed(1)+"°C":"—"
        sub: root.tempLabel; fraction: root.tempNow>=0?Math.max(0,Math.min(1,root.tempNow/100)):0
        barColor: root.tempNow>=85?root.urgent:root.tempNow>=72?root.orange:root.accent; valueColor: root.tempNow>=85?root.urgent:root.tempNow>=72?root.orange:root.fg }
      MetricTile { width: (parent.width-18)/4; label: strings.t("system.load"); value: Number(root.loadNow&&root.loadNow.length>0?root.loadNow[0]:0).toFixed(2)
        sub: root.systemSnapshot?SystemModel.formatUptime(root.systemSnapshot.uptime)+" up":""; fraction: root.systemSnapshot&&root.systemSnapshot.cores>0?Math.max(0,Math.min(1,Number(root.loadNow[0]||0)/root.systemSnapshot.cores)):0
        barColor: root.systemSnapshot&&root.systemSnapshot.cores>0&&Number(root.loadNow[0]||0)/root.systemSnapshot.cores>.85?root.urgent:root.accent; valueColor: root.systemSnapshot&&root.systemSnapshot.cores>0&&Number(root.loadNow[0]||0)/root.systemSnapshot.cores>.85?root.urgent:root.fg } }
    Row { x: 18; y: 96; width: parent.width-36; height: 26; spacing: 6
      Rectangle { id: searchBox; width: parent.width-appsPill.width-sortPill.width-12; height: parent.height; radius: 8; color: "transparent"
        GlassSurface { anchors.fill: parent; radius: 8; tintAlpha: systemInput.activeFocus ? 0.105 : 0.062; sheen: systemInput.activeFocus ? 0.92 : 0.68; rim: systemInput.activeFocus ? 0.96 : 0.72; depth: 0.85 }
        Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.width: 1; border.color: systemInput.activeFocus?Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.55):Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.13) }
        G { id: searchGlyph; anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter } text: "󰍉"; color: root.dim; font.pixelSize: 14 }
        TextInput { id: systemInput; anchors { left: searchGlyph.right; leftMargin: 6; right: searchClear.left; rightMargin: 4; verticalCenter: parent.verticalCenter } height: 24
          verticalAlignment: TextInput.AlignVCenter; color: root.fg; selectionColor: root.accent; selectedTextColor: "#000000"; font.family: Style.font.family; font.pixelSize: 11; selectByMouse: true; clip: true; readOnly: root.confirmOpen
          focus: root.settingsMenuOpen&&root.settingsFocus==="system"
          onTextChanged: { if(root.systemQuery!==text)root.setSystemQuery(text) }
          Keys.onPressed: function(event){ root.handleSystemKey(event) } }
        T { anchors.fill: systemInput; verticalAlignment: Text.AlignVCenter; visible: !systemInput.text&&!systemInput.preeditText; text: strings.t("system.search"); color: root.dim; font.pixelSize: 11; elide: Text.ElideRight }
        IconBtn { id: searchClear; visible: root.systemQuery!==""; box: 22; glyph: "󰅖"; ink: root.dim; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
          onHit: { root.setSystemQuery("");if(root.systemInput)root.systemInput.forceActiveFocus() } } }
      SysPill { id: appsPill; label: root.systemAppsOnly?strings.t("system.apps"):strings.t("system.all"); active: root.systemAppsOnly
        tipText: root.systemAppsOnly?strings.t("system.allHint"):strings.t("system.appsHint")
        onHit: { root.toggleSystemAppsOnly();if(root.systemInput)root.systemInput.forceActiveFocus() } }
      SysPill { id: sortPill; label: strings.t("system.sortHint").arg(root.systemSortLabel).split(" · ")[0]; active: root.systemSort!=="cpu"
        tipText: strings.t("system.sortHint").arg(root.systemSortLabel)
        onHit: { root.cycleSystemSort(1);if(root.systemInput)root.systemInput.forceActiveFocus() } } }
    Item { x: 18; y: 127; width: parent.width-36; height: 14
      T { anchors { left: parent.left; leftMargin: 33; verticalCenter: parent.verticalCenter } text: strings.t("system.processes"); font.pixelSize: 8; font.letterSpacing: .5 }
      T { anchors { right: parent.right; rightMargin: 60; verticalCenter: parent.verticalCenter } width: 44; horizontalAlignment: Text.AlignRight; text: strings.t("system.cpu"); font.pixelSize: 8; font.letterSpacing: .5 }
      T { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 44; horizontalAlignment: Text.AlignRight; text: strings.t("system.memory"); font.pixelSize: 8; font.letterSpacing: .5 } }
    Item { x: 18; y: 143; width: parent.width-36; height: 182
      ListView { id: processList; anchors.fill: parent; model: root.systemVisibleProcesses; spacing: 2; clip: true; boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle { id: processRow; required property var modelData; required property int index; readonly property var proc: modelData
          readonly property bool selected: proc.pid===root.systemSelectedPid
          readonly property string subtitle: { var parts=[];if(proc.isApp&&proc.appClass&&proc.appClass!=="")parts.push(proc.appClass);parts.push(strings.t("system.pid").arg(proc.pid));if(proc.protected)parts.push(strings.t("system.protected"));return parts.join(" · ") }
          width: processList.width; height: 28; radius: 7
          color: "transparent"
          GlassSurface { anchors.fill: parent; radius: 7; opacity: selected ? 1 : rowMouse.containsMouse ? 0.72 : 0; tintAlpha: selected ? 0.13 : 0.075; sheen: selected ? 0.86 : 0.66; rim: selected ? 0.94 : 0.72; depth: 0.85; Behavior on opacity { NumberAnimation { duration: Style.duration(100) } } }
          Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border.width: selected?1:0; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.16) }
          Rectangle { id: rowLead; anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter } width: 20; height: 20; radius: 4; color: "transparent"
            GlassSurface { anchors.fill: parent; radius: 4; tintAlpha: 0.065; sheen: 0.62; rim: 0.70; depth: 0.8 }
            G { anchors.centerIn: parent; text: islandPart.rowGlyph(processRow.proc); color: processRow.proc.isApp?root.accent:root.dim; font.pixelSize: 11 } }
          Column { anchors { left: rowLead.right; leftMargin: 7; right: cpuValue.left; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 0
            T { width: parent.width; text: processRow.proc.comm; elide: Text.ElideRight; color: root.fg; font.pixelSize: 11; font.bold: processRow.proc.isApp }
            T { width: parent.width; text: processRow.subtitle; elide: Text.ElideRight; color: root.dim; font.pixelSize: 8; opacity: .9 } }
          DialNumber { id: cpuValue; anchors { right: ramValue.left; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 44; horizontalAlignment: Text.AlignRight
            text: SystemModel.formatCpu(processRow.proc.cpu); color: processRow.proc.cpu>=50?root.urgent:processRow.proc.cpu>=1?root.fg:root.dim; font: Qt.font({ family: Style.font.family, pixelSize: 10, bold: processRow.proc.cpu>=1 }) }
          DialNumber { id: ramValue; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 44; horizontalAlignment: Text.AlignRight
            text: SystemModel.formatMemoryShort(processRow.proc.rss); color: root.fg; opacity: .86; font: Qt.font({ family: Style.font.family, pixelSize: 10 }) }
          MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { root.selectSystem(processRow.proc.pid);if(root.systemInput)root.systemInput.forceActiveFocus() } } } }
      Column { anchors.centerIn: parent; width: parent.width-28; spacing: 6; visible: root.systemVisibleProcesses.length===0
        G { anchors.horizontalCenter: parent.horizontalCenter; text: root.systemError!==""?"󰀪":"󰍛"; color: root.systemError!==""?root.urgent:root.accent; opacity: .8; font.pixelSize: 24 }
        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: islandPart.emptyText; color: root.fg; opacity: .72; font.pixelSize: 11; wrapMode: Text.WordWrap } } }
    Item { x: 18; y: 331; width: parent.width-36; height: 26
      T { anchors { left: parent.left; right: footerActions.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: islandPart.detailText; elide: Text.ElideRight; color: islandPart.activeProtected?root.orange:root.dim; font.pixelSize: 9 }
      Row { id: footerActions; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
        SysAction { label: strings.t("system.terminate"); danger: true; active: islandPart.canKill; onHit: root.requestSystemKill("TERM") }
        SysAction { label: strings.t("system.forceKill"); primary: true; danger: true; active: islandPart.canKill; onHit: root.requestSystemKill("KILL") } } }
    T { x: 18; y: 356; width: parent.width-36; height: parent.height-y-2; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: strings.t("system.hint"); wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 1.05; font.pixelSize: 8; opacity: .65 } }
  }
