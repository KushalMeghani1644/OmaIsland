const test = require("node:test")
const assert = require("node:assert/strict")
const { spawnSync } = require("node:child_process")
const { readFileSync, statSync } = require("node:fs")
const { join } = require("node:path")
const System = require("../SystemModel.js")

const root = join(__dirname, "..")
const script = join(root, "system.sh")

function probe(...args) {
  const result = spawnSync("bash", [script, ...args], { encoding: "utf8", timeout: 5000 })
  assert.equal(result.status, 0, result.stderr)
  assert.equal(result.stderr, "")
  return JSON.parse(result.stdout)
}

test("system.sh is executable and rejects unknown arguments", () => {
  assert.ok((statSync(script).mode & 0o111) !== 0)
  const result = spawnSync("bash", [script, "--bogus"], { encoding: "utf8", timeout: 5000 })
  assert.equal(result.status, 2)
  assert.match(result.stderr, /usage: system\.sh/)
})

test("system.sh --quick reports live metrics without a process table", () => {
  const snapshot = probe("--quick")
  assert.ok(Number.isFinite(snapshot.ts) && snapshot.ts > 0)
  assert.equal(snapshot.cpu.length, 2)
  assert.ok(Number.isFinite(snapshot.cpu[0]) && Number.isFinite(snapshot.cpu[1]))
  assert.ok(snapshot.mem.total > 0)
  assert.ok(snapshot.mem.available >= 0)
  assert.ok(snapshot.mem.percent >= 0 && snapshot.mem.percent <= 100)
  assert.equal(snapshot.load.length, 3)
  assert.ok(snapshot.load.every(value => Number.isFinite(value)))
  assert.ok(snapshot.uptime > 0)
  assert.ok(snapshot.cores >= 1)
  assert.ok(snapshot.clk >= 1)
  assert.equal(snapshot.net.length, 2)
  assert.ok(snapshot.net.every(value => Number.isFinite(value) && value >= 0))
  assert.ok(Array.isArray(snapshot.sensors))
  assert.ok(snapshot.sensors.every(sensor => Number.isFinite(sensor.value)))
  assert.equal(snapshot.processes.length, 0)
  assert.equal(snapshot.clients.length, 0)
  assert.equal(snapshot.parentPid, process.pid)
  assert.ok(System.parseSnapshot(snapshot))
})

test("system.sh --full returns a snapshot the model can parse", () => {
  const raw = spawnSync("bash", [script, "--full"], { encoding: "utf8", timeout: 5000 })
  assert.equal(raw.status, 0, raw.stderr)
  const snapshot = System.parseSnapshot(raw.stdout)
  assert.ok(snapshot)
  assert.equal(snapshot.parentPid, process.pid)
  assert.ok(snapshot.mem.total > 0)
  assert.ok(snapshot.processes.length > 0)
  assert.ok(snapshot.processes.some(proc => proc.pid === process.pid))
  assert.ok(snapshot.processes.every(proc => proc.pid > 0 && proc.pid !== 0))
  assert.ok(snapshot.processes.every(proc => !/[\t\r\n]/.test(proc.comm) && !/[\t\r\n]/.test(proc.cmd)))
  assert.ok(Array.isArray(snapshot.clients))
  assert.ok(snapshot.clients.every(client => client.pid > 0))
  const rows = System.buildRows(snapshot)
  assert.equal(rows.length, snapshot.processes.length)
  assert.ok(rows.some(row => row.pid === process.pid))
  assert.ok(rows.every(row => row.cpu >= 0 && row.memPercent >= 0 && row.protected === (row.pid <= 1 || row.pid === process.pid)))
})

