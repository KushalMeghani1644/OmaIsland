const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const vm = require("node:vm")
const Settings = require("../Settings.js")

const source = readFileSync(join(__dirname, "..", "IslandCore.js"), "utf8").replace(/^\.pragma library\r?\n/, "")
const Core = vm.runInNewContext(`${source}
;({
  saveLiquidGlass,
  toggleLiquidGlass,
  saveOpacity
})`, { console })

function harness(settings) {
  const writes = []
  const root = {
    pluginId: "io.github.kushalmeghani1644.island",
    settings: settings || {},
    dragOpacity: 0.4,
    shell: {
      updateEntryInline(id, entry) {
        writes.push({ id, entry: JSON.parse(JSON.stringify(entry)) })
        return true
      }
    }
  }
  return { root, writes, env: { Settings } }
}

test("enabling Liquid Glass saves 30% opacity and keeps other settings", () => {
  const { root, writes, env } = harness({ lyrics: true, opacity: 0.8, weather: false })
  assert.equal(Core.saveLiquidGlass(root, env, true), "on")
  assert.equal(root.settings.liquidGlass, true)
  assert.equal(root.settings.opacity, 0.3)
  assert.equal(root.settings.lyrics, true)
  assert.equal(root.settings.weather, false)
  assert.equal(root.dragOpacity, -1)
  assert.equal(writes.length, 1)
  assert.equal(writes[0].id, root.pluginId)
  assert.deepEqual(writes[0].entry, {
    id: root.pluginId,
    lyrics: true,
    opacity: 0.3,
    weather: false,
    liquidGlass: true
  })
})

test("disabling Liquid Glass returns to an opaque black pill", () => {
  const { root, writes, env } = harness({ lyrics: true, liquidGlass: true, opacity: 0.3 })
  assert.equal(Core.saveLiquidGlass(root, env, false), "off")
  assert.equal(root.settings.liquidGlass, false)
  assert.equal(root.settings.opacity, 1)
  assert.equal(root.settings.lyrics, true)
  assert.equal(writes[0].entry.opacity, 1)
  assert.equal(writes[0].entry.liquidGlass, false)
})

test("toggle flips Liquid Glass on and off", () => {
  const { root, env } = harness({ lyrics: true })
  assert.equal(Core.toggleLiquidGlass(root, env), "on")
  assert.equal(root.settings.liquidGlass, true)
  assert.equal(root.settings.opacity, 0.3)
  assert.equal(Core.toggleLiquidGlass(root, env), "off")
  assert.equal(root.settings.liquidGlass, false)
  assert.equal(root.settings.opacity, 1)
})

test("opacity changes stay locked at 30% while Liquid Glass is on", () => {
  const { root, writes, env } = harness({ liquidGlass: true, opacity: 0.3 })
  Core.saveOpacity(root, env, 0.9)
  assert.equal(root.settings.opacity, 0.3)
  assert.equal(writes[0].entry.opacity, 0.3)
})

test("the opacity slider still works on the black pill", () => {
  const { root, writes, env } = harness({ opacity: 1 })
  Core.saveOpacity(root, env, 0.62)
  assert.equal(root.settings.opacity, 0.62)
  assert.equal(writes[0].entry.opacity, 0.62)
})
