const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const vm = require("node:vm")
const NotificationModel = require("../NotificationModel.js")

const source = readFileSync(join(__dirname, "..", "IslandCore.js"), "utf8").replace(/^\.pragma library\r?\n/, "")
const Core = vm.runInNewContext(`${source}
;({
  acceptNotificationLive,
  acceptNotificationHistory,
  acceptNotificationQuiet,
  flushNotificationStore,
  handleNotification,
  finishTakeover,
  dismissNotification,
  dismissLiveNotification,
  invokeNotification,
  invokeLiveNotification,
  invokeHistoryNotification,
  notificationRowDeeds,
  toggleNotificationDnd,
  notificationProbe,
  notificationIpcAct,
  requestNotificationClear,
  requestNotificationDelete,
  confirmPendingAction,
  openNotificationMenu,
  resetNotificationMenu,
  setNotificationHoverGroup,
  clearNotificationHoverGroup,
  expandNotificationGroup,
  toggleNotificationGroup,
  setNotificationQuery,
  handleNotificationKey,
  toggleSettingsMenu,
  notificationMenuStatusCheck: null
})`, { console })

function plain(value) {
  return JSON.parse(JSON.stringify(value))
}

function fakeNotification(options = {}) {
  const signals = {}
  const names = [
    "summaryChanged", "bodyChanged", "appNameChanged", "appIconChanged",
    "imageChanged", "urgencyChanged", "expireTimeoutChanged", "hintsChanged", "actionsChanged"
  ]
  const notification = {
    id: options.id || 1,
    appName: options.appName || "TestApp",
    summary: options.summary || "Build finished",
    body: options.body || "All checks passed",
    appIcon: options.appIcon || "dialog-information",
    image: options.image || "",
    urgency: options.urgency === undefined ? 1 : options.urgency,
    expireTimeout: options.expireTimeout === undefined ? 10000 : options.expireTimeout,
    hints: options.hints || {},
    actions: options.actions || [],
    desktopEntry: "",
    tracked: false,
    closed: { connect(fn) { signals.closed = fn } },
    emit(name) { if (signals[name]) signals[name]() },
    emitClosed(reason) { if (signals.closed) signals.closed(reason) },
    expire() { this.expired = true },
    dismiss() { this.dismissed = true }
  }
  for (const name of names) notification[name] = { connect(fn) { signals[name] = fn } }
  return notification
}

function makeHarness() {
  const execs = []
  let later = []
  const file = () => ({ text: "", setText(value) { this.text = String(value) }, reload() {} })
  const strings = {
    t(key) {
      return {
        toString() { return key },
        arg(value) { return key + ":" + value }
      }
    }
  }
  const root = {
    stateDir: "/state",
    stringsObj: strings,
    notifStoreReady: true,
    notifLiveLoaded: true,
    notifHistoryLoaded: true,
    notifQuietLoaded: true,
    notifLiveFileRef: file(),
    notifHistoryFileRef: file(),
    notifQuietFileRef: file(),
    notifSaveTimerRef: { running: false },
    notifExpireTimerRef: { running: false },
    notificationLiveEntries: [],
    notificationHistory: [],
    notificationUnsaved: {},
    notificationLiveMap: {},
    notificationOrder: [],
    notificationDeadlines: {},
    notificationLiveCount: 0,
    notificationKeySeed: 0,
    notificationDnd: false,
    notificationQuery: "",
    notificationExpanded: [],
    notificationHoverGroup: "",
    notificationSuppressedHoverGroup: "",
    notificationInput: { text: "", forceActiveFocus() {} },
    notificationMenuList: { contentY: 0 },
    takeover: "",
    tAppName: "",
    tIcon: "",
    tGlyph: "",
    tImage: "",
    tTitle: "",
    tBody: "",
    tBodyRich: "",
    notificationActions: [],
    tValue: 0,
    tHasAction: false,
    takeTimerRef: { running: false, restart() {}, stop() {} },
    settingsMenuOpen: false,
    settingsFocus: "battery",
    settingsContextOpen: false,
    menuSwitching: false,
    confirmOpen: false,
    confirmSelected: 1,
    confirmKind: "",
    confirmTitle: "",
    confirmBody: "",
    confirmLabel: "",
    confirmCancelLabel: "",
    confirmIcon: "",
    confirmDanger: true,
    confirmPayload: {},
    confirmFocus: null,
    keyCatcherRef: null,
    closeSettingsMenu() { root.settingsMenuOpen = false },
    toggleSettingsMenu(section) { root.settingsMenuOpen = true; root.settingsFocus = section },
    showTakeover() {},
    endTakeover() {}
  }
  const env = {
    NotificationModel,
    NotificationUrgency: { Low: 0, Normal: 1, Critical: 2 },
    Quickshell: {
      execDetached(argv) { execs.push(argv) },
      screens: [{ name: "DP-1" }]
    },
    Hyprland: { focusedMonitor: { name: "DP-1" } },
    Qt: { callLater(fn) { later.push(fn) } }
  }
  return {
    root,
    env,
    execs,
    flush() {
      while (later.length > 0) {
        const queue = later
        later = []
        for (const fn of queue) fn()
      }
    },
    save() {
      Core.flushNotificationStore(root, env, false)
    }
  }
}

