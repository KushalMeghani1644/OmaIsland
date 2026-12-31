const test = require("node:test")
const assert = require("node:assert/strict")
const { readFileSync } = require("node:fs")
const { join } = require("node:path")
const vm = require("node:vm")

const source = readFileSync(join(__dirname, "..", "IslandCore.js"), "utf8").replace(/^\.pragma library\r?\n/, "")
const Core = vm.runInNewContext(`${source}
;({
  pillActionWidth,
  pillNotificationLayout,
  pillVolumeLayout,
  pillPowerLayout,
  pillBadgeLayout,
  pillCompactLayout,
  pillNowHeight,
  pillFooterHeight,
  pillControlsHeight,
  pillSystemHeight
})`, { console })

const roleWidths = {
  base: 8,
  body: 7,
  title: 9,
  action: 6,
  glyph: 10,
  badgeGlyph: 18,
  workspace: 13,
  caps: 9,
  powerPct: 12,
  powerSub: 6
}

function measure(role, text) {
  return String(text === undefined || text === null ? "" : text).length * (roleWidths[role] || 0)
}

test("notification width fits the title, body and action buttons instead of a fixed width", () => {
  const actions = [{ label: "Open", index: 0 }, { label: "Edit", index: 1 }]
  const layout = Core.pillNotificationLayout(measure, actions, "Screenshot saved and copied", "686 x 20 · 7.5 kB")
  assert.equal(layout.actionWidths.length, 2)
  assert.equal(layout.actionWidths[0], 48)
  assert.equal(layout.actionWidths[1], 48)
  assert.equal(layout.columnWidth, 27 * 9)
  assert.equal(layout.width, 18 + 14 + 38 + 28 + 12 * 2 + 12 + (48 + 48 + 6) + 27 * 9)
  assert.ok(layout.width < 540, "short notification should shrink below the old fixed width")
})

test("notification width caps long copy at the max card width and elides in the column cap", () => {
  const actions = [{ label: "Open", index: 0 }, { label: "Edit", index: 1 }]
  const layout = Core.pillNotificationLayout(measure, actions, "A very long notification title ".repeat(5), "body ".repeat(30))
  assert.equal(layout.width, 540)
  assert.equal(layout.columnWidth, 540 - (18 + 14 + 38 + 28 + 36 + 102))
})

test("notification width hides the action gap when there are no actions and handles overflow and missing inputs", () => {
  const plain = Core.pillNotificationLayout(measure, [], "Hi", "")
  assert.equal(plain.hasActions, false)
  assert.equal(plain.actionRowWidth, 0)
  assert.equal(plain.width, 18 + 14 + 38 + 28 + 24 + 18)

  const one = Core.pillNotificationLayout(measure, [{ label: "OK" }], "Hi", "")
  assert.equal(one.width, 18 + 14 + 38 + 28 + 24 + 12 + 48 + 18)

  const many = Core.pillNotificationLayout(measure, [{ label: "Open" }, { label: "Edit" }, { label: "Ignore" }], "Hi", "")
  assert.equal(many.actionRowWidth, 48 + 48 + 6 + 6 + 48)
  assert.equal(Core.pillActionWidth(measure, "A very long action label"), 76)
  assert.doesNotThrow(() => Core.pillNotificationLayout(measure, null, null, null))
})

test("volume width follows the value label while keeping the slider size stable", () => {
  const pct = Core.pillVolumeLayout(measure, "75%")
  assert.equal(pct.valueWidth, 24)
  assert.equal(pct.sliderWidth, 124)
  assert.equal(pct.width, 20 * 2 + 24 + 12 + 124 + 12 + 24)
  const muted = Core.pillVolumeLayout(measure, "Muted")
  assert.ok(muted.width > pct.width)
  assert.equal(muted.width, pct.width + (5 - 3) * 8)
})

test("power takeover width follows the percentage, title and subtitle", () => {
  const short = Core.pillPowerLayout(measure, "85%", "Charging", "1h 5m")
  assert.equal(short.pctWidth, 36)
  assert.equal(short.columnWidth, 8 * 9)
  assert.equal(short.width, 24 * 2 + 42 + 12 + 36 + 12 + 72)
  const full = Core.pillPowerLayout(measure, "100%", "Fully charged", "")
  assert.equal(full.pctWidth, 48)
  assert.equal(full.columnWidth, 13 * 9)
  assert.ok(full.width > short.width)
  const capped = Core.pillPowerLayout(measure, "100%", "Long ".repeat(30), "Long ".repeat(30))
  assert.equal(capped.columnWidth, 200)
  assert.equal(capped.width, 24 * 2 + 42 + 12 + 48 + 12 + 200)
})

