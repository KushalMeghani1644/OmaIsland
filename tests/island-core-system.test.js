const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const { spawn, spawnSync } = require("node:child_process")
const vm = require("node:vm")
const System = require("../SystemModel.js")

const source = readFileSync(join(__dirname, "..", "IslandCore.js"), "utf8").replace(/^\.pragma library\r?\n/, "")
const Core = vm.runInNewContext(`${source}
;({
  applySystemSnapshot,
  resetSystemMenu,
  openSystemMenu,
  selectSystem,
  setSystemQuery,
  cycleSystemSort,
  toggleSystemAppsOnly,
  requestSystemKill,
  confirmPendingAction,
  performSystemKill
})`, { console })

function snapshot(overrides = {}) {
  return JSON.stringify({
    ts: 2000,
    cpu: [200, 150],
    mem: { total: 1000, available: 500, used: 500, percent: 50 },
    load: [0.5, 0.4, 0.3],
    uptime: 100,
    cores: 2,
    clk: 100,
    sensors: [],
    net: [10, 20],
    parentPid: 7,
    processes: [
      { pid: 1, ppid: 0, state: "S", comm: "init", rss: 10, ticks: 0, threads: 1, start: 1, cmd: "/sbin/init" },
      { pid: 7, ppid: 1, state: "S", comm: "quickshell", rss: 100, ticks: 0, threads: 1, start: 2, cmd: "quickshell" },
      { pid: 10, ppid: 1, state: "S", comm: "alpha", rss: 300, ticks: 0, threads: 1, start: 12345, cmd: "alpha --work" },
      { pid: 11, ppid: 1, state: "S", comm: "beta", rss: 200, ticks: 0, threads: 1, start: 67890, cmd: "beta --work" }
    ],
    clients: [
      { pid: 10, class: "Alpha", title: "Alpha" },
      { pid: 11, class: "Beta", title: "Beta" }
    ],
    ...overrides
  })
}

function makeHarness() {
  const reveals = []
  const execs = []
  let focusCalls = 0
  let beginningCalls = 0
  let later = []
  const root = {
    histLen: 24,
    cpuHist: [],
    netHist: [],
    lastCpu: null,
    lastNet: null,
    lastNetAt: 0,
    pushHist(arr, value) {
      const next = arr.concat([value])
      return next.length > this.histLen ? next.slice(next.length - this.histLen) : next
    },
    stringsObj: {
      t(key, fallback) {
        let text = fallback === undefined ? key : fallback
        return {
          arg(value) {
            text += " " + value
            return this
          },
          toString() {
            return text
          }
        }
      }
    },
    settingsMenuOpen: true,
    settingsFocus: "system",
    settingsContextOpen: false,
    wifiPromptOpen: false,
    systemQuery: "",
    systemSelectedPid: -1,
    systemSort: "cpu",
    systemAppsOnly: false,
    systemPaused: false,
    systemLoading: false,
    systemError: "",
    systemProcesses: [],
    systemSnapshot: null,
    systemPrevSnapshot: null,
    systemParentPid: 0,
    systemUpdatedAt: 0,
    systemInput: {
      text: "",
      forceActiveFocus() {
        focusCalls++
      }
    },
    systemProcRef: { running: false },
    systemRefreshDebounceRef: {
      restarts: 0,
      restart() {
        this.restarts++
      }
    },
    systemList: {
      get count() {
        return root.systemVisibleProcesses.length
      },
      positionViewAtIndex(index, mode) {
        const row = root.systemVisibleProcesses[index]
        reveals.push({ index, mode, pid: row ? row.pid : null })
      },
      positionViewAtBeginning() {
        beginningCalls++
      }
    },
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
    confirmFocus: null
  }
  Object.defineProperty(root, "systemVisibleProcesses", {
    get() {
      return System.filterProcesses(root.systemProcesses, root.systemQuery, root.systemAppsOnly, root.systemSort)
    }
  })
  Object.defineProperty(root, "systemSelectedIndex", {
    get() {
      return System.selectionIndex(root.systemVisibleProcesses, root.systemSelectedPid)
    }
  })
  Object.defineProperty(root, "systemActiveRow", {
    get() {
      return root.systemVisibleProcesses.find(row => row.pid === root.systemSelectedPid) || null
    }
  })
  const env = {
    SystemModel: System,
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
  return {
    root,
    env,
    reveals,
    execs,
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
    }
  }
}

function plain(value) {
  return JSON.parse(JSON.stringify(value))
}

function apply(harness, raw) {
  const result = Core.applySystemSnapshot(harness.root, harness.env, raw)
  harness.flush()
  return result
}

