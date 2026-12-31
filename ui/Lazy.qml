import QtQuick
import qs.Commons
Item {
  id: host
  property url source
  property bool active: false
  property var props: ({})
  property var item: null
  property var component: null
  property bool failed: false
  property int attempts: 0

  opacity: active ? 1 : 0
  Behavior on opacity {
    SequentialAnimation {
      PauseAnimation { duration: host.active ? Style.duration(55) : 0 }
      NumberAnimation { duration: Style.duration(host.active ? 220 : 90); easing.type: Easing.OutCubic }
    }
  }

  onActiveChanged: { if (active) { failed = false; load() } }
  Component.onCompleted: { if (active) load() }

  function load() {
    if (item || failed) return
    if (!component) {
      attempts++
      // Qt caches a failed compilation for a URL; a fresh query lets a retry pick up a repaired file.
      var url = attempts > 1 ? String(source) + "?retry=" + attempts : source
      component = Qt.createComponent(url, Component.PreferSynchronous)
      if (!component) { fail("createComponent returned null"); return }
      if (component.status === Component.Loading) {
        component.statusChanged.connect(function() {
          if (!component) return
          if (component.status === Component.Ready) create()
          else if (component.status === Component.Error) fail(component.errorString())
        })
        return
      }
      if (component.status !== Component.Ready) { fail(component.errorString()); return }
    }
    create()
  }

  function create() {
    if (!component || component.status !== Component.Ready) return
    var c = component
    var created = c.createObject(host, props)
    if (!created) { fail("createObject failed"); return }
    component = null
    item = created
    item.anchors.fill = host
    c.destroy()
  }

  function fail(message) {
    console.log("LAZYERR", source, message)
    failed = true
    if (component) { component.destroy(); component = null }
  }
}