test("live notification takes over the pill and replacement updates the same card", () => {
  const h = makeHarness()
  const n = fakeNotification({ hints: { "sender-pid": 42 } })
  assert.equal(Core.handleNotification(h.root, h.env, n), "ok")
  assert.equal(h.root.notificationLiveCount, 1)
  assert.equal(h.root.takeover, "notif")
  assert.equal(h.root.tTitle, "Build finished")
  assert.equal(h.root.tBody, "All checks passed")
  assert.equal(n.tracked, true)
  assert.equal(h.root.notificationLiveEntries.length, 1)
  assert.equal(h.root.notifExpireTimerRef.running, true)

  n.summary = "Build failed"
  n.expireTimeout = 20000
  n.emit("summaryChanged")
  h.flush()
  assert.equal(h.root.notificationLiveCount, 1)
  assert.equal(h.root.tTitle, "Build failed")
  assert.equal(h.root.notificationLiveEntries.length, 1)
  assert.equal(h.root.notifExpireTimerRef.running, true)

  // A natural takeover timeout must not steal the newest notification back.
  assert.equal(Core.dismissNotification(h.root, h.env), "ok")
  assert.equal(n.dismissed, true)
  assert.equal(h.root.notificationLiveCount, 0)
  assert.equal(h.root.takeover, "")
  assert.equal(h.root.notificationHistory.length, 1)
  assert.equal(h.root.notificationHistory[0].closed_reason, "dismissed")
  assert.equal(h.root.notifExpireTimerRef.running, false)
})

test("exec actions, codes and links invoke from live and history entries", () => {
  const h = makeHarness()
  const n = fakeNotification({
    hints: { "omarchy-actions": JSON.stringify([{ label: "Open folder", argv: ["xdg-open", "/tmp"] }]) }
  })
  Core.handleNotification(h.root, h.env, n)
  let deeds = Core.notificationRowDeeds(h.root, h.env, h.root.notificationLiveMap[h.root.notificationOrder[0]].row, [])
  assert.deepEqual(plain(deeds.map(d => d.label)), ["Open folder"])
  assert.equal(Core.invokeLiveNotification(h.root, h.env, h.root.notificationOrder[0], 0), "ok")
  assert.deepEqual(plain(h.execs.pop()), ["xdg-open", "/tmp"])
  assert.equal(h.root.notificationLiveCount, 0)
  assert.equal(h.root.notificationHistory[0].closed_reason, "activated")

  const codeRow = NotificationModel.normalise({ key: "c1", app: "App", summary: "Your code", body: "Code 482913", codes: "482913", code: "482913" })
  h.root.notificationHistory = [codeRow]
  deeds = Core.notificationRowDeeds(h.root, h.env, codeRow, [])
  assert.equal(deeds[0].kind, "code")
  assert.equal(Core.invokeHistoryNotification(h.root, h.env, "c1", 0), "ok")
  assert.deepEqual(plain(h.execs.pop()), ["wl-copy", "482913"])

  const linkRow = NotificationModel.normalise({ key: "l1", app: "App", summary: "Read", body: "https://example.com/docs", link: "https://example.com/docs" })
  h.root.notificationHistory = [linkRow]
  deeds = Core.notificationRowDeeds(h.root, h.env, linkRow, [])
  assert.equal(deeds[0].kind, "link")
  assert.equal(Core.invokeHistoryNotification(h.root, h.env, "l1", 0), "ok")
  assert.deepEqual(plain(h.execs.pop()), ["omarchy-launch-browser", "https://example.com/docs"])
})

