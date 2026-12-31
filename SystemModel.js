function cpu(text) {
  var line = String(text || "").split("\n")[0] || ""
  var fields = line.trim().split(/\s+/)
  if (fields.length < 5 || fields[0] !== "cpu") return null
  var total = 0
  for (var i = 1; i < fields.length; i++) total += Number(fields[i]) || 0
  return [total, (Number(fields[4]) || 0) + (Number(fields[5]) || 0)]
}

function cpuUsage(previous, current) {
  if (!previous || !current) return 0
  var elapsed = current[0] - previous[0]
  var idle = current[1] - previous[1]
  return elapsed > 0 ? Math.max(0, Math.min(1, 1 - idle / elapsed)) : 0
}

function memory(text) {
  var total = 0
  var available = -1
  var rows = String(text || "").split("\n")
  for (var i = 0; i < rows.length; i++) {
    var match = rows[i].match(/^(MemTotal|MemAvailable|GPUReclaim):\s+(\d+)\s+kB/)
    if (!match) continue
    if (match[1] === "MemTotal") total = Number(match[2])
    else available = (available < 0 ? 0 : available) + Number(match[2])
  }
  if (total <= 0 || available < 0) return 0
  return Math.max(0, Math.min(100, Math.round((total - available) * 100 / total)))
}

function network(text) {
  var rx = 0
  var tx = 0
  var rows = String(text || "").split("\n")
  for (var i = 2; i < rows.length; i++) {
    var match = rows[i].trim().match(/^([^:]+):\s*(.*)$/)
    if (!match || match[1] === "lo") continue
    var fields = match[2].trim().split(/\s+/)
    rx += Number(fields[0]) || 0
    tx += Number(fields[8]) || 0
  }
  return [rx, tx]
}

function rate(bytes) {
  var value = Number(bytes) || 0
  if (value >= 1048576) return (value / 1048576).toFixed(1) + " MB/s"
  if (value >= 1024) return Math.round(value / 1024) + " KB/s"
  return Math.round(value) + " B/s"
}

function numberOr(value, fallback) {
  var n = Number(value)
  return isFinite(n) ? n : fallback
}

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value))
}

function cleanText(value) {
  return String(value === undefined || value === null ? "" : value)
    .replace(/[\t\r\n]+/g, " ")
    .trim()
}

function cleanSensorText(value) {
  return cleanText(value).slice(0, 60)
}

function sensorScore(sensor) {
  var name = cleanSensorText(sensor.name).toLowerCase()
  var label = cleanSensorText(sensor.label).toLowerCase()
  var both = name + " " + label
  if (/k10temp|zenpower|coretemp|x86_pkg_temp|cpu_thermal|cpu-thermal|soc_thermal|package/.test(both)) {
    if (/tctl|tdie|tccd|package|core/.test(both)) return 100
    return 90
  }
  if (/tctl|tdie|tccd|package id|cpu/.test(both)) return 95
  if (/amdgpu|radeon|nouveau|i915|gpu/.test(both)) return 60
  if (/nvme|composite/.test(both)) return 40
  if (/acpitz|thermal/.test(both)) return 20
  return 10
}

function selectTemp(sensors) {
  var best = null
  var list = Array.isArray(sensors) ? sensors : []
  for (var i = 0; i < list.length; i++) {
    var sensor = list[i]
    if (!sensor) continue
    var value = numberOr(sensor.value, NaN)
    if (!isFinite(value) || value < -40 || value > 150) continue
    var score = sensorScore(sensor)
    if (!best || score > best.score) {
      best = {
        score: score,
        value: Math.round(value * 10) / 10,
        label: cleanSensorText(sensor.label) || cleanSensorText(sensor.name) || "temp",
        name: cleanSensorText(sensor.name)
      }
    }
  }
  if (!best) return { value: null, label: "", name: "" }
  return { value: best.value, label: best.label, name: best.name }
}

