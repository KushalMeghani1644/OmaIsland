import QtQuick
import qs.Commons
import "."

// Glass accordion: a rounded glass card that springs open to reveal the
// controls placed inside it, and folds back to zero height. Used for the
// three-dot "more settings" panels on the Audio and System cards.
Item {
  id: root
  property bool expanded: false
  property real radius: 16
  property real padding: 10
  property real contentSpacing: 6
  default property alias content: bodyColumn.data

  readonly property bool animate: Style.duration(1) > 0
  readonly property real openedHeight: bodyColumn.implicitHeight + padding * 2

  height: expanded ? openedHeight : 0
  opacity: expanded ? 1 : 0
  visible: expanded || height > 0.5
  clip: true

  Behavior on height {
    enabled: root.animate
    SpringAnimation { spring: 6.0; damping: 0.72; epsilon: 0.3 }
  }
  Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }

  GlassCard {
    id: card
    anchors.fill: parent
    radius: root.radius
    tintAlpha: 0.052
    sheen: 0.68
    rim: 0.78
    depth: 0.9
  }
  Column {
    id: bodyColumn
    x: root.padding
    y: root.padding
    width: Math.max(0, root.width - root.padding * 2)
    spacing: root.contentSpacing
  }
}
