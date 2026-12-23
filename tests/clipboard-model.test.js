const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const Clipboard = require("../ClipboardModel.js")

test("normalizes text and image entries and drops blanks", () => {
  assert.deepEqual(Clipboard.normalizeEntry(" hello "), { type: "text", text: " hello " })
  assert.equal(Clipboard.normalizeEntry("   "), null)
  assert.equal(Clipboard.normalizeEntry(""), null)
  assert.equal(Clipboard.normalizeEntry(null), null)
  assert.equal(Clipboard.normalizeEntry(42), null)
  assert.deepEqual(Clipboard.normalizeEntry({ type: "text", text: "abc" }), { type: "text", text: "abc" })
  assert.deepEqual(Clipboard.normalizeEntry({ kind: "text", text: "alias" }), { type: "text", text: "alias" })
  assert.equal(Clipboard.normalizeEntry({ type: "text", text: "   " }), null)
  assert.equal(Clipboard.normalizeEntry({ type: "image", path: "" }), null)
  assert.equal(Clipboard.normalizeEntry({ type: "other", text: "x" }), null)
  assert.deepEqual(
    Clipboard.normalizeEntry({
      type: "image", path: "/tmp/shot.png", capturedAt: "Sunday 13:29", inode: "3675666", gen: 683
    }),
    { type: "image", path: "/tmp/shot.png", mime: "image/png", capturedAt: "Sunday 13:29", inode: "3675666", gen: 683 })
  assert.deepEqual(
    Clipboard.normalizeEntry({ type: "image", path: "/tmp/a.jpg", mime: "image/jpeg", inode: "nope", gen: "nan" }),
    { type: "image", path: "/tmp/a.jpg", mime: "image/jpeg" })
})

test("parses history files defensively", () => {
  assert.deepEqual(Clipboard.parseHistory(""), [])
  assert.deepEqual(Clipboard.parseHistory("not json"), [])
  assert.deepEqual(Clipboard.parseHistory('{"type":"text","text":"x"}'), [])
  assert.deepEqual(Clipboard.parseHistory("null"), [])
  const parsed = Clipboard.parseHistory(JSON.stringify([
    "plain text",
    { type: "text", text: "" },
    { type: "image", path: "/tmp/x.png" },
    { type: "bogus" },
    { type: "text", text: "second" }
  ]))
  assert.deepEqual(parsed, [
    { type: "text", text: "plain text" },
    { type: "image", path: "/tmp/x.png", mime: "image/png" },
    { type: "text", text: "second" }
  ])
  assert.equal(Clipboard.entryKey(parsed[0]), "text:plain text")
  assert.equal(Clipboard.entryKey(parsed[1]), "image:/tmp/x.png")
  assert.equal(Clipboard.entryKey(null), "")
})

test("adds entries at the head without duplicates and honors the limit", () => {
  let history = Clipboard.addEntry([], "one", 10)
  history = Clipboard.addEntry(history, "two", 10)
  assert.deepEqual(history.map(e => e.text), ["two", "one"])
  history = Clipboard.addEntry(history, "one", 10)
  assert.deepEqual(history.map(e => e.text), ["one", "two"])
  assert.deepEqual(Clipboard.addEntry(history, "three", 2).map(e => e.text), ["three", "one"])
  assert.deepEqual(Clipboard.addEntry(history, "x", 0), [])
  assert.deepEqual(Clipboard.addEntry(history, "", 10).map(e => e.text), ["one", "two"])

  const imageA = { type: "image", path: "/tmp/a.png", gen: 10, inode: "5" }
  const imageB = { type: "image", path: "/tmp/a.png", gen: 5, inode: "4" }
  const withImage = Clipboard.addEntry([imageA], imageB, 10)
  assert.equal(withImage.length, 1)
  assert.equal(withImage[0].gen, 10)
  assert.equal(withImage[0].inode, "5")
})

