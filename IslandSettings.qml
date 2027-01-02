import QtQuick
import qs.Commons
import qs.Commons as Commons
import "ui"
import "IslandMenus.js" as IslandMenus
import Quickshell.Networking
import Quickshell.Services.UPower
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null; property date clockDate: root?root.clockDate:new Date
  readonly property bool animate: Style.duration(1) > 0
  readonly property var powerProfileTabs: {
    var profiles = root && root.powerProfiles ? root.powerProfiles : []
    var out = []
    for (var i = 0; i < profiles.length; i++) out.push({ key: profiles[i], label: islandPart.powerProfileLabel(profiles[i]) })
    return out
  }
  readonly property int powerProfileIndex: {
    var profiles = root && root.powerProfiles ? root.powerProfiles : []
    if (profiles.length === 0) return -1
    var index = profiles.indexOf(root.activePowerProfile)
    return index >= 0 ? index : 0
  }
  function powerProfileLabel(profile) {
    if (profile === "power-saver") return strings ? strings.t("battery.profilePowerSaver") : "Power-saver"
    if (profile === "balanced") return strings ? strings.t("battery.profileBalanced") : "Balanced"
    if (profile === "performance") return strings ? strings.t("battery.profilePerformance") : "Performance"
    if (!profile) return ""
    var text = String(profile)
    return text.charAt(0).toUpperCase() + text.slice(1)
  }
  // Tracks whether the context menu is still mounted during its shrink-back exit animation.
  property bool contextMounted: false
  property real contextTargetAnchorX: 0
  property real contextTargetAnchorY: 0
  property bool contextOpening: false
  property bool contextClosing: false
  property real contextOpenProgress: 0
  Component.onCompleted: {
    if(island){island.wifiPasswordInput=wifiPasswordInput;island.wifiIdentityInput=wifiIdentityInput}
    if(root && root.settingsContextOpen) syncContextState()
  }
  function syncContextState() {
    if (!root) return
    if (root.settingsContextOpen) {
      contextCloseTimer.stop()
      contextClosing = false
      // If an IPC caller passed the row's left edge (x < 48), snap anchor to
      // the row's right-side three-dots button so the menu always emerges from it.
      var rawX = root.settingsContextX
      var rawY = root.settingsContextY
      contextTargetAnchorX = rawX < 48 ? (settingsMenuRoot.width - 18 - 12) : rawX
      contextTargetAnchorY = rawY
      contextMounted = true
      contextOpening = false
      contextOpenProgress = 0
      // Let the card lay out at the anchor circle for one frame before springing open.
      Qt.callLater(function() {
        if (root && root.settingsContextOpen) {
          contextOpening = true
          contextOpenProgress = 1
        }
      })
    } else if (contextMounted) {
      contextOpening = false
      contextClosing = true
      contextOpenProgress = 0
      if (islandPart.animate) {
        contextCloseTimer.restart()
      } else {
        contextClosing = false
        contextMounted = false
      }
    }
  }
  Timer {
    id: contextCloseTimer
    interval: 260
    repeat: false
    onTriggered: {
      if (!root || !root.settingsContextOpen) {
        islandPart.contextClosing = false
        islandPart.contextMounted = false
      }
    }
  }
  Connections {
    target: root
    function onSettingsContextOpenChanged() { islandPart.syncContextState() }
    function onSettingsContextXChanged() { if (root.settingsContextOpen) islandPart.syncContextState() }
    function onSettingsContextYChanged() { if (root.settingsContextOpen) islandPart.syncContextState() }
  }
  Item { id: settingsMenuRoot; x: 0; y: 0; width: parent.width; height: parent.height; opacity: root.settingsMenuOpen&&root.settingsFocus!=="clipboard"&&root.settingsFocus!=="system"&&root.settingsFocus!=="notifications"?1:0; visible: opacity>0; Behavior on opacity {
      NumberAnimation { duration: Style.duration(160) } }
    Item { x: 18; y: 14; width: parent.width-36; height: 34; G { id: settingsGlyphText; anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: root.settingsGlyph; font.pixelSize: 23 }
      Row { id: settingsHeaderActions; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 10; DialNumber { visible: root.settingsFocus==="battery"; text: root.batteryPresent?Commons.I18n.formatNumber(Math.round(root.batteryFraction*100))+"%":"—"; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:22,bold:true})
          anchors.verticalCenter: parent.verticalCenter }
        TogglePill { visible: root.settingsFocus==="wifi"?root.wifiTogglable:root.settingsFocus==="bluetooth"&&root.btAdapter!==null; anchors.verticalCenter: parent.verticalCenter
          checked: root.settingsFocus==="wifi"?root.wifiTogglable&&Networking.wifiEnabled:root.btAdapter!==null&&root.btAdapter.enabled; onToggled: { if(root.settingsFocus==="wifi")root.toggleWifiRadio();else if(root.settingsFocus==="bluetooth")root.toggleBluetoothRadio() } }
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
          DialNumber { width: parent.width; text: modelData.value; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:12}) } } } }
    Item { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 108; width: parent.width-36; height: 12; T { anchors.verticalCenter: parent.verticalCenter; text: strings.t("battery.history").toUpperCase()
        font.pixelSize: 8 }
      DialNumber { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: strings.t("battery.usage24h").arg(Commons.I18n.formatNumber(Math.floor(root.batteryHistory.screen/3600))).arg(Commons.I18n.formatNumber(Math.floor(root.batteryHistory.screen%3600/60))).arg(Commons.I18n.formatNumber(Math.round(root.batteryHistory.used)))
        color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:9}) } }
    Item { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 124; width: parent.width-36; height: 50; Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1; color: root.dim; opacity: .18 }
      Row { id: batteryChartRow; anchors.fill: parent; spacing: 2; Repeater { model: root.batteryHistory.columns; delegate: Item { required property var modelData; width: (batteryChartRow.width-46)/24; height: batteryChartRow.height
            Rectangle { visible: modelData.level>=0; anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
              height: modelData.level>=0?Math.max(2,parent.height*modelData.level/100):0; radius: 1; color: root.fg; opacity: .85 } } } } }
    T { opacity: root.settingsFocus==="battery"?1:0; visible: opacity>.01; x: 18; y: 184; text: strings.t("battery.powerProfile").toUpperCase(); font.pixelSize: 8 }
    GlassTabs {
      id: powerProfileTabsControl
      opacity: root.settingsFocus==="battery"?1:0
      visible: opacity>.01 && islandPart.powerProfileTabs.length>0
      x: 18; y: 194; width: parent.width-36; trackHeight: 32
      tabs: islandPart.powerProfileTabs
      currentIndex: islandPart.powerProfileIndex
      onSelected: function(index) {
        var profiles = root && root.powerProfiles ? root.powerProfiles : []
        if (profiles[index]) root.setPowerProfile(profiles[index])
      }
    }
    Column { opacity: root.settingsFocus==="wifi"&&!root.wifiPromptOpen?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 2; Item { width: parent.width; height: 16; T {
          anchors.verticalCenter: parent.verticalCenter; text: strings.t("wifi.networks"); font.pixelSize: 9 }
        DialNumber { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: root.wifiNetworkRows.length>0?strings.t("wifi.available").arg(root.wifiNetworkRows.length):""; color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:9}) } }
      Flickable { id: wifiList; width: parent.width; height: Math.min(wifiColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: wifiColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: wifiColumn; width: wifiList.width; spacing: 2; Repeater {
            model: root.wifiNetworkRows; delegate: MenuRow { required property var modelData; rowData: modelData; glyph: root.wifiSignalGlyph(modelData.signal); name: modelData.ssid; connected: modelData.connected
              menuActive: root.settingsContextOpen && root.settingsContextKind==="wifi" && root.settingsContextRow && root.settingsContextRow.ssid===modelData.ssid
              detail: modelData.connected?strings.t("wifi.connected"):modelData.known?strings.t("wifi.saved"):modelData.secured?"󰌾":""; onActivated: root.pressWifiRow(modelData)
              onMenu: function(ax, ay){ var p=mapToItem(settingsMenuRoot, ax, ay); root.openSettingsContext("wifi", modelData, p.x, p.y) } } } } }
      T { width: parent.width; visible: root.wifiNetworkRows.length===0; text: !root.wifiTogglable?strings.t("wifi.unavailable"):!Networking.wifiEnabled?strings.t("wifi.turnOnToScan"):strings.t("wifi.none"); wrapMode: Text.WordWrap
        font.pixelSize: 10 } }
    Column { id: wifiPromptCol; opacity: root.settingsFocus==="wifi"&&root.wifiPromptOpen?1:0; visible: opacity>.01; x: 18; y: root.wifiPromptOpen?54:64; width: parent.width-36; spacing: 7
      scale: root.wifiPromptOpen?1:0.95
      transformOrigin: Item.Top
      Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      Behavior on y { enabled: islandPart.animate; SpringAnimation { spring: 6.2; damping: 0.56; epsilon: 0.25 } }
      Behavior on scale { enabled: islandPart.animate; SpringAnimation { spring: 6.4; damping: 0.52; epsilon: 0.003 } }
      T { width: parent.width; text: strings.t("wifi.connectTitle").arg(root.wifiPromptSsid)
        elide: Text.ElideRight; color: root.fg; font.pixelSize: 12; font.weight: Font.DemiBold }
      T { visible: root.wifiPromptEnterprise; text: strings.t("wifi.username"); font.pixelSize: 9 }
      Rectangle { visible: root.wifiPromptEnterprise; width: parent.width; height: 28; radius: 7; color: "transparent"
        GlassSurface { anchors.fill: parent; radius: 7; tintAlpha: wifiIdentityInput.activeFocus ? 0.105 : 0.062; sheen: wifiIdentityInput.activeFocus ? 0.92 : 0.68; rim: wifiIdentityInput.activeFocus ? 0.98 : 0.72; depth: 0.85 }
        Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border.width: 1; border.color: wifiIdentityInput.activeFocus ? Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.55) : Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.13) }
        TextInput { id: wifiIdentityInput; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
          verticalAlignment: TextInput.AlignVCenter; color: root.fg; font.family: Style.font.family; font.pixelSize: 11; selectByMouse: true; clip: true; enabled: !root.wifiPromptBusy; text: root.wifiPromptIdentity
          onTextChanged: root.wifiPromptIdentity=text; onAccepted: { if(wifiPasswordInput)wifiPasswordInput.forceActiveFocus() }
          Keys.onEscapePressed: root.closeWifiPrompt() } }
      T { text: strings.t("wifi.password"); font.pixelSize: 9 }
      Rectangle { width: parent.width; height: 28; radius: 7; color: "transparent"
        GlassSurface { anchors.fill: parent; radius: 7; tintAlpha: wifiPasswordInput.activeFocus ? 0.105 : 0.062; sheen: wifiPasswordInput.activeFocus ? 0.92 : 0.68; rim: wifiPasswordInput.activeFocus ? 0.98 : 0.72; depth: 0.85 }
        Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border.width: 1; border.color: wifiPasswordInput.activeFocus ? Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.55) : Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.13) }
        TextInput { id: wifiPasswordInput; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; verticalAlignment: TextInput.AlignVCenter
          color: root.fg; font.family: Style.font.family; font.pixelSize: 11; selectByMouse: true; clip: true; enabled: !root.wifiPromptBusy; echoMode: TextInput.Password; text: root.wifiPromptPassword
          onTextChanged: root.wifiPromptPassword=text; onAccepted: root.submitWifiPrompt(); Keys.onEscapePressed: root.closeWifiPrompt() } }
      T { width: parent.width; visible: root.wifiPromptError!==""; text: root.wifiPromptError; wrapMode: Text.WordWrap; color: root.urgent; font.pixelSize: 9 }
      Item { width: parent.width; height: 28; Row { anchors.right: parent.right; spacing: 8; Rectangle { width: 84; height: 28; radius: 9; color: "transparent"
            scale: wifiCancelMouse.pressed ? 0.92 : (wifiCancelMouse.containsMouse ? 1.04 : 1.0)
            Behavior on scale { enabled: islandPart.animate; SpringAnimation { spring: 7.4; damping: 0.48; epsilon: 0.003 } }
            GlassSurface { anchors.fill: parent; radius: 9; tintAlpha: wifiCancelMouse.containsMouse ? 0.14 : 0.065; sheen: wifiCancelMouse.containsMouse ? 0.94 : 0.68; rim: wifiCancelMouse.containsMouse ? 0.96 : 0.72; hover: wifiCancelMouse.containsMouse ? 1 : 0; depth: 0.88 }
            Rectangle { anchors.fill: parent; radius: 9; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,wifiCancelMouse.containsMouse ? 0.24 : 0.14) }
            T { anchors.centerIn: parent; text: strings.t("wifi.cancel"); font.pixelSize: 11 }
            MouseArea { id: wifiCancelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeWifiPrompt() } }
          Rectangle { width: 92; height: 28; radius: 9; color: "transparent"; opacity: root.wifiPromptBusy ? 0.55 : 1
            scale: wifiConnectMouse.pressed ? 0.92 : (wifiConnectMouse.containsMouse ? 1.04 : 1.0)
            Behavior on scale { enabled: islandPart.animate; SpringAnimation { spring: 7.4; damping: 0.48; epsilon: 0.003 } }
            GlassSurface { anchors.fill: parent; radius: 9; tint: root.accent; tintAlpha: wifiConnectMouse.containsMouse ? 0.52 : 0.38; sheen: wifiConnectMouse.containsMouse ? 1.08 : 0.88; rim: 1.05; hover: wifiConnectMouse.containsMouse ? 1 : 0; depth: 0.88 }
            Rectangle { anchors.fill: parent; radius: 9; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.accent.r,root.accent.g,root.accent.b,wifiConnectMouse.containsMouse ? 0.72 : 0.52) }
            T { anchors.centerIn: parent; text: root.wifiPromptBusy?strings.t("wifi.connecting"):strings.t("wifi.connect"); color: "#ffffff"; font.pixelSize: 11; font.weight: Font.DemiBold }
            MouseArea { id: wifiConnectMouse; anchors.fill: parent; hoverEnabled: true; enabled: !root.wifiPromptBusy; cursorShape: Qt.PointingHandCursor; onClicked: root.submitWifiPrompt() } } } } }
    Column { opacity: root.settingsFocus==="bluetooth"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 2; Item { width: parent.width; height: 16; T {
          anchors.verticalCenter: parent.verticalCenter; text: root.btAdapter&&root.btAdapter.discovering?strings.t("bluetooth.scanning"):strings.t("bluetooth.paired"); font.pixelSize: 9 }
        DialNumber { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: root.bluetoothRows.length>0?strings.t("bluetooth.available").arg(root.bluetoothRows.length):""; color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:9}) } }
      Flickable { id: btList; width: parent.width; height: Math.min(btColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: btColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: btColumn; width: btList.width; spacing: 2; Repeater { model: root.bluetoothRows; delegate: MenuRow {
              required property var modelData; rowData: modelData; glyph: modelData.connected?"󰂱":"󰂯"; name: modelData.name; connected: modelData.connected
              menuActive: root.settingsContextOpen && root.settingsContextKind==="bluetooth" && root.settingsContextRow && root.settingsContextRow.address===modelData.address
              detail: modelData.connected?modelData.battery>=0?Commons.I18n.formatNumber(Math.round(modelData.battery*100))+"%":strings.t("bluetooth.connected"):modelData.known?strings.t("bluetooth.saved"):strings.t("bluetooth.availableOne")
              onActivated: root.pressBluetoothRow(modelData)
              onMenu: function(ax, ay){ var p=mapToItem(settingsMenuRoot, ax, ay); root.openSettingsContext("bluetooth", modelData, p.x, p.y) } } } } }
      T { width: parent.width; visible: root.bluetoothRows.length===0; text: !root.btAdapter?strings.t("bluetooth.noAdapter"):!root.btAdapter.enabled?strings.t("bluetooth.turnOnToScan"):strings.t("bluetooth.none"); wrapMode: Text.WordWrap
        font.pixelSize: 10 } }
    Column { opacity: root.settingsFocus==="weather"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 12; Row { width: parent.width; height: 56; spacing: 12; G {
          anchors.verticalCenter: parent.verticalCenter; text: root.weatherReport?root.weatherReport.glyph:"󰖐"; color: root.weatherReport?root.accent:root.dim; font.pixelSize: 40 }
        Column { anchors.verticalCenter: parent.verticalCenter; width: parent.width-64; spacing: 1; DialNumber { text: root.weatherReport?root.weatherReport.temp:"—"; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:28,bold:true}) }
          T { width: parent.width; text: root.weatherReport?root.weatherReport.condition:strings.t("weather.updating"); elide: Text.ElideRight; color: root.fg; font.pixelSize: 12 }
          T { width: parent.width; text: root.weatherReport&&root.weatherReport.location!==""?root.weatherReport.location:strings.t("weather.local"); elide: Text.ElideRight; font.pixelSize: 9 } } }
      Row { width: parent.width; height: 28; spacing: 8; Repeater { model: root.weatherDetails; delegate: Column { required property var modelData; width: (parent.width-24)/4; spacing: 2; T {
              width: parent.width; text: modelData.label; font.pixelSize: 8; elide: Text.ElideRight }
            DialNumber { width: parent.width; text: modelData.value; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:11}) } } } }
      Item { width: parent.width; height: 12; T { anchors.verticalCenter: parent.verticalCenter; text: strings.t("weather.forecast").toUpperCase(); font.pixelSize: 8 }
        T { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          visible: root.weatherLoading; text: strings.t("weather.updating"); font.pixelSize: 9 } }
      Row { width: parent.width; height: 46; spacing: 8; Repeater { model: root.weatherDays; delegate: Column { required property var modelData; width: (parent.width-16)/3; spacing: 1; T {
              anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.pixelSize: 9 }
            G { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.glyph; font.pixelSize: 18 }
            DialNumber { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.high+" / "+modelData.low; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:10}) } } } }
      T { width: parent.width; visible: root.weatherError!==""; text: root.weatherError; wrapMode: Text.WordWrap; font.pixelSize: 10 } }
    Column { opacity: root.settingsFocus==="clocks"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 2; Item { width: parent.width; height: 16; T {
          anchors.verticalCenter: parent.verticalCenter; text: strings.t("clocks.cities").toUpperCase(); font.pixelSize: 9 }
        DialNumber { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: root.clockZones.length+""; color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:9}) } }
      Flickable { id: clockList; width: parent.width; height: Math.min(clockColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: clockColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: clockColumn; width: clockList.width; spacing: 2; Repeater {
            model: root.clockRows; delegate: Item { required property var modelData; width: parent.width; height: 38; G { id: clockDayGlyph; anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: modelData.day?"󰖙":"󰖔"; color: modelData.day?root.accent:root.dim; font.pixelSize: 14 }
              Column { anchors { left: clockDayGlyph.right; leftMargin: 10; right: clockTime.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 1; T { width: parent.width; text: modelData.label; elide: Text.ElideRight; color: root.fg; font.pixelSize: 11; font.bold: true }
                T { width: parent.width; text: modelData.sub; elide: Text.ElideRight; font.pixelSize: 8 } }
              Column { id: clockTime; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 74; spacing: 1; DialNumber { width: parent.width; horizontalAlignment: Text.AlignRight; text: modelData.time; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:16,bold:true}) }
                DialNumber { width: parent.width; horizontalAlignment: Text.AlignRight; text: modelData.offset; visible: modelData.offset!==""; color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:8}) } } } } } }
      T { width: parent.width; visible: root.clockZones.length===0; text: strings.t("clocks.empty"); wrapMode: Text.WordWrap; font.pixelSize: 10 } }
    Column { opacity: root.settingsFocus==="agents"?1:0; visible: opacity>.01; x: 18; y: 54; width: parent.width-36; spacing: 3; Item { width: parent.width; height: 18; T {
          anchors.verticalCenter: parent.verticalCenter; text: strings.t("agents.header").toUpperCase(); font.pixelSize: 10 }
        DialNumber { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: IslandMenus.formatTokens(IslandMenus.totalToday(root.agentRows))+" "+strings.t("agents.today"); color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:10}) } }
      Flickable { id: agentList; width: parent.width; height: Math.min(agentColumn.implicitHeight,root.maxCardH-54-16-8); contentWidth: width; contentHeight: agentColumn.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick; interactive: contentHeight>height; Column { id: agentColumn; width: agentList.width; spacing: 2; Repeater {
            model: root.agentRows; delegate: Item { required property var modelData; width: parent.width; height: modelData.limits.length>0?60:48; T { anchors { left: parent.left; top: parent.top }
                width: parent.width-100; text: modelData.name; elide: Text.ElideRight; color: root.fg; font.pixelSize: 12; font.bold: true }
              DialNumber { anchors { right: parent.right; top: parent.top }
                text: modelData.todayText; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:10}) }
              T { anchors { left: parent.left; top: parent.top; topMargin: 18 }
                width: parent.width-100; text: modelData.status!==""?modelData.status:modelData.tier!==""?modelData.tier:strings.t("agents.noLimits"); elide: Text.ElideRight; font.pixelSize: 9 }
              Column { anchors { right: parent.right; top: parent.top; topMargin: 19 }
                width: 92; spacing: 2; visible: modelData.limits.length>0; DialNumber { width: parent.width; horizontalAlignment: Text.AlignRight; text: modelData.limitLabel+" "+Math.round(modelData.limitPercent*100)+"%"
                  color: modelData.limitPercent>=.9?root.urgent:root.dim; font: Qt.font({family:Style.font.family,pixelSize:9}) }
                Rectangle { width: parent.width; height: 4; radius: 2; color: root.chip; Rectangle { width: parent.width*IslandMenus.clamp01(modelData.limitPercent); height: parent.height; radius: 2
                    color: modelData.limitPercent>=.9?root.urgent:root.accent } }
                DialNumber { width: parent.width; horizontalAlignment: Text.AlignRight; visible: IslandMenus.formatResetAt(modelData.limitResetAt,root.clockDate.getTime())!==""
                  text: IslandMenus.formatResetAt(modelData.limitResetAt,root.clockDate.getTime()); color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:9}) } }
              DialNumber { anchors { right: parent.right; top: parent.top; topMargin: 19 }
                visible: modelData.limits.length===0&&modelData.balanceText!==""; text: modelData.balanceText+" "+strings.t("agents.left"); color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:10}) }
              DialNumber { anchors { right: parent.right; top: parent.top; topMargin: 19 }
                visible: modelData.limits.length===0&&modelData.balanceText===""&&modelData.spendText!==""; text: modelData.spendText; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:10}) } } } } }
      T { width: parent.width; visible: root.agentRows.length===0; text: root.agentsLoading?strings.t("agents.reading"):strings.t("agents.empty"); wrapMode: Text.WordWrap; font.pixelSize: 10 } }
    // Liquid Glass morph-from-anchor context menu (modeled on GlassMenu /
    // GlassPopup in liquidglass.onemorethink.dev). The card grows straight out
    // of the row's `⋯` button as a 20px circle into a rounded glass sheet with
    // out-of-phase droplet springs, staggered item reveal, and shrinks back
    // directly into the dots when dismissed.
    Item { id: settingsContextLayer; visible: islandPart.contextMounted; z: 30; x: 0; y: 46; width: parent.width; height: parent.height-46
      readonly property real anchorX: Math.max(14, Math.min(islandPart.contextTargetAnchorX, width - 14))
      readonly property real anchorY: Math.max(10, Math.min(islandPart.contextTargetAnchorY - 46, height - 10))
      readonly property real menuW: 216
      readonly property real menuH: settingsContextColumn.implicitHeight + 12
      // Right-align directly to the `⋯` button; flip above the row when near the bottom.
      readonly property real targetX: Math.max(8, Math.min(anchorX - menuW + 10, width - menuW - 8))
      readonly property bool openUp: anchorY + 14 + menuH > height - 6 && anchorY - 14 - menuH >= 4
      readonly property real targetY: openUp ? (anchorY - 14 - menuH) : Math.max(4, Math.min(anchorY + 12, height - menuH - 6))
      readonly property real closedSize: 20
      readonly property real closedX: anchorX - closedSize / 2
      readonly property real closedY: anchorY - closedSize / 2
      readonly property bool expanded: islandPart.contextOpening && !islandPart.contextClosing
      // Subtle focus scrim fading gently behind the floating glass menu.
      Rectangle {
        anchors.fill: parent
        radius: 16
        color: Qt.rgba(0, 0, 0, 0.24)
        opacity: settingsContextLayer.expanded ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(settingsContextLayer.expanded ? 180 : 140); easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; onClicked: root.closeSettingsContext() }
      }
      Rectangle {
        x: settingsContextCard.x + 1
        y: settingsContextCard.y + 6
        width: settingsContextCard.width
        height: settingsContextCard.height
        radius: settingsContextCard.cardRadius
        color: Qt.rgba(0, 0, 0, 0.30)
        opacity: settingsContextCard.opacity
      }
      Item {
        id: settingsContextCard
        // Single-interceptor morph drivers (avoids duplicate Behavior warnings
        // while keeping out-of-phase liquid springs like engine.ts MENU).
        property real pX: settingsContextLayer.expanded ? 1 : 0
        property real pY: settingsContextLayer.expanded ? 1 : 0
        property real pW: settingsContextLayer.expanded ? 1 : 0
        property real pH: settingsContextLayer.expanded ? 1 : 0
        Behavior on pX { enabled: islandPart.animate; SpringAnimation { spring: islandPart.contextClosing ? 9.5 : 6.4; damping: islandPart.contextClosing ? 0.92 : 0.56; epsilon: 0.002 } }
        Behavior on pY { enabled: islandPart.animate; SpringAnimation { spring: islandPart.contextClosing ? 9.5 : 5.2; damping: islandPart.contextClosing ? 0.92 : 0.48; epsilon: 0.002 } }
        Behavior on pW { enabled: islandPart.animate; SpringAnimation { spring: islandPart.contextClosing ? 9.5 : 6.8; damping: islandPart.contextClosing ? 0.92 : 0.52; epsilon: 0.002 } }
        Behavior on pH { enabled: islandPart.animate; SpringAnimation { spring: islandPart.contextClosing ? 9.5 : 4.8; damping: islandPart.contextClosing ? 0.92 : 0.44; epsilon: 0.002 } }
        x: settingsContextLayer.closedX + (settingsContextLayer.targetX - settingsContextLayer.closedX) * pX
        y: settingsContextLayer.closedY + (settingsContextLayer.targetY - settingsContextLayer.closedY) * pY
        width: Math.max(settingsContextLayer.closedSize, settingsContextLayer.closedSize + (settingsContextLayer.menuW - settingsContextLayer.closedSize) * pW)
        height: Math.max(settingsContextLayer.closedSize, settingsContextLayer.closedSize + (settingsContextLayer.menuH - settingsContextLayer.closedSize) * pH)
        readonly property real cardRadius: 14 + 4 * Math.max(0, Math.min(1, pH))
        opacity: Math.max(0, Math.min(1, (settingsContextLayer.expanded ? 1 : 0)))
        clip: true
        Behavior on opacity { NumberAnimation { duration: Style.duration(settingsContextLayer.expanded ? 120 : 170); easing.type: settingsContextLayer.expanded ? Easing.OutCubic : Easing.InCubic } }
        // Crisp layered shadow for lift above the rows.
        Rectangle {
          anchors.fill: parent; anchors.margins: -1; radius: settingsContextCard.cardRadius + 1
          color: "transparent"; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.35)
        }
        GlassSurface {
          anchors.fill: parent; radius: settingsContextCard.cardRadius
          tint: Qt.rgba(0.055, 0.062, 0.075, 1); tintAlpha: 0.92; sheen: 0.84; rim: 1.24; depth: 1.08; chroma: 0.20
        }
        Rectangle {
          anchors.fill: parent; radius: settingsContextCard.cardRadius; color: "transparent"
          border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.13)
        }
        Column {
          id: settingsContextColumn; x: 6; y: 6; width: settingsContextLayer.menuW - 12; spacing: 0
          Repeater {
            model: root.settingsContextActions
            delegate: Item {
              id: ctxRow
              required property var modelData
              required property int index
              readonly property bool isSeparator: modelData.separator === true
              width: parent.width
              height: isSeparator ? 11 : 36
              property real reveal: 0
              opacity: settingsContextLayer.expanded ? reveal : 0
              scale: isSeparator ? 1.0 : (settingsContextRowMouse.pressed ? 0.97 : 1.0)
              transform: Translate { y: (1 - ctxRow.opacity) * (settingsContextLayer.openUp ? -6 : 7) }
              Behavior on opacity { NumberAnimation { duration: Style.duration(settingsContextLayer.expanded ? 150 : 70); easing.type: Easing.OutCubic } }
              Behavior on scale { enabled: islandPart.animate; SpringAnimation { spring: 8.2; damping: 0.50; epsilon: 0.002 } }
              Timer {
                id: staggerTimer
                interval: islandPart.animate ? Math.min(ctxRow.index, 6) * 34 + 35 : 0
                running: settingsContextLayer.expanded
                onTriggered: ctxRow.reveal = 1
              }
              Connections {
                target: settingsContextLayer
                function onExpandedChanged() {
                  if (!settingsContextLayer.expanded) {
                    staggerTimer.stop()
                    ctxRow.reveal = 0
                  }
                }
              }
              Rectangle {
                visible: ctxRow.isSeparator
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                height: 1
                color: Qt.rgba(1, 1, 1, 0.11)
              }
              GlassSurface {
                visible: !ctxRow.isSeparator
                anchors.fill: parent; radius: 10
                tint: modelData.danger ? root.urgent : Qt.rgba(0.90, 0.93, 1.0, 1)
                opacity: settingsContextRowMouse.containsMouse ? 1 : 0
                tintAlpha: modelData.danger ? 0.22 : 0.13
                sheen: 0.96; rim: 1.04; hover: 1; depth: 0.85
                Behavior on opacity { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
              }
              G {
                visible: !ctxRow.isSeparator
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                width: 18
                horizontalAlignment: Text.AlignHCenter
                text: ctxRow.modelData.glyph || ""
                color: ctxRow.modelData.danger ? root.urgent : root.fg
                opacity: ctxRow.modelData.danger ? 1.0 : 0.92
                font.pixelSize: 15
              }
              T {
                visible: !ctxRow.isSeparator
                anchors { left: parent.left; leftMargin: 40; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                text: ctxRow.modelData.label || ""
                elide: Text.ElideRight
                color: ctxRow.modelData.danger ? root.urgent : root.fg
                font.pixelSize: 12
                font.weight: ctxRow.modelData.danger ? Font.DemiBold : Font.Normal
              }
              MouseArea {
                id: settingsContextRowMouse
                anchors.fill: parent
                enabled: !ctxRow.isSeparator
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.settingsContextAction(ctxRow.modelData.id)
              }
            }
          }
        }
      }
    } } }
