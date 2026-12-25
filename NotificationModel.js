// Notification model shared by the Island's notification menu, the live
// NotificationServer, and the Node tests. The persisted format stays
// compatible with Omarchy's notifications state files:
//   ~/.local/state/omarchy/notifications/{live,history,quiet}.json
// Unlike stock Omarchy, codes and links are kept in history so the menu can
// offer copy-code and open-link buttons. Images and sender actions are live
// only and are never written to disk.

var MAX_APP_NAME = 256, MAX_SUMMARY = 2048, MAX_BODY = 32768
var MAX_ACTIONS = 16, MAX_ACTION_LABEL = 256, MAX_ACTION_ID = 256, MAX_SOURCE = 253
var MAX_URL = 4096, MAX_CODES = 8, MAX_EXEC_ACTIONS = 3

var LOW_DURATION = 5000, NORMAL_DURATION = 8000, MAX_DURATION = 30000
var RESTORE_GRACE = 20000
var LIVE_LIMIT = 100, HISTORY_LIMIT = 100, RETENTION_HOURS = 24
var LIVE_ROW_CHARS = 16384, HISTORY_ROW_CHARS = 4096
var DUPLICATE_WINDOW = 2

var QSIMAGE = /^image:\/\/qsimage\/[0-9]+\/[0-9]+$/
var KEY = /^[A-Za-z0-9_-]{1,120}$/

function bounded(value, max) { return typeof value === "string" ? value.slice(0, max) : "" }
function containsControlChars(s) { return /[\x00-\x20\x7f-\x9f\\]/.test(s) }

// ------------------------------------------------------------ URL policy

function canonicalHostname(raw) {
  if (typeof raw !== "string" || raw.length > MAX_SOURCE) return ""
  var h = raw.toLowerCase().replace(/\.$/, "")
  if (!/^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$/.test(h)) return ""
  if (/^(?:0x[0-9a-f]*|[0-9]+)$/i.test(h.split(".").pop())) return ""
  return h
}

