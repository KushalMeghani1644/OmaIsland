const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync, mkdtempSync, statSync, rmSync, writeFileSync, chmodSync } = require("node:fs")
const { join } = require("node:path")
const { tmpdir } = require("node:os")
const { spawnSync } = require("node:child_process")
const vm = require("node:vm")
const Clipboard = require("../ClipboardModel.js")

const source = readFileSync(join(__dirname, "..", "IslandCore.js"), "utf8").replace(/^\.pragma library\r?\n/, "")
const Core = vm.runInNewContext(`${source}
;({
  acceptClipboardHistory,
  deleteClipboardRow,
  confirmPendingAction,
  clipboardAction,
  handleTerminalMessage,
  pasteClipboardRow,
  copyClipboardRow,
  openClipboardRow,
  openClipboardText,
  openClipboardFile,
  clipboardOpenUrl,
  performDeleteClipboardRow
})`, { console })

function plain(value) {
  return JSON.parse(JSON.stringify(value))
}

function makeHarness(options = {}) {
  const execs = []
  let later = []
  let focusCalls = 0
  const stateDir = options.stateDir || "/custom/state"
  const root = {
    stateDir,
    omarchyPath: "/opt/omarchy",
    clipboardHistory: [],
    clipboardHistoryLoaded: true,
    clipboardQuery: "",
    clipboardSelected: 0,
    clipboardTombstones: {},
    clipboardHistoryLimit: 500,
    clipboardImageDir: stateDir + "/omarchy/clipboard-images",
    clipboardHistoryFileRef: {
      text: "",
      setText(value) {
        this.text = String(value)
      },
      reload() {}
    },
    clipboardInput: {
      text: "",
      forceActiveFocus() {
        focusCalls++
      }
    },
    clipboardList: {
      count: 0,
      positionViewAtIndex() {},
      positionViewAtBeginning() {}
    },
    clipboardTextProcRef: {
      running: false,
      stdinEnabled: false,
      payload: "",
      action: "",
      command: null
    },
    clipboardOpenProcRef: {
      running: false,
      stdinEnabled: false,
      payload: "",
      command: null
    },
    settingsMenuOpen: true,
    settingsFocus: "clipboard",
    settingsContextOpen: false,
    settingsMenuSwitchTimerRef: { stop() {} },
    wifiPromptOpen: false,
    stringsObj: { t(key) { return key } },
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
    terminalClipboardWritesEnabled: false,
    terminalOpen: false,
    confirmFocus: null
  }
  Object.defineProperty(root, "clipboardRows", {
    get() {
      return Clipboard.displayRows(root.clipboardHistory, root.clipboardQuery, root.clipboardHistoryLimit)
    }
  })
  const env = {
    ClipboardModel: Clipboard,
    ListView: { Contain: 0 },
    Qt: {
      callLater(fn) {
        later.push(fn)
      }
    },
    Quickshell: {
      execDetached(argv) {
        execs.push(argv)
      }
    }
  }
  root.closeSettingsMenu = function() {
    root.settingsMenuOpen = false
    root.settingsContextOpen = false
  }
  return {
    root,
    env,
    execs,
    get focusCalls() {
      return focusCalls
    },
    flush() {
      while (later.length > 0) {
        const queue = later
        later = []
        for (const fn of queue) fn()
      }
    }
  }
}

function setHistory(harness, entries) {
  Core.acceptClipboardHistory(harness.root, harness.env, JSON.stringify(entries), false)
}

function closeMenuAndResetProc(harness) {
  harness.root.settingsMenuOpen = true
  harness.root.clipboardTextProcRef.running = false
  harness.root.clipboardTextProcRef.stdinEnabled = false
  harness.root.clipboardTextProcRef.payload = ""
  harness.root.clipboardTextProcRef.action = ""
  harness.root.clipboardTextProcRef.command = null
  harness.root.clipboardOpenProcRef.running = false
  harness.root.clipboardOpenProcRef.stdinEnabled = false
  harness.root.clipboardOpenProcRef.payload = ""
  harness.root.clipboardOpenProcRef.command = null
}

