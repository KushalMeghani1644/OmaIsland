import QtQuick
import qs.Commons
import "ui"
FocusScope { id: confirmOverlay; property var island: null; property var root: island; property var strings: root?root.stringsObj:null
  readonly property bool animate: Style.duration(1) > 0
  anchors.fill: parent; visible: root?root.confirmOpen:false; opacity: visible?1:0; z: 120; focus: visible
  Keys.onPressed: function(event){ if(root)root.handleConfirmKey(event) }
  onVisibleChanged: { if(visible)forceActiveFocus() }
  Component.onCompleted: { if(island){island.confirmFocus=confirmOverlay;if(visible)forceActiveFocus()} }
  Component.onDestruction: { if(island&&island.confirmFocus===confirmOverlay)island.confirmFocus=null }
  Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
  component ConfirmBtn: Rectangle { id: confirmBtn; property string label: ""; property bool selected: false; property bool danger: false; signal hit
    width: Math.max(78,confirmLabel.implicitWidth+24); height: 28; radius: 9
    color: "transparent"
    scale: confirmMouse.pressed ? 0.91 : (confirmMouse.containsMouse ? 1.05 : 1.0)
    Behavior on scale { enabled: confirmOverlay.animate; SpringAnimation { spring: 7.4; damping: 0.46; epsilon: 0.002 } }
    GlassSurface {
      anchors.fill: parent; radius: confirmBtn.radius
      tint: confirmBtn.danger ? root.urgent : Qt.rgba(0.90, 0.93, 1.0, 1)
      tintAlpha: confirmBtn.selected ? (confirmBtn.danger ? 0.44 : 0.30) : (confirmMouse.containsMouse ? 0.18 : 0.085)
      sheen: confirmBtn.selected ? 1.08 : confirmMouse.containsMouse ? 0.96 : 0.68
      rim: confirmBtn.selected ? 1.18 : confirmMouse.containsMouse ? 0.98 : 0.74
      hover: confirmMouse.containsMouse ? 1 : 0; depth: 0.92
      chroma: confirmBtn.selected ? 0.22 : 0
    }
    Rectangle {
      anchors.fill: parent; radius: confirmBtn.radius; color: "transparent"; border.width: 1
      border.color: confirmBtn.danger
        ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, confirmBtn.selected ? 0.92 : 0.48)
        : confirmBtn.selected
          ? Qt.rgba(0.80, 0.90, 1.0, 0.64)
          : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, confirmMouse.containsMouse ? 0.26 : 0.14)
    }
    T { id: confirmLabel; anchors.centerIn: parent; text: confirmBtn.label; color: confirmBtn.danger ? (confirmBtn.selected ? "#ffffff" : root.urgent) : root.fg; font.pixelSize: 11; font.bold: confirmBtn.selected }
    MouseArea { id: confirmMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: { if(root)root.confirmSelected=confirmBtn.danger?1:0 } onClicked: confirmBtn.hit() } }
  Rectangle { anchors.fill: parent; radius: Math.min(height/2,28); color: Qt.rgba(0.02,0.03,0.05,.62)
    MouseArea { anchors.fill: parent; onClicked: { if(root)root.cancelConfirmation() } } }
  Rectangle { id: confirmCard; anchors.centerIn: parent; width: Math.min(parent.width-48,360); height: confirmLayout.implicitHeight+30; radius: 14; color: "transparent"
    scale: confirmOverlay.visible ? 1 : 0.90
    Behavior on scale { enabled: confirmOverlay.animate; SpringAnimation { spring: 6.2; damping: 0.48; epsilon: 0.002 } }
    GlassSurface {
      anchors.fill: parent; radius: confirmCard.radius
      tint: Qt.rgba(0.09, 0.11, 0.14, 1)
      tintAlpha: 0.86; sheen: 0.92; rim: 1.18; hover: 0; depth: 1.05; chroma: 0.14
    }
    Rectangle { anchors.fill: parent; radius: confirmCard.radius; color: "transparent"; border.width: 1; border.color: Qt.rgba(1,1,1,.14) }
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