test("removes and clears entries without mutating the input", () => {
  const history = [{ type: "text", text: "a" }, { type: "text", text: "b" }]
  const removed = Clipboard.removeEntryAt(history, 0)
  assert.deepEqual(removed.map(e => e.text), ["b"])
  assert.deepEqual(history.map(e => e.text), ["a", "b"])
  for (const bad of [-1, 2, "x", NaN, undefined]) {
    const same = Clipboard.removeEntryAt(history, bad)
    assert.deepEqual(same.map(e => e.text), ["a", "b"])
    assert.notEqual(same, history)
  }
  assert.deepEqual(Clipboard.clearHistory(), [])
})

test("matches clipboard entries by content identity for deletion confirmations", () => {
  const image = { type: "image", path: "/tmp/a.png", inode: "5", gen: 2 }
  assert.equal(Clipboard.sameEntry({ type: "text", text: "same text" }, { type: "text", text: "same text" }), true)
  assert.equal(Clipboard.sameEntry(" kept ", { type: "text", text: " kept " }), true)
  assert.equal(Clipboard.sameEntry({ type: "text", text: "a" }, { type: "text", text: "b" }), false)
  assert.equal(Clipboard.sameEntry({ type: "text", text: "a" }, image), false)
  assert.equal(Clipboard.sameEntry(image, { type: "image", path: "/tmp/a.png", inode: "5", gen: 2, mime: "image/jpeg" }), true)
  assert.equal(Clipboard.sameEntry(image, { type: "image", path: "/tmp/a.png", inode: "6", gen: 2 }), false)
  assert.equal(Clipboard.sameEntry(image, { type: "image", path: "/tmp/a.png", inode: "5", gen: 3 }), false)
  assert.equal(Clipboard.sameEntry(image, { type: "image", path: "/tmp/b.png", inode: "5", gen: 2 }), false)
  assert.equal(Clipboard.sameEntry(image, { type: "image", path: "/tmp/a.png" }), false)
  assert.equal(Clipboard.sameEntry(null, image), false)

  const history = [{ type: "text", text: "a" }, image, { type: "text", text: "b" }]
  assert.equal(Clipboard.findEntryIndex(history, { type: "text", text: "b" }), 2)
  assert.equal(Clipboard.findEntryIndex(history, { type: "image", path: "/tmp/a.png", inode: "5", gen: 2 }), 1)
  assert.equal(Clipboard.findEntryIndex(history, { type: "text", text: "gone" }), -1)
  assert.equal(Clipboard.findEntryIndex(history, { type: "image", path: "/tmp/a.png", inode: "9", gen: 2 }), -1)
  assert.equal(Clipboard.findEntryIndex(history, null), -1)
  assert.equal(Clipboard.findEntryIndex(null, image), -1)
})

test("finds removed clipboard images and defends the image directory", () => {
  const dir = "/state/omarchy/clipboard-images"
  const previous = [
    { type: "image", path: dir + "/a.png", inode: "1" },
    { type: "image", path: dir + "/a.png", inode: "1" },
    { type: "image", path: dir + "/b.png", inode: "2" },
    { type: "image", path: dir + "/c.png", inode: "3" },
    { type: "image", path: "/other/d.png", inode: "4" },
    { type: "image", path: dir + "/e.png" },
    { type: "text", text: "not an image" }
  ]
  const next = [
    { type: "image", path: dir + "/a.png", inode: "1" }
  ]
  assert.deepEqual(Clipboard.removedImageEntries(previous, next, dir + "/"), [
    { path: dir + "/b.png", inode: "2" },
    { path: dir + "/c.png", inode: "3" }
  ])
  assert.deepEqual(Clipboard.removedImageEntries(previous, next, ""), [])
  assert.deepEqual(Clipboard.removedImageEntries(previous, previous, dir), [])
  assert.deepEqual(Clipboard.removedImageEntries(previous, [], dir), [
    { path: dir + "/a.png", inode: "1" },
    { path: dir + "/b.png", inode: "2" },
    { path: dir + "/c.png", inode: "3" }
  ])
  assert.deepEqual(Clipboard.removedImageEntries([
    { type: "image", path: dir + "/../secret.png", inode: "9" },
    { type: "image", path: dir + "/sub/x.png", inode: "8" }
  ], [], dir), [])
})

