const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const vm = require("node:vm")
const System = require("../SystemModel.js")

const source = readFileSync(join(__dirname, "..", "IslandCore.js"), "utf8").replace(/^\.pragma library\r?\n/, "")
const Core = vm.runInNewContext(`${source}
;({
  resetStorageMenu,
  openStorageMenu,
  refreshStorage,
  applyStorageSnapshot,
  selectStorage,
  moveStorage,
  handleStorageKey,
  toggleSettingsMenu
})`, { console })

const Keys = {
  Key_Escape: 1,
  Key_Up: 2,
  Key_Down: 3,
  Key_PageUp: 4,
  Key_PageDown: 5,
  Key_Home: 6,
  Key_End: 7,
  Key_F5: 8,
  Key_R: 9,
  Key_Tab: 10,
  Key_Backtab: 11,
  ControlModifier: 0x04000000
}

function plain(value) {
  return JSON.parse(JSON.stringify(value))
}

function snapshot(overrides = {}) {
  return JSON.stringify({
    ts: 5000,
    swap: { total: 1000, used: 250, free: 750, percent: 25 },
    mounts: [
      {
        device: "/dev/sda2", type: "ext4", total: 1000, used: 600, available: 400, percent: 60,
        readOnly: false, removable: false, mount: "/home",
        inodes: { total: 100, used: 10, available: 90, percent: 10 }
      },
      {
        device: "/dev/sda1", type: "vfat", total: 500, used: 100, available: 400, percent: 20,
        readOnly: true, removable: true, mount: "/boot", inodes: null
      },
      {
        device: "/dev/mapper/root", type: "btrfs", total: 2000, used: 1000, available: 1000, percent: 50,
        readOnly: false, removable: false, mount: "/", inodes: null
      }
    ],
    ...overrides
  })
}

function makeHarness() {
  const reveals = []
  let later = []
  let focusCalls = 0
  let beginningCalls = 0
  let timerStops = 0
  let timerRestarts = 0
  let leaveStops = 0
  let peekStops = 0

  const root = {
    menuSections: ["battery", "wifi", "bluetooth", "weather", "clocks", "agents", "clipboard", "system", "storage", "notifications"],
    storageSnapshot: null,
    storageMounts: [],
    storageSelected: 0,
    storageLoading: false,
    storageError: "",
    storageUpdatedAt: 0,
    storageProcRef: { running: false },
    storageList: {
      get count() {
        return root.storageMounts.length
      },
      positionViewAtIndex(index, mode) {
        reveals.push({ index, mode, mount: root.storageMounts[index] ? root.storageMounts[index].mount : null })
      },
      positionViewAtBeginning() {
        beginningCalls++
      }
    },
    keyCatcherRef: {
      forceActiveFocus() {
        focusCalls++
      }
    },
    stringsObj: {
      t(key, fallback) {
        return fallback === undefined ? key : fallback
      }
    },
    settingsMenuOpen: true,
    settingsFocus: "storage",
    settingsContextOpen: false,
    wifiPromptOpen: false,
    launcherOpen: false,
    terminalOpen: false,
    trayMenuOpen: false,
    menuSwitching: false,
    pendingLyricsPage: false,
    pendingSettingsFocus: "battery",
    lyricsEnabled: false,
    lyricsPage: 3,
    page: 0,
    expanded: true,
    hovered: true,
    peek: false,
    forcedOpen: false,
    takeovers: 0,
    endTakeover() {
      this.takeovers++
    },
    closeTerminal() {},
    closeTrayMenu() {},
    closeLauncher() {},
    closeWifiPrompt() {},
    confirmOpen: false,
    confirmSelected: 1,
    confirmKind: "",
    confirmPayload: {},
    settingsMenuSwitchTimerRef: {
      stop() {
        timerStops++
      },
      restart() {
        timerRestarts++
      }
    },
    leaveTimerRef: {
      stop() {
        leaveStops++
      }
    },
    peekTimerRef: {
      stop() {
        peekStops++
      }
    }
  }
  const env = {
    SystemModel: System,
    ListView: { Contain: 0 },
    Qt: {
      ...Keys,
      callLater(fn) {
        later.push(fn)
      }
    }
  }
  return {
    root,
    env,
    reveals,
    flush() {
      while (later.length > 0) {
        const queue = later
        later = []
        for (const fn of queue) fn()
      }
    },
    get focusCalls() {
      return focusCalls
    },
    get beginningCalls() {
      return beginningCalls
    },
    get timerStops() {
      return timerStops
    },
    get timerRestarts() {
      return timerRestarts
    },
    get leaveStops() {
      return leaveStops
    },
    get peekStops() {
      return peekStops
    }
  }
}

