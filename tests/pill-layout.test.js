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
  pillIdleLayout,
  pillIdleHoverTarget,
  pillObstructed,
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

test("idle pill grows for media, charging and enabled toggles", () => {
  const compact = Core.pillIdleLayout(measure, { clockText: "10:30 AM" })
  assert.equal(compact.split, false)
  assert.equal(compact.primaryKind, "compact")
  assert.equal(compact.width, 8 * 8 + 18 * 2)
  assert.equal(compact.height, 32)

  const media = Core.pillIdleLayout(measure, { hasMedia: true, clockText: "10:30 AM", mediaTitle: "Song", mediaTime: "1:23 / 3:45" })
  assert.equal(media.split, false)
  assert.equal(media.primaryKind, "media")
  const items = media.segments[0].items
  assert.equal(items.map((item) => item.type).join(","), "clock,visualizer,title")
  assert.equal(items[1].width, 16)
  assert.equal(items[2].width, 4 * 7)
  assert.ok(media.width > compact.width)

  const longTitle = Core.pillIdleLayout(measure, { hasMedia: true, clockText: "10:30 AM", mediaTitle: "Long ".repeat(40) })
  const longTitleItem = longTitle.segments[0].items.find((item) => item.type === "title")
  assert.equal(longTitleItem.width, 96, "media title caps at 96px")

  const charging = Core.pillIdleLayout(measure, { charging: true, clockText: "10:30 AM", percentText: "85%" })
  assert.equal(charging.primaryKind, "charging")
  assert.equal(charging.segments[0].items.map((item) => item.type).join(","), "clock,chargeRing,percent")
  assert.equal(charging.segments[0].items[1].width, 24)
  assert.equal(charging.segments[0].items[2].width, 3 * 8)

  const toggles = Core.pillIdleLayout(measure, {
    clockText: "10:30 AM",
    toggleChips: [{ kind: "night", glyph: "N", label: "Night light" }, { kind: "awake", glyph: "W", label: "Stay awake" }],
    statusGlyphs: ["S"]
  })
  const toggleItems = toggles.segments[0].items.filter((item) => item.type === "toggleChip")
  assert.equal(toggleItems.length, 2)
  assert.equal(toggleItems[0].width, 14)
  assert.equal(toggleItems[1].width, 14)
  assert.ok(toggles.width > compact.width + toggleItems[0].width + toggleItems[1].width)
})

test("charging with media splits the media visualizer into a small side capsule", () => {
  const layout = Core.pillIdleLayout(measure, {
    charging: true,
    hasMedia: true,
    clockText: "10:30 AM",
    percentText: "85%",
    mediaTitle: "Song"
  })
  assert.equal(layout.split, true)
  assert.equal(layout.segments.length, 2)
  assert.equal(layout.segments[0].kind, "charging")
  assert.equal(layout.segments[1].kind, "mediaMini")
  assert.equal(layout.companionKind, "mediaMini")
  assert.equal(layout.segments[1].items.length, 1)
  assert.equal(layout.segments[1].items[0].type, "visualizer")
  assert.equal(layout.width, layout.primaryWidth + layout.companionWidth + layout.gap)
})