test("clipboard delete confirmation follows the entry when history shifts", () => {
  const h = makeHarness()
  setHistory(h, [
    { type: "text", text: "alpha" },
    { type: "text", text: "target beta" },
    { type: "text", text: "gamma" }
  ])

  assert.equal(Core.deleteClipboardRow(h.root, h.env, 1), "confirm")
  assert.equal(h.root.confirmOpen, true)
  assert.equal(h.root.confirmKind, "clipboardDelete")
  assert.deepEqual(plain(h.root.confirmPayload), {
    type: "clipboard-delete",
    entry: { type: "text", text: "target beta" }
  })

  // A stock clipboard capture prepends a new entry while the prompt is open.
  setHistory(h, [
    { type: "text", text: "new head" },
    { type: "text", text: "alpha" },
    { type: "text", text: "target beta" },
    { type: "text", text: "gamma" }
  ])

  assert.equal(Core.confirmPendingAction(h.root, h.env), "ok")
  h.flush()
  assert.equal(h.root.confirmOpen, false)
  assert.deepEqual(plain(h.root.clipboardHistory).map(entry => entry.text), ["new head", "alpha", "gamma"])
  assert.equal(h.root.clipboardTombstones["text:target beta"], true)
  assert.deepEqual(JSON.parse(h.root.clipboardHistoryFileRef.text).map(entry => entry.text), ["new head", "alpha", "gamma"])
})

test("clipboard delete confirmation leaves history alone when the entry is gone", () => {
  const h = makeHarness()
  setHistory(h, [
    { type: "text", text: "alpha" },
    { type: "text", text: "gone" },
    { type: "text", text: "gamma" }
  ])

  assert.equal(Core.deleteClipboardRow(h.root, h.env, 1), "confirm")
  setHistory(h, [
    { type: "text", text: "alpha" },
    { type: "text", text: "gamma" }
  ])

  assert.equal(Core.confirmPendingAction(h.root, h.env), "none")
  assert.equal(h.root.confirmOpen, false)
  assert.deepEqual(plain(h.root.clipboardHistory).map(entry => entry.text), ["alpha", "gamma"])
  assert.equal(h.root.clipboardHistoryFileRef.text, "")
  assert.equal(h.execs.length, 0)
})

test("clipboard image delete follows path, inode and generation after a refresh", () => {
  const h = makeHarness()
  const imagePath = h.root.clipboardImageDir + "/shot.png"
  setHistory(h, [
    { type: "image", path: imagePath, mime: "image/png", inode: "7", gen: 3 },
    { type: "text", text: "keep" }
  ])

  assert.equal(Core.deleteClipboardRow(h.root, h.env, 0), "confirm")
  assert.deepEqual(plain(h.root.confirmPayload), {
    type: "clipboard-delete",
    entry: { type: "image", path: imagePath, mime: "image/png", inode: "7", gen: 3 }
  })

  setHistory(h, [
    { type: "text", text: "new head" },
    { type: "image", path: imagePath, mime: "image/png", inode: "7", gen: 3 },
    { type: "text", text: "keep" }
  ])

  assert.equal(Core.confirmPendingAction(h.root, h.env), "ok")
  assert.deepEqual(plain(h.root.clipboardHistory).map(entry => entry.text || entry.path), ["new head", "keep"])
  assert.equal(h.root.clipboardTombstones["image:" + imagePath], true)
  assert.equal(h.execs.length, 1)
  const argv = plain(h.execs[0])
  assert.equal(argv[0], "bash")
  assert.equal(argv[3], "omarchy-clipboard-prune")
  assert.equal(argv[4], h.root.clipboardImageDir)
  assert.deepEqual(argv.slice(-2), [imagePath, "7"])
})

