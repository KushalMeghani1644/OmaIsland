import QtQuick
import qs.Commons
import "ui"
Item { id: islandPart; property var island: null; property var root: island; property var strings: root?root.stringsObj:null; property date clockDate: root?root.clockDate:new Date; Row {
    x: 0; y: 16; width: parent.width; spacing: 14; leftPadding: (parent.width-(6*40+5*14))/2; opacity: root.card2?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
        duration: Style.duration(160) } }
    Repeater {
      model: [{g:"󰹑",n:"Screenshot",c:["omarchy","capture","screenshot"]},{g:"󰈊",n:"Color picker",c:["hyprpicker","-a"]},{g:"󰅌",n:"Clipboard history",c:["omarchy","menu","clipboard"],menu:"clipboard"},{g:"󰞅",n:"Emoji picker",c:["omarchy","menu","emoji"]},{g:"󰊄",n:"Copy text from screen",c:["omarchy","capture","text"]},{g:"󰌾",n:"Lock screen",c:["omarchy","system","lock"]}]
      delegate: RoundChip { required property var modelData; box: 40; glyphSize: 18; glyph: modelData.g; tip: modelData.n; onHit: modelData.menu?root.toggleSettingsMenu(modelData.menu):root.launch(modelData.c) } } }
  Row { x: 18; y: 72; width: parent.width-36; height: 52; spacing: 14; opacity: root.card2?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
        duration: Style.duration(160) } }
    Item { width: (parent.width-28)/3; height: parent.height; T { text: "CPU"; font.pixelSize: 10 }
      T { anchors.right: parent.right; text: Math.round(root.cpuNow*100)+"%"; color: root.fg; font.pixelSize: 11; font.bold: true }
      Row { anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 32; spacing: 1; Repeater { model: root.histLen; delegate: Rectangle { required property int index; readonly property real v: { var i=index-(root.histLen-root.cpuHist.length);return i>=0?root.cpuHist[i]:0 }
            width: (parent.width-(root.histLen-1))/root.histLen; height: Math.max(2,v*32); anchors.bottom: parent.bottom; radius: 1; color: v>.8?root.urgent:root.accent; opacity: v>0?1:.25 } } } }
    Item { width: (parent.width-28)/3; height: parent.height; T { text: "RAM"; font.pixelSize: 10 }
      T { anchors.right: parent.right; text: root.memNow+"%"; color: root.fg; font.pixelSize: 11; font.bold: true }
      Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 12 }
        height: 8; radius: 4; color: root.chip; Rectangle { height: parent.height; radius: 4; color: root.memNow>85?root.urgent:root.accent; width: parent.width*root.memNow/100; Behavior on width {
            NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } } } } }
    Item { width: (parent.width-28)/3; height: parent.height; T { text: "NET"; font.pixelSize: 10 }
      Column { anchors { right: parent.right; bottom: parent.bottom }
        spacing: 3; T { anchors.right: parent.right; text: "↓ "+root.rate(root.rxRate); color: root.fg; font.pixelSize: 11 }
        T { anchors.right: parent.right; text: "↑ "+root.rate(root.txRate); font.pixelSize: 11 } } } }
  Row { x: 18; y: 134; width: parent.width-36; height: 20; spacing: 10; opacity: root.card2?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
        duration: Style.duration(160) } }
    T { id: opLabel; anchors.verticalCenter: parent.verticalCenter; text: "Opacity"; font.pixelSize: 10 }
    Item { id: opTrack; anchors.verticalCenter: parent.verticalCenter; width: parent.width-opLabel.width-opValue.width-20; height: 20; readonly property real lo: .3; readonly property real frac: (root.bodyOpacity-lo)/(1-lo); Rectangle {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 4; radius: 2; color: root.chip; Rectangle { width: parent.width*Math.max(0,Math.min(1,opTrack.frac)); height: parent.height; radius: 2; color: root.fg } }
      Rectangle { x: opTrack.width*Math.max(0,Math.min(1,opTrack.frac))-width/2; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: root.fg; scale: opMouse.pressed?1.15:1; Behavior on scale {
          NumberAnimation { duration: Style.duration(80) } } }
      MouseArea { id: opMouse; anchors.fill: parent; hoverEnabled: true; function setFrom(mx) { var f=Math.max(0,Math.min(1,mx/opTrack.width));root.dragOpacity=opTrack.lo+f*(1-opTrack.lo) }
        onEntered: root.showTip("Pill opacity",opTrack); onExited: root.hideTip(opTrack); onPressed: function(m){setFrom(m.x)}; onPositionChanged: function(m){if(pressed)setFrom(m.x)}; onReleased: { if(root.dragOpacity>=0)root.saveOpacity(root.dragOpacity) }
        onCanceled: { if(root.dragOpacity>=0)root.saveOpacity(root.dragOpacity) } } }
    T { id: opValue; anchors.verticalCenter: parent.verticalCenter; width: 30; horizontalAlignment: Text.AlignRight; text: Math.round(root.bodyOpacity*100)+"%"; color: root.fg; font.pixelSize: 11 } } }