test("system monitor copy is complete in the English catalog", () => {
  const strings = JSON.parse(readFileSync(join(root, "i18n", "en.json"), "utf8"))
  for (const key of [
    "system.title", "system.search", "system.apps", "system.all",
    "system.sortCpu", "system.sortMemory", "system.sortName",
    "system.cpu", "system.memory", "system.temperature", "system.load",
    "system.processes", "system.noMatches", "system.noProcesses",
    "system.loading", "system.error", "system.paused", "system.pause",
    "system.resume", "system.refresh", "system.terminate", "system.forceKill",
    "system.protected", "system.hint", "system.sortHint", "system.appsHint",
    "system.allHint", "system.updated", "system.pid"
  ]) {
    assert.equal(typeof strings[key], "string", `missing ${key}`)
    assert.ok(strings[key].trim().length > 0, `empty ${key}`)
  }
  for (const key of ["system.count", "system.appCount", "system.matches"]) {
    assert.equal(typeof strings[key].one, "string", `missing ${key}.one`)
    assert.equal(typeof strings[key].other, "string", `missing ${key}.other`)
  }
})

test("system.sh --storage reports mounted filesystems and swap in a parseable snapshot", () => {
  const snapshot = probe("--storage")
  assert.ok(Number.isFinite(snapshot.ts) && snapshot.ts > 0)
  assert.equal(typeof snapshot.swap, "object")
  assert.ok(snapshot.swap !== null)
  for (const key of ["total", "used", "free", "percent"]) {
    assert.ok(Number.isFinite(snapshot.swap[key]), `swap.${key}`)
  }
  assert.ok(snapshot.swap.total >= 0 && snapshot.swap.used >= 0 && snapshot.swap.free >= 0)
  assert.equal(snapshot.swap.used + snapshot.swap.free, snapshot.swap.total)
  assert.ok(snapshot.swap.percent >= 0 && snapshot.swap.percent <= 100)
  assert.ok(Array.isArray(snapshot.mounts))
  assert.ok(snapshot.mounts.some(mount => mount.mount === "/"))
  for (const mount of snapshot.mounts) {
    assert.equal(typeof mount.device, "string")
    assert.equal(typeof mount.mount, "string")
    assert.ok(mount.mount.length > 0)
    assert.equal(typeof mount.type, "string")
    assert.ok(!/^(tmpfs|devtmpfs|proc|sysfs|efivarfs|squashfs)$/.test(mount.type), `pseudo fs leaked: ${mount.type}`)
    for (const key of ["total", "used", "available", "percent"]) {
      assert.ok(Number.isFinite(mount[key]) && mount[key] >= 0, `mount.${key}`)
    }
    assert.ok(mount.percent <= 100)
    assert.equal(typeof mount.readOnly, "boolean")
    assert.equal(typeof mount.removable, "boolean")
    assert.ok(mount.inodes === null || (Number.isFinite(mount.inodes.used) && Number.isFinite(mount.inodes.percent)))
  }
  const parsed = System.parseStorage(snapshot)
  assert.ok(parsed)
  assert.equal(parsed.mounts[0].mount, "/")
  const summary = System.storageSummary(parsed.mounts, parsed.swap)
  assert.ok(summary.filesystemCount > 0)
  assert.ok(summary.total > 0)
})

test("storage copy is complete in the English catalog", () => {
  const strings = JSON.parse(readFileSync(join(root, "i18n", "en.json"), "utf8"))
  for (const key of [
    "system.storage", "storage.title", "storage.loading", "storage.error",
    "storage.empty", "storage.refresh", "storage.used", "storage.free",
    "storage.total", "storage.swap", "storage.noSwap", "storage.inodes",
    "storage.noInodes", "storage.readOnly", "storage.removable",
    "storage.hint", "storage.usage", "storage.usageLabel"
  ]) {
    assert.equal(typeof strings[key], "string", `missing ${key}`)
    assert.ok(strings[key].trim().length > 0, `empty ${key}`)
  }
  for (const key of ["storage.filesystems", "storage.count", "storage.warnings"]) {
    assert.equal(typeof strings[key].one, "string", `missing ${key}.one`)
    assert.equal(typeof strings[key].other, "string", `missing ${key}.other`)
  }
})
