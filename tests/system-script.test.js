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
