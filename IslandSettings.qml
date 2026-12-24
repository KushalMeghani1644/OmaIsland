import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "ui"
import "IslandMenus.js" as IslandMenus
import Quickshell.Networking
import Quickshell.Services.UPower
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null; property date clockDate: root?root.clockDate:new Date; Component.onCompleted: { if(island){island.wifiPasswordInput=wifiPasswordInput;island.wifiIdentityInput=wifiIdentityInput} }
  Item { id: settingsMenuRoot; x: 0; y: 0; width: parent.width; height: parent.height; opacity: root.settingsMenuOpen&&root.settingsFocus!=="clipboard"&&root.settingsFocus!=="system"&&root.settingsFocus!=="notifications"?1:0; visible: opacity>0; Behavior on opacity {
      NumberAnimation { duration: Style.duration(160) } }
    Item { x: 18; y: 14; width: parent.width-36; height: 34; G { id: settingsGlyphText; anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: root.settingsGlyph; font.pixelSize: 23 }
      Row { id: settingsHeaderActions; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 10; T { visible: root.settingsFocus==="battery"; text: root.batteryPresent?Commons.I18n.formatNumber(Math.round(root.batteryFraction*100))+"%":"—"; color: root.fg; font.pixelSize: 22; font.bold: true
          anchors.verticalCenter: parent.verticalCenter }
        Ui.ToggleSwitch { visible: root.settingsFocus==="wifi"?root.wifiTogglable:root.settingsFocus==="bluetooth"&&root.btAdapter!==null; anchors.verticalCenter: parent.verticalCenter
          checked: root.settingsFocus==="wifi"?root.wifiTogglable&&Networking.wifiEnabled:root.btAdapter!==null&&root.btAdapter.enabled; onToggled: { if(root.settingsFocus==="wifi")root.toggleWifiRadio();else if(root.settingsFocus==="bluetooth")root.toggleBluetoothRadio() }
          foreground: root.fg; accent: root.accent; trackHeight: 20 }
        IconBtn { visible: root.settingsFocus==="weather"||root.settingsFocus==="clocks"||root.settingsFocus==="agents"; glyph: "󰑓"; box: 24; ink: root.dim; tip: strings.t("menu.refresh"); anchors.verticalCenter: parent.verticalCenter
          onHit: { if(root.settingsFocus==="weather")root.refreshWeather(true);else if(root.settingsFocus==="agents")root.refreshAgents();else root.refreshStatus() } }
        IconBtn { glyph: "󰅖"; box: 24; ink: root.dim; anchors.verticalCenter: parent.verticalCenter; onHit: root.closeSettingsMenu() } }
      Column { anchors { left: settingsGlyphText.right; leftMargin: 10; right: settingsHeaderActions.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 2; T { width: parent.width; text: root.settingsTitle; elide: Text.ElideRight; color: root.fg; font.pixelSize: 13; font.bold: true }
        T { width: parent.width; text: root.settingsStatus; elide: Text.ElideRight; font.pixelSize: 10 } } }
    Rectangle { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 56; width: parent.width-36; height: 6; radius: 3; color: root.chip; Rectangle {
        width: parent.width*root.batteryFraction; height: parent.height; radius: 3; color: root.batteryFraction<=.15?root.urgent:root.accent; Behavior on width { NumberAnimation {
            duration: Style.duration(150); easing.type: Easing.OutCubic } } } }
    Row { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 74; width: parent.width-36; height: 26; spacing: 12; Repeater {
        model: [{label:strings.t("battery.size"),value:root.batteryReading("size")||"—"},{label:strings.t("battery.health"),value:root.batteryReading("health")||"—"},{label:UPower.onBattery?strings.t("battery.timeLeft"):strings.t("battery.timeToFull"),value:root.batteryReading("time")||"—"}]
        delegate: Column { required property var modelData; width: (parent.width-24)/3; spacing: 3; T { width: parent.width; text: modelData.label; font.pixelSize: 9; elide: Text.ElideRight }
          T { width: parent.width; text: modelData.value; color: root.fg; font.pixelSize: 12; elide: Text.ElideRight } } } }
    Item { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 108; width: parent.width-36; height: 12; T { anchors.verticalCenter: parent.verticalCenter; text: strings.t("battery.history").toUpperCase()
        font.pixelSize: 8 }
      T { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: strings.t("battery.usage24h").arg(Commons.I18n.formatNumber(Math.floor(root.batteryHistory.screen/3600))).arg(Commons.I18n.formatNumber(Math.floor(root.batteryHistory.screen%3600/60))).arg(Commons.I18n.formatNumber(Math.round(root.batteryHistory.used)))
        font.pixelSize: 9 } }
    Item { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 124; width: parent.width-36; height: 50; Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1; color: root.dim; opacity: .18 }
      Row { id: batteryChartRow; anchors.fill: parent; spacing: 2; Repeater { model: root.batteryHistory.columns; delegate: Item { required property var modelData; width: (batteryChartRow.width-46)/24; height: batteryChartRow.height
            Rectangle { visible: modelData.level>=0; anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
              height: modelData.level>=0?Math.max(2,parent.height*modelData.level/100):0; radius: 1; color: root.fg; opacity: .85 } } } } }
    T { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 184; text: strings.t("battery.powerProfile").toUpperCase(); font.pixelSize: 8 }
    Row { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 196; width: parent.width-36; height: 20; spacing: 6; Repeater { model: root.powerProfiles; delegate: Rectangle {
          required property string modelData; width: (parent.width-12)/Math.max(1,root.powerProfiles.length); height: 20; radius: 3; color: root.activePowerProfile===modelData?root.chip:"transparent"; border.width: 1
          border.color: root.activePowerProfile===modelData?root.dim:Qt.rgba(root.dim.r,root.dim.g,root.dim.b,.55); T { anchors.centerIn: parent
            text: modelData==="power-saver"?strings.t("battery.profilePowerSaver"):modelData==="balanced"?strings.t("battery.profileBalanced"):modelData==="performance"?strings.t("battery.profilePerformance"):modelData.charAt(0).toUpperCase()+modelData.slice(1)
            color: root.fg; font.pixelSize: 9 }
          MouseArea { anchors.fill: parent; onClicked: root.setPowerProfile(modelData) } } } }
    Column { opacity: root.settingsFocus==="wifi"&&!root.wifiPromptOpen?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 2; Item { width: parent.width; height: 16; T {
          anchors.verticalCenter: parent.verticalCenter; text: strings.t("wifi.networks"); font.pixelSize: 9 }
        T { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: root.wifiNetworkRows.length>0?strings.t("wifi.available").arg(root.wifiNetworkRows.length):""; font.pixelSize: 9 } }
      Flickable { id: wifiList; width: parent.width; height: Math.min(wifiColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: wifiColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: wifiColumn; width: wifiList.width; spacing: 2; Repeater {
            model: root.wifiNetworkRows; delegate: MenuRow { required property var modelData; rowData: modelData; glyph: root.wifiSignalGlyph(modelData.signal); name: modelData.ssid; connected: modelData.connected
              detail: modelData.connected?strings.t("wifi.connected"):modelData.known?strings.t("wifi.saved"):modelData.secured?"󰌾":""; onActivated: root.pressWifiRow(modelData); onMenu: { var p=mapToItem(settingsMenuRoot,0,0);root.openSettingsContext("wifi",modelData,p.x,p.y) } } } } }
      T { width: parent.width; visible: root.wifiNetworkRows.length===0; text: !root.wifiTogglable?strings.t("wifi.unavailable"):!Networking.wifiEnabled?strings.t("wifi.turnOnToScan"):strings.t("wifi.none"); wrapMode: Text.WordWrap
        font.pixelSize: 10 } }
    Column { opacity: root.settingsFocus==="wifi"&&root.wifiPromptOpen?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 7; T { width: parent.width; text: strings.t("wifi.connectTitle").arg(root.wifiPromptSsid)
        elide: Text.ElideRight; color: root.fg; font.pixelSize: 12; font.weight: Font.DemiBold }
      T { visible: root.wifiPromptEnterprise; text: strings.t("wifi.username"); font.pixelSize: 9 }
      Rectangle { visible: root.wifiPromptEnterprise; width: parent.width; height: 28; radius: 7; color: root.chip; TextInput { id: wifiIdentityInput; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
          verticalAlignment: TextInput.AlignVCenter; color: root.fg; font.family: Style.font.family; font.pixelSize: 11; selectByMouse: true; clip: true; enabled: !root.wifiPromptBusy; text: root.wifiPromptIdentity
          onTextChanged: root.wifiPromptIdentity=text; onAccepted: { if(wifiPasswordInput)wifiPasswordInput.forceActiveFocus() }
          Keys.onEscapePressed: root.closeWifiPrompt() } }
      T { text: strings.t("wifi.password"); font.pixelSize: 9 }
      Rectangle { width: parent.width; height: 28; radius: 7; color: root.chip; TextInput { id: wifiPasswordInput; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; verticalAlignment: TextInput.AlignVCenter
          color: root.fg; font.family: Style.font.family; font.pixelSize: 11; selectByMouse: true; clip: true; enabled: !root.wifiPromptBusy; echoMode: TextInput.Password; text: root.wifiPromptPassword
          onTextChanged: root.wifiPromptPassword=text; onAccepted: root.submitWifiPrompt(); Keys.onEscapePressed: root.closeWifiPrompt() } }
      T { width: parent.width; visible: root.wifiPromptError!==""; text: root.wifiPromptError; wrapMode: Text.WordWrap; color: root.urgent; font.pixelSize: 9 }
      Item { width: parent.width; height: 28; Row { anchors.right: parent.right; spacing: 8; Rectangle { width: 84; height: 28; radius: 7; color: wifiCancelMouse.containsMouse?root.chip:"transparent"; border.width: 1
            border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.16); T { anchors.centerIn: parent; text: strings.t("wifi.cancel"); font.pixelSize: 11 }
            MouseArea { id: wifiCancelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeWifiPrompt() } }
          Rectangle { width: 92; height: 28; radius: 7; color: Qt.rgba(root.accent.r,root.accent.g,root.accent.b,root.wifiPromptBusy?.35:wifiConnectMouse.containsMouse?.9:.75); T {
              anchors.centerIn: parent; text: root.wifiPromptBusy?strings.t("wifi.connecting"):strings.t("wifi.connect"); color: Qt.rgba(0,0,0,.9); font.pixelSize: 11; font.weight: Font.DemiBold }
            MouseArea { id: wifiConnectMouse; anchors.fill: parent; hoverEnabled: true; enabled: !root.wifiPromptBusy; cursorShape: Qt.PointingHandCursor; onClicked: root.submitWifiPrompt() } } } } }
    Column { opacity: root.settingsFocus==="bluetooth"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 2; Item { width: parent.width; height: 16; T {
          anchors.verticalCenter: parent.verticalCenter; text: root.btAdapter&&root.btAdapter.discovering?strings.t("bluetooth.scanning"):strings.t("bluetooth.paired"); font.pixelSize: 9 }
        T { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: root.bluetoothRows.length>0?strings.t("bluetooth.available").arg(root.bluetoothRows.length):""; font.pixelSize: 9 } }
      Flickable { id: btList; width: parent.width; height: Math.min(btColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: btColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: btColumn; width: btList.width; spacing: 2; Repeater { model: root.bluetoothRows; delegate: MenuRow {
              required property var modelData; rowData: modelData; glyph: modelData.connected?"󰂱":"󰂯"; name: modelData.name; connected: modelData.connected
              detail: modelData.connected?modelData.battery>=0?Commons.I18n.formatNumber(Math.round(modelData.battery*100))+"%":strings.t("bluetooth.connected"):modelData.known?strings.t("bluetooth.saved"):strings.t("bluetooth.availableOne")
              onActivated: root.pressBluetoothRow(modelData); onMenu: { var p=mapToItem(settingsMenuRoot,0,0);root.openSettingsContext("bluetooth",modelData,p.x,p.y) } } } } }
      T { width: parent.width; visible: root.bluetoothRows.length===0; text: !root.btAdapter?strings.t("bluetooth.noAdapter"):!root.btAdapter.enabled?strings.t("bluetooth.turnOnToScan"):strings.t("bluetooth.none"); wrapMode: Text.WordWrap
        font.pixelSize: 10 } }
    Column { opacity: root.settingsFocus==="weather"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 12; Row { width: parent.width; height: 56; spacing: 12; G {
          anchors.verticalCenter: parent.verticalCenter; text: root.weatherReport?root.weatherReport.glyph:"󰖐"; color: root.weatherReport?root.accent:root.dim; font.pixelSize: 40 }
        Column { anchors.verticalCenter: parent.verticalCenter; width: parent.width-64; spacing: 1; T { text: root.weatherReport?root.weatherReport.temp:"—"; color: root.fg; font.pixelSize: 28; font.bold: true }
          T { width: parent.width; text: root.weatherReport?root.weatherReport.condition:strings.t("weather.updating"); elide: Text.ElideRight; color: root.fg; font.pixelSize: 12 }
          T { width: parent.width; text: root.weatherReport&&root.weatherReport.location!==""?root.weatherReport.location:strings.t("weather.local"); elide: Text.ElideRight; font.pixelSize: 9 } } }
      Row { width: parent.width; height: 28; spacing: 8; Repeater { model: root.weatherDetails; delegate: Column { required property var modelData; width: (parent.width-24)/4; spacing: 2; T {
              width: parent.width; text: modelData.label; font.pixelSize: 8; elide: Text.ElideRight }
            T { width: parent.width; text: modelData.value; color: root.fg; font.pixelSize: 11; elide: Text.ElideRight } } } }
      Item { width: parent.width; height: 12; T { anchors.verticalCenter: parent.verticalCenter; text: strings.t("weather.forecast").toUpperCase(); font.pixelSize: 8 }
        T { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          visible: root.weatherLoading; text: strings.t("weather.updating"); font.pixelSize: 9 } }
      Row { width: parent.width; height: 46; spacing: 8; Repeater { model: root.weatherDays; delegate: Column { required property var modelData; width: (parent.width-16)/3; spacing: 1; T {
              anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.pixelSize: 9 }
            G { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.glyph; font.pixelSize: 18 }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.high+" / "+modelData.low; color: root.fg; font.pixelSize: 10 } } } }
      T { width: parent.width; visible: root.weatherError!==""; text: root.weatherError; wrapMode: Text.WordWrap; font.pixelSize: 10 } }
    Column { opacity: root.settingsFocus==="clocks"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 2; Item { width: parent.width; height: 16; T {
          anchors.verticalCenter: parent.verticalCenter; text: strings.t("clocks.cities").toUpperCase(); font.pixelSize: 9 }
        T { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: root.clockZones.length+""; font.pixelSize: 9 } }
      Flickable { id: clockList; width: parent.width; height: Math.min(clockColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: clockColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: clockColumn; width: clockList.width; spacing: 2; Repeater {
            model: root.clockRows; delegate: Item { required property var modelData; width: parent.width; height: 38; G { id: clockDayGlyph; anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: modelData.day?"󰖙":"󰖔"; color: modelData.day?root.accent:root.dim; font.pixelSize: 14 }
              Column { anchors { left: clockDayGlyph.right; leftMargin: 10; right: clockTime.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 1; T { width: parent.width; text: modelData.label; elide: Text.ElideRight; color: root.fg; font.pixelSize: 11; font.bold: true }
                T { width: parent.width; text: modelData.sub; elide: Text.ElideRight; font.pixelSize: 8 } }
              Column { id: clockTime; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 74; spacing: 1; T { width: parent.width; horizontalAlignment: Text.AlignRight; text: modelData.time; color: root.fg; font.pixelSize: 16; font.bold: true }
                T { width: parent.width; horizontalAlignment: Text.AlignRight; text: modelData.offset; visible: modelData.offset!==""; font.pixelSize: 8 } } } } } }
      T { width: parent.width; visible: root.clockZones.length===0; text: strings.t("clocks.empty"); wrapMode: Text.WordWrap; font.pixelSize: 10 } }
    Column { opacity: root.settingsFocus==="agents"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 3; Item { width: parent.width; height: 18; T {
          anchors.verticalCenter: parent.verticalCenter; text: strings.t("agents.header").toUpperCase(); font.pixelSize: 10 }
        T { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: IslandMenus.formatTokens(IslandMenus.totalToday(root.agentRows))+" "+strings.t("agents.today"); font.pixelSize: 10 } }
      Flickable { id: agentList; width: parent.width; height: Math.min(agentColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: agentColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: agentColumn; width: agentList.width; spacing: 2; Repeater {
            model: root.agentRows; delegate: Item { required property var modelData; width: parent.width; height: modelData.limits.length>0?60:48; T { anchors { left: parent.left; top: parent.top }
                width: parent.width-100; text: modelData.name; elide: Text.ElideRight; color: root.fg; font.pixelSize: 12; font.bold: true }
              T { anchors { right: parent.right; top: parent.top }
                text: modelData.todayText; color: root.fg; font.pixelSize: 10 }
              T { anchors { left: parent.left; top: parent.top; topMargin: 18 }
                width: parent.width-100; text: modelData.status!==""?modelData.status:modelData.tier!==""?modelData.tier:strings.t("agents.noLimits"); elide: Text.ElideRight; font.pixelSize: 9 }
              Column { anchors { right: parent.right; top: parent.top; topMargin: 19 }
                width: 92; spacing: 2; visible: modelData.limits.length>0; T { width: parent.width; horizontalAlignment: Text.AlignRight; text: modelData.limitLabel+" "+Math.round(modelData.limitPercent*100)+"%"
                  color: modelData.limitPercent>=.9?root.urgent:root.dim; font.pixelSize: 9 }
                Rectangle { width: parent.width; height: 4; radius: 2; color: root.chip; Rectangle { width: parent.width*IslandMenus.clamp01(modelData.limitPercent); height: parent.height; radius: 2
                    color: modelData.limitPercent>=.9?root.urgent:root.accent } }
                T { width: parent.width; horizontalAlignment: Text.AlignRight; visible: IslandMenus.formatResetAt(modelData.limitResetAt,root.clockDate.getTime())!==""
                  text: IslandMenus.formatResetAt(modelData.limitResetAt,root.clockDate.getTime()); font.pixelSize: 9; elide: Text.ElideRight } }
              T { anchors { right: parent.right; top: parent.top; topMargin: 19 }
                visible: modelData.limits.length===0&&modelData.balanceText!==""; text: modelData.balanceText+" "+strings.t("agents.left"); color: root.fg; font.pixelSize: 10 }
              T { anchors { right: parent.right; top: parent.top; topMargin: 19 }
                visible: modelData.limits.length===0&&modelData.balanceText===""&&modelData.spendText!==""; text: modelData.spendText; color: root.fg; font.pixelSize: 10 } } } } }
      T { width: parent.width; visible: root.agentRows.length===0; text: root.agentsLoading?strings.t("agents.reading"):strings.t("agents.empty"); wrapMode: Text.WordWrap; font.pixelSize: 10 } }
    Item { id: settingsContextLayer; visible: root.settingsContextOpen; z: 30; x: 0; y: 46; width: parent.width; height: parent.height-46; MouseArea { anchors.fill: parent; onClicked: root.closeSettingsContext() }
      Rectangle { id: settingsContextCard; readonly property real menuW: 196; readonly property real menuH: settingsContextColumn.implicitHeight+8; x: Math.max(8,Math.min(root.settingsContextX+24,parent.width-menuW-8))
        y: Math.max(4,Math.min(root.settingsContextY-46+27,parent.height-menuH-8)); width: menuW; height: menuH; radius: 10; color: Qt.rgba(0,0,0,.94); border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.18); Column {
          id: settingsContextColumn; x: 4; y: 4; width: parent.width-8; spacing: 0; Repeater { model: root.settingsContextActions; delegate: Rectangle {
              required property var modelData; width: parent.width; height: 28; radius: 6; color: settingsContextRowMouse.containsMouse?root.chip:"transparent"; T { anchors {
                  left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                text: modelData.label; elide: Text.ElideRight; color: modelData.danger?root.urgent:root.fg; font.pixelSize: 11 }
              MouseArea { id: settingsContextRowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.settingsContextAction(modelData.id) } } } } } } } }
