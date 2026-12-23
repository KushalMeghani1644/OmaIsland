const test = require("node:test")
const assert = require("node:assert/strict")
const System = require("../SystemModel.js")

test("reads aggregate CPU counters and computes usage", () => {
  assert.deepEqual(System.cpu("cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 1 2 3 4 5 6 7 8 9 9\n"), [1000, 850])
  assert.equal(System.cpu("intr 1\n"), null)
  assert.ok(Math.abs(System.cpuUsage([1000, 850], [2000, 1700]) - 0.15) < 1e-9)
  assert.equal(System.cpuUsage(null, [2000, 1700]), 0)
})

test("reports used memory from MemTotal and MemAvailable", () => {
  assert.equal(System.memory("MemTotal:        1000 kB\nMemAvailable:     250 kB\nSwapTotal: 1 kB\n"), 75)
  assert.equal(System.memory("MemTotal: 1000 kB\nMemAvailable: 1000 kB\n"), 0)
  assert.equal(System.memory(""), 0)
})

test("sums every non-loopback interface for network totals", () => {
  const table = "Inter-|   Receive                                                |  Transmit\n"
    + " face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed\n"
    + "    lo: 999 0 0 0 0 0 0 0 999 0 0 0 0 0 0 0\n"
    + " wlan0: 100 0 0 0 0 0 0 0 40 0 0 0 0 0 0 0\n"
    + " eth0: 200 0 0 0 0 0 0 0 60 0 0 0 0 0 0 0\n"
  assert.deepEqual(System.network(table), [300, 100])
})

test("formats transfer rates the way the card shows them", () => {
  assert.equal(System.rate(512), "512 B/s")
  assert.equal(System.rate(2048), "2 KB/s")
  assert.equal(System.rate(5 * 1048576), "5.0 MB/s")
})

test("parses a full snapshot and selects the CPU temperature", () => {
  const raw = JSON.stringify({
    ts: 2500,
    cpu: [2000, 1700],
    mem: { total: 1000, available: 250, used: 750, percent: 75 },
    load: [1.2, 0.8, 0.4],
    uptime: 120,
    cores: 2,
    clk: 100,
    net: [30, 12],
    sensors: [
      { name: "acpitz", label: "temp", value: 20 },
      { name: "amdgpu", label: "edge", value: 62 },
      { name: "k10temp", label: "Tctl", value: 56.54 },
      { name: "nvme", label: "Composite", value: 41 }
    ],
    parentPid: 7,
    processes: [
      { pid: 1, ppid: 0, state: "S", comm: "systemd", rss: 10, ticks: 5, threads: 1, start: 0, cmd: "/sbin/init\t--x" },
      { pid: 7, ppid: 1, state: "S", comm: "quickshell", rss: 20, ticks: 10, threads: 2, start: 5, cmd: "quickshell" }
    ],
    clients: [{ pid: 7, class: "org.omarchy.shell", title: "Island", address: "0x1", workspace: "1" }]
  })
  const snapshot = System.parseSnapshot(raw)
  assert.ok(snapshot)
  assert.equal(snapshot.mem.percent, 75)
  assert.deepEqual(snapshot.load, [1.2, 0.8, 0.4])
  assert.equal(snapshot.temp.value, 56.5)
  assert.equal(snapshot.temp.label, "Tctl")
  assert.equal(snapshot.processes[0].cmd, "/sbin/init --x")
  assert.equal(snapshot.parentPid, 7)
  assert.equal(System.parseSnapshot("{nope"), null)
  assert.equal(System.parseSnapshot(JSON.stringify({ mem: {} })), null)
})

test("chooses a sensible temperature sensor and ignores impossible values", () => {
  assert.equal(System.selectTemp([]).value, null)
  assert.equal(
    System.selectTemp([
      { name: "acpitz", label: "temp", value: 10 },
      { name: "coretemp", label: "Package id 0", value: 71.2 },
      { name: "nvme", label: "Composite", value: 39 }
    ]).value,
    71.2
  )
  assert.equal(
    System.selectTemp([
      { name: "k10temp", label: "Tctl", value: 999 },
      { name: "thermal", label: "acpitz", value: 20 }
    ]).label,
    "acpitz"
  )
})