test("sender actions invoke by identifier and dismiss with the live card", () => {
  const h = makeHarness()
  let invoked = 0
  const n = fakeNotification({
    actions: [
      { identifier: "default", text: "Open" },
      { identifier: "reply", text: "Reply", invoke() { invoked++ } }
    ]
  })
  Core.handleNotification(h.root, h.env, n)
  const entry = h.root.notificationLiveMap[h.root.notificationOrder[0]]
  const deeds = Core.notificationRowDeeds(h.root, h.env, entry.row, entry.actions)
  assert.deepEqual(plain(deeds.map(d => d.label)), ["Reply"])
  assert.equal(Core.invokeLiveNotification(h.root, h.env, entry.key, 0), "ok")
  assert.equal(invoked, 1)
  assert.equal(h.root.notificationLiveCount, 0)
})

test("Do Not Disturb silences normal alerts but bypasses urgent and code alerts", () => {
  const h = makeHarness()
  assert.equal(Core.toggleNotificationDnd(h.root, h.env), "on")
  assert.equal(h.root.notificationDnd, true)
  h.root.notificationHistory = []

  const normal = fakeNotification({ id: 2, summary: "Quiet alert" })
  assert.equal(Core.handleNotification(h.root, h.env, normal), "silenced")
  assert.equal(h.root.notificationLiveCount, 0)
  assert.equal(h.root.notificationHistory.length, 1)
  assert.equal(h.root.notificationHistory[0].closed_reason, "silenced")
  assert.equal(normal.tracked, false)

  const urgent = fakeNotification({ id: 3, appName: "notify-send", urgency: 2, summary: "Urgent alert" })
  assert.equal(Core.handleNotification(h.root, h.env, urgent), "ok")
  assert.equal(h.root.notificationLiveCount, 1)
  assert.equal(h.root.takeover, "notif")

  const code = fakeNotification({ id: 4, appName: "Auth", summary: "Your code", body: "Code 123456" })
  assert.equal(Core.handleNotification(h.root, h.env, code), "ok")
  assert.equal(h.root.notificationLiveCount, 2)
  assert.equal(h.root.tTitle, "Your code")
})

test("a muted replacement removes the previous live entry instead of leaving a ghost", () => {
  const h = makeHarness()
  const first = fakeNotification({ id: 11, summary: "First alert" })
  const second = fakeNotification({ id: 12, summary: "Second alert" })
  assert.equal(Core.handleNotification(h.root, h.env, first), "ok")
  assert.equal(Core.handleNotification(h.root, h.env, second), "ok")
  assert.equal(h.root.notificationLiveCount, 2)
  const firstKey = h.root.notificationOrder[0]
  const secondKey = h.root.notificationOrder[1]
  const firstDeadline = h.root.notificationDeadlines[firstKey]
  assert.ok(firstDeadline > 0)

  assert.equal(Core.toggleNotificationDnd(h.root, h.env), "on")
  const mutedFirst = fakeNotification({ id: 11, summary: "Quiet first update" })
  assert.equal(Core.handleNotification(h.root, h.env, mutedFirst), "silenced")
  assert.equal(first.tracked, false)
  assert.equal(mutedFirst.tracked, false)
  assert.equal(h.root.notificationLiveMap[firstKey], undefined)
  assert.equal(h.root.notificationOrder.includes(firstKey), false)
  assert.equal(h.root.notificationDeadlines[firstKey], undefined)
  assert.equal(h.root.notificationLiveCount, 1)
  assert.deepEqual(plain(h.root.notificationOrder), [secondKey])
  assert.equal(h.root.takeover, "notif")
  assert.equal(h.root.tTitle, "Second alert")
  assert.equal(h.root.notificationHistory[0].summary, "Quiet first update")
  assert.equal(h.root.notificationHistory[0].closed_reason, "silenced")
  assert.equal(h.root.notifExpireTimerRef.running, true)

  const mutedSecond = fakeNotification({ id: 12, summary: "Quiet second update" })
  assert.equal(Core.handleNotification(h.root, h.env, mutedSecond), "silenced")
  assert.equal(h.root.notificationLiveCount, 0)
  assert.deepEqual(plain(h.root.notificationOrder), [])
  assert.deepEqual(plain(h.root.notificationLiveMap), {})
  assert.deepEqual(plain(h.root.notificationDeadlines), {})
  assert.equal(h.root.notifExpireTimerRef.running, false)
  assert.equal(h.root.takeover, "")
  assert.deepEqual(plain(h.root.notificationHistory.map(r => r.summary)), ["Quiet second update", "Quiet first update"])
  h.save()
  assert.equal(h.root.notifLiveFileRef.text.trim(), "[]")
})