function parseSnapshot(raw) {
  var parsed
  if (typeof raw === "string") {
    try {
      parsed = JSON.parse(raw)
    } catch (error) {
      return null
    }
  } else {
    parsed = raw
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) return null
  if (!Array.isArray(parsed.cpu) || parsed.cpu.length < 2) return null

  var cpuCounters = [numberOr(parsed.cpu[0], 0), numberOr(parsed.cpu[1], 0)]
  if (!isFinite(cpuCounters[0]) || !isFinite(cpuCounters[1])) return null

  var mem = parsed.mem && typeof parsed.mem === "object" ? parsed.mem : {}
  var memTotal = Math.max(0, numberOr(mem.total, 0))
  var memAvailable = Math.max(0, numberOr(mem.available, 0))
  var memUsed = Math.max(0, numberOr(mem.used, memTotal - memAvailable))
  var memPercent = numberOr(mem.percent, -1)
  if (memPercent < 0) memPercent = memTotal > 0 ? Math.round(memUsed * 100 / memTotal) : 0
  memPercent = clamp(memPercent, 0, 100)

  var load = [0, 0, 0]
  if (Array.isArray(parsed.load)) {
    for (var i = 0; i < 3; i++) load[i] = numberOr(parsed.load[i], 0)
  }
  var net = [0, 0]
  if (Array.isArray(parsed.net)) {
    net[0] = Math.max(0, numberOr(parsed.net[0], 0))
    net[1] = Math.max(0, numberOr(parsed.net[1], 0))
  }
  var sensors = []
  if (Array.isArray(parsed.sensors)) {
    for (var s = 0; s < parsed.sensors.length; s++) {
      var sensor = parsed.sensors[s]
      if (!sensor) continue
      var value = numberOr(sensor.value, NaN)
      if (!isFinite(value)) continue
      sensors.push({
        name: cleanSensorText(sensor.name),
        label: cleanSensorText(sensor.label),
        value: value
      })
    }
  }

  var processes = []
  if (Array.isArray(parsed.processes)) {
    for (var p = 0; p < parsed.processes.length; p++) {
      var proc = parsed.processes[p]
      if (!proc) continue
      var pid = numberOr(proc.pid, 0)
      if (!isFinite(pid) || pid <= 0 || Math.floor(pid) !== pid) continue
      var comm = cleanText(proc.comm) || "process"
      processes.push({
        pid: pid,
        ppid: Math.max(0, Math.floor(numberOr(proc.ppid, 0))),
        state: cleanText(proc.state).charAt(0) || "?",
        comm: comm,
        rss: Math.max(0, numberOr(proc.rss, 0)),
        ticks: Math.max(0, numberOr(proc.ticks, 0)),
        threads: Math.max(1, Math.floor(numberOr(proc.threads, 1))),
        start: Math.max(0, numberOr(proc.start, 0)),
        cmd: cleanText(proc.cmd) || ("[" + comm + "]")
      })
    }
  }

  var clients = []
  if (Array.isArray(parsed.clients)) {
    for (var c = 0; c < parsed.clients.length; c++) {
      var client = parsed.clients[c]
      if (!client) continue
      var clientPid = numberOr(client.pid, 0)
      if (!isFinite(clientPid) || clientPid <= 0) continue
      clients.push({
        pid: Math.floor(clientPid),
        class: cleanText(client["class"]),
        title: cleanText(client.title),
        address: cleanText(client.address),
        workspace: cleanText(client.workspace)
      })
    }
  }

  return {
    ts: numberOr(parsed.ts, 0),
    cpu: cpuCounters,
    mem: {
      total: memTotal,
      available: memAvailable,
      used: memUsed,
      percent: memPercent
    },
    load: load,
    uptime: Math.max(0, numberOr(parsed.uptime, 0)),
    cores: Math.max(1, Math.floor(numberOr(parsed.cores, 1))),
    clk: Math.max(1, numberOr(parsed.clk, 100)),
    sensors: sensors,
    temp: selectTemp(sensors),
    net: net,
    processes: processes,
    clients: clients,
    parentPid: Math.max(0, Math.floor(numberOr(parsed.parentPid, 0)))
  }
}

