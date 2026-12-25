import QtQuick
import qs.Commons
import qs.Commons as Commons
import "ui"
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null; property date clockDate: root?root.clockDate:new Date; Item {
    x: 16; y: 14; width: parent.width-32; height: 80; opacity: root.card0&&root.hasMedia?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
        duration: Style.duration(160) } }
    Rectangle { id: art; width: 80; height: 80; radius: 14; color: root.chip; clip: true; Image { anchors.fill: parent; source: root.hasMedia?root.player.trackArtUrl||"":""; fillMode: Image.PreserveAspectCrop; asynchronous: true } }
    Column { anchors { left: art.right; leftMargin: 14; right: parent.right; rightMargin: 112; top: parent.top }
      spacing: 2; T { width: parent.width; text: root.hasMedia?root.player.trackTitle:""; elide: Text.ElideRight; color: root.fg; font.pixelSize: 15; font.bold: true }
      T { width: parent.width; text: root.hasMedia?root.player.trackArtist:""; elide: Text.ElideRight } }
    Row { anchors { left: art.right; leftMargin: 14; bottom: parent.bottom }
      spacing: 22; Repeater { model: ["prev","toggle","next"]; delegate: G { required property string modelData; text: modelData==="prev"?"󰒮":modelData==="next"?"󰒭":root.playing?"󰏤":"󰐊"; color: ma.pressed?root.dim:root.fg
          font.pixelSize: 24; scale: ma.pressed?.9:1; Behavior on scale { NumberAnimation { duration: Style.duration(80) } }
          MouseArea { id: ma; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onEntered: root.showTip(modelData==="prev"?"Previous":modelData==="next"?"Next":root.playing?"Pause":"Play",parent); onExited: root.hideTip(parent)
            onClicked: { var p=root.player;if(!p)return;if(modelData==="prev")p.previous();else if(modelData==="next")p.next();else p.togglePlaying() } } } } }
    Item { id: miniClock; anchors { right: parent.right; top: parent.top; topMargin: 30 }
      width: Math.max(miniTime.implicitWidth,miniDate.implicitWidth); height: miniTime.implicitHeight+miniDate.implicitHeight+1; T { id: miniTime; anchors { right: parent.right; top: parent.top }
        text: Qt.formatTime(root.clockDate,"h:mm AP"); color: root.fg; font.pixelSize: 15; font.bold: true }
      T { id: miniDate; anchors { right: parent.right; top: miniTime.bottom; topMargin: 1 }
        text: Qt.formatDate(root.clockDate,"ddd, d MMM"); font.pixelSize: 10 } } }
  Item { x: 18; y: 102; width: parent.width-36; height: 20; opacity: root.card0&&root.hasMedia&&root.len>0?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
        duration: Style.duration(160) } }
    T { id: posText; anchors.verticalCenter: parent.verticalCenter; text: root.fmt(root.pos); font.pixelSize: 10 }
    T { id: lenText; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      text: root.fmt(root.len); font.pixelSize: 10 }
    Rectangle { id: track; anchors { left: posText.right; right: lenText.left; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
      height: 4; radius: 2; color: root.chip; Rectangle { height: parent.height; radius: 2; color: root.fg; width: root.len>0?parent.width*Math.max(0,Math.min(1,root.pos/root.len)):0; Behavior on width {
          NumberAnimation { duration: Style.duration(220); easing.type: Easing.Linear } } }
      MouseArea { anchors.fill: parent; anchors.topMargin: -8; anchors.bottomMargin: -8; hoverEnabled: true; onEntered: root.showTip("Seek",parent); onExited: root.hideTip(parent)
        onClicked: function(mouse){var p=root.player;if(p&&p.canSeek&&root.len>0){root.seekTo(root.len*Math.max(0,Math.min(1,mouse.x/width)))}} } } }
  Column { x: 0; y: 18; width: parent.width; spacing: 2; opacity: root.card0&&!root.hasMedia?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
        duration: Style.duration(160) } }
    T { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(root.clockDate,"h:mm:ss AP"); color: root.fg; font.pixelSize: 26; font.bold: true }
    T { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.clockDate,"dddd, d MMMM"); font.pixelSize: 13 } }
  Item { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 18; rightMargin: 18; bottomMargin: 20 }
    height: 26; opacity: root.card0?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation { duration: Style.duration(170) } }
    Row { spacing: 2; anchors.verticalCenter: parent.verticalCenter; RoundChip { visible: root.terminalBackgroundAlive&&!root.terminalOpen; box: 24; glyph: ""
        tip: strings.t("terminal.title")+(root.terminalBackgroundCommands.length>0?" · "+root.terminalBackgroundCommands.join(", "):" · "+strings.t("terminal.backgroundRunning")); active: root.terminalBackgroundRunning
        activeFill: Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.2); ink: root.terminalBackgroundRunning?root.accent:root.dim; onHit: root.openTerminal() }
      Repeater { model: root.statusItems; delegate: RoundChip { required property var modelData; box: 24; glyph: modelData.glyph; tip: modelData.label+(modelData.on?" · on":" · off"); active: modelData.on
          activeFill: modelData.urgent?Qt.rgba(root.urgent.r,root.urgent.g,root.urgent.b,.25):root.chip; ink: modelData.on?modelData.urgent?root.urgent:root.fg:Qt.rgba(root.dim.r,root.dim.g,root.dim.b,.55)
          onHit: root.pressStatus(modelData.kind) } } }
    Row { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      spacing: 4; RoundChip { box: 24; glyph: root.notificationDnd?"󰂛":"󰂚"; tip: strings.t("notifications.title")+(root.notificationLiveCount>0?" · "+strings.t("notifications.active").arg(Commons.I18n.formatNumber(root.notificationLiveCount)):"")+(root.notificationDnd?" · "+strings.t("notifications.dndOn"):"")
        active: root.notificationLiveCount>0||root.notificationDnd; activeFill: Qt.rgba(root.accent.r,root.accent.g,root.accent.b,.22)
        ink: root.notificationLiveCount>0||root.notificationDnd?root.accent:root.dim; onHit: root.toggleSettingsMenu("notifications") }
      RoundChip { box: 24; glyph: "󰅌"; tip: strings.t("clipboard.title"); onHit: root.toggleSettingsMenu("clipboard") }
      RoundChip { box: 24; glyph: root.weatherReport?root.weatherReport.glyph:"󰖐"; tip: root.weatherReport?root.weatherReport.temp+" · "+root.weatherReport.condition+" · "+strings.t("weather.title"):strings.t("weather.title")
        onHit: root.toggleSettingsMenu("weather") }
      T { visible: root.weatherEnabled&&root.weather!==""; text: root.weather; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
      RoundChip { box: 24; glyph: "󰥔"; tip: strings.t("clocks.title"); onHit: root.toggleSettingsMenu("clocks") }
      RoundChip { box: 24; glyph: "󱚣"; ink: root.agentsAlert?root.urgent:root.fg; active: root.agentsAlert; activeFill: Qt.rgba(root.urgent.r,root.urgent.g,root.urgent.b,.22)
        tip: strings.t("agents.title")+(root.agentsAlert?" · "+strings.t("agents.nearLimit"):""); onHit: root.toggleSettingsMenu("agents") } } } }
