const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const Confirm = require("../ConfirmModel.js")

test("classifies direct Omarchy system actions as destructive", () => {
  assert.equal(Confirm.classifyCommand("omarchy-system shutdown"), "shutdown")
  assert.equal(Confirm.classifyCommand("omarchy-system reboot"), "reboot")
  assert.equal(Confirm.classifyCommand("omarchy-system firmware"), "firmware")
  assert.equal(Confirm.classifyCommand("omarchy-system logout"), "logout")
  assert.equal(Confirm.classifyCommand("omarchy system shutdown"), "shutdown")
  assert.equal(Confirm.classifyCommand("omarchy system reboot"), "reboot")
  assert.equal(Confirm.classifyCommand("omarchy system lock"), "")
  assert.equal(Confirm.classifyCommand("omarchy-system-lock"), "")
})

test("classifies systemd and session power commands", () => {
  assert.equal(Confirm.classifyCommand("systemctl suspend"), "suspend")
  assert.equal(Confirm.classifyCommand("systemctl hibernate"), "hibernate")
  assert.equal(Confirm.classifyCommand("systemctl poweroff"), "shutdown")
  assert.equal(Confirm.classifyCommand("systemctl reboot"), "reboot")
  assert.equal(Confirm.classifyCommand("systemctl reboot --firmware-setup"), "firmware")
  assert.equal(Confirm.classifyCommand("systemctl suspend-then-hibernate"), "suspend")
  assert.equal(Confirm.classifyCommand("systemctl status"), "")
  assert.equal(Confirm.classifyCommand("shutdown -r now"), "reboot")
  assert.equal(Confirm.classifyCommand("shutdown now"), "shutdown")
  assert.equal(Confirm.classifyCommand("uwsm stop"), "logout")
  assert.equal(Confirm.classifyCommand("loginctl terminate-session 1"), "logout")
})

test("unwraps shells, env, sudo and terminal launchers", () => {
  assert.equal(Confirm.classifyCommand('bash -lc "omarchy-system reboot"'), "reboot")
  assert.equal(Confirm.classifyCommand("env FOO=1 sudo omarchy-system shutdown"), "shutdown")
  assert.equal(
    Confirm.classifyCommand("omarchy-launch-floating-terminal-with-presentation omarchy-system-factory-reset"),
    "factoryReset"
  )
  assert.equal(Confirm.classifyCommand("omarchy setup factory reset"), "factoryReset")
  assert.equal(Confirm.classifyCommand("omarchy-snapshot boot my-snapshot"), "snapshot")
  assert.equal(
    Confirm.classifyCommand("omarchy-launch-floating-terminal-with-presentation 'omarchy-snapshot restore snap'"),
    "snapshot"
  )
})

test("ignores safe commands and mentions of destructive words in arguments", () => {
  assert.equal(Confirm.classifyCommand("echo shutdown"), "")
  assert.equal(Confirm.classifyCommand("omarchy menu clipboard"), "")
  assert.equal(Confirm.classifyCommand("omarchy-shell io.github.kushalmeghani1644.island menu clipboard"), "")
  assert.equal(Confirm.classifyCommand("omarchy system"), "")
  assert.equal(Confirm.classifyCommand(""), "")
  assert.equal(Confirm.classifyCommand(null), "")
})

test("classifies argv arrays and menu entries", () => {
  assert.equal(Confirm.classifyArgv(["omarchy", "system", "shutdown"]), "shutdown")
  assert.equal(Confirm.classifyArgv(["omarchy", "system", "lock"]), "")
  assert.equal(Confirm.classifyArgv(["omarchy-system", "reboot"]), "reboot")
  assert.equal(Confirm.classifyEntry({ action: "omarchy-system firmware" }), "firmware")
  assert.equal(Confirm.classifyEntry(null), "")
})

test("confirmation copy exists for every dialog kind", () => {
  const strings = JSON.parse(readFileSync(join(__dirname, "..", "i18n", "en.json"), "utf8"))
  const kinds = [
    "shutdown", "reboot", "firmware", "logout", "suspend",
    "hibernate", "factoryReset", "snapshot", "terminalKill",
    "processTerminate", "processForceKill", "generic"
  ]
  for (const kind of kinds) {
    for (const field of ["title", "body", "action"]) {
      const key = `confirm.${field}.${kind}`
      assert.equal(typeof strings[key], "string", `missing ${key}`)
      assert.ok(strings[key].trim().length > 0, `empty ${key}`)
    }
  }
  for (const key of [
    "confirm.cancel",
    "clipboard.deleteHistory", "clipboard.deleteEntry", "clipboard.deleteEntryBody",
    "clipboard.confirmClear", "clipboard.cancel", "clipboard.delete",
    "notifications.more", "notifications.title", "notifications.loading",
    "notifications.none", "notifications.empty", "notifications.noMatches",
    "notifications.search", "notifications.clear", "notifications.clearTitle",
    "notifications.clearBody", "notifications.clearAction", "notifications.cancel",
    "notifications.deleteTitle", "notifications.deleteBody", "notifications.deleteAction",
    "notifications.dismiss", "notifications.copyCode", "notifications.copyThisCode",
    "notifications.openLink", "notifications.dndOn", "notifications.dndOff",
    "notifications.liveHeader", "notifications.historyHeader"
  ]) {
    assert.equal(typeof strings[key], "string", `missing ${key}`)
    assert.ok(strings[key].trim().length > 0, `empty ${key}`)
  }
})