test("clipboard image delete does not match a replaced image at the same path", () => {
  const h = makeHarness()
  const imagePath = h.root.clipboardImageDir + "/shot.png"
  setHistory(h, [
    { type: "image", path: imagePath, mime: "image/png", inode: "7", gen: 3 },
    { type: "text", text: "keep" }
  ])

  assert.equal(Core.deleteClipboardRow(h.root, h.env, 0), "confirm")
  setHistory(h, [
    { type: "image", path: imagePath, mime: "image/png", inode: "8", gen: 4 },
    { type: "text", text: "keep" }
  ])

  assert.equal(Core.confirmPendingAction(h.root, h.env), "none")
  assert.deepEqual(
    plain(h.root.clipboardHistory).map(entry => entry.inode || entry.text),
    ["8", "keep"]
  )
  assert.deepEqual(plain(h.root.clipboardTombstones), {})
  assert.equal(h.root.clipboardHistoryFileRef.text, "")
  assert.equal(h.execs.length, 0)
})

test("clipboard paste and copy send text over stdin with fixed arguments", () => {
  const h = makeHarness()
  const longText = "first line\n" + "a".repeat(9000) + "\n--last"
  setHistory(h, [
    { type: "text", text: longText },
    { type: "text", text: "second entry" }
  ])

  assert.equal(Core.pasteClipboardRow(h.root, h.env, 0), "ok")
  assert.equal(h.root.settingsMenuOpen, false)
  const pasteProc = h.root.clipboardTextProcRef
  assert.equal(pasteProc.running, true)
  assert.equal(pasteProc.stdinEnabled, true)
  assert.equal(pasteProc.payload, longText)
  assert.equal(pasteProc.action, "paste")
  const pasteArgv = plain(pasteProc.command)
  assert.equal(pasteArgv[0], "sh")
  assert.equal(pasteArgv[1], "-c")
  assert.match(pasteArgv[2], /wl-copy/)
  assert.match(pasteArgv[2], /wtype -M shift -k Insert -m shift/)
  assert.equal(pasteArgv[3], "omarchy-clipboard-paste-text")
  assert.equal(pasteArgv[4], "paste")
  assert.equal(pasteArgv.includes(longText), false)
  assert.equal(pasteArgv[2].includes(longText), false)
  assert.equal(h.execs.length, 0)

  closeMenuAndResetProc(h)
  assert.equal(Core.copyClipboardRow(h.root, h.env, 1), "ok")
  assert.equal(h.root.settingsMenuOpen, false)
  const copyProc = h.root.clipboardTextProcRef
  assert.equal(copyProc.running, true)
  assert.equal(copyProc.stdinEnabled, true)
  assert.equal(copyProc.payload, "second entry")
  assert.equal(copyProc.action, "copy")
  const copyArgv = plain(copyProc.command)
  assert.equal(copyArgv[0], "sh")
  assert.equal(copyArgv[4], "copy")
  assert.equal(copyArgv.includes("second entry"), false)
  assert.equal(h.execs.length, 0)
})

test("clipboard text script copies stdin exactly and pastes with fixed wtype arguments", () => {
  const h = makeHarness()
  const text = "--copy-only\nsecond line with 'quotes' \"and\" ünicode"
  setHistory(h, [{ type: "text", text }])
  const temp = mkdtempSync(join(tmpdir(), "omarchy-island-clipboard-text-"))
  try {
    const capture = join(temp, "clipboard.txt")
    const log = join(temp, "wtype.log")
    for (const [name, body] of [
      ["wl-copy", '#!/bin/sh\ncat > "$CAPTURE"\n'],
      ["wtype", '#!/bin/sh\nprintf "%s\\n" "$@" > "$PASTE_LOG"\n'],
      ["sleep", '#!/bin/sh\nexit 0\n']
    ]) {
      const script = join(temp, name)
      writeFileSync(script, body)
      chmodSync(script, 0o755)
    }
    const env = {
      ...process.env,
      PATH: temp + ":" + process.env.PATH,
      CAPTURE: capture,
      PASTE_LOG: log
    }

    assert.equal(Core.pasteClipboardRow(h.root, h.env, 0), "ok")
    const proc = h.root.clipboardTextProcRef
    assert.equal(proc.payload, text)
    assert.equal(plain(proc.command).includes(text), false)
    const result = spawnSync(plain(proc.command)[0], plain(proc.command).slice(1), {
      input: proc.payload,
      encoding: "utf8",
      env
    })
    assert.equal(result.status, 0, result.stderr)
    assert.equal(readFileSync(capture, "utf8"), text)
    assert.equal(readFileSync(log, "utf8"), "-M\nshift\n-k\nInsert\n-m\nshift\n")
  } finally {
    rmSync(temp, { recursive: true, force: true })
  }
})