test("workspace and caps takeovers shrink to their glyph and title", () => {
  const workspace = Core.pillBadgeLayout(measure, "workspace", "dev", "W")
  assert.equal(workspace.glyphWidth, 18)
  assert.equal(workspace.titleWidth, 39)
  assert.equal(workspace.width, 20 * 2 + 18 + 10 + 39)

  const caps = Core.pillBadgeLayout(measure, "caps", "Caps Lock Off", "C")
  assert.equal(caps.titleWidth, 13 * 9)
  assert.equal(caps.width, 20 * 2 + 18 + 10 + 13 * 9)

  const long = Core.pillBadgeLayout(measure, "workspace", "very-long-workspace-name-here", "W")
  assert.equal(long.titleWidth, 260)
  assert.equal(long.width, 20 * 2 + 18 + 10 + 260)
})

test("compact pill width measures the clock, media title, terminal chip and status glyphs", () => {
  const clockOnly = Core.pillCompactLayout(measure, { hasMedia: false, clockText: "10:30 AM" })
  assert.equal(clockOnly.contentWidth, 8 * 8)
  assert.equal(clockOnly.width, 8 * 8 + 18 * 2)

  const shortMedia = Core.pillCompactLayout(measure, { hasMedia: true, clockText: "10:30 AM", mediaTitle: "Song" })
  const longMedia = Core.pillCompactLayout(measure, { hasMedia: true, clockText: "10:30 AM", mediaTitle: "A much longer track title that elides" })
  assert.equal(shortMedia.contentWidth, 16 + 8 * 8 + 4 * 7 + 10 * 2)
  assert.equal(longMedia.contentWidth, 16 + 8 * 8 + 90 + 10 * 2)
  assert.ok(longMedia.width > shortMedia.width)

  const withExtras = Core.pillCompactLayout(measure, {
    hasMedia: false,
    clockText: "10:30 AM",
    terminalChip: true,
    privacyGlyphs: ["M"],
    statusGlyphs: ["D", "R"]
  })
  assert.equal(withExtras.contentWidth, 8 * 8 + 18 + 10 * 3 + 10 * 4)
  assert.equal(withExtras.width, withExtras.contentWidth + 18 * 2)
})

test("Now Playing card height reserves the shared tab bar and shrinks without media", () => {
  assert.equal(Core.pillNowHeight({ hasMedia: true }), 214)
  assert.equal(Core.pillNowHeight({ hasMedia: false }), 170)
  assert.equal(Core.pillNowHeight(), 170)
  assert.equal(Core.pillNowHeight(null), 170)
})

test("footer chip height wraps after twelve chips per row with six-pixel gaps", () => {
  assert.equal(Core.pillFooterHeight({ chips: 0 }), 26)
  assert.equal(Core.pillFooterHeight({ chips: 12 }), 26)
  assert.equal(Core.pillFooterHeight({ chips: 13 }), 58)
  assert.equal(Core.pillFooterHeight({ chips: 25 }), 90)
  assert.equal(Core.pillFooterHeight(4), 26)
  assert.equal(Core.pillFooterHeight({ chips: 4, perRow: 2 }), 58)
  assert.doesNotThrow(() => Core.pillFooterHeight(null))
})

test("Audio controls height follows its sliders, wrapped footer chips, accordion and tab bar", () => {
  // One output slider + minimum footer row + padding, gaps and tab bar.
  assert.equal(Core.pillControlsHeight(), 166)
  const live = Core.pillControlsHeight({ hasSource: true, brightness: true, footerCount: 0, widgetCount: 4, tray: false })
  // Three slider rows (112) + one footer row (26) + chrome (92).
  assert.equal(live, 230)

  const withoutMic = Core.pillControlsHeight({ hasSource: false, brightness: true, footerCount: 0, widgetCount: 4, tray: false })
  // Two slider rows (80).
  assert.equal(withoutMic, 198)
  assert.ok(withoutMic < live)

  const oneRow = Core.pillControlsHeight({ hasSource: false, brightness: false, footerCount: 0, widgetCount: 12, tray: false })
  const twoRows = Core.pillControlsHeight({ hasSource: false, brightness: false, footerCount: 0, widgetCount: 13, tray: false })
  assert.equal(oneRow, 166)
  assert.equal(twoRows, 198)

  const full = Core.pillControlsHeight({ hasSource: true, brightness: true, footerCount: 1, widgetCount: 13, trayCount: 1 })
  assert.equal(full, 262)
  assert.equal(Core.pillControlsHeight({ hasSource: true, brightness: true, footerHeight: 58 }), 262)
  assert.equal(Core.pillControlsHeight({ hasSource: true, brightness: true, footerHeight: 58, moreOpen: true }), 262 + 154)
  assert.doesNotThrow(() => Core.pillControlsHeight(null))
})

test("System card height includes stats, opacity and glass controls and the optional accordion", () => {
  assert.equal(Core.pillSystemHeight(), 308)
  assert.equal(Core.pillSystemHeight({ moreOpen: false }), 308)
  assert.equal(Core.pillSystemHeight({ moreOpen: true }), 460)
  assert.equal(Core.pillSystemHeight(null), 308)
})
