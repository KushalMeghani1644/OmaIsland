// Clipboard history model shared by the Island's clipboard menu and the Node
// tests. Entries mirror Omarchy's clipboard-history.json format: text entries
// (including lists of file:// URIs) and image entries pointing at a saved file.

function normalizeEntry(value) {
  if (typeof value === "string")
    return value.trim().length > 0 ? { type: "text", text: value } : null

  if (!value || typeof value !== "object") return null

  var type = String(value.type || value.kind || "")
  if (type === "text") {
    var text = String(value.text || "")
    return text.trim().length > 0 ? { type: "text", text: text } : null
  }

  if (type === "image") {
    var path = String(value.path || "")
    if (!path) return null
    var entry = {
      type: "image",
      path: path,
      mime: String(value.mime || "image/png")
    }
    if (value.capturedAt !== undefined && value.capturedAt !== null)
      entry.capturedAt = String(value.capturedAt)
    if (value.inode !== undefined && value.inode !== null && /^\d+$/.test(String(value.inode)))
      entry.inode = String(value.inode)
    if (value.gen !== undefined && value.gen !== null && /^\d+$/.test(String(value.gen)))
      entry.gen = Number(value.gen)
    return entry
  }

  return null
}

function entryKey(entry) {
  if (!entry) return ""
  if (entry.type === "image") return "image:" + String(entry.path || "")
  return "text:" + String(entry.text || "")
}

function parseHistory(raw) {
  try {
    var parsed = JSON.parse(String(raw || "[]"))
    var next = []
    if (!Array.isArray(parsed)) return next

    for (var i = 0; i < parsed.length; i++) {
      var entry = normalizeEntry(parsed[i])
      if (entry) next.push(entry)
    }
    return next
  } catch (e) {
    return []
  }
}

function addEntry(history, entry, limit) {
  var normalized = normalizeEntry(entry)
  var max = limit === undefined || limit === null ? 100 : Number(limit)
  if (isNaN(max)) max = 100
  max = Math.max(0, max)
  if (!normalized) return Array.isArray(history) ? history.slice(0, max) : []
  if (max === 0) return []

  var key = entryKey(normalized)
  var next = [normalized]
  var values = Array.isArray(history) ? history : []

  for (var i = 0; i < values.length && next.length < max; i++) {
    var existing = normalizeEntry(values[i])
    if (!existing) continue
    if (entryKey(existing) === key) {
      if (normalized.type === "image" && existing.gen && (!normalized.gen || existing.gen > normalized.gen)) {
        normalized.gen = existing.gen
        if (existing.inode) normalized.inode = existing.inode
      }
      continue
    }
    next.push(existing)
  }

  return next
}

function sameEntry(left, right) {
  var a = normalizeEntry(left)
  var b = normalizeEntry(right)
  if (!a || !b || a.type !== b.type) return false
  if (a.type === "image") {
    return String(a.path || "") === String(b.path || "") &&
      String(a.inode || "") === String(b.inode || "") &&
      String(a.gen === undefined ? "" : a.gen) === String(b.gen === undefined ? "" : b.gen)
  }
  return String(a.text || "") === String(b.text || "")
}

function findEntryIndex(history, target) {
  var values = Array.isArray(history) ? history : []
  if (!normalizeEntry(target)) return -1
  for (var i = 0; i < values.length; i++) {
    if (sameEntry(values[i], target)) return i
  }
  return -1
}

function removeEntryAt(history, index) {
  var values = Array.isArray(history) ? history : []
  var target = Number(index)
  if (isNaN(target) || target < 0 || target >= values.length) return values.slice()

  var next = values.slice()
  next.splice(target, 1)
  return next
}

function clearHistory() {
  return []
}

function removedImageEntries(previousHistory, nextHistory, imageDir) {
  var dir = String(imageDir || "").replace(/\/+$/, "")
  if (!dir) return []

  var prefix = dir + "/"
  var kept = {}
  var next = Array.isArray(nextHistory) ? nextHistory : []
  for (var i = 0; i < next.length; i++) {
    var entry = next[i]
    if (entry && entry.type === "image" && entry.path) kept[String(entry.path)] = true
  }

  var removed = []
  var seen = {}
  var prev = Array.isArray(previousHistory) ? previousHistory : []
  for (var j = 0; j < prev.length; j++) {
    var oldEntry = prev[j]
    if (!oldEntry || oldEntry.type !== "image" || !oldEntry.path || !oldEntry.inode) continue
    var path = String(oldEntry.path)
    if (kept[path] || seen[path] || path.indexOf(prefix) !== 0) continue
    var name = path.substring(prefix.length)
    if (!name || name === "." || name === ".." || name.indexOf("/") >= 0) continue
    seen[path] = true
    removed.push({ path: path, inode: String(oldEntry.inode) })
  }

  return removed
}