function apply(harness, raw) {
  const result = Core.applyStorageSnapshot(harness.root, harness.env, raw)
  harness.flush()
  return result
}

test("opening storage starts clean, requests a snapshot and focuses the key catcher", () => {
  const h = makeHarness()
  apply(h, snapshot())
  Core.selectStorage(h.root, h.env, 2)
  h.flush()
  h.reveals.length = 0
  h.root.storageError = "old error"
  h.root.storageLoading = false
  h.root.storageProcRef.running = false
  h.root.storageUpdatedAt = 10

  Core.openStorageMenu(h.root, h.env)
  assert.equal(h.root.storageSnapshot, null)
  assert.deepEqual(plain(h.root.storageMounts), [])
  assert.equal(h.root.storageSelected, 0)
  assert.equal(h.root.storageError, "")
  assert.equal(h.root.storageLoading, true)
  assert.equal(h.root.storageUpdatedAt, 10)
  assert.equal(h.root.storageProcRef.running, true)
  assert.equal(h.focusCalls, 0)
  assert.equal(h.beginningCalls, 0)
  h.flush()
  assert.equal(h.focusCalls, 1)
  assert.equal(h.beginningCalls, 1)
  assert.deepEqual(h.reveals, [])
})

test("applying a snapshot parses mounts, keeps selection valid and rejects errors", () => {
  const h = makeHarness()
  assert.equal(apply(h, snapshot()), 3)
  assert.deepEqual(h.root.storageMounts.map(row => row.mount), ["/", "/boot", "/home"])
  assert.equal(h.root.storageSelected, 0)
  assert.equal(h.root.storageLoading, false)
  assert.equal(h.root.storageError, "")
  assert.equal(h.root.storageUpdatedAt, 5000)
  assert.equal(h.root.storageSnapshot.swap.percent, 25)

  assert.equal(Core.selectStorage(h.root, h.env, 2), "ok")
  h.flush()
  h.reveals.length = 0
  assert.equal(apply(h, snapshot({
    ts: 6000,
    mounts: [{
      device: "/dev/sda1", type: "ext4", total: 100, used: 10, available: 90, percent: 10,
      readOnly: false, removable: false, mount: "/data", inodes: null
    }]
  })), 1)
  assert.equal(h.root.storageSelected, 0, "selection resets when the list shrinks")
  assert.equal(h.root.storageUpdatedAt, 6000)
  assert.deepEqual(h.reveals, [], "routine refreshes keep the viewport")

  h.root.storageLoading = true
  h.root.storageError = ""
  assert.equal(apply(h, "{nope"), null)
  assert.equal(h.root.storageLoading, false)
  assert.equal(h.root.storageError, "storage.error")
  assert.equal(h.root.storageMounts.length, 1, "bad snapshots keep the previous rows")

  h.root.settingsMenuOpen = false
  assert.equal(apply(h, snapshot()), null)
  assert.equal(h.root.storageLoading, false)
  assert.equal(h.root.storageMounts.length, 1)
})

test("dragging refresh ignores a running probe and missing process", () => {
  const h = makeHarness()
  h.root.storageProcRef.running = true
  h.root.storageLoading = false
  assert.equal(Core.refreshStorage(h.root, h.env), "busy")
  assert.equal(h.root.storageLoading, false)
  assert.equal(h.root.storageProcRef.running, true)

  h.root.storageProcRef.running = false
  assert.equal(Core.refreshStorage(h.root, h.env), "refreshing")
  assert.equal(h.root.storageLoading, true)
  assert.equal(h.root.storageProcRef.running, true)

  h.root.storageProcRef = null
  assert.equal(Core.refreshStorage(h.root, h.env), "none")
})

test("selection helpers validate indexes, wrap around and reveal rows", () => {
  const h = makeHarness()
  assert.equal(Core.selectStorage(h.root, h.env, 0), "missing")
  assert.equal(Core.moveStorage(h.root, h.env, 1), "empty")
  assert.equal(h.root.storageSelected, 0)
  assert.deepEqual(h.reveals, [])
  assert.equal(apply(h, snapshot()), 3)
  h.flush()
  h.reveals.length = 0

  assert.equal(Core.selectStorage(h.root, h.env, -1), "missing")
  assert.equal(Core.selectStorage(h.root, h.env, 3), "missing")
  assert.equal(Core.selectStorage(h.root, h.env, 1.5), "missing")
  assert.equal(h.root.storageSelected, 0)
  assert.deepEqual(h.reveals, [])

  assert.equal(Core.selectStorage(h.root, h.env, 1), "ok")
  assert.equal(h.root.storageSelected, 1)
  h.flush()
  assert.deepEqual(h.reveals.map(item => item.mount), ["/boot"])
  assert.equal(h.reveals[0].mode, h.env.ListView.Contain)
  h.reveals.length = 0

  assert.equal(Core.moveStorage(h.root, h.env, 2), "ok")
  assert.equal(h.root.storageSelected, 0)
  assert.equal(Core.moveStorage(h.root, h.env, -1), "ok")
  assert.equal(h.root.storageSelected, 2)
  h.flush()
  assert.deepEqual(h.reveals.map(item => item.mount), ["/", "/home"])
})