function buildRows(snapshot, previous) {
  if (!snapshot) return []
  var clk = snapshot.clk > 0 ? snapshot.clk : 100
  var elapsed = previous && previous.ts > 0 && snapshot.ts > previous.ts
    ? (snapshot.ts - previous.ts) / 1000
    : 0
  var previousByKey = {}
  if (elapsed > 0 && previous && Array.isArray(previous.processes)) {
    for (var i = 0; i < previous.processes.length; i++) {
      var old = previous.processes[i]
      previousByKey[old.pid + ":" + old.start] = old
    }
  }

  var byPid = {}
  for (var p = 0; p < snapshot.processes.length; p++) {
    byPid[snapshot.processes[p].pid] = snapshot.processes[p]
  }
  var clientsByPid = {}
  for (var c = 0; c < snapshot.clients.length; c++) {
    var client = snapshot.clients[c]
    if (!clientsByPid[client.pid]) clientsByPid[client.pid] = client
  }

  var maxCpu = Math.max(100, snapshot.cores * 100)
  var totalMemory = snapshot.mem.total
  var rows = []
  for (var r = 0; r < snapshot.processes.length; r++) {
    var proc = snapshot.processes[r]
    var cpuPercent = 0
    if (elapsed > 0) {
      var before = previousByKey[proc.pid + ":" + proc.start]
      if (before && proc.ticks >= before.ticks) {
        cpuPercent = (proc.ticks - before.ticks) / clk / elapsed * 100
      } else {
        var age = snapshot.uptime - proc.start / clk
        if (age > 0) cpuPercent = proc.ticks / clk / age * 100
      }
    } else {
      var lifetime = snapshot.uptime - proc.start / clk
      if (lifetime > 0) cpuPercent = proc.ticks / clk / lifetime * 100
    }
    cpuPercent = clamp(cpuPercent, 0, maxCpu)

    var appRoot = 0
    var current = proc.pid
    var seen = {}
    for (var step = 0; step < 48 && current > 0 && !seen[current]; step++) {
      if (clientsByPid[current]) {
        appRoot = current
        break
      }
      seen[current] = true
      var node = byPid[current]
      if (!node) break
      current = node.ppid
    }
    var appClient = appRoot > 0 ? clientsByPid[appRoot] : null
    rows.push({
      pid: proc.pid,
      ppid: proc.ppid,
      state: proc.state,
      comm: proc.comm,
      cmd: proc.cmd,
      rss: proc.rss,
      ticks: proc.ticks,
      threads: proc.threads,
      start: proc.start,
      cpu: cpuPercent,
      memPercent: totalMemory > 0 ? proc.rss * 100 / totalMemory : 0,
      isApp: appClient !== null,
      appPid: appRoot,
      appClass: appClient ? appClient["class"] : "",
      appTitle: appClient ? appClient.title : "",
      protected: proc.pid <= 1 || (snapshot.parentPid > 0 && proc.pid === snapshot.parentPid)
    })
  }
  return rows
}

function filterProcesses(rows, query, appsOnly, sort) {
  var source = Array.isArray(rows) ? rows : []
  var terms = cleanText(query).toLowerCase().split(/\s+/).filter(function(term) { return term !== "" })
  var out = []
  for (var i = 0; i < source.length; i++) {
    var row = source[i]
    if (!row) continue
    if (appsOnly && !row.isApp) continue
    if (terms.length > 0) {
      var haystack = [
        row.comm,
        row.cmd,
        String(row.pid),
        row.appClass,
        row.appTitle
      ].join(" ").toLowerCase()
      var matched = true
      for (var t = 0; t < terms.length; t++) {
        if (haystack.indexOf(terms[t]) < 0) {
          matched = false
          break
        }
      }
      if (!matched) continue
    }
    out.push(row)
  }
  var mode = String(sort || "cpu")
  out.sort(function(a, b) {
    if (mode === "mem") {
      if (b.rss !== a.rss) return b.rss - a.rss
      if (b.cpu !== a.cpu) return b.cpu - a.cpu
      return a.pid - b.pid
    }
    if (mode === "name") {
      var left = String(a.comm).toLowerCase()
      var right = String(b.comm).toLowerCase()
      if (left < right) return -1
      if (left > right) return 1
      return a.pid - b.pid
    }
    if (b.cpu !== a.cpu) return b.cpu - a.cpu
    if (b.rss !== a.rss) return b.rss - a.rss
    return a.pid - b.pid
  })
  return out
}

function ensureSelection(rows, selectedPid) {
  var list = Array.isArray(rows) ? rows : []
  if (list.length === 0) return -1
  var pid = Number(selectedPid)
  for (var i = 0; i < list.length; i++) {
    if (list[i].pid === pid) return pid
  }
  return list[0].pid
}

function selectionIndex(rows, selectedPid) {
  var list = Array.isArray(rows) ? rows : []
  var pid = Number(selectedPid)
  for (var i = 0; i < list.length; i++) {
    if (list[i].pid === pid) return i
  }
  return -1
}

function cycleSort(sort, direction) {
  var modes = ["cpu", "mem", "name"]
  var index = modes.indexOf(String(sort || "cpu"))
  if (index < 0) index = 0
  var step = Number(direction) < 0 ? -1 : 1
  return modes[(index + step + modes.length) % modes.length]
}

function countApps(rows) {
  var list = Array.isArray(rows) ? rows : []
  var seen = {}
  var count = 0
  for (var i = 0; i < list.length; i++) {
    var row = list[i]
    if (!row || !row.isApp || !(row.appPid > 0) || seen[row.appPid]) continue
    seen[row.appPid] = true
    count++
  }
  return count
}