function urlHasUserInfo(s) { return /^[a-z]+:\/\/[^/?#]*@/i.test(s) }

function safeHttpUrl(raw) {
  if (typeof raw !== "string" || raw.length > MAX_URL || containsControlChars(raw)) return ""
  if (/%(?:0[0-9a-f]|1[0-9a-f]|7f|25|5c)/i.test(raw) || /[<>"']/.test(raw)) return ""
  var m = raw.match(/^(https?):\/\/([^/?#]+)([^]*)$/i)
  if (!m || urlHasUserInfo(raw)) return ""
  var a = m[2].match(/^([^:%@]+)(?::([0-9]{1,5}))?$/)
  if (!a) return ""
  var h = canonicalHostname(a[1])
  if (!h || (a[2] && (+a[2] < 1 || +a[2] > 65535))) return ""
  if (/%(?![0-9a-f]{2})/i.test(m[3])) return ""
  return m[1].toLowerCase() + "://" + h + (a[2] ? ":" + String(+a[2]) : "") + (m[3] || "/")
}

function safeMailtoUrl(raw) {
  if (typeof raw !== "string" || raw.length > MAX_URL || containsControlChars(raw)) return ""
  var m = raw.match(/^mailto:([a-z0-9.!#$&'*+\/=?^_`{|}~-]{1,64})@([^?\/#]+)$/i)
  if (!m || /[?#]/.test(m[1])) return ""
  var h = canonicalHostname(m[2])
  return h ? "mailto:" + m[1] + "@" + h : ""
}

function safeExternalUrl(raw) {
  return /^mailto:/i.test(raw) ? safeMailtoUrl(raw) : safeHttpUrl(raw)
}

function hostOf(raw) {
  var u = safeHttpUrl(raw), m = u.match(/^https?:\/\/([^/:?#]+)/)
  return m ? m[1] : ""
}

// ------------------------------------------------------------ sender metadata

function parseExecArgv(value) {
  if (Array.isArray(value)) {
    try { value = JSON.stringify(value) } catch (e) { return null }
  }
  var text = String(value || "")
  if (!text || text.length > MAX_BODY) return null
  var parsed
  try { parsed = JSON.parse(text) } catch (e) { return null }
  if (!Array.isArray(parsed) || parsed.length === 0 || parsed.length > 32) return null
  for (var i = 0; i < parsed.length; i++) {
    if (typeof parsed[i] !== "string" || parsed[i].length > MAX_URL || parsed[i].indexOf("\u0000") >= 0) return null
  }
  if (!parsed[0] || parsed[0].charAt(0) === "-") return null
  return parsed
}

function parseExecActions(value) {
  var text = String(value || "")
  if (!text || text.length > MAX_BODY) return null
  var parsed
  try { parsed = JSON.parse(text) } catch (e) { return null }
  if (!Array.isArray(parsed) || parsed.length === 0 || parsed.length > MAX_EXEC_ACTIONS) return null
  var out = []
  for (var i = 0; i < parsed.length; i++) {
    var entry = parsed[i]
    if (!entry || typeof entry !== "object" || typeof entry.label !== "string") return null
    var label = entry.label.slice(0, MAX_ACTION_LABEL)
    var argv = parseExecArgv(entry.argv)
    if (!label.trim() || !argv) return null
    out.push({ label: label, argv: argv })
  }
  return out
}

function safeGlyph(value) {
  var text = typeof value === "string" ? value : ""
  if (!text || text.length > 16 || /[\x00-\x1f\x7f-\x9f]/.test(text)) return ""
  return text
}

var MAX_IMAGE_PATH = 1024
var KERNEL_PATHS = /^\/(?:proc|sys|dev)(?:\/|$)/
var RUN_PATHS = /^\/(?:var\/)?run(?:\/|$)/

function localImagePath(raw) {
  var text = typeof raw === "string" && raw.length <= MAX_IMAGE_PATH * 3 ? raw : ""
  if (text.indexOf("image://icon/") === 0) text = text.slice("image://icon/".length)
  if (/^file:\/\//i.test(text)) {
    if (!/^file:\/\/\//i.test(text) || /[?#]/.test(text)) return ""
    try { text = decodeURIComponent(text.slice("file://".length)) } catch (e) { return "" }
  }
  if (!text || text.length > MAX_IMAGE_PATH || text.charAt(0) !== "/" || /[\x00-\x1f\x7f-\x9f]/.test(text)) return ""
  var parts = text.slice(1).split("/")
  for (var i = 0; i < parts.length; i++)
    if (parts[i] === "" || parts[i] === "." || parts[i] === "..") return ""
  if (KERNEL_PATHS.test(text)) return ""
  if (RUN_PATHS.test(text) && !/^\/run\/user\/[0-9]+\/./.test(text)) return ""
  return text
}

function localImageUrl(path) {
  var text = localImagePath(path)
  return text ? "file://" + text.split("/").map(encodeURIComponent).join("/") : ""
}

// ------------------------------------------------------------ Markup

var ALLOWED = ["b", "i", "u", "s", "em", "strong"]
var ENTITIES = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " " }

function decodeOnce(text) {
  return String(text || "")
    .replace(/&#(\d{1,7});/g, function(_, n) {
      var code = parseInt(n, 10)
      return (code > 0 && code < 0x110000) ? String.fromCodePoint(code) : _
    })
    .replace(/&#x([0-9a-f]{1,6});/gi, function(_, n) {
      var code = parseInt(n, 16)
      return (code > 0 && code < 0x110000) ? String.fromCodePoint(code) : _
    })
    .replace(/&([a-z]+);/gi, function(whole, name) {
      var hit = ENTITIES[String(name).toLowerCase()]
      return hit === undefined ? whole : hit
    })
}

function decodeEntities(text) {
  var out = bounded(text, MAX_BODY)
  for (var i = 0; i < 3; i++) {
    var once = decodeOnce(out)
    if (once === out) break
    out = once
  }
  return out
}

function escapeAll(text) {
  return String(text || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
}

function unescapeAllowed(text) {
  var out = text
  for (var i = 0; i < ALLOWED.length; i++) {
    var tag = ALLOWED[i]
    out = out.replace(new RegExp("&lt;" + tag + "&gt;", "gi"), "<" + tag + ">")
    out = out.replace(new RegExp("&lt;/" + tag + "&gt;", "gi"), "</" + tag + ">")
  }
  out = out.replace(/&lt;br\s*\/?&gt;/gi, "<br/>")
  out = out.replace(/&lt;a\s+href=(?:&quot;|")([^"&]+)(?:&quot;|")[^&]*&gt;([\s\S]*?)&lt;\/a&gt;/gi,
    function (whole, href, label) {
      var safe = safeExternalUrl(href)
      return safe ? '<a href="' + safe + '">' + label + "</a>" : label
    })
  return out
}

function liftSource(body) {
  var text = bounded(body, MAX_BODY)
  var m = text.match(/^\s*<a\s+href="([^"]+)"[^>]*>([\s\S]*?)<\/a>\s*/i)
  if (!m) return { source: "", body: text }
  var host = hostOf(m[1])
  if (!host) return { source: "", body: text }
  var label = String(m[2]).trim()
  var looksLikeSource = label === host || /^[\w.-]+\.[a-z]{2,}$/i.test(label)
  if (!looksLikeSource) return { source: "", body: text }
  return { source: host, body: text.slice(m[0].length) }
}

function linkify(escaped) {
  return escaped.replace(/(https?:\/\/[^\s<]+)/g, function(url) {
    var safe = safeHttpUrl(decodeEntities(url))
    return safe ? '<a href="' + safe.replace(/&/g, "&amp;") + '">' + url + "</a>" : url
  })
}

function renderRich(body) {
  var text = decodeEntities(body)
  var out = unescapeAllowed(escapeAll(text)).replace(/<(\/?)em>/gi, "<$1i>")
  if (!/<a\b/i.test(out)) out = linkify(out)
  return out.replace(/\r?\n/g, "<br/>")
}

function oneLine(body) {
  var text = unescapeAllowed(escapeAll(decodeEntities(body)))
  return decodeOnce(text.replace(/<[^>]+>/g, " ")).replace(/\s+/g, " ").trim()
}

var BROWSERS = /^(google chrome|chromium|brave|brave browser|brave origin|microsoft edge|vivaldi|opera|helium|firefox|zen|librewolf)$/i
function isBrowser(app) { return BROWSERS.test(String(app || "").trim()) }

function identify(row) {
  var app = String(row.app || "")
  var lifted = isBrowser(app) ? liftSource(row.body) : { source: "", body: bounded(row.body, MAX_BODY) }
  return { source: lifted.source || app, body: lifted.body, summary: row.summary }
}

function slug(text) {
  return String(text || "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")
}

function regroup(row) {
  var app = String(row.app || "")
  var source = String(row.source || "")
  if (app === "omarchy-action" || app === "notify-send") return "toast:" + String(row.key || "")
  if (isBrowser(app) && source && source !== app && canonicalHostname(source)) return "web:" + canonicalHostname(source)
  return "app:" + slug(app)
}

// ------------------------------------------------------------ detection

var CODE_WORDS = /\b(code|otp|one[\s-]?time|verification|verify|passcode|pin|2fa|two[\s-]factor|security key|confirm(?:ation)?)\b/i
var CODE_SHAPE = /(?:^|[^\w-])((?:[A-Za-z]-)?\d{2,4}[\s-]\d{2,5}|(?:[A-Za-z]-)?\d{4,8})(?![\w-])/g
var CODE_ALNUM = /(?:^|[^\w-])([A-Z0-9]{5,8})(?![\w-])/g
var NEAR_BEFORE = 24, NEAR_AFTER = 72

function isProductName(t, at, word) {
  if (String(word).toLowerCase() !== "code") return false
  if (word[0] !== word[0].toUpperCase()) return false
  var before = t.slice(Math.max(0, at - 20), at).match(/([A-Za-z][\w.]*)\s+$/)
  if (!before || !/^([A-Z][a-z]+|[A-Z]{2,})$/.test(before[1])) return false
  return !CODE_WORDS.test(before[1])
}

function codeWindows(t) {
  var out = [], m
  var re = new RegExp(CODE_WORDS.source, "gi")
  while ((m = re.exec(t)) !== null) {
    if (!isProductName(t, m.index, m[0]))
      out.push([Math.max(0, m.index - NEAR_BEFORE), m.index + m[0].length + NEAR_AFTER])
    if (re.lastIndex === m.index) re.lastIndex++
  }
  return out.slice(0, MAX_CODES)
}

function harvest(t, spans, re, seen, out, keep) {
  var m
  re.lastIndex = 0
  while ((m = re.exec(t)) !== null) {
    var at = m.index + m[0].length - m[1].length
    if (!spans.some(function(s) { return at >= s[0] && at < s[1] })) continue
    var value = keep(m[1])
    if (!value || seen[value]) continue
    seen[value] = true
    out.push(value)
  }
}

function detectCodes(text) {
  var t = bounded(text, MAX_BODY)
  var spans = codeWindows(t)
  if (!spans.length) return []
  var out = [], seen = {}
  harvest(t, spans, CODE_SHAPE, seen, out, function(raw) {
    var value = raw.replace(/^[A-Za-z]-/, "").replace(/[\s-]/g, "")
    if (value.length < 4 || value.length > 8) return ""
    if (/^(19|20)\d\d$/.test(value)) return ""
    return value
  })
  if (out.length) return out.slice(0, MAX_CODES)
  harvest(t, spans, CODE_ALNUM, seen, out, function(raw) {
    return (/\d/.test(raw) && /[A-Z]/.test(raw)) ? raw : ""
  })
  return out.slice(0, MAX_CODES)
}

function detectLinks(text) {
  var out = [], seen = {}, m
  var re = /(https?:\/\/[^\s<>"']+)/g
  while ((m = re.exec(bounded(text, MAX_BODY))) !== null) {
    var url = safeHttpUrl(m[1].replace(/[.,;:!?)\]}'"]+$/, ""))
    if (!url || seen[url]) continue
    seen[url] = true
    out.push(url)
  }
  return out.slice(0, MAX_CODES)
}

function scan(summary, body) {
  var text = String(summary || "") + "\n" + String(body || "")
  var code = detectCodes(text)
  var link = detectLinks(text)
  return { code: code.length ? code[0] : "", codes: code.join(" "), link: link.length ? link[0] : "" }
}

// ------------------------------------------------------------ row shape

var SHAPE = {
  key: "", originalId: 0, senderPid: 0, execArgv: "", execActions: "", glyph: "",
  transient: false, sticky: false, app: "", appIcon: "", summary: "", body: "",
  rawBody: "", bodyRich: "", bodyLine: "", source: "", groupKey: "", image: "",
  code: "", codes: "", link: "", urgency: 1, expireTimeout: 0, duration: 0,
  ts: 0, restored: false
}

var STORED = ["key", "originalId", "senderPid", "execArgv", "execActions", "glyph", "transient", "sticky",
  "app", "appIcon", "summary", "body", "rawBody", "source", "groupKey", "urgency", "expireTimeout",
  "duration", "ts", "code", "codes", "link"]

function normalise(row) {
  var out = {}
  for (var k in SHAPE) {
    var value = row ? row[k] : undefined
    if (typeof SHAPE[k] === "string") out[k] = bounded(value, MAX_BODY)
    else if (typeof SHAPE[k] === "number") out[k] = typeof value === "number" && isFinite(value) ? value : SHAPE[k]
    else out[k] = value === true
  }
  out.app = out.app.slice(0, MAX_APP_NAME)
  out.summary = out.summary.slice(0, MAX_SUMMARY)
  out.source = out.source.slice(0, MAX_SOURCE)
  out.appIcon = /^[a-zA-Z0-9_.-]{1,256}$/.test(out.appIcon) ? out.appIcon : ""
  out.link = safeHttpUrl(out.link)
  out.glyph = safeGlyph(out.glyph)
  var argv = parseExecArgv(out.execArgv)
  out.execArgv = argv ? JSON.stringify(argv) : ""
  var actions = parseExecActions(out.execActions)
  out.execActions = actions ? JSON.stringify(actions) : ""
  out.codes = out.codes.split(" ").filter(function(c) { return c !== "" }).slice(0, MAX_CODES).join(" ")
  out.code = out.code && out.codes.split(" ").indexOf(out.code) >= 0 ? out.code : (out.codes.split(" ")[0] || "")
  out.image = QSIMAGE.test(out.image) ? out.image : localImagePath(out.image)
  out.bodyRich = renderRich(out.body)
  out.bodyLine = oneLine(out.body)
  out.groupKey = regroup(out)
  return out
}

function snapshot(n, key, urgencyEnum) {
  if (!n) return null
  var expire = Number(n.expireTimeout || 0)
  if (!isFinite(expire) || expire < 0) expire = 0
  var img = bounded(n.image, 256)
  var named = ""
  if (img.indexOf("image://icon/") === 0 && !/^image:\/\/icon\/(?:\/|file:)/i.test(img)) {
    named = img.substring("image://icon/".length)
    img = ""
  } else if (!QSIMAGE.test(img)) {
    img = localImagePath(n.image)
  }
  var hints = n.hints || {}
  var raw = { app: bounded(n.appName, MAX_APP_NAME), summary: bounded(n.summary, MAX_SUMMARY), body: bounded(n.body, MAX_BODY) }
  var id = identify(raw)
  var found = scan(id.summary, id.body)
  var argv = parseExecArgv(hints["omarchy-exec-argv"])
  var actions = parseExecActions(hints["omarchy-actions"])
  var normal = urgencyEnum && typeof urgencyEnum.Normal === "number" ? urgencyEnum.Normal : 1
  var critical = urgencyEnum && typeof urgencyEnum.Critical === "number" ? urgencyEnum.Critical : 2
  return normalise({
    key: key,
    originalId: n.id || 0,
    senderPid: Number(hints["sender-pid"] || 0) || 0,
    execArgv: argv ? JSON.stringify(argv) : "",
    execActions: actions ? JSON.stringify(actions) : "",
    glyph: hints["omarchy-glyph"],
    transient: hints["transient"] === true || hints["transient"] === 1,
    sticky: hints["omarchy-sticky"] === true || hints["omarchy-sticky"] === 1,
    app: raw.app,
    appIcon: bounded(n.appIcon || named || n.desktopEntry, 256),
    summary: id.summary,
    body: id.body,
    rawBody: raw.body,
    source: id.source,
    code: found.code,
    codes: found.codes,
    link: found.link,
    image: img,
    urgency: typeof n.urgency === "number" && n.urgency <= critical ? n.urgency : normal,
    expireTimeout: expire,
    ts: Date.now() / 1000
  })
}

// ------------------------------------------------------------ lifetime / policy

function durationFor(urgency, requested, sticky) {
  if (sticky) return 0
  if (Number(urgency) === 2) return 0
  var base = Number(urgency) === 0 ? LOW_DURATION : NORMAL_DURATION
  var ask = Number(requested) || 0
  return Math.min(MAX_DURATION, Math.max(base, ask > 0 ? ask : 0))
}

function rowDuration(row) {
  if (!row) return 0
  return durationFor(row.urgency, row.expireTimeout, row.sticky === true)
}

function bypassesQuiet(row) {
  var app = String((row && row.app) || "")
  if (app === "omarchy-action") return true
  return app === "notify-send" && Number(row.urgency) === 2
}

function isEphemeral(row) {
  if (row && row.transient === true) return true
  var app = String((row && row.app) || "")
  return app === "notify-send" || app === "omarchy-action"
}

function quietReason(row, doNotDisturb, fullscreen) {
  if (!doNotDisturb && !fullscreen) return ""
  if (bypassesQuiet(row)) return ""
  if (String((row && row.code) || "")) return ""
  return doNotDisturb ? "silenced" : "fullscreen"
}

function isDuplicate(row, shown) {
  if (!row || !shown || Math.abs(Number(row.ts) - Number(shown.ts)) > DUPLICATE_WINDOW) return false
  var roles = ["app", "source", "summary", "body", "execArgv", "execActions"]
  for (var i = 0; i < roles.length; i++)
    if (row[roles[i]] !== shown[roles[i]]) return false
  return true
}

function deeds(row, senderActions) {
  var out = []
  var codes = String((row && (row.codes || row.code)) || "").split(" ")
  for (var c = 0; c < codes.length; c++)
    if (codes[c]) out.push({ kind: "code", value: codes[c], label: "" })
  var exec = parseExecActions(row && row.execActions) || []
  for (var e = 0; e < exec.length; e++)
    out.push({ kind: "exec", value: e, label: exec[e].label, argv: exec[e].argv })
  var actions = senderActions || []
  for (var i = 0; i < actions.length; i++)
    out.push({
      kind: "action", value: String(actions[i].identifier || actions[i].id || ""),
      label: String(actions[i].text || ""), action: actions[i]
    })
  return out
}

// ------------------------------------------------------------ grouping

function queryTokens(query) {
  return String(query || "").trim().toLowerCase().split(/\s+/).filter(function(t) { return t !== "" })
}

function rowMatches(row, tokens) {
  if (!tokens || tokens.length === 0) return true
  var hay = [row.app, row.source, row.summary, row.body, row.bodyLine, row.codes, row.link].join(" ").toLowerCase()
  for (var i = 0; i < tokens.length; i++) if (hay.indexOf(tokens[i]) < 0) return false
  return true
}

function isExpanded(expanded, key) {
  if (!expanded) return false
  if (Array.isArray(expanded)) return expanded.indexOf(key) >= 0
  return expanded[key] === true
}

function groupRows(rows, opts) {
  opts = opts || {}
  var tokens = queryTokens(opts.query)
  var filtered = []
  for (var i = 0; i < rows.length; i++) {
    var row = rows[i]
    if (row && rowMatches(row, tokens)) filtered.push(row)
  }
  filtered.sort(function(a, b) { return (Number(b.ts) || 0) - (Number(a.ts) || 0) })
  var map = {}, order = []
  for (var j = 0; j < filtered.length; j++) {
    var r = filtered[j]
    var key = String(r.groupKey || ("app:" + slug(r.app || "notification")))
    if (!map[key]) {
      map[key] = { key: key, rows: [], count: 0, app: r.app || "", appIcon: r.appIcon || "", glyph: r.glyph || "", source: r.source || r.app || "" }
      order.push(key)
    }
    map[key].rows.push(r)
  }
  var force = opts.forceExpanded === true || tokens.length > 0
  var groups = []
  for (var k = 0; k < order.length; k++) {
    var g = map[order[k]]
    g.count = g.rows.length
    g.newest = g.rows[0]
    g.expanded = force || isExpanded(opts.expanded, g.key)
    groups.push(g)
  }
  groups.sort(function(a, b) { return (Number(b.newest.ts) || 0) - (Number(a.newest.ts) || 0) })
  return groups
}

// ------------------------------------------------------------ persistence

function storedSize(row) { return JSON.stringify(row).length }

function persistable(row, limit) {
  var clean = normalise(row), out = {}
  for (var i = 0; i < STORED.length; i++) out[STORED[i]] = clean[STORED[i]]
  if (out.rawBody === out.body) out.rawBody = ""
  limit = limit || LIVE_ROW_CHARS
  while (storedSize(out) > limit && (out.body || out.rawBody)) {
    out.body = out.body.slice(0, Math.floor(out.body.length * 3 / 4))
    out.rawBody = out.rawBody.slice(0, Math.floor(out.rawBody.length * 3 / 4))
  }
  if (storedSize(out) > limit) { out.execArgv = ""; out.execActions = "" }
  while (storedSize(out) > limit && out.summary)
    out.summary = out.summary.slice(0, Math.floor(out.summary.length * 3 / 4))
  return out
}

function closedEntry(row, reason, now) {
  var out = persistable(row, HISTORY_ROW_CHARS)
  out.closed_ts = typeof now === "number" && isFinite(now) ? now : Date.now() / 1000
  out.closed_reason = typeof reason === "string" && /^[a-z]{1,32}$/.test(reason) ? reason : ""
  return out
}

function retain(entries, now) {
  var cutoff = now - RETENTION_HOURS * 3600, out = []
  for (var i = 0; i < (entries || []).length && out.length < HISTORY_LIMIT; i++) {
    var entry = entries[i]
    if (entry && Number(entry.closed_ts) > cutoff) out.push(entry)
  }
  return out
}

function addHistory(entries, entry, now) {
  if (!entry || !entry.key) return retain(entries, now)
  var winner = entry
  var winnerTs = Number(entry.ts) || 0
  var rest = []
  for (var i = 0; i < entries.length; i++) {
    var item = entries[i]
    if (item.key === entry.key) {
      var itemTs = Number(item.ts) || 0
      if (itemTs > winnerTs) { winner = item; winnerTs = itemTs }
    } else {
      rest.push(item)
    }
  }
  return retain([winner].concat(rest), now)
}

function mergeHistory(stored, current, now) {
  var all = (current || []).concat(stored || [])
  all.sort(function(a, b) { return (Number(b.ts) || 0) - (Number(a.ts) || 0) })
  var seen = {}, out = []
  for (var i = 0; i < all.length; i++) {
    var entry = all[i]
    if (!entry || !entry.key || seen[entry.key]) continue
    seen[entry.key] = true
    out.push(entry)
  }
  return retain(out, now)
}

function removeHistory(entries, key) {
  return (entries || []).filter(function(entry) { return entry.key !== key })
}

function putLive(entries, row) {
  var out = [], replaced = false
  for (var i = 0; i < entries.length; i++) {
    if (entries[i].key === row.key) { out.push(row); replaced = true }
    else out.push(entries[i])
  }
  if (!replaced) out.push(row)
  return out.slice(-LIVE_LIMIT)
}

function liveEntry(entries, key) {
  for (var i = 0; i < entries.length; i++) if (entries[i].key === key) return entries[i]
  return null
}

function dropLive(entries, key) {
  return (entries || []).filter(function(entry) { return entry.key !== key })
}

function mergeLive(stored, current) {
  var out = (stored || []).slice()
  for (var i = 0; i < current.length; i++) out = putLive(out, current[i])
  return out
}

function parseStored(text, limit, rowChars, history) {
  var raw = String(text || "")
  if (!raw.trim() || raw.length > limit * rowChars * 2) return []
  var value
  try { value = JSON.parse(raw) } catch (e) { return [] }
  if (!Array.isArray(value)) return []
  var out = [], seen = Object.create(null)
  for (var i = 0; i < value.length && out.length < limit; i++) {
    var entry = value[i]
    if (!entry || typeof entry !== "object" || Array.isArray(entry)) continue
    if (typeof entry.key !== "string" || !KEY.test(entry.key)) continue
    if (history) {
      if (typeof entry.closed_ts !== "number" || !isFinite(entry.closed_ts)) continue
      out.push(closedEntry(entry, entry.closed_reason, entry.closed_ts))
    } else if (!seen[entry.key]) {
      seen[entry.key] = true
      out.push(persistable(entry, rowChars))
    }
  }
  return out
}

function parseLive(text) { return parseStored(text, LIVE_LIMIT, LIVE_ROW_CHARS, false) }
function parseHistory(text) { return parseStored(text, HISTORY_LIMIT, HISTORY_ROW_CHARS, true) }
function serialise(entries) { return JSON.stringify(entries) + "\n" }

function parseQuiet(text) {
  var raw = String(text || "")
  if (!raw.trim() || raw.length > 262144) return null
  var read
  try { read = JSON.parse(raw) } catch (e) { return null }
  if (!read || typeof read !== "object" || Array.isArray(read)) return null
  return { dnd: read.dnd === true }
}

function serialiseQuiet(state) {
  return JSON.stringify({ dnd: !!(state && state.dnd) }) + "\n"
}

function restored(entry) {
  if (!entry || !entry.key) return null
  var row = normalise(entry)
  row.duration = row.urgency === 2 || row.sticky ? 0 : RESTORE_GRACE
  row.restored = true
  return row
}

var api = {
  MAX_APP_NAME: MAX_APP_NAME, MAX_SUMMARY: MAX_SUMMARY, MAX_BODY: MAX_BODY,
  LIVE_LIMIT: LIVE_LIMIT, HISTORY_LIMIT: HISTORY_LIMIT, RETENTION_HOURS: RETENTION_HOURS,
  normalise: normalise, snapshot: snapshot, durationFor: durationFor, rowDuration: rowDuration,
  bypassesQuiet: bypassesQuiet, isEphemeral: isEphemeral, quietReason: quietReason,
  isDuplicate: isDuplicate, deeds: deeds, queryTokens: queryTokens, rowMatches: rowMatches, groupRows: groupRows,
  safeHttpUrl: safeHttpUrl, safeExternalUrl: safeExternalUrl, userInfoUrl: urlHasUserInfo,
  localImagePath: localImagePath, localImageUrl: localImageUrl,
  parseExecArgv: parseExecArgv, parseExecActions: parseExecActions,
  renderRich: renderRich, oneLine: oneLine, detectCodes: detectCodes, detectLinks: detectLinks,
  scan: scan, persistable: persistable, closedEntry: closedEntry, retain: retain,
  addHistory: addHistory, mergeHistory: mergeHistory, removeHistory: removeHistory,
  putLive: putLive, liveEntry: liveEntry, dropLive: dropLive, mergeLive: mergeLive,
  parseLive: parseLive, parseHistory: parseHistory, serialise: serialise,
  parseQuiet: parseQuiet, serialiseQuiet: serialiseQuiet, restored: restored
}

if (typeof module !== "undefined" && module.exports) module.exports = api
