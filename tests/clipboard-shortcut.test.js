const test = require("node:test")
const assert = require("node:assert/strict")
const Shortcut = require("../ClipboardShortcut.js")

const COMMAND = "omarchy-shell io.github.kushalmeghani1644.island menu clipboard"
const STOCK = JSON.stringify([
  { modmask: 64, key: "V", submap: "", description: "Universal paste", dispatcher: "function: 0x1", arg: "13" },
  { modmask: 68, key: "V", submap: "", description: "Clipboard manager", dispatcher: "HL.Dispatcher(global)", arg: "19" }
])
const OWN = JSON.stringify([
  { modmask: 68, key: "V", submap: "", description: "Clipboard history", dispatcher: "HL.Dispatcher(exec_cmd)", arg: "494" }
])

test("matches SUPER + CTRL + V as modmask 68 and key V", () => {
  assert.deepEqual(Shortcut.luaBinds(Shortcut.CHORD), { modmask: 68, key: "V" })
})

test("redirects only the stock clipboard manager binding", () => {
  const result = Shortcut.plan(STOCK, COMMAND, Shortcut.OWN_DESCRIPTION)
  assert.equal(result.action, "rebind")
  assert.equal(result.expression,
    'hl.unbind("SUPER + CTRL + V"); hl.bind("SUPER + CTRL + V", ' +
    'hl.dsp.exec_cmd("omarchy-shell io.github.kushalmeghani1644.island menu clipboard"), ' +
    '{ description = "Clipboard history" })')
})

test("leaves an existing pill binding alone so restarts do not rebind forever", () => {
  assert.equal(Shortcut.plan(OWN, COMMAND, Shortcut.OWN_DESCRIPTION).action, "already")
})

test("respects a custom binding on the same chord", () => {
  const custom = JSON.stringify([
    { modmask: 68, key: "V", submap: "", description: "My notes", dispatcher: "HL.Dispatcher(exec_cmd)", arg: "2" }
  ])
  assert.equal(Shortcut.plan(custom, COMMAND, Shortcut.OWN_DESCRIPTION).action, "custom")

  const mixed = JSON.stringify(JSON.parse(STOCK).concat(JSON.parse(custom)))
  assert.equal(Shortcut.plan(mixed, COMMAND, Shortcut.OWN_DESCRIPTION).action, "custom")
})

test("skips when the default bindings or the chord are disabled", () => {
  assert.equal(Shortcut.plan("[]", COMMAND, Shortcut.OWN_DESCRIPTION).action, "absent")
  assert.equal(Shortcut.plan("not json", COMMAND, Shortcut.OWN_DESCRIPTION).action, "invalid")
  assert.equal(Shortcut.plan("{}", COMMAND, Shortcut.OWN_DESCRIPTION).action, "invalid")
})

test("escapes Lua string literals", () => {
  assert.equal(Shortcut.luaString('a"b\\c\nd'), '"a\\"b\\\\c\\nd"')
})