test("dismissing a live notification through the menu fires its dissolve burst", () => {
  const h = makeHarness()
  const live = fakeNotification({ id: 21, summary: "Live alert" })
  Core.handleNotification(h.root, h.env, live)
  const key = h.root.notificationOrder[0]
  const bursts = []
  h.root.notificationDeleteBurst = id => bursts.push(["delete", id, h.root.notificationLiveCount])
  assert.equal(Core.dismissLiveNotification(h.root, h.env, key), "ok")
  assert.deepEqual(bursts, [["delete", key, 1]])
  assert.equal(h.root.notificationLiveCount, 0)
  assert.equal(h.root.takeover, "")
})

test("invokeNotification indexes the combined deeds list like stock invokeAction", () => {
  const h = makeHarness()
  let invoked = 0
  const senderAction = { identifier: "reply", text: "Reply", invoke() { invoked++ } }
  const n = fakeNotification({
    id: 31,
    summary: "Code ready",
    body: "Use 482913",
    hints: { "omarchy-actions": JSON.stringify([{ label: "Run script", argv: ["true"] }]) },
    actions: [{ identifier: "default", text: "Open" }, senderAction]
  })
  Core.handleNotification(h.root, h.env, n)
  const key = h.root.notificationOrder[0]
  const entry = h.root.notificationLiveMap[key]
  const deeds = Core.notificationRowDeeds(h.root, h.env, entry.row, entry.actions)
  assert.deepEqual(plain(deeds.map(d => d.kind)), ["code", "exec", "action"])
  assert.equal(Core.invokeNotification(h.root, h.env, 0), "ok")
  assert.deepEqual(plain(h.execs.pop()), ["wl-copy", "482913"])
  assert.equal(h.root.notificationLiveCount, 1)
  assert.equal(Core.invokeNotification(h.root, h.env, 1), "ok")
  assert.deepEqual(plain(h.execs.pop()), ["true"])
  assert.equal(h.root.notificationLiveCount, 0)
  assert.equal(h.root.notificationHistory[0].closed_reason, "activated")

  Core.handleNotification(h.root, h.env, fakeNotification({ id: 32, summary: "Action alert", actions: [senderAction] }))
  assert.equal(Core.invokeNotification(h.root, h.env, 0), "ok")
  assert.equal(invoked, 1)
})