function safeKillProcess(pid, start, protectedPid) {
  var value = Number(pid)
  if (!isFinite(value) || Math.floor(value) !== value || value <= 1) return false
  if (start === null || start === undefined || start === "") return false
  var started = Number(start)
  if (!isFinite(started) || Math.floor(started) !== started || started < 0) return false
  if (protectedPid && value === Number(protectedPid)) return false
  return true
}

function processLabel(row) {
  if (!row) return ""
  var text = cleanText(row.comm) || cleanText(row.cmd) || ("PID " + row.pid)
  return text.slice(0, 48)
}

function formatMemory(kb) {
  var value = Math.max(0, Number(kb) || 0)
  if (value >= 1048576) return (value / 1048576).toFixed(1) + " GB"
  if (value >= 1024) return Math.round(value / 1024) + " MB"
  return Math.round(value) + " KB"
}

function formatMemoryShort(kb) {
  var value = Math.max(0, Number(kb) || 0)
  if (value >= 1048576) return (value / 1048576).toFixed(1) + "G"
  if (value >= 1024) return Math.round(value / 1024) + "M"
  return Math.round(value) + "K"
}

function formatUptime(seconds) {
  var total = Math.floor(Math.max(0, Number(seconds) || 0))
  if (total < 60) return "<1m"
  var days = Math.floor(total / 86400)
  var hours = Math.floor((total % 86400) / 3600)
  var minutes = Math.floor((total % 3600) / 60)
  if (days > 0) return days + "d " + hours + "h"
  if (hours > 0) return hours + "h " + minutes + "m"
  return minutes + "m"
}

function formatCpu(value) {
  var cpu = Number(value) || 0
  if (cpu >= 99.5) return Math.round(cpu) + "%"
  if (cpu >= 9.95) return Math.round(cpu) + "%"
  if (cpu >= 0.05) return cpu.toFixed(1) + "%"
  return "0%"
}

var STORAGE_WARN_PERCENT = 75
var STORAGE_CRITICAL_PERCENT = 90

function storageBoolean(value) {
  return value === true || value === "true" || value === 1 || value === "1"
}

function storageNumberOr(value, fallback) {
  if (value === null || value === undefined || value === "") return fallback
  var number = Number(value)
  return isFinite(number) ? number : fallback
}

function storagePercent(used, available, fallback) {
  var value = storageNumberOr(fallback, -1)
  if (value < 0) {
    var total = used + available
    value = total > 0 ? used * 100 / total : 0
  }
  return clamp(Math.round(value), 0, 100)
}

function storageSwap(raw) {
  var swap = raw && typeof raw === "object" ? raw : {}
  var total = Math.max(0, storageNumberOr(swap.total, 0))
  if (total <= 0) return { total: 0, used: 0, free: 0, percent: 0 }
  var used = clamp(storageNumberOr(swap.used, total - Math.max(0, storageNumberOr(swap.free, 0))), 0, total)
  var free = clamp(storageNumberOr(swap.free, total - used), 0, total)
  return {
    total: total,
    used: used,
    free: free,
    percent: storagePercent(used, free, swap.percent)
  }
}

function storageIdentity(row) {
  if (!row) return ""
  return [
    cleanText(row.device),
    cleanText(row.type),
    Math.max(0, Number(row.total) || 0),
    Math.max(0, Number(row.used) || 0),
    Math.max(0, Number(row.available) || 0)
  ].join("|")
}

function storageMountSort(left, right) {
  var a = String(left && left.mount ? left.mount : "")
  var b = String(right && right.mount ? right.mount : "")
  if (a === "/" && b !== "/") return -1
  if (b === "/" && a !== "/") return 1
  if (a < b) return -1
  if (a > b) return 1
  return 0
}