function searchableText(entry) {
  if (!entry) return ""
  if (entry.type === "image") {
    return "image screenshot picture photo " + String(entry.mime || "") + " " +
      String(entry.capturedAt || "") + " " + String(entry.path || "")
  }
  return String(entry.text || "") + " " + filePaths(entry).join(" ")
}

function decodeFileUri(uri) {
  var value = String(uri || "").trim()
  if (value.indexOf("file://") !== 0) return ""

  var path = value.substring(7)
  if (path.indexOf("localhost/") === 0) path = path.substring(9)
  if (path.charAt(0) !== "/") return ""

  try { return decodeURIComponent(path) } catch (e) { return path }
}

function filePaths(entry) {
  if (!entry || entry.type !== "text") return []

  var lines = String(entry.text || "").split(/\r?\n/)
  var paths = []
  for (var i = 0; i < lines.length; i++) {
    var path = decodeFileUri(lines[i])
    if (path) paths.push(path)
  }
  return paths
}

function fileName(path) {
  var parts = String(path || "").split("/")
  return parts.length > 0 ? parts[parts.length - 1] : String(path || "")
}

function isImagePath(path) {
  return /\.(png|jpe?g|webp|gif|bmp|tiff?)$/i.test(String(path || ""))
}

// tr is an optional translate(key, english) from the QML side (strings.t),
// trn its plural form (strings.tn) and fmt a number formatter
// (Commons.I18n.formatNumber); without them the English text and plain digits
// stand, which is what the Node tests assert.
function translator(tr) {
  return typeof tr === "function" ? tr : function(key, english) { return english }
}

function fileEntryText(entry, tr, trn, fmt) {
  var tn = typeof trn === "function" ? trn : function(key, count, english) { return count === 1 ? english.one : english.other }
  var number = typeof fmt === "function" ? fmt : function(v) { return String(v) }
  var paths = filePaths(entry)
  if (paths.length === 0) return ""
  if (paths.length === 1) return fileName(paths[0])
  return tn("clipboard.files", paths.length, { one: "%1 file", other: "%1 files" }).replace("%1", number(paths.length))
}

function imagePreviewText(entry, tr) {
  var t = translator(tr)
  var timestamp = String(entry && entry.capturedAt || "")
  if (!timestamp) return t("clipboard.image", "Image")

  var screenshot = String(entry && (entry.mime || "image/png") || "") === "image/png"
  var pattern = screenshot
    ? t("clipboard.screenshotFrom", "Screenshot from %1")
    : t("clipboard.imageFrom", "Image from %1")
  return pattern.replace("%1", timestamp)
}

function previewText(entry, tr, trn, fmt) {
  if (!entry) return ""
  if (entry.type === "image") return imagePreviewText(entry, tr)
  var fileText = fileEntryText(entry, tr, trn, fmt)
  if (fileText) return fileText
  return String(entry.text || "").replace(/\s+/g, " ").trim()
}

function fullText(entry) {
  if (!entry) return ""
  var paths = filePaths(entry)
  if (paths.length > 0) return paths.join("\n")
  return String(entry.text || "")
}

// The picker only ever searches and renders a prefix of an entry, so scan and
// render just that much. A single huge paste otherwise costs hundreds of
// megabytes of string work on every keystroke and stalls the whole shell.
// Pasting reads the full entry back from history by index, so nothing is lost.
var displayTextLimit = 8192

function cappedEntry(entry) {
  if (!entry || entry.type !== "text" || entry.text.length <= displayTextLimit) return entry

  // Cut on a line break so a file:// URI never truncates into a bogus path.
  var cut = entry.text.lastIndexOf("\n", displayTextLimit)
  return { type: "text", text: entry.text.slice(0, cut > 0 ? cut : displayTextLimit) }
}

