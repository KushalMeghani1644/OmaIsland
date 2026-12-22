import QtQuick
import qs.Commons
import "ui"
FocusScope { id: confirmOverlay; property var island: null; property var root: island; property var strings: root?root.stringsObj:null
  anchors.fill: parent; visible: root?root.confirmOpen:false; opacity: visible?1:0; z: 120; focus: visible
  Keys.onPressed: function(event){ if(root)root.handleConfirmKey(event) }
  onVisibleChanged: { if(visible)forceActiveFocus() }
  Component.onCompleted: { if(island){island.confirmFocus=confirmOverlay;if(visible)forceActiveFocus()} }
  Component.onDestruction: { if(island&&island.confirmFocus===confirmOverlay)island.confirmFocus=null }
  Behavior on opacity { NumberAnimation { duration: Style.duration(140) } }
  component ConfirmBtn: Rectangle { id: confirmBtn; property string label: ""; property bool selected: false; property bool danger: false; signal hit
    width: Math.max(78,confirmLabel.implicitWidth+24); height: 28; radius: 7
    color: confirmBtn.selected?(confirmBtn.danger?Qt.rgba(root.urgent.r,root.urgent.g,root.urgent.b,.22):root.chip):confirmMouse.containsMouse?Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.06):"transparent"
    border.width: 1; border.color: confirmBtn.danger?(confirmBtn.selected?root.urgent:Qt.rgba(root.urgent.r,root.urgent.g,root.urgent.b,.5)):(confirmBtn.selected?Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.7):Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.16))
    T { id: confirmLabel; anchors.centerIn: parent; text: confirmBtn.label; color: confirmBtn.danger?root.urgent:root.fg; font.pixelSize: 11; font.bold: confirmBtn.selected }
    MouseArea { id: confirmMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: { if(root)root.confirmSelected=confirmBtn.danger?1:0 } onClicked: confirmBtn.hit() } }
  Rectangle { anchors.fill: parent; radius: Math.min(height/2,28); color: Qt.rgba(0,0,0,.66)
    MouseArea { anchors.fill: parent; onClicked: { if(root)root.cancelConfirmation() } } }
  Rectangle { id: confirmCard; anchors.centerIn: parent; width: Math.min(parent.width-48,360); height: confirmLayout.implicitHeight+30; radius: 14; color: Qt.rgba(0,0,0,.94)
    border.width: 1; border.color: Qt.rgba(root.fg.r,root.fg.g,root.fg.b,.18)
    MouseArea { anchors.fill: parent }
    Column { id: confirmLayout; anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 18; rightMargin: 18; topMargin: 15 } spacing: 8
      G { visible: root.confirmIcon!==""; anchors.horizontalCenter: parent.horizontalCenter; text: root.confirmIcon; color: root.confirmDanger?root.urgent:root.accent; font.pixelSize: 20 }
      T { width: parent.width; text: root.confirmTitle; color: root.fg; font.pixelSize: 12; font.bold: true; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter }
      T { visible: text!==""; width: parent.width; text: root.confirmBody; color: root.dim; font.pixelSize: 11; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter }
      Item { width: parent.width; height: confirmButtons.height
        Row { id: confirmButtons; anchors.right: parent.right; spacing: 8
          ConfirmBtn { label: root.confirmCancelLabel; selected: root.confirmSelected===0; danger: false; onHit: { if(root)root.cancelConfirmation() } }
          ConfirmBtn { label: root.confirmLabel; selected: root.confirmSelected===1; danger: root.confirmDanger; onHit: { if(root)root.confirmPendingAction() } } } } } }
}