test("keyboard handling navigates, refreshes and closes the storage menu", () => {
  const h = makeHarness()
  apply(h, snapshot())
  h.flush()
  h.reveals.length = 0

  function press(key, modifiers = 0) {
    const event = { key, modifiers, accepted: false }
    Core.handleStorageKey(h.root, h.env, event)
    h.flush()
    return event
  }

  assert.equal(press(Keys.Key_Down).accepted, true)
  assert.equal(h.root.storageSelected, 1)
  assert.deepEqual(h.reveals.map(item => item.mount), ["/boot"])
  h.reveals.length = 0

  assert.equal(press(Keys.Key_Up).accepted, true)
  assert.equal(h.root.storageSelected, 0)
  h.reveals.length = 0

  assert.equal(press(Keys.Key_PageDown).accepted, true)
  assert.equal(h.root.storageSelected, 1, "page down wraps through the short list")
  assert.equal(press(Keys.Key_Home).accepted, true)
  assert.equal(h.root.storageSelected, 0)
  assert.equal(press(Keys.Key_End).accepted, true)
  assert.equal(h.root.storageSelected, 2)
  assert.equal(press(Keys.Key_PageUp).accepted, true)
  assert.equal(h.root.storageSelected, 1)
  assert.equal(press(Keys.Key_Tab).accepted, true)
  assert.equal(h.root.storageSelected, 1)
  assert.equal(press(Keys.Key_Backtab).accepted, true)
  assert.equal(h.root.storageSelected, 1)

  h.root.storageProcRef.running = false
  h.root.storageLoading = false
  assert.equal(press(Keys.Key_F5).accepted, true)
  assert.equal(h.root.storageProcRef.running, true)
  assert.equal(h.root.storageLoading, true)
  h.root.storageProcRef.running = false
  h.root.storageLoading = false
  assert.equal(press(Keys.Key_R, Keys.ControlModifier).accepted, true)
  assert.equal(h.root.storageProcRef.running, true)
  assert.equal(h.root.storageLoading, true)

  const unknown = press(999)
  assert.equal(unknown.accepted, false)

  assert.equal(press(Keys.Key_Escape).accepted, true)
  assert.equal(h.root.settingsMenuOpen, false)
  assert.equal(h.root.settingsContextOpen, false)
  assert.equal(h.timerStops, 1)
  assert.doesNotThrow(() => Core.handleStorageKey(h.root, h.env, null))
})

test("system card folds to compact before opening storage and the shortcut toggles closed", () => {
  const h = makeHarness()
  h.root.settingsMenuOpen = false
  h.root.settingsFocus = "system"
  h.root.expanded = true
  h.root.page = 2
  h.root.hovered = true
  h.root.peek = true
  h.root.forcedOpen = true

  Core.toggleSettingsMenu(h.root, h.env, "storage")
  assert.equal(h.root.menuSwitching, true)
  assert.equal(h.root.pendingSettingsFocus, "storage")
  assert.equal(h.root.settingsMenuOpen, false)
  assert.equal(h.root.settingsFocus, "system")
  assert.equal(h.root.hovered, false)
  assert.equal(h.root.peek, false)
  assert.equal(h.root.forcedOpen, false)
  assert.equal(h.root.page, 0)
  assert.equal(h.root.takeovers, 1)
  assert.equal(h.timerRestarts, 1)
  assert.equal(h.leaveStops, 1)
  assert.equal(h.peekStops, 1)

  // The 350ms switch timer completes the hand-off to the storage menu.
  h.root.settingsFocus = h.root.pendingSettingsFocus
  h.root.menuSwitching = false
  h.root.settingsMenuOpen = true
  assert.equal(h.root.settingsFocus, "storage")
  assert.equal(h.root.settingsMenuOpen, true)

  Core.toggleSettingsMenu(h.root, h.env, "storage")
  assert.equal(h.root.settingsMenuOpen, false)
  assert.equal(h.root.settingsContextOpen, false)

  h.root.settingsMenuOpen = false
  h.root.expanded = false
  h.root.menuSwitching = false
  Core.toggleSettingsMenu(h.root, h.env, "storage")
  assert.equal(h.root.settingsFocus, "storage")
  assert.equal(h.root.settingsMenuOpen, true)
  assert.equal(h.timerRestarts, 1, "opening from compact/settings does not fold")
})