test("clipboard text actions report busy while a previous write is running", () => {
  const h = makeHarness()
  setHistory(h, [{ type: "text", text: "pending" }])
  h.root.clipboardTextProcRef.running = true
  h.root.clipboardTextProcRef.payload = "old"

  assert.equal(Core.pasteClipboardRow(h.root, h.env, 0), "busy")
  assert.equal(h.root.clipboardTextProcRef.payload, "old")
  assert.equal(h.root.settingsMenuOpen, true)
  assert.equal(h.execs.length, 0)
})

test("terminal copy sends selected text over stdin with fixed arguments", () => {
  const h = makeHarness()
  const text = "selected terminal text\nwith --flag-like line"
  Core.handleTerminalMessage(h.root, h.env, JSON.stringify({
    type: "copy",
    explicit: true,
    text
  }))
  const proc = h.root.clipboardTextProcRef
  assert.equal(proc.running, true)
  assert.equal(proc.stdinEnabled, true)
  assert.equal(proc.payload, text)
  assert.equal(proc.action, "copy")
  const argv = plain(proc.command)
  assert.equal(argv[0], "sh")
  assert.equal(argv[4], "copy")
  assert.equal(argv.includes(text), false)
  assert.equal(argv[2].includes(text), false)
  assert.equal(h.execs.length, 0)
})

test("terminal automatic copy still requires opt-in and visibility", () => {
  const h = makeHarness()
  const message = JSON.stringify({
    type: "copy",
    automatic: true,
    text: "automatic selection"
  })

  Core.handleTerminalMessage(h.root, h.env, message)
  assert.equal(h.root.clipboardTextProcRef.running, false)
  assert.equal(h.root.clipboardTextProcRef.payload, "")

  h.root.terminalClipboardWritesEnabled = true
  Core.handleTerminalMessage(h.root, h.env, message)
  assert.equal(h.root.clipboardTextProcRef.running, false)

  h.root.terminalOpen = true
  Core.handleTerminalMessage(h.root, h.env, message)
  assert.equal(h.root.clipboardTextProcRef.running, true)
  assert.equal(h.root.clipboardTextProcRef.payload, "automatic selection")
  assert.equal(h.root.clipboardTextProcRef.action, "copy")
  assert.equal(h.execs.length, 0)
})

test("clipboard image paste and copy pass the entry path", () => {
  const h = makeHarness()
  const imagePath = "/custom/state/omarchy/clipboard-images/photo.jpg"
  setHistory(h, [
    { type: "image", path: imagePath, mime: "image/jpeg", inode: "4", gen: 1 },
    { type: "text", text: "other" }
  ])

  assert.equal(Core.pasteClipboardRow(h.root, h.env, 0), "ok")
  assert.deepEqual(plain(h.execs[0]), [
    "/opt/omarchy/bin/omarchy-clipboard-paste-file",
    "image/jpeg",
    imagePath
  ])

  closeMenuAndResetProc(h)
  assert.equal(Core.copyClipboardRow(h.root, h.env, 0), "ok")
  assert.deepEqual(plain(h.execs[1]), [
    "/opt/omarchy/bin/omarchy-clipboard-paste-file",
    "--copy-only",
    "image/jpeg",
    imagePath
  ])
})