test("media splits into a single companion capsule for timer, terminal, or both", () => {
  const media = { hasMedia: true, clockText: "10:30 AM", mediaTitle: "Song", mediaTime: "0:42 / 3:10" }
  const timer = Core.pillIdleLayout(measure, { ...media, timer: true, timerText: "12:34" })
  assert.equal(timer.split, true)
  assert.equal(timer.segments.length, 2)
  assert.equal(timer.companionKind, "timer")
  assert.equal(timer.segments[1].items.map((item) => item.type).join(","), "timerGlyph,timerText")
  assert.equal(timer.width, timer.primaryWidth + timer.companionWidth + timer.gap)

  const terminal = Core.pillIdleLayout(measure, { ...media, terminal: true })
  assert.equal(terminal.split, true)
  assert.equal(terminal.segments.length, 2)
  assert.equal(terminal.companionKind, "terminal")
  assert.equal(terminal.segments[1].items.map((item) => item.type).join(","), "terminalGlyph")

  const both = Core.pillIdleLayout(measure, { ...media, timer: true, timerText: "12:34", terminal: true })
  assert.equal(both.split, true)
  assert.equal(both.segments.length, 2, "timer and terminal share one companion capsule")
  assert.equal(both.companionKind, "companion")
  assert.equal(both.companionItems.map((item) => item.type).join(","), "timerGlyph,timerText,terminalGlyph")
  assert.equal(both.width, both.primaryWidth + both.companionWidth + both.gap)

  const triple = Core.pillIdleLayout(measure, { ...media, charging: true, percentText: "90%", timer: true, timerText: "5:00", terminal: true })
  assert.equal(triple.segments.length, 2)
  assert.equal(triple.primaryKind, "charging")
  assert.equal(triple.companionKind, "companion")
  assert.equal(triple.companionItems.map((item) => item.type).join(","), "visualizer,timerGlyph,timerText,terminalGlyph")
})

test("idle split hover routing covers every charging/media/timer/terminal combination", () => {
  const targetForType = (type) => {
    if (type === "visualizer") return "media"
    if (type === "timerGlyph" || type === "timerText") return "timer"
    if (type === "terminalGlyph") return "terminal"
    throw new Error(`unexpected companion item ${type}`)
  }

  for (const charging of [false, true]) {
    for (const hasMedia of [false, true]) {
      for (const timer of [false, true]) {
        for (const terminal of [false, true]) {
          const layout = Core.pillIdleLayout(measure, {
            charging,
            hasMedia,
            timer,
            terminal,
            clockText: "10:30 AM",
            percentText: "85%",
            mediaTitle: "Song",
            timerText: timer ? "12:34" : ""
          })
          const label = `charging=${charging} media=${hasMedia} timer=${timer} terminal=${terminal}`
          const expectedPrimary = charging ? "charging" : hasMedia ? "media" : "compact"
          assert.equal(layout.primaryKind, expectedPrimary, label)
          assert.equal(layout.split, layout.companionItems.length > 0, label)

          // Primary capsule always opens the main expanded pill menu.
          assert.equal(Core.pillIdleHoverTarget(layout, layout.primaryWidth / 2), "main", `${label} main center`)
          assert.equal(Core.pillIdleHoverTarget(layout, 0), "main", `${label} main left edge`)
          assert.equal(Core.pillIdleHoverTarget(layout, layout.primaryWidth), "main", `${label} main right edge`)

          if (!layout.split) {
            assert.equal(Core.pillIdleHoverTarget(layout, layout.primaryWidth + 20), "", `${label} outside`)
            continue
          }

          // Every companion visual item routes to the feature it represents.
          let cursor = layout.primaryWidth + layout.gap + layout.companionPadding
          for (const item of layout.companionItems) {
            const center = cursor + item.width / 2
            assert.equal(
              Core.pillIdleHoverTarget(layout, center),
              targetForType(item.type),
              `${label} ${item.type} center`
            )
            cursor += item.width + layout.companionSpacing
          }

          // Companion padding and inter-item gaps still route to the capsule.
          const companionStart = layout.primaryWidth + layout.gap
          const firstTarget = targetForType(layout.companionItems[0].type)
          const lastTarget = targetForType(layout.companionItems[layout.companionItems.length - 1].type)
          assert.equal(
            Core.pillIdleHoverTarget(layout, companionStart + 1),
            firstTarget,
            `${label} companion left padding`
          )
          assert.equal(
            Core.pillIdleHoverTarget(layout, companionStart + layout.companionWidth - 1),
            lastTarget,
            `${label} companion right padding`
          )

          // Empty gap between capsules belongs to neither pill.
          if (layout.gap > 4) {
            assert.equal(
              Core.pillIdleHoverTarget(layout, layout.primaryWidth + layout.gap / 2),
              "",
              `${label} capsule gap`
            )
          }
        }
      }
    }
  }
})