function parseStorage(raw) {
  var parsed
  if (typeof raw === "string") {
    try {
      parsed = JSON.parse(raw)
    } catch (error) {
      return null
    }
  } else {
    parsed = raw
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) return null
  if (!Array.isArray(parsed.mounts)) return null

  var mounts = []
  for (var i = 0; i < parsed.mounts.length; i++) {
    var entry = parsed.mounts[i]
    if (!entry || typeof entry !== "object") continue
    var mount = cleanText(entry.mount)
    if (mount === "") continue
    var total = Math.max(0, storageNumberOr(entry.total, 0))
    var used = Math.max(0, storageNumberOr(entry.used, 0))
    var available = Math.max(0, storageNumberOr(entry.available, 0))
    var inodes = null
    var inodeSource = entry.inodes && typeof entry.inodes === "object" ? entry.inodes : null
    if (inodeSource) {
      var inodeTotal = Math.max(0, storageNumberOr(inodeSource.total, 0))
      if (inodeTotal > 0) {
        var inodeUsed = clamp(storageNumberOr(inodeSource.used, 0), 0, inodeTotal)
        var inodeAvailable = clamp(storageNumberOr(inodeSource.available, inodeTotal - inodeUsed), 0, inodeTotal)
        inodes = {
          total: inodeTotal,
          used: inodeUsed,
          available: inodeAvailable,
          percent: storagePercent(inodeUsed, inodeAvailable, inodeSource.percent)
        }
      }
    }
    mounts.push({
      device: cleanText(entry.device) || "unknown",
      mount: mount,
      type: cleanText(entry.type) || "unknown",
      total: total,
      used: used,
      available: available,
      percent: storagePercent(used, available, entry.percent),
      inodes: inodes,
      readOnly: storageBoolean(entry.readOnly),
      removable: storageBoolean(entry.removable)
    })
  }
  mounts.sort(storageMountSort)

  return {
    ts: Math.max(0, storageNumberOr(parsed.ts, 0)),
    mounts: mounts,
    swap: storageSwap(parsed.swap)
  }
}

function storageLevel(percent) {
  var value = Math.max(0, Number(percent) || 0)
  if (value >= STORAGE_CRITICAL_PERCENT) return "critical"
  if (value >= STORAGE_WARN_PERCENT) return "warning"
  return "ok"
}

function storageSummary(mounts, swap) {
  var list = Array.isArray(mounts) ? mounts : []
  var seen = {}
  var total = 0
  var used = 0
  var available = 0
  var filesystems = 0
  var warnings = 0
  for (var i = 0; i < list.length; i++) {
    var row = list[i]
    if (!row) continue
    var key = storageIdentity(row)
    if (seen[key]) continue
    seen[key] = true
    filesystems++
    var rowTotal = Math.max(0, Number(row.total) || 0)
    var rowUsed = Math.max(0, Number(row.used) || 0)
    var rowAvailable = Math.max(0, Number(row.available) || 0)
    total += rowTotal
    used += rowUsed
    available += rowAvailable
    var inodePercent = row.inodes && row.inodes.total > 0 ? Number(row.inodes.percent) || 0 : -1
    if (storageLevel(row.percent) !== "ok" || (inodePercent >= 0 && storageLevel(inodePercent) !== "ok")) warnings++
  }
  return {
    total: total,
    used: used,
    available: available,
    percent: storagePercent(used, available, -1),
    mountCount: list.length,
    filesystemCount: filesystems,
    warningCount: warnings,
    swap: storageSwap(swap)
  }
}

function formatStorageSize(bytes) {
  var value = Math.max(0, Number(bytes) || 0)
  if (value >= 1099511627776) return (value / 1099511627776).toFixed(1) + " TB"
  if (value >= 1073741824) return (value / 1073741824).toFixed(1) + " GB"
  if (value >= 1048576) return Math.round(value / 1048576) + " MB"
  if (value >= 1024) return Math.round(value / 1024) + " KB"
  return Math.round(value) + " B"
}

function formatCount(value) {
  var count = Math.max(0, Number(value) || 0)
  if (count >= 1e9) return (count / 1e9).toFixed(1) + "B"
  if (count >= 1e6) return (count / 1e6).toFixed(1) + "M"
  if (count >= 1e3) return (count / 1e3).toFixed(1) + "K"
  return String(Math.round(count))
}

if (typeof module !== "undefined") {
  module.exports = {
    cpu: cpu,
    cpuUsage: cpuUsage,
    memory: memory,
    network: network,
    rate: rate,
    selectTemp: selectTemp,
    parseSnapshot: parseSnapshot,
    buildRows: buildRows,
    filterProcesses: filterProcesses,
    ensureSelection: ensureSelection,
    selectionIndex: selectionIndex,
    cycleSort: cycleSort,
    countApps: countApps,
    safeKillProcess: safeKillProcess,
    processLabel: processLabel,
    formatMemory: formatMemory,
    formatMemoryShort: formatMemoryShort,
    formatUptime: formatUptime,
    formatCpu: formatCpu,
    parseStorage: parseStorage,
    storageSummary: storageSummary,
    storageLevel: storageLevel,
    formatStorageSize: formatStorageSize,
    formatCount: formatCount
  }
}