test("history clear/delete use the shared confirmation flow", () => {
  const h = makeHarness()
  h.root.settingsMenuOpen = true
  h.root.settingsFocus = "notifications"
  h.root.notificationHistory = [
    NotificationModel.normalise({ key: "a1", app: "App", summary: "One", ts: 10, closed_ts: 11, closed_reason: "dismissed" }),
    NotificationModel.normalise({ key: "a2", app: "App", summary: "Two", ts: 12, closed_ts: 13, closed_reason: "dismissed" })
  ]
  assert.equal(Core.requestNotificationDelete(h.root, h.env, "a1"), "confirm")
  assert.equal(h.root.confirmOpen, true)
  assert.equal(h.root.confirmKind, "notificationDelete")
  assert.equal(h.root.confirmPayload.key, "a1")
  assert.equal(Core.confirmPendingAction(h.root, h.env), "ok")
  assert.deepEqual(plain(h.root.notificationHistory.map(r => r.key)), ["a2"])
  h.flush()

  assert.equal(Core.requestNotificationClear(h.root, h.env), "confirm")
  assert.equal(h.root.confirmKind, "notificationClear")
  assert.equal(Core.confirmPendingAction(h.root, h.env), "ok")
  assert.equal(h.root.notificationHistory.length, 0)
  h.flush()
  h.save()
  assert.equal(h.root.notifHistoryFileRef.text.trim(), "[]")
})

test("delete and clear fire dot-dissolve burst signals before removing notifications", () => {
  const h = makeHarness()
  const events = []
  h.root.settingsMenuOpen = true
  h.root.settingsFocus = "notifications"
  h.root.notificationDeleteBurst = key => events.push(["delete", key, h.root.notificationHistory.length])
  h.root.notificationClearBurst = () => events.push(["clear", h.root.notificationHistory.length])
  h.root.notificationHistory = [
    NotificationModel.normalise({ key: "b1", app: "App", summary: "One", ts: 10, closed_ts: 11, closed_reason: "dismissed" }),
    NotificationModel.normalise({ key: "b2", app: "App", summary: "Two", ts: 12, closed_ts: 13, closed_reason: "dismissed" }),
    NotificationModel.normalise({ key: "b3", app: "App", summary: "Three", ts: 14, closed_ts: 15, closed_reason: "dismissed" })
  ]
  assert.equal(Core.requestNotificationDelete(h.root, h.env, "b2"), "confirm")
  assert.equal(Core.confirmPendingAction(h.root, h.env), "ok")
  assert.deepEqual(events[0], ["delete", "b2", 3])
  assert.equal(Core.requestNotificationClear(h.root, h.env), "confirm")
  assert.equal(Core.confirmPendingAction(h.root, h.env), "ok")
  assert.deepEqual(events[1], ["clear", 2])
})

test("probe and keyboard IPC report live state", () => {
  const h = makeHarness()
  const n = fakeNotification({ id: 8 })
  Core.handleNotification(h.root, h.env, n)
  const probe = JSON.parse(Core.notificationProbe(h.root, h.env))
  assert.equal(probe.toasts, 1)
  assert.equal(probe.expanded, true)
  assert.equal(probe.displays[0], "DP-1")
  assert.equal(Core.notificationIpcAct(h.root, h.env), "ok")
  assert.equal(h.root.notificationLiveCount, 0)
})

test("store load merges stock history and quiet state", () => {
  const h = makeHarness()
  h.root.notifLiveLoaded = false
  h.root.notifHistoryLoaded = false
  h.root.notifQuietLoaded = false
  h.root.notificationHistory = []
  assert.equal(Core.acceptNotificationQuiet(h.root, h.env, '{"dnd":true}'), true)
  assert.equal(h.root.notificationDnd, true)
  assert.equal(Core.acceptNotificationHistory(h.root, h.env, JSON.stringify([
    { key: "s1", app: "omasnap", summary: "Screenshot saved", body: "1,332 × 744", ts: Date.now() / 1000 - 60, closed_ts: Date.now() / 1000 - 59, closed_reason: "dismissed" }
  ])), 1)
  assert.equal(h.root.notificationHistory[0].key, "s1")
  assert.equal(Core.acceptNotificationLive(h.root, h.env, "[]"), 0)
  assert.equal(h.root.notifLiveLoaded, true)
  assert.equal(h.root.notifHistoryLoaded, true)
  assert.equal(h.root.notifQuietLoaded, true)
})