test("routine refreshes keep the list viewport; selection actions reveal the row", () => {
  const h = makeHarness()
  assert.equal(apply(h, snapshot()), 4)
  assert.equal(h.root.systemSelectedPid, 10)
  assert.deepEqual(h.reveals.map(item => item.pid), [10])
  h.reveals.length = 0

  apply(h, snapshot({
    ts: 3500,
    processes: [
      { pid: 1, ppid: 0, state: "S", comm: "init", rss: 10, ticks: 0, threads: 1, start: 1, cmd: "/sbin/init" },
      { pid: 7, ppid: 1, state: "S", comm: "quickshell", rss: 100, ticks: 0, threads: 1, start: 2, cmd: "quickshell" },
      { pid: 10, ppid: 1, state: "S", comm: "alpha", rss: 100, ticks: 0, threads: 1, start: 12345, cmd: "alpha --work" },
      { pid: 11, ppid: 1, state: "S", comm: "beta", rss: 300, ticks: 0, threads: 1, start: 67890, cmd: "beta --work" }
    ]
  }))
  assert.equal(h.root.systemSelectedPid, 10)
  assert.equal(h.root.systemSelectedIndex, 2)
  assert.equal(h.reveals.length, 0, "refresh must not yank the scrolled viewport back to the selection")

  Core.cycleSystemSort(h.root, h.env, 1)
  h.flush()
  assert.equal(h.root.systemSort, "mem")
  assert.deepEqual(h.reveals.map(item => item.pid), [10])
  h.reveals.length = 0

  Core.setSystemQuery(h.root, h.env, "alpha")
  h.flush()
  assert.equal(h.root.systemSelectedPid, 10)
  assert.deepEqual(h.reveals.map(item => item.pid), [10])
  h.reveals.length = 0

  Core.setSystemQuery(h.root, h.env, "beta")
  h.flush()
  assert.equal(h.root.systemSelectedPid, 11)
  assert.deepEqual(h.reveals.map(item => item.pid), [11])
  Core.setSystemQuery(h.root, h.env, "")
  h.flush()
  h.reveals.length = 0

  Core.toggleSystemAppsOnly(h.root, h.env)
  h.flush()
  assert.equal(h.root.systemSelectedPid, 11)
  assert.deepEqual(h.reveals.map(item => item.pid), [11])
  h.reveals.length = 0

  apply(h, snapshot({
    ts: 5000,
    processes: [
      { pid: 1, ppid: 0, state: "S", comm: "init", rss: 10, ticks: 0, threads: 1, start: 1, cmd: "/sbin/init" },
      { pid: 7, ppid: 1, state: "S", comm: "quickshell", rss: 100, ticks: 0, threads: 1, start: 2, cmd: "quickshell" },
      { pid: 10, ppid: 1, state: "S", comm: "alpha", rss: 300, ticks: 0, threads: 1, start: 12345, cmd: "alpha --work" }
    ]
  }))
  assert.notEqual(h.root.systemSelectedPid, 11)
  assert.deepEqual(h.reveals.map(item => item.pid), [h.root.systemSelectedPid])
})

test("closing the system menu clears stale rows and pending process confirmation", () => {
  const h = makeHarness()
  apply(h, snapshot())
  Core.selectSystem(h.root, h.env, 10)
  assert.equal(Core.requestSystemKill(h.root, h.env, "TERM"), "confirm")
  h.root.systemSort = "mem"
  h.root.systemAppsOnly = true
  h.root.systemPaused = true
  h.root.systemError = "old error"
  h.root.systemLoading = true
  h.root.systemInput.text = "alpha"
  Core.resetSystemMenu(h.root, h.env)
  assert.equal(h.root.confirmOpen, false)
  assert.deepEqual(plain(h.root.confirmPayload), {})
  assert.equal(h.root.systemQuery, "")
  assert.equal(h.root.systemSelectedPid, -1)
  assert.equal(h.root.systemPaused, false)
  assert.deepEqual(plain(h.root.systemProcesses), [])
  assert.equal(h.root.systemSnapshot, null)
  assert.equal(h.root.systemPrevSnapshot, null)
  assert.equal(h.root.systemParentPid, 0)
  assert.equal(h.root.systemUpdatedAt, 0)
  assert.equal(h.root.systemLoading, false)
  assert.equal(h.root.systemError, "")
  assert.equal(h.root.systemInput.text, "")
  assert.equal(h.root.systemSort, "mem")
  assert.equal(h.root.systemAppsOnly, true)
})