test("computes process CPU deltas, memory share, apps and protected rows", () => {
  const previous = System.parseSnapshot({
    ts: 1000,
    cpu: [100, 80],
    uptime: 100,
    clk: 100,
    cores: 2,
    mem: { total: 1000, available: 500, used: 500, percent: 50 },
    processes: [
      { pid: 1, ppid: 0, state: "S", comm: "systemd", rss: 100, ticks: 100, start: 0, cmd: "/sbin/init" },
      { pid: 7, ppid: 1, state: "S", comm: "quickshell", rss: 100, ticks: 100, start: 0, cmd: "quickshell" },
      { pid: 10, ppid: 1, state: "S", comm: "browser", rss: 150, ticks: 200, start: 0, cmd: "browser" },
      { pid: 11, ppid: 10, state: "S", comm: "renderer", rss: 200, ticks: 100, start: 0, cmd: "browser --renderer" }
    ],
    clients: [{ pid: 10, class: "browser", title: "Docs" }]
  })
  const current = System.parseSnapshot({
    ts: 2500,
    cpu: [250, 190],
    uptime: 101.5,
    clk: 100,
    cores: 2,
    mem: { total: 1000, available: 400, used: 600, percent: 60 },
    parentPid: 7,
    processes: [
      { pid: 1, ppid: 0, state: "S", comm: "systemd", rss: 100, ticks: 102, start: 0, cmd: "/sbin/init" },
      { pid: 7, ppid: 1, state: "S", comm: "quickshell", rss: 100, ticks: 103, start: 0, cmd: "quickshell" },
      { pid: 10, ppid: 1, state: "S", comm: "browser", rss: 150, ticks: 350, start: 0, cmd: "browser" },
      { pid: 11, ppid: 10, state: "S", comm: "renderer", rss: 250, ticks: 400, start: 0, cmd: "browser --renderer" }
    ],
    clients: [{ pid: 10, class: "browser", title: "Docs" }]
  })
  const rows = System.buildRows(current, previous)
  const browser = rows.find(row => row.pid === 10)
  const renderer = rows.find(row => row.pid === 11)
  assert.equal(Math.round(browser.cpu), 100)
  assert.equal(Math.round(renderer.cpu), 200)
  assert.equal(browser.memPercent, 15)
  assert.equal(browser.isApp, true)
  assert.equal(browser.appClass, "browser")
  assert.equal(renderer.isApp, true)
  assert.equal(renderer.appClass, "browser")
  assert.equal(renderer.appPid, 10)
  assert.equal(rows.find(row => row.pid === 1).protected, true)
  assert.equal(rows.find(row => row.pid === 7).protected, true)
  assert.equal(System.countApps(rows), 1)
  assert.equal(System.ensureSelection(rows, 999), rows[0].pid)
  assert.equal(System.ensureSelection([]), -1)
})

test("filters, sorts and cycles process views without mutating rows", () => {
  const rows = [
    { pid: 1, comm: "alpha", cmd: "alpha --one", cpu: 2, rss: 300, isApp: false, appClass: "", appTitle: "" },
    { pid: 2, comm: "beta", cmd: "beta --two", cpu: 30, rss: 100, isApp: true, appClass: "Beta", appTitle: "Window" },
    { pid: 3, comm: "gamma", cmd: "gamma --three", cpu: 1, rss: 500, isApp: false, appClass: "", appTitle: "" }
  ]
  assert.deepEqual(System.filterProcesses(rows, "", false, "cpu").map(r => r.pid), [2, 1, 3])
  assert.deepEqual(System.filterProcesses(rows, "", false, "mem").map(r => r.pid), [3, 1, 2])
  assert.deepEqual(System.filterProcesses(rows, "", false, "name").map(r => r.pid), [1, 2, 3])
  assert.deepEqual(System.filterProcesses(rows, "", true, "cpu").map(r => r.pid), [2])
  assert.deepEqual(System.filterProcesses(rows, "window beta", false, "cpu").map(r => r.pid), [2])
  assert.deepEqual(System.filterProcesses(rows, "2", true, "cpu").map(r => r.pid), [2])
  assert.deepEqual(rows.map(r => r.pid), [1, 2, 3])
  assert.equal(System.cycleSort("cpu", 1), "mem")
  assert.equal(System.cycleSort("name", 1), "cpu")
  assert.equal(System.cycleSort("cpu", -1), "name")
  assert.equal(System.selectionIndex(rows, 3), 2)
})

test("guards kills and formats system values", () => {
  assert.equal(System.safeKillProcess(0, 100), false)
  assert.equal(System.safeKillProcess(1, 100), false)
  assert.equal(System.safeKillProcess(123.5, 100), false)
  assert.equal(System.safeKillProcess(7, 100, 7), false)
  assert.equal(System.safeKillProcess(1234, 0, 7), true)
  assert.equal(System.safeKillProcess(1234, 99, 7), true)
  assert.equal(System.safeKillProcess(1234, undefined, 7), false)
  assert.equal(System.safeKillProcess(1234, null, 7), false)
  assert.equal(System.safeKillProcess(1234, -1, 7), false)
  assert.equal(System.safeKillProcess(1234, 99.5, 7), false)
  assert.equal(System.processLabel({ pid: 12, comm: "sleep", cmd: "sleep 10" }), "sleep")
  assert.equal(System.processLabel({ pid: 12, comm: "", cmd: "  " }), "PID 12")
  assert.equal(System.formatMemory(1572864), "1.5 GB")
  assert.equal(System.formatMemory(2048), "2 MB")
  assert.equal(System.formatMemoryShort(2048), "2M")
  assert.equal(System.formatUptime(59), "<1m")
  assert.equal(System.formatUptime(3725), "1h 2m")
  assert.equal(System.formatUptime(90061), "1d 1h")
  assert.equal(System.formatCpu(0), "0%")
  assert.equal(System.formatCpu(0.24), "0.2%")
  assert.equal(System.formatCpu(12.6), "13%")
})