test("decodes file URI lists and previews text, files and images", () => {
  const single = { type: "text", text: "file:///home/kushal/My%20Docs/report.pdf" }
  assert.deepEqual(Clipboard.filePaths(single), ["/home/kushal/My Docs/report.pdf"])
  assert.equal(Clipboard.previewText(single), "report.pdf")
  assert.equal(Clipboard.fullText(single), "/home/kushal/My Docs/report.pdf")
  assert.equal(Clipboard.fileEntryText(single), "report.pdf")

  const list = {
    type: "text",
    text: "file:///home/a/one.txt\r\nfile://localhost/tmp/two%20words.txt\nnot-a-uri"
  }
  assert.deepEqual(Clipboard.filePaths(list), ["/home/a/one.txt", "/tmp/two words.txt"])
  assert.equal(Clipboard.previewText(list), "2 files")
  assert.equal(Clipboard.fullText(list), "/home/a/one.txt\n/tmp/two words.txt")
  assert.equal(
    Clipboard.fileEntryText(list, undefined, (key, count, fallback) => {
      assert.equal(key, "clipboard.files")
      assert.equal(count, 2)
      return "deux fichiers %1"
    }, () => "deux"),
    "deux fichiers deux")

  const badPercent = { type: "text", text: "file:///tmp/%ZZ" }
  assert.deepEqual(Clipboard.filePaths(badPercent), ["/tmp/%ZZ"])

  assert.equal(Clipboard.previewText({ type: "text", text: "  hello\n  world\tagain " }), "hello world again")
  assert.equal(Clipboard.previewText({ type: "image", path: "/tmp/a.png", capturedAt: "Sunday 13:29" }), "Screenshot from Sunday 13:29")
  assert.equal(Clipboard.previewText({ type: "image", path: "/tmp/a.jpg", mime: "image/jpeg", capturedAt: "Sunday 09:00" }), "Image from Sunday 09:00")
  assert.equal(Clipboard.previewText({ type: "image", path: "/tmp/a.png", mime: "image/png" }), "Image")
})

test("searches every history entry across content and file names", () => {
  const history = []
  for (let i = 0; i < 80; i++) history.push({ type: "text", text: "entry number " + i })
  history.push({ type: "text", text: "file:///home/kushal/My%20Docs/needle%20notes.txt" })
  history.push({ type: "image", path: "/tmp/shot.png", mime: "image/png", capturedAt: "Monday 10:15" })

  const byIndex = Clipboard.displayRows(history, "entry number 70", 500)
  assert.equal(byIndex.length, 1)
  assert.equal(byIndex[0].index, 70)
  assert.equal(byIndex[0].entryType, "text")

  const byFile = Clipboard.displayRows(history, "needle notes", 500)
  assert.equal(byFile.length, 1)
  assert.equal(byFile[0].entryType, "file")
  assert.equal(byFile[0].path, "/home/kushal/My Docs/needle notes.txt")
  assert.equal(byFile[0].previewText, "needle notes.txt")
  assert.equal(byFile[0].previewImage, "")

  const byImage = Clipboard.displayRows(history, "monday", 500)
  assert.equal(byImage.length, 1)
  assert.equal(byImage[0].entryType, "image")
  assert.equal(byImage[0].previewImage, "/tmp/shot.png")
  assert.equal(byImage[0].path, "/tmp/shot.png")
  assert.equal(byImage[0].mime, "image/png")
  assert.equal(byImage[0].previewText, "Screenshot from Monday 10:15")

  assert.equal(Clipboard.displayRows(history, "", 500).length, 82)
  assert.equal(Clipboard.displayRows(history, "number 1", 3).length, 3)
  assert.deepEqual(Clipboard.displayRows(history, "zzz", 500), [])
  assert.deepEqual(Clipboard.displayRows(null, "x", 10), [])
})

test("detects file types and localizes labels", () => {
  const rows = Clipboard.displayRows([
    { type: "text", text: "hello" },
    { type: "text", text: "file:///tmp/pic.png" },
    { type: "text", text: "file:///tmp/a.txt\nfile:///tmp/b.txt" },
    { type: "image", path: "/tmp/shot.png", mime: "image/png" }
  ], "", 10, (key, fallback) => key == "clipboard.kindImage" ? "Bild" : fallback, undefined, v => String(v))
  assert.equal(rows[0].detailText, "Text")
  assert.equal(rows[1].entryType, "file")
  assert.equal(rows[1].previewImage, "/tmp/pic.png")
  assert.equal(rows[1].detailText, "File")
  assert.equal(rows[2].entryType, "file")
  assert.equal(rows[2].detailText, "Files")
  assert.equal(rows[3].detailText, "Bild · PNG")
})