test("opening the system menu starts clean and requests a fresh snapshot", () => {
  const h = makeHarness()
  apply(h, snapshot())
  Core.selectSystem(h.root, h.env, 10)
  Core.requestSystemKill(h.root, h.env, "TERM")
  h.root.systemPaused = true
  h.root.systemInput.text = "alpha"
  Core.openSystemMenu(h.root, h.env)
  h.flush()
  assert.equal(h.root.confirmOpen, false)
  assert.deepEqual(plain(h.root.confirmPayload), {})
  assert.equal(h.root.systemQuery, "")
  assert.equal(h.root.systemSelectedPid, -1)
  assert.equal(h.root.systemPaused, false)
  assert.deepEqual(plain(h.root.systemProcesses), [])
  assert.equal(h.root.systemSnapshot, null)
  assert.equal(h.root.systemPrevSnapshot, null)
  assert.equal(h.root.systemError, "")
  assert.equal(h.root.systemLoading, true)
  assert.equal(h.root.systemProcRef.running, true)
  assert.equal(h.root.systemInput.text, "")
  assert.equal(h.focusCalls, 1)
  assert.equal(h.beginningCalls, 1)
})

test("process kills carry starttime identity and match it before signalling", async () => {
  const h = makeHarness()
  apply(h, snapshot())
  assert.equal(Core.selectSystem(h.root, h.env, 10), "ok")
  assert.equal(Core.requestSystemKill(h.root, h.env, "TERM"), "confirm")
  assert.equal(h.root.confirmKind, "processTerminate")
  assert.deepEqual(plain(h.root.confirmPayload), {
    type: "process-kill",
    pid: 10,
    start: 12345,
    signal: "TERM",
    name: "alpha"
  })
  assert.equal(Core.confirmPendingAction(h.root, h.env), "ok")
  assert.equal(h.root.confirmOpen, false)
  assert.equal(h.execs.length, 1)
  const argv = h.execs[0]
  assert.equal(argv[0], "sh")
  assert.equal(argv[1], "-c")
  assert.match(argv[2], /\/proc\/\$pid\/stat/)
  assert.match(argv[2], /shift 19/)
  assert.match(argv[2], /\[ "\$\{1:-\}" = "\$start" \]/)
  assert.match(argv[2], /kill -s "\$sig" "\$pid"/)
  assert.deepEqual(plain(argv.slice(3)), ["sh", "10", "12345", "TERM"])
  assert.equal(h.root.systemRefreshDebounceRef.restarts, 1)

  assert.equal(Core.selectSystem(h.root, h.env, 7), "ok")
  assert.equal(Core.requestSystemKill(h.root, h.env, "KILL"), "protected")
  assert.equal(h.root.confirmOpen, false)
  assert.equal(Core.selectSystem(h.root, h.env, 1), "ok")
  assert.equal(Core.requestSystemKill(h.root, h.env, "TERM"), "protected")
  assert.equal(Core.performSystemKill(h.root, h.env, 10, "HUP", 12345), "invalid")
  assert.equal(Core.performSystemKill(h.root, h.env, 7, "TERM", 12345), "protected")
  assert.equal(Core.performSystemKill(h.root, h.env, 10, "TERM"), "protected")
  assert.equal(Core.performSystemKill(h.root, h.env, 10, "TERM", null), "protected")
  assert.equal(Core.performSystemKill(h.root, h.env, 10, "TERM", -1), "protected")
  assert.equal(h.execs.length, 1)

  const child = spawn("sleep", ["30"], { stdio: "ignore" })
  try {
    const stat = readFileSync(`/proc/${child.pid}/stat`, "utf8")
    const fields = stat.slice(stat.lastIndexOf(") ") + 2).trim().split(/\s+/)
    const start = fields[19]
    assert.match(start, /^[0-9]+$/)
    const exited = new Promise(resolve => child.once("exit", (code, signal) => resolve({ code, signal })))

    const wrong = spawnSync("sh", ["-c", argv[2], "sh", String(child.pid), String(Number(start) + 1), "TERM"], { encoding: "utf8" })
    assert.notEqual(wrong.status, 0)
    assert.doesNotThrow(() => process.kill(child.pid, 0), "mismatched starttime must leave the PID alive")

    const right = spawnSync("sh", ["-c", argv[2], "sh", String(child.pid), start, "TERM"], { encoding: "utf8" })
    assert.equal(right.status, 0, right.stderr)
    let timer = null
    const result = await Promise.race([
      exited,
      new Promise(resolve => {
        timer = setTimeout(() => resolve("timeout"), 2000)
      })
    ])
    clearTimeout(timer)
    assert.notEqual(result, "timeout")
  } finally {
    if (child.exitCode === null && child.signalCode === null) child.kill("SIGKILL")
  }
})
