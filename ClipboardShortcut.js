// Runtime shortcut routing for the pill clipboard menu. Checks Hyprland's
// current binds so the stock clipboard-manager shortcut can be redirected
// without touching the user's Hyprland config, while leaving custom overrides
// alone.

var CHORD = "SUPER + CTRL + V"
var STOCK_DESCRIPTION = "Clipboard manager"
var OWN_DESCRIPTION = "Clipboard history"

function luaString(value) {
  return '"' + String(value)
    .replace(/\\/g, "\\\\")
    .replace(/"/g, '\\"')
    .replace(/\r/g, "\\r")
    .replace(/\n/g, "\\n") + '"'
}

function luaBinds(chord) {
  var parts = chord.split(" + ").map(function(part) { return part.trim().toLowerCase() })
  var mods = ["super", "ctrl", "alt", "shift"]
  var bits = []
  for (var i = 0; i < parts.length; i++) {
    if (mods.indexOf(parts[i]) !== -1) bits.push(parts[i])
  }
  var order = { shift: 1, ctrl: 4, alt: 8, super: 64 }
  var mask = 0
  for (var j = 0; j < bits.length; j++) mask += order[bits[j]]
  var key = parts[parts.length - 1].toUpperCase()
  return { modmask: mask, key: key }
}

function plan(raw, command, description) {
  var binds
  try {
    binds = JSON.parse(String(raw || ""))
  } catch (e) {
    return { action: "invalid", expression: "" }
  }
  if (!Array.isArray(binds)) return { action: "invalid", expression: "" }

  var chord = luaBinds(CHORD)
  var matches = binds.filter(function(bind) {
    return bind &&
      Number(bind.modmask) === chord.modmask &&
      String(bind.key || "").toUpperCase() === chord.key &&
      String(bind.submap || "") === ""
  })
  if (matches.length === 0) return { action: "absent", expression: "" }

  var ownDescription = String(description || OWN_DESCRIPTION)
  var own = matches.every(function(bind) {
    return String(bind.description || "") === ownDescription &&
      String(bind.dispatcher || "") === "HL.Dispatcher(exec_cmd)"
  })
  if (own) return { action: "already", expression: "" }

  var stock = matches.every(function(bind) {
    return String(bind.description || "") === STOCK_DESCRIPTION &&
      String(bind.dispatcher || "") === "HL.Dispatcher(global)"
  })
  if (!stock) return { action: "custom", expression: "" }

  var expression = "hl.unbind(" + luaString(CHORD) + "); " +
    "hl.bind(" + luaString(CHORD) + ", hl.dsp.exec_cmd(" + luaString(command) + "), " +
    "{ description = " + luaString(ownDescription) + " })"
  return { action: "rebind", expression: expression }
}

if (typeof module !== "undefined") {
  module.exports = {
    CHORD: CHORD,
    OWN_DESCRIPTION: OWN_DESCRIPTION,
    luaString: luaString,
    luaBinds: luaBinds,
    plan: plan
  }
}