test("caps huge display entries without losing the history index", () => {
  const huge = "a".repeat(9000) + "\n" + "tail"
  const history = [
    { type: "text", text: huge },
    { type: "text", text: "file:///tmp/ok\nfile:///tmp/also-ok" }
  ]
  const rows = Clipboard.displayRows(history, "", 10)
  assert.equal(rows[0].fullText.length, 8192)
  assert.equal(rows[0].index, 0)
  const fileRows = Clipboard.displayRows(history, "also-ok", 10)
  assert.equal(fileRows.length, 1)
  assert.equal(fileRows[0].index, 1)
  assert.equal(rows[0].previewText, "a".repeat(8192))
})

test("prunes only tombstoned entries and revives a recopied head entry", () => {
  const original = { "text:gone": true, "text:keep": false }
  const copy = Clipboard.copyTombstones(original)
  assert.deepEqual(copy, { "text:gone": true })
  copy["text:other"] = true
  assert.equal(original["text:other"], undefined)

  assert.deepEqual(Clipboard.tombstoneKeys([
    { type: "text", text: "a" },
    { type: "image", path: "/tmp/x.png" },
    42
  ]), { "text:a": true, "image:/tmp/x.png": true })

  const tombstones = { "text:a": true, "text:b": true }
  const stockRewrite = Clipboard.reconcileIncoming([
    { type: "text", text: "new" },
    { type: "text", text: "a" },
    { type: "text", text: "c" }
  ], tombstones)
  assert.deepEqual(stockRewrite.history.map(e => e.text), ["new", "c"])
  assert.equal(stockRewrite.changed, true)
  assert.deepEqual(stockRewrite.tombstones, { "text:a": true, "text:b": true })

  const recopy = Clipboard.reconcileIncoming([
    { type: "text", text: "a" },
    { type: "text", text: "c" },
    { type: "text", text: "b" }
  ], tombstones)
  assert.deepEqual(recopy.history.map(e => e.text), ["a", "c"])
  assert.equal(recopy.changed, true)
  assert.deepEqual(recopy.tombstones, { "text:b": true })

  const clean = Clipboard.reconcileIncoming([{ type: "text", text: "hello" }], tombstones)
  assert.deepEqual(clean.history.map(e => e.text), ["hello"])
  assert.equal(clean.changed, false)
  assert.deepEqual(clean.tombstones, { "text:a": true, "text:b": true })

  const empty = Clipboard.reconcileIncoming([], tombstones)
  assert.deepEqual(empty.history, [])
  assert.deepEqual(empty.tombstones, tombstones)
  assert.equal(empty.changed, false)
})

test("ships clipboard strings in the English catalog", () => {
  const catalog = JSON.parse(readFileSync(join(__dirname, "..", "i18n", "en.json"), "utf8"))
  for (const key of [
    "clipboard.title", "clipboard.loading", "clipboard.none", "clipboard.empty",
    "clipboard.noMatches", "clipboard.search", "clipboard.clearHistory",
    "clipboard.deleteHistory", "clipboard.confirmClear", "clipboard.cancel",
    "clipboard.paste", "clipboard.copy", "clipboard.open", "clipboard.delete",
    "clipboard.image", "clipboard.screenshotFrom", "clipboard.imageFrom",
    "clipboard.kindText", "clipboard.kindImage", "clipboard.kindFile", "clipboard.kindFiles"
  ]) {
    assert.equal(typeof catalog[key], "string", key)
    assert.ok(catalog[key].length > 0, key)
  }
  for (const key of ["clipboard.entries", "clipboard.matches", "clipboard.files"]) {
    assert.equal(typeof catalog[key].one, "string", key)
    assert.equal(typeof catalog[key].other, "string", key)
  }
})