function detailText(entry, isFile, isImage, paths, tr) {
  var t = translator(tr)
  if (isImage) {
    var mime = String(entry.mime || "image/png").split("/").pop().toUpperCase()
    return t("clipboard.kindImage", "Image") + (mime ? " · " + mime : "")
  }
  if (isFile) return paths.length === 1
    ? t("clipboard.kindFile", "File")
    : t("clipboard.kindFiles", "Files")
  return t("clipboard.kindText", "Text")
}

function displayRows(history, query, limit, tr, trn, fmt) {
  var values = Array.isArray(history) ? history : []
  var needle = String(query || "").trim().toLowerCase()
  var max = limit === undefined || limit === null ? 50 : Number(limit)
  if (isNaN(max)) max = 50
  max = Math.max(0, max)
  if (max === 0) return []

  var rows = []

  for (var i = 0; i < values.length; i++) {
    var entry = cappedEntry(normalizeEntry(values[i]))
    if (!entry) continue
    if (needle && searchableText(entry).toLowerCase().indexOf(needle) < 0) continue

    var paths = filePaths(entry)
    var isFile = paths.length > 0
    var isImage = entry.type === "image"
    var previewPath = isImage ? String(entry.path || "") : (isFile && paths.length === 1 && isImagePath(paths[0]) ? paths[0] : "")
    rows.push({
      entryType: isFile ? "file" : entry.type,
      fullText: isImage ? "" : fullText(entry),
      previewText: previewText(entry, tr, trn, fmt),
      previewImage: previewPath,
      detailText: detailText(entry, isFile, isImage, paths, tr),
      path: isImage ? String(entry.path || "") : (isFile && paths.length === 1 ? paths[0] : ""),
      mime: isImage ? String(entry.mime || "image/png") : "text/plain",
      index: i
    })
    if (rows.length >= max) break
  }

  return rows
}

function copyTombstones(tombstones) {
  var next = {}
  if (!tombstones || typeof tombstones !== "object") return next
  for (var key in tombstones) {
    if (tombstones[key]) next[key] = true
  }
  return next
}

function tombstoneKeys(entries) {
  var keys = {}
  var values = Array.isArray(entries) ? entries : []
  for (var i = 0; i < values.length; i++) {
    var entry = normalizeEntry(values[i])
    if (entry) keys[entryKey(entry)] = true
  }
  return keys
}

// OmaIsland removes entries by rewriting the shared history file, while
// Omarchy's clipboard plugin keeps its own in-memory copy and rewrites the file
// on the next capture. Tombstones keep deleted entries gone until they are
// copied again (a fresh copy lands at the head of the file, which revives it).
function reconcileIncoming(incoming, tombstones) {
  var nextTombstones = copyTombstones(tombstones)
  var raw = Array.isArray(incoming) ? incoming : []
  var normalized = []
  for (var i = 0; i < raw.length; i++) {
    var entry = normalizeEntry(raw[i])
    if (entry) normalized.push(entry)
  }

  if (normalized.length > 0) {
    var headKey = entryKey(normalized[0])
    if (nextTombstones[headKey]) delete nextTombstones[headKey]
  }

  var kept = []
  for (var j = 0; j < normalized.length; j++) {
    var key = entryKey(normalized[j])
    if (nextTombstones[key]) continue
    kept.push(normalized[j])
  }

  return {
    history: kept,
    tombstones: nextTombstones,
    changed: kept.length !== normalized.length
  }
}

if (typeof module !== "undefined") {
  module.exports = {
    normalizeEntry: normalizeEntry,
    entryKey: entryKey,
    parseHistory: parseHistory,
    addEntry: addEntry,
    sameEntry: sameEntry,
    findEntryIndex: findEntryIndex,
    removeEntryAt: removeEntryAt,
    clearHistory: clearHistory,
    removedImageEntries: removedImageEntries,
    searchableText: searchableText,
    previewText: previewText,
    imagePreviewText: imagePreviewText,
    filePaths: filePaths,
    fileEntryText: fileEntryText,
    fullText: fullText,
    displayRows: displayRows,
    copyTombstones: copyTombstones,
    tombstoneKeys: tombstoneKeys,
    reconcileIncoming: reconcileIncoming
  }
}