test("clipboard open handles URLs, bare domains, images and file URI text", () => {
  const h = makeHarness()
  const imagePath = "/custom/state/omarchy/clipboard-images/shot.png"
  setHistory(h, [
    { type: "text", text: "read https://example.com/a?b=1 today" },
    { type: "text", text: "example.com/docs" },
    { type: "image", path: imagePath, mime: "image/png", inode: "5", gen: 2 },
    { type: "text", text: "file:///home/me/My%20Notes.txt" }
  ])

  assert.equal(Core.openClipboardRow(h.root, h.env, 0), "ok")
  assert.equal(h.root.settingsMenuOpen, false)
  assert.deepEqual(plain(h.execs[0]), ["omarchy-launch-browser", "https://example.com/a?b=1"])
  assert.equal(h.root.clipboardOpenProcRef.running, false)

  closeMenuAndResetProc(h)
  assert.equal(Core.openClipboardRow(h.root, h.env, 1), "ok")
  assert.deepEqual(plain(h.execs[1]), ["omarchy-launch-browser", "https://example.com/docs"])

  closeMenuAndResetProc(h)
  assert.equal(Core.openClipboardRow(h.root, h.env, 2), "ok")
  assert.deepEqual(plain(h.execs[2]), ["omasnap", "--notify", imagePath])
  assert.equal(h.root.clipboardOpenProcRef.running, false)

  closeMenuAndResetProc(h)
  assert.equal(Core.openClipboardRow(h.root, h.env, 3), "ok")
  assert.equal(h.root.clipboardOpenProcRef.running, true)
  assert.equal(h.root.clipboardOpenProcRef.stdinEnabled, true)
  assert.equal(h.root.clipboardOpenProcRef.payload, "file:///home/me/My%20Notes.txt")
  assert.equal(h.execs.length, 3)
  assert.equal(plain(h.root.clipboardOpenProcRef.command)[0], "bash")
  assert.equal(plain(h.root.clipboardOpenProcRef.command)[4], h.root.stateDir + "/omarchy/clipboard-open")
  assert.equal(plain(h.root.clipboardOpenProcRef.command).join(" ").includes("--history-index"), false)

  assert.equal(Core.clipboardOpenUrl("file:///home/me/My%20Notes.txt"), "")
  assert.equal(Core.clipboardOpenUrl("plain words"), "")
  assert.equal(Core.clipboardOpenUrl("  sub.example.co.uk/path  "), "https://sub.example.co.uk/path")
})

test("clipboard open writes plain text under the custom state dir and launches the editor", () => {
  const temp = mkdtempSync(join(tmpdir(), "omarchy-island-clipboard-"))
  try {
    const stateDir = join(temp, "custom state")
    const h = makeHarness({ stateDir })
    const text = "line one\nline two\nwith ünicode and 'quotes' \"here\"\n"
    setHistory(h, [{ type: "text", text }])

    assert.equal(Core.openClipboardRow(h.root, h.env, 0), "ok")
    const proc = h.root.clipboardOpenProcRef
    assert.equal(proc.running, true)
    assert.equal(proc.stdinEnabled, true)
    assert.equal(proc.payload, text)
    const argv = plain(proc.command)
    assert.equal(argv[0], "bash")
    assert.equal(argv[1], "-c")
    assert.equal(argv[3], "sh")
    assert.equal(argv[4], join(stateDir, "omarchy", "clipboard-open"))

    const result = spawnSync(argv[0], argv.slice(1), { input: proc.payload, encoding: "utf8" })
    assert.equal(result.status, 0, result.stderr)
    const file = result.stdout
    assert.ok(file.startsWith(join(stateDir, "omarchy", "clipboard-open", "clipboard.")))
    assert.ok(file.endsWith(".txt"))
    assert.equal(readFileSync(file, "utf8"), text)
    assert.equal(statSync(file).mode & 0o777, 0o600)

    assert.equal(Core.openClipboardFile(h.root, h.env, file + "\n"), "ok")
    assert.deepEqual(plain(h.execs[0]), ["omarchy-launch-editor", file])
    assert.equal(Core.openClipboardFile(h.root, h.env, "   "), "none")
  } finally {
    rmSync(temp, { recursive: true, force: true })
  }
})

test("clipboard open reports busy while a plain-text temp file is still being written", () => {
  const h = makeHarness()
  setHistory(h, [{ type: "text", text: "plain text" }])
  h.root.clipboardOpenProcRef.running = true
  h.root.clipboardOpenProcRef.stdinEnabled = true
  h.root.clipboardOpenProcRef.payload = "old"

  assert.equal(Core.openClipboardRow(h.root, h.env, 0), "busy")
  assert.equal(h.root.clipboardOpenProcRef.payload, "old")
  assert.equal(h.execs.length, 0)
})