test("charging plus media visualizer split routes companion hover to media", () => {
  const layout = Core.pillIdleLayout(measure, {
    charging: true,
    hasMedia: true,
    clockText: "10:30 AM",
    percentText: "85%",
    mediaTitle: "Song"
  })
  assert.equal(layout.companionKind, "mediaMini")
  const companionCenter = layout.primaryWidth + layout.gap + layout.companionWidth / 2
  assert.equal(Core.pillIdleHoverTarget(layout, layout.primaryWidth / 2), "main")
  assert.equal(Core.pillIdleHoverTarget(layout, companionCenter), "media")
})

test("combined companion routes timer and terminal regions separately", () => {
  const layout = Core.pillIdleLayout(measure, {
    hasMedia: true,
    timer: true,
    terminal: true,
    clockText: "10:30 AM",
    mediaTitle: "Song",
    timerText: "12:34"
  })
  assert.equal(layout.companionKind, "companion")
  const types = layout.companionItems.map((item) => item.type)
  assert.equal(types.join(","), "timerGlyph,timerText,terminalGlyph")
  let cursor = layout.primaryWidth + layout.gap + layout.companionPadding
  const centers = {}
  for (const item of layout.companionItems) {
    centers[item.type] = cursor + item.width / 2
    cursor += item.width + layout.companionSpacing
  }
  assert.equal(Core.pillIdleHoverTarget(layout, centers.timerGlyph), "timer")
  assert.equal(Core.pillIdleHoverTarget(layout, centers.timerText), "timer")
  assert.equal(Core.pillIdleHoverTarget(layout, centers.terminalGlyph), "terminal")
})

test("pillObstructed ignores small bottom floating pills and catches full-width, fullscreen, or top-overlapping windows", () => {
  const monitor = { x: 0, y: 0, width: 1366, height: 768 }
  const opts = (windows) => ({ monitor, windows, pillTop: 4, pillHeight: 32, pillWidth: 160, margin: 16, widthRatio: 0.75 })

  // Empty desktop
  assert.equal(Core.pillObstructed(opts([])), false)

  // Small pinned Wispr Flow status pill at bottom center
  assert.equal(Core.pillObstructed(opts([
    { mapped: true, hidden: false, visible: true, floating: true, pinned: true, fullscreen: 0, at: [623, 696], size: [120, 72] }
  ])), false)

  // Small floating window in bottom-left corner
  assert.equal(Core.pillObstructed(opts([
    { mapped: true, hidden: false, floating: true, fullscreen: 0, at: [20, 500], size: [400, 220] }
  ])), false)

  // Normal tiled window (near full-width)
  assert.equal(Core.pillObstructed(opts([
    { mapped: true, hidden: false, floating: false, fullscreen: 0, at: [17, 12], size: [1332, 744] }
  ])), true)

  // Wide floating window (>= 75% width) even below the pill
  assert.equal(Core.pillObstructed(opts([
    { mapped: true, hidden: false, floating: true, fullscreen: 0, at: [100, 200], size: [1100, 400] }
  ])), true)

  // Small floating window overlapping the top-center pill clearance zone
  assert.equal(Core.pillObstructed(opts([
    { mapped: true, hidden: false, floating: true, fullscreen: 0, at: [620, 20], size: [200, 120] }
  ])), true)

  // Fullscreen window
  assert.equal(Core.pillObstructed(opts([
    { mapped: true, hidden: false, floating: false, fullscreen: 2, at: [0, 0], size: [600, 400] }
  ])), true)

  // Hidden/unmapped windows are ignored
  assert.equal(Core.pillObstructed(opts([
    { mapped: false, hidden: false, floating: false, fullscreen: 2, at: [0, 0], size: [1366, 768] },
    { mapped: true, hidden: true, floating: false, fullscreen: 0, at: [0, 0], size: [1366, 768] }
  ])), false)

  // Secondary monitor offset
  assert.equal(Core.pillObstructed({
    monitor: { x: 1920, y: 0, width: 1920, height: 1080 },
    windows: [{ mapped: true, floating: true, fullscreen: 0, at: [2800, 1000], size: [140, 60] }],
    pillTop: 4, pillHeight: 32, pillWidth: 160, margin: 16
  }), false)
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
