import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// Live offscreen backdrop compositor for real Liquid Glass refraction.
//
// Wayland screencopy of the full output would capture our own pill and create
// a feedback mirror. Instead, this composites the live Omarchy desktop
// wallpaper plus individual live ScreencopyView captures of every visible
// Hyprland window overlapping the pill's PanelWindow on the active workspace.
// The result stays completely feedback-free, needs no compositor plugins or
// no_screen_share blackouts, and runs only while Liquid Glass is active.
Item {
  id: root

  required property var hostWindow
  property bool active: false
  // Logical screen position of hostWindow's top-left corner on its monitor.
  readonly property var targetScreen: hostWindow ? hostWindow.screen : null
  readonly property real screenW: targetScreen && targetScreen.width > 0 ? targetScreen.width : 1366
  readonly property real screenH: targetScreen && targetScreen.height > 0 ? targetScreen.height : 768
  readonly property real winW: hostWindow ? hostWindow.width : width
  readonly property real winH: hostWindow ? hostWindow.height : height
  // The island PanelWindow is anchored top-center on its screen.
  readonly property real winOffsetX: Math.round((screenW - winW) / 2)
  readonly property real winOffsetY: hostWindow && hostWindow.margins ? hostWindow.margins.top : 0

  property string wallpaperPath: ""
  property int wallpaperVersion: 0
  property var monitorOrigin: ({ x: 0, y: 0 })
  property var visibleWindows: []
  property bool anyWindowReady: false

  readonly property alias texture: backdropSource
  readonly property bool wallpaperReady: wallpaperImg.status === Image.Ready
  readonly property bool ready: root.active && (root.anyWindowReady || root.wallpaperReady)

  readonly property string homeDir: Quickshell.env("HOME") || ""
  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (homeDir + "/.local/state")
  readonly property string backgroundLink: stateHome + "/omarchy/current/background"
  readonly property string themeGenerationPath: stateHome + "/omarchy/current/theme.generation"

  function refreshWallpaper() {
    if (!resolveBgProc.running) resolveBgProc.running = true
  }

  function monitorForHost() {
    var mons = Hyprland.monitors ? Hyprland.monitors.values : []
    var want = targetScreen && targetScreen.name ? String(targetScreen.name) : ""
    if (want !== "") {
      for (var i = 0; i < mons.length; i++) {
        if (mons[i] && String(mons[i].name) === want) return mons[i]
      }
    }
    return Hyprland.focusedMonitor || (mons.length > 0 ? mons[0] : null)
  }

  function rebuildWindows() {
    if (!root.active) {
      if (root.visibleWindows.length > 0) root.visibleWindows = []
      root.anyWindowReady = false
      return
    }
    var mon = monitorForHost()
    var monX = mon && mon.x !== undefined ? Number(mon.x) : 0
    var monY = mon && mon.y !== undefined ? Number(mon.y) : 0
    var monId = mon && mon.id !== undefined ? Number(mon.id) : -1
    if (monX !== root.monitorOrigin.x || monY !== root.monitorOrigin.y)
      root.monitorOrigin = { x: monX, y: monY }

    var activeWs = mon && mon.activeWorkspace ? mon.activeWorkspace : null
    var activeWsId = activeWs && activeWs.id !== undefined ? Number(activeWs.id) : null
    var specialWs = mon && mon.lastIpcObject && mon.lastIpcObject.specialWorkspace
      ? String(mon.lastIpcObject.specialWorkspace.name || "") : ""

    // Bounds of our PanelWindow in global compositor coordinates.
    var wx0 = monX + root.winOffsetX - 32
    var wy0 = monY + root.winOffsetY - 32
    var wx1 = monX + root.winOffsetX + root.winW + 32
    var wy1 = monY + root.winOffsetY + root.winH + 32

    var tops = Hyprland.toplevels ? Hyprland.toplevels.values : []
    var list = []
    for (var i = 0; i < tops.length; i++) {
      var top = tops[i]
      if (!top || !top.wayland) continue
      var ipc = top.lastIpcObject || {}
      if (ipc.mapped === false || ipc.hidden === true) continue

      var ws = top.workspace || null
      var wsId = ws && ws.id !== undefined ? Number(ws.id) : (ipc.workspace && ipc.workspace.id !== undefined ? Number(ipc.workspace.id) : null)
      var wsName = ws && ws.name ? String(ws.name) : (ipc.workspace && ipc.workspace.name ? String(ipc.workspace.name) : "")
      var pinned = ipc.pinned === true
      var onActive = (activeWsId !== null && wsId === activeWsId)
        || (specialWs !== "" && wsName === specialWs)
        || (pinned && (monId < 0 || ipc.monitor === undefined || Number(ipc.monitor) === monId))
      if (!onActive) continue

      var at = ipc.at
      var sz = ipc.size
      if (!at || !sz || sz[0] <= 0 || sz[1] <= 0) continue
      var ax = Number(at[0]), ay = Number(at[1])
      var aw = Number(sz[0]), ah = Number(sz[1])
      // Skip windows outside the island's PanelWindow footprint (with refraction margin).
      if (ax + aw < wx0 || ax > wx1 || ay + ah < wy0 || ay > wy1) continue

      var floating = ipc.floating === true
      var fullscreen = Number(ipc.fullscreen || 0)
      var focusId = ipc.focusHistoryID !== undefined ? Number(ipc.focusHistoryID) : 999
      var key = String(top.address || (String(ax) + "," + String(ay) + "," + i))

      list.push({
        key: key,
        source: top.wayland,
        x: ax - monX - root.winOffsetX,
        y: ay - monY - root.winOffsetY,
        w: aw,
        h: ah,
        floating: floating || pinned,
        fullscreen: fullscreen,
        focusId: focusId
      })
    }

    // Bottom-to-top paint order: tiled below floating, fullscreen above normal,
    // older focusHistoryID below newer (focusHistoryID 0 is the frontmost window).
    list.sort(function(a, b) {
      var af = a.fullscreen > 0 ? 2 : (a.floating ? 1 : 0)
      var bf = b.fullscreen > 0 ? 2 : (b.floating ? 1 : 0)
      if (af !== bf) return af - bf
      return b.focusId - a.focusId
    })

    // Reuse existing array when nothing meaningful changed to avoid tearing
    // down active ScreencopyView streams.
    var prev = root.visibleWindows
    var same = prev.length === list.length
    if (same) {
      for (var j = 0; j < list.length; j++) {
        if (prev[j].key !== list[j].key
            || prev[j].source !== list[j].source
            || prev[j].x !== list[j].x
            || prev[j].y !== list[j].y
            || prev[j].w !== list[j].w
            || prev[j].h !== list[j].h) {
          same = false
          break
        }
      }
    }
    if (!same) root.visibleWindows = list
  }

  onActiveChanged: {
    if (root.active) {
      refreshWallpaper()
      scheduleRebuild()
    } else {
      root.visibleWindows = []
      root.anyWindowReady = false
    }
  }

  onWinWChanged: scheduleRebuild()
  onWinHChanged: scheduleRebuild()
  onScreenWChanged: scheduleRebuild()
  onScreenHChanged: scheduleRebuild()

  function scheduleRebuild() {
    if (!root.active) return
    if (typeof Hyprland.refreshToplevels === "function") Hyprland.refreshToplevels()
    rebuildTimer.restart()
  }

  Timer {
    id: rebuildTimer
    interval: 40
    repeat: false
    onTriggered: root.rebuildWindows()
  }

  Process {
    id: resolveBgProc
    command: ["readlink", "-f", root.backgroundLink]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var next = String(text || "").trim()
        if (next === "" || next === root.wallpaperPath) return
        root.wallpaperPath = next
        root.wallpaperVersion++
      }
    }
  }

  FileView {
    path: root.active ? root.themeGenerationPath : ""
    watchChanges: true
    printErrors: false
    onFileChanged: root.refreshWallpaper()
  }

  Connections {
    target: Hyprland
    enabled: root.active
    function onRawEvent(event) {
      var n = event && event.name ? String(event.name) : ""
      if (n === "workspace" || n === "workspacev2" || n === "focusedmon"
          || n === "activespecial" || n === "openwindow" || n === "closewindow"
          || n === "movewindow" || n === "movewindowv2" || n === "activewindow"
          || n === "activewindowv2" || n === "changefloatingmode" || n === "fullscreen"
          || n === "resizewindow" || n === "togglefloating" || n === "pin") {
        root.scheduleRebuild()
      }
    }
  }

  Connections {
    target: Hyprland.toplevels
    enabled: root.active
    function onValuesChanged() { root.rebuildWindows() }
  }

  Component.onCompleted: {
    if (root.active) {
      refreshWallpaper()
      scheduleRebuild()
    }
  }

  // Offscreen scene compositing wallpaper + live windows in PanelWindow space.
  Item {
    id: scene
    anchors.fill: parent
    visible: root.active
    clip: true

    Rectangle {
      anchors.fill: parent
      color: "#0b0d11"
    }

    Image {
      id: wallpaperImg
      x: -root.winOffsetX
      y: -root.winOffsetY
      width: root.screenW
      height: root.screenH
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      smooth: true
      cache: true
      source: root.active && root.wallpaperPath !== ""
        ? ("file://" + root.wallpaperPath + "?v=" + root.wallpaperVersion)
        : ""
    }

    Repeater {
      id: windowRepeater
      model: root.visibleWindows

      delegate: Item {
        id: winDelegate
        required property var modelData
        required property int index
        x: modelData.x
        y: modelData.y
        width: modelData.w
        height: modelData.h
        z: index + 1
        clip: true

        ScreencopyView {
          id: cap
          anchors.fill: parent
          property bool restarting: false
          property int failures: 0
          captureSource: root.active && !restarting ? winDelegate.modelData.source : null
          live: root.active
          paintCursor: false
          smooth: true

          function scheduleRestart() {
            if (!root.active || failures >= 5 || !winDelegate.modelData.source) return
            restartTimer.interval = 220 * Math.pow(2, failures)
            failures++
            restarting = true
            contentCheck.stop()
            restartTimer.restart()
          }

          onHasContentChanged: {
            if (hasContent) {
              failures = 0
              contentCheck.stop()
              root.anyWindowReady = true
            } else if (!restarting) {
              scheduleRestart()
            }
          }
          onStopped: scheduleRestart()
          Component.onCompleted: {
            if (hasContent) root.anyWindowReady = true
            else contentCheck.restart()
          }

          Timer {
            id: restartTimer
            onTriggered: {
              cap.restarting = false
              contentCheck.restart()
            }
          }
          Timer {
            id: contentCheck
            interval: 900
            onTriggered: {
              if (!cap.hasContent) cap.scheduleRestart()
            }
          }
        }
      }
    }
  }

  ShaderEffectSource {
    id: backdropSource
    anchors.fill: parent
    sourceItem: scene
    live: root.active
    // This item exists only as a texture provider for LiquidGlass.qml. If it
    // draws its captured texture itself, the entire PanelWindow-sized capture
    // appears as an opaque rectangle behind the pill.
    opacity: 0
    hideSource: true
    mipmap: true
    smooth: true
    // Keep Qt's default MirrorVertically so OpenGL/Vulkan uv=(0,0) matches
    // the top-left corner of the PanelWindow without flipping the screen.
    textureMirroring: ShaderEffectSource.MirrorVertically
    format: ShaderEffectSource.RGBA
  }
}
