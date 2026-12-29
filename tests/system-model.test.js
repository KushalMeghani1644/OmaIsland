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

test("parses storage snapshots, normalizes rows and sorts root first", () => {
  const raw = {
    ts: 123,
    swap: { total: 1000, free: 250 },
    mounts: [
      {
        device: "/dev/sda2", type: "ext4", total: 1000, used: 600, available: 400, percent: 60,
        readOnly: false, removable: false, mount: "/home",
        inodes: { total: 100, used: 90, available: 10, percent: 90 }
      },
      {
        device: "/dev/sda1", type: "vfat", total: 500, used: 100, available: 400, percent: 20,
        readOnly: "true", removable: 1, mount: "/boot", inodes: null
      },
      {
        device: "/dev/mapper/root", type: "btrfs", total: 2000, used: 1000, available: 1000, percent: 50,
        readOnly: false, removable: false, mount: "/", inodes: { total: 0, used: 0, available: 0, percent: 0 }
      },
      {
        device: "/dev/mapper/root", type: "btrfs", total: 2000, used: 1000, available: 1000, percent: 50,
        readOnly: false, removable: false, mount: "/var/log", inodes: null
      },
      { device: "/dev/sdb1", type: "ext4", total: 200, used: 50, available: 150, mount: "/mnt/fallback" },
      { mount: "" },
      null
    ]
  }
  const snapshot = System.parseStorage(JSON.stringify(raw))
  assert.ok(snapshot)
  assert.equal(snapshot.ts, 123)
  assert.deepEqual(snapshot.mounts.map(row => row.mount), ["/", "/boot", "/home", "/mnt/fallback", "/var/log"])
  assert.equal(snapshot.mounts[1].readOnly, true)
  assert.equal(snapshot.mounts[1].removable, true)
  assert.equal(snapshot.mounts[0].inodes, null)
  assert.equal(snapshot.mounts[2].inodes.percent, 90)
  assert.deepEqual(snapshot.mounts[3], {
    device: "/dev/sdb1",
    mount: "/mnt/fallback",
    type: "ext4",
    total: 200,
    used: 50,
    available: 150,
    percent: 25,
    inodes: null,
    readOnly: false,
    removable: false
  })
  assert.deepEqual(snapshot.swap, { total: 1000, used: 750, free: 250, percent: 75 })
  assert.equal(System.parseStorage("{nope"), null)
  assert.equal(System.parseStorage(null), null)
  assert.equal(System.parseStorage({ mounts: "nope" }), null)
})

test("summarizes unique filesystems, swap and warning counts", () => {
  const snapshot = System.parseStorage({
    ts: 10,
    swap: { total: 1000, used: 250, free: 750, percent: 25 },
    mounts: [
      { device: "/dev/mapper/root", type: "btrfs", total: 2000, used: 1000, available: 1000, percent: 50, mount: "/", inodes: null },
      { device: "/dev/mapper/root", type: "btrfs", total: 2000, used: 1000, available: 1000, percent: 50, mount: "/var/log", inodes: null },
      {
        device: "/dev/sda1", type: "vfat", total: 500, used: 100, available: 400, percent: 20, mount: "/boot",
        inodes: null
      },
      {
        device: "/dev/sda2", type: "ext4", total: 1000, used: 800, available: 200, percent: 80, mount: "/home",
        inodes: { total: 100, used: 95, available: 5, percent: 95 }
      },
      {
        device: "/dev/sdc1", type: "xfs", total: 300, used: 30, available: 270, percent: 10, mount: "/mnt/data",
        inodes: null
      }
    ]
  })
  const summary = System.storageSummary(snapshot.mounts, snapshot.swap)
  assert.equal(summary.mountCount, 5)
  assert.equal(summary.filesystemCount, 4)
  assert.equal(summary.total, 3800)
  assert.equal(summary.used, 1930)
  assert.equal(summary.available, 1870)
  assert.equal(summary.percent, 51)
  assert.equal(summary.warningCount, 1)
  assert.equal(summary.swap.percent, 25)

  assert.equal(System.storageLevel(0), "ok")
  assert.equal(System.storageLevel(74), "ok")
  assert.equal(System.storageLevel(75), "warning")
  assert.equal(System.storageLevel(89), "warning")
  assert.equal(System.storageLevel(90), "critical")
  assert.equal(System.storageLevel(undefined), "ok")

  assert.equal(System.storageSummary([], null).filesystemCount, 0)
  assert.equal(System.storageSummary(null, null).percent, 0)
})

test("formats storage sizes and inode counts", () => {
  assert.equal(System.formatStorageSize(0), "0 B")
  assert.equal(System.formatStorageSize(1023), "1023 B")
  assert.equal(System.formatStorageSize(1024), "1 KB")
  assert.equal(System.formatStorageSize(1048576), "1 MB")
  assert.equal(System.formatStorageSize(10 * 1048576), "10 MB")
  assert.equal(System.formatStorageSize(1073741824), "1.0 GB")
  assert.equal(System.formatStorageSize(1.5 * 1073741824), "1.5 GB")
  assert.equal(System.formatStorageSize(2 * 1099511627776), "2.0 TB")
  assert.equal(System.formatCount(-5), "0")
  assert.equal(System.formatCount(999), "999")
  assert.equal(System.formatCount(1000), "1.0K")
  assert.equal(System.formatCount(1500), "1.5K")
  assert.equal(System.formatCount(2.5e9), "2.5B")
})
