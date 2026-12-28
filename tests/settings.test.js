const test = require("node:test")
const assert = require("node:assert/strict")
const Settings = require("../Settings.js")

test("fills a bare entry from the cache after disable/re-enable", () => {
  const result = Settings.fill(
    { id: "io.github.kushalmeghani1644.island" },
    { lyrics: true, weather: true, opacity: 0.7 })
  assert.deepEqual(result.settings, { lyrics: true, weather: true, opacity: 0.7 })
  assert.deepEqual(result.cache, { lyrics: true, weather: true, opacity: 0.7 })
  assert.deepEqual(result.missing, { lyrics: true, weather: true, opacity: 0.7 })
})

test("an explicit entry value wins and updates the cache", () => {
  const result = Settings.fill(
    { id: "p", lyrics: false },
    { lyrics: true, weather: true })
  assert.deepEqual(result.settings, { lyrics: false, weather: true })
  assert.deepEqual(result.cache, { lyrics: false, weather: true })
  assert.deepEqual(result.missing, { weather: true })
})

test("a normal entry needs no cache and nothing written back", () => {
  const result = Settings.fill(
    { id: "p", lyrics: true, opacity: 0.5 },
    {})
  assert.deepEqual(result.settings, { lyrics: true, opacity: 0.5 })
  assert.deepEqual(result.cache, { lyrics: true, opacity: 0.5 })
  assert.equal(result.missing, null)
})

test("a complete entry with a matching cache writes nothing back", () => {
  const result = Settings.fill(
    { id: "p", lyrics: true },
    { lyrics: true })
  assert.deepEqual(result.settings, { lyrics: true })
  assert.equal(result.missing, null)
})

test("no entry (disabled) keeps the cache for the next enable", () => {
  const result = Settings.fill(null, { lyrics: true })
  assert.deepEqual(result.settings, {})
  assert.deepEqual(result.cache, { lyrics: true })
  assert.equal(result.missing, null)
})

test("ids are never settings and inputs are not mutated", () => {
  const entry = { id: "p", lyrics: true }
  const saved = { id: "ignored", weather: true }
  const result = Settings.fill(entry, saved)
  assert.deepEqual(entry, { id: "p", lyrics: true })
  assert.deepEqual(saved, { id: "ignored", weather: true })
  assert.deepEqual(result.settings, { lyrics: true, weather: true })
  assert.equal(result.cache.id, undefined)
})

test("nested values survive the round trip", () => {
  const clocks = [{ label: "NYC", tz: "America/New_York" }]
  const first = Settings.fill({ id: "p", clocks }, {})
  const second = Settings.fill({ id: "p" }, first.cache)
  assert.deepEqual(second.settings, { clocks })
  assert.deepEqual(second.missing, { clocks })
})

test("non-records never become settings", () => {
  for (const value of [undefined, null, "x", 3, [], true]) {
    const result = Settings.fill(value, value)
    assert.deepEqual(result.settings, {})
    assert.deepEqual(result.cache, {})
    assert.equal(result.missing, null)
  }
})

test("lyrics are opt-in and only an explicit true enables them", () => {
  assert.equal(Settings.lyricsEnabled({}), false)
  assert.equal(Settings.lyricsEnabled({ id: "p" }), false)
  assert.equal(Settings.lyricsEnabled({ lyrics: true }), true)
  assert.equal(Settings.lyricsEnabled({ lyrics: false }), false)
  assert.equal(Settings.lyricsEnabled({ lyrics: "true" }), false)
  assert.equal(Settings.lyricsEnabled({ lyrics: 1 }), false)
  for (const value of [undefined, null, "x", 3, [], true]) {
    assert.equal(Settings.lyricsEnabled(value), false)
  }
})

test("automatic terminal clipboard writes are opt-in only", () => {
  assert.equal(Settings.terminalClipboardWritesEnabled({}), false)
  assert.equal(Settings.terminalClipboardWritesEnabled({ id: "p" }), false)
  assert.equal(Settings.terminalClipboardWritesEnabled({ terminalClipboardWrites: true }), true)
  assert.equal(Settings.terminalClipboardWritesEnabled({ terminalClipboardWrites: false }), false)
  assert.equal(Settings.terminalClipboardWritesEnabled({ terminalClipboardWrites: "true" }), false)
  assert.equal(Settings.terminalClipboardWritesEnabled({ terminalClipboardWrites: 1 }), false)
  for (const value of [undefined, null, "x", 3, [], true]) {
    assert.equal(Settings.terminalClipboardWritesEnabled(value), false)
  }
})

test("Liquid Glass is opt-in and only an explicit true enables it", () => {
  assert.equal(Settings.liquidGlassEnabled({}), false)
  assert.equal(Settings.liquidGlassEnabled({ id: "p" }), false)
  assert.equal(Settings.liquidGlassEnabled({ liquidGlass: true }), true)
  assert.equal(Settings.liquidGlassEnabled({ liquidGlass: false }), false)
  assert.equal(Settings.liquidGlassEnabled({ liquidGlass: "true" }), false)
  assert.equal(Settings.liquidGlassEnabled({ liquidGlass: 1 }), false)
  for (const value of [undefined, null, "x", 3, [], true]) {
    assert.equal(Settings.liquidGlassEnabled(value), false)
  }
})

test("the pill defaults to 100% opaque black and Liquid Glass locks 30%", () => {
  assert.equal(Settings.bodyOpacity({}, -1, false), 1)
  assert.equal(Settings.bodyOpacity({ id: "p" }, -1, false), 1)
  assert.equal(Settings.bodyOpacity({ opacity: 0.7 }, -1, false), 0.7)
  assert.equal(Settings.bodyOpacity({ opacity: 0.1 }, -1, false), 0.3)
  assert.equal(Settings.bodyOpacity({ opacity: 2 }, -1, false), 1)
  assert.equal(Settings.bodyOpacity({ opacity: "bad" }, -1, false), 1)
  assert.equal(Settings.bodyOpacity({ opacity: 0.4 }, 0.55, false), 0.55)
  assert.equal(Settings.bodyOpacity({ opacity: 0.9 }, -1, true), 0.3)
  assert.equal(Settings.bodyOpacity({ opacity: 0.9 }, 0.6, true), 0.3)
  assert.equal(Settings.bodyOpacity({}, -1, true), 0.3)
})
