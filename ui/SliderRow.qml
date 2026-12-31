import QtQuick
import qs.Commons
import "."
Item {
  id: sliderRow
  property string glyph: ""
  property string label: ""
  property real value: 0
  property real minimum: 0
  property real maximum: 1
  property string readout: ""
  property bool dimmed: false
  property bool locked: false
  property bool mutable: true
  property string tip: ""
  property string rowTip: ""
  property bool chevron: false
  property string panelId: ""
  property bool live: true
  property real stepSize: .05
  signal moved(real v)
  signal released(real v)
  signal mute

  width: parent ? parent.width : 0
  height: 28
  opacity: locked ? 0.82 : 1.0
  Behavior on opacity { NumberAnimation { duration: Style.duration(140) } }

  G {
    id: rowGlyph
    x: 0
    width: 22
    anchors.verticalCenter: parent.verticalCenter
    text: sliderRow.glyph
    color: sliderRow.dimmed ? Theme.dim : Theme.fg
    font.pixelSize: 15
    MouseArea {
      anchors.fill: parent
      enabled: sliderRow.mutable && !sliderRow.locked
      cursorShape: sliderRow.mutable ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: sliderRow.mute()
    }
  }
  T {
    x: 30
    width: 108
    anchors.verticalCenter: parent.verticalCenter
    text: sliderRow.label
    elide: Text.ElideRight
    color: Theme.fg
  }
  GlassSlider {
    id: glassSlider
    x: 148
    width: Math.max(24, sliderRow.width - 240)
    anchors.verticalCenter: parent.verticalCenter
    value: Math.max(sliderRow.minimum, Math.min(sliderRow.maximum, sliderRow.value))
    minimum: sliderRow.minimum
    maximum: sliderRow.maximum
    step: sliderRow.stepSize
    dimmed: sliderRow.dimmed
    interactive: !sliderRow.locked
    fillColor: Qt.rgba(0.188, 0.533, 0.929, 1)
    onMoved: function(v) { if (sliderRow.live) sliderRow.moved(v) }
    onReleased: function(v) { if (!sliderRow.live) sliderRow.released(v); else sliderRow.moved(v) }
    onRightClicked: if (sliderRow.mutable) sliderRow.mute()
  }
  DialNumber {
    id: readoutText
    anchors { right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter }
    text: sliderRow.readout
    color: sliderRow.dimmed ? Theme.dim : Theme.fg
    font: Qt.font({ family: Style.font.family, pixelSize: 12 })
  }
  IconBtn {
    visible: sliderRow.chevron
    box: 24
    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
    glyph: "󰅂"
    tip: sliderRow.tip
    onHit: { if (App.root) App.root.openPanel(sliderRow.panelId) }
  }
  // Locked rows still explain why they refuse input (Liquid Glass opacity).
  MouseArea {
    anchors.fill: parent
    visible: sliderRow.locked
    enabled: sliderRow.locked
    z: 6
    hoverEnabled: true
    acceptedButtons: Qt.AllButtons
    onEntered: if ((sliderRow.rowTip || sliderRow.tip) !== "" && App.root) App.root.showTip(sliderRow.rowTip || sliderRow.tip, sliderRow)
    onExited: if (App.root) App.root.hideTip(sliderRow)
    onPressed: function(mouse) { if ((sliderRow.rowTip || sliderRow.tip) !== "" && App.root) App.root.showTip(sliderRow.rowTip || sliderRow.tip, sliderRow) }
  }
  HoverHandler {
    id: rowHover
    enabled: sliderRow.rowTip !== "" && !sliderRow.locked
    onHoveredChanged: {
      if (!App.root) return
      if (hovered) App.root.showTip(sliderRow.rowTip, sliderRow)
      else App.root.hideTip(sliderRow)
    }
  }
}