test("group hover expands, collapse suppresses hover until leave, and show all pins open", () => {
  const h = makeHarness()
  // Hovering a collapsed stack opens it
  Core.setNotificationHoverGroup(h.root, h.env, "app:discord")
  assert.equal(h.root.notificationHoverGroup, "app:discord")
  assert.equal(h.root.notificationSuppressedHoverGroup, "")
  assert.deepEqual(plain(h.root.notificationExpanded), [])

  // Clicking Collapse while hover-expanded collapses it and suppresses re-open on hover
  Core.toggleNotificationGroup(h.root, h.env, "app:discord", true)
  assert.equal(h.root.notificationHoverGroup, "")
  assert.equal(h.root.notificationSuppressedHoverGroup, "app:discord")
  assert.deepEqual(plain(h.root.notificationExpanded), [])

  // Hover event while cursor stays on the group does not re-open it
  Core.setNotificationHoverGroup(h.root, h.env, "app:discord")
  assert.equal(h.root.notificationHoverGroup, "")

  // Clicking Show all explicitly pins it open and clears suppression
  Core.toggleNotificationGroup(h.root, h.env, "app:discord", false)
  assert.deepEqual(plain(h.root.notificationExpanded), ["app:discord"])
  assert.equal(h.root.notificationSuppressedHoverGroup, "")

  // Clicking Collapse again unpins it and suppresses hover until mouse leaves
  Core.toggleNotificationGroup(h.root, h.env, "app:discord", true)
  assert.deepEqual(plain(h.root.notificationExpanded), [])
  assert.equal(h.root.notificationSuppressedHoverGroup, "app:discord")

  // Leaving the group clears suppression so future hovers work again
  Core.clearNotificationHoverGroup(h.root, h.env, "app:discord")
  assert.equal(h.root.notificationSuppressedHoverGroup, "")
  Core.setNotificationHoverGroup(h.root, h.env, "app:discord")
  assert.equal(h.root.notificationHoverGroup, "app:discord")

  // Hover-promotion keeps the stack expanded across pointer leaves & confirm dialogs
  Core.clearNotificationHoverGroup(h.root, h.env, "app:discord")
  Core.expandNotificationGroup(h.root, h.env, "app:discord")
  assert.deepEqual(plain(h.root.notificationExpanded), ["app:discord"])
  // Collapsing sets suppression; expandNotificationGroup respects it and confirmOpen
  Core.toggleNotificationGroup(h.root, h.env, "app:discord", true)
  Core.expandNotificationGroup(h.root, h.env, "app:discord")
  assert.deepEqual(plain(h.root.notificationExpanded), [])
  Core.clearNotificationHoverGroup(h.root, h.env, "app:discord")
  h.root.confirmOpen = true
  Core.expandNotificationGroup(h.root, h.env, "app:discord")
  assert.deepEqual(plain(h.root.notificationExpanded), [])
})

test("opening notifications from an expanded card folds back through compact pill", () => {
  const h = makeHarness()
  let restarted = 0
  h.root.menuSections = ["battery", "notifications"]
  h.root.expanded = true
  h.root.page = 0
  h.root.lyricsPage = 3
  h.root.terminalOpen = false
  h.root.trayMenuOpen = false
  h.root.launcherOpen = false
  h.root.wifiPromptOpen = false
  h.root.leaveTimerRef = { stop() {} }
  h.root.peekTimerRef = { stop() {} }
  h.root.settingsMenuSwitchTimerRef = { restart() { restarted++ }, stop() {} }
  let ended = 0
  h.root.takeover = "notif"
  h.root.endTakeover = () => { ended++; h.root.takeover = "" }
  Core.toggleSettingsMenu(h.root, h.env, "notifications")
  assert.equal(ended, 1)
  assert.equal(h.root.takeover, "")
  assert.equal(h.root.menuSwitching, true)
  assert.equal(h.root.pendingSettingsFocus, "notifications")
  assert.equal(restarted, 1)

  // A second switch while the fold transition is already running still ends the takeover.
  h.root.takeover = "notif"
  Core.toggleSettingsMenu(h.root, h.env, "notifications")
  assert.equal(ended, 2)
  assert.equal(h.root.takeover, "")
  assert.equal(restarted, 2)
})
