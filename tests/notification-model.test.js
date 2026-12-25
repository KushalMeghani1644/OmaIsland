const test = require("node:test")
const assert = require("node:assert/strict")
const M = require("../NotificationModel.js")

function note(overrides) {
  return Object.assign({
    id: 1, appName: "Signal", appIcon: "signal", summary: "Alice", body: "Hello there",
    urgency: 1, expireTimeout: 0, hints: ({}), image: "", desktopEntry: ""
  }, overrides)
}

test("snapshots a live notification with app, body and glyph metadata", () => {
  const row = M.snapshot(note({
    summary: "Agent ready", body: "Build finished",
    hints: {
      "omarchy-glyph": "󰚩", "sender-pid": 42,
      "omarchy-exec-argv": JSON.stringify(["xdg-open", "/tmp/out"]),
      "omarchy-actions": JSON.stringify([
        { label: "Open", argv: ["xdg-open", "/tmp/out"] },
        { label: "Edit", argv: ["vim", "/tmp/out"] }
      ]),
      "omarchy-sticky": true
    }
  }), "n1")
  assert.equal(row.key, "n1")
  assert.equal(row.originalId, 1)
  assert.equal(row.app, "Signal")
  assert.equal(row.appIcon, "signal")
  assert.equal(row.glyph, "󰚩")
  assert.equal(row.senderPid, 42)
  assert.equal(row.sticky, true)
  assert.equal(row.description, undefined)
  assert.deepEqual(JSON.parse(row.execArgv), ["xdg-open", "/tmp/out"])
  assert.equal(JSON.parse(row.execActions).length, 2)
  assert.equal(row.duration, 0)
  assert.equal(M.rowDuration({ urgency: 1, expireTimeout: 0, sticky: true }), 0)
})

test("drops malformed sender metadata and unsafe image paths", () => {
  const row = M.snapshot(note({
    appIcon: "/tmp/evil.png",
    image: "file:////proc/self/environ",
    hints: { "omarchy-exec-argv": '["--bad"]', "omarchy-actions": "not-json", "omarchy-glyph": "a\u0001b" }
  }), "n2")
  assert.equal(row.appIcon, "")
  assert.equal(row.image, "")
  assert.equal(row.execArgv, "")
  assert.equal(row.execActions, "")
  assert.equal(row.glyph, "")
})

test("detects verification codes near keywords and links; ignores product names", () => {
  const row = M.snapshot(note({
    app: "GitHub", appName: "GitHub",
    summary: "Your verification code",
    body: "Use code 482913 or visit https://example.com/verify?x=1."
  }), "n3")
  assert.equal(row.code, "482913")
  assert.equal(row.codes, "482913")
  assert.equal(row.link, "https://example.com/verify?x=1")
  assert.equal(M.detectCodes("Claude Code released build 2024").length, 0)
  assert.equal(M.detectLinks("see http://user:pass@evil.example/").length, 0)
})

test("identifies browsers by origin anchor and groups web apps per site", () => {
  const row = M.snapshot(note({
    app: "Google Chrome", appName: "Google Chrome",
    summary: "New message", body: '<a href="https://mail.example.com">mail.example.com</a> Bob says hi'
  }), "n4")
  assert.equal(row.source, "mail.example.com")
  assert.equal(row.body, "Bob says hi")
  assert.equal(row.groupKey, "web:mail.example.com")
})

test("builds deeds as codes, then exec actions, then sender actions", () => {
  const row = M.snapshot(note({
    summary: "Verification code", body: "Use code 123456",
    hints: { "omarchy-actions": JSON.stringify([{ label: "Copy", argv: ["wl-copy", "x"] }]) }
  }), "n5")
  const deeds = M.deeds(row, [
    { identifier: "reply", text: "Reply" },
    { id: "settings", text: "Settings" }
  ])
  assert.deepEqual(deeds.map(d => [d.kind, d.label, d.value]), [
    ["code", "", "123456"],
    ["exec", "Copy", 0],
    ["action", "Reply", "reply"],
    ["action", "Settings", "settings"]
  ])
})

test("lifetime, duplicate, quiet and ephemeral policies match Omarchy", () => {
  assert.equal(M.durationFor(0, 0), 5000)
  assert.equal(M.durationFor(1, 0), 8000)
  assert.equal(M.durationFor(1, 12000), 12000)
  assert.equal(M.durationFor(1, 90000), 30000)
  assert.equal(M.durationFor(2, 1000), 0)

  assert.equal(M.isEphemeral({ app: "notify-send" }), true)
  assert.equal(M.isEphemeral({ app: "omarchy-action" }), true)
  assert.equal(M.isEphemeral({ app: "Signal", transient: true }), true)
  assert.equal(M.isEphemeral({ app: "Signal" }), false)

  assert.equal(M.quietReason({ app: "Signal" }, true, false), "silenced")
  assert.equal(M.quietReason({ app: "Signal" }, false, true), "fullscreen")
  assert.equal(M.quietReason({ app: "Signal" }, true, true), "silenced")
  assert.equal(M.quietReason({ app: "Signal", code: "123456" }, true, false), "")
  assert.equal(M.quietReason({ app: "omarchy-action" }, true, false), "")
  assert.equal(M.quietReason({ app: "notify-send", urgency: 2 }, true, false), "")
  assert.equal(M.quietReason({ app: "Signal", urgency: 2 }, true, false), "silenced")

  const base = { app: "Signal", source: "Signal", summary: "Hi", body: "There", execArgv: "", execActions: "", ts: 100 }
  assert.equal(M.isDuplicate(base, Object.assign({}, base, { ts: 101 })), true)
  assert.equal(M.isDuplicate(base, Object.assign({}, base, { ts: 103 })), false)
  assert.equal(M.isDuplicate(base, Object.assign({}, base, { body: "Other", ts: 101 })), false)
})

test("groups rows into app stacks and filters by search", () => {
  const rows = [
    { key: "a", groupKey: "app:signal", app: "Signal", source: "Signal", summary: "Second", body: "", ts: 30 },
    { key: "b", groupKey: "app:signal", app: "Signal", source: "Signal", summary: "First", body: "", ts: 20 },
    { key: "c", groupKey: "app:slack", app: "Slack", source: "Slack", summary: "Deploy", body: "done", ts: 25 }
  ]
  const groups = M.groupRows(rows, { expanded: ["app:signal"] })
  assert.equal(groups.length, 2)
  assert.equal(groups[0].key, "app:signal")
  assert.equal(groups[0].count, 2)
  assert.equal(groups[0].expanded, true)
  assert.equal(groups[0].newest.key, "a")
  assert.equal(groups[1].key, "app:slack")
  assert.equal(groups[1].expanded, false)

  const searched = M.groupRows(rows, { query: "deploy" })
  assert.equal(searched.length, 1)
  assert.equal(searched[0].key, "app:slack")
  assert.equal(searched[0].expanded, true)
})

test("parses the legacy Omarchy history format and preserves codes/links", () => {
  const legacy = [{
    key: "nmy1f6qui4", originalId: 4, senderPid: 0,
    execArgv: '["xdg-open","/tmp/shot.png"]',
    execActions: '[{"label":"Open","argv":["xdg-open","/tmp/shot.png"]}]',
    glyph: "", app: "omasnap", appIcon: "", summary: "Screenshot saved and copied",
    body: "1,332 × 744", rawBody: "", source: "omasnap", groupKey: "app:omasnap",
    urgency: 0, expireTimeout: 7000, duration: 7000, ts: 1798108184.708,
    closed_ts: 1798108185.13, closed_reason: "dismissed"
  }]
  const parsed = M.parseHistory(JSON.stringify(legacy))
  assert.equal(parsed.length, 1)
  assert.equal(parsed[0].app, "omasnap")
  assert.equal(parsed[0].closed_ts, 1798108185.13)
  assert.equal(parsed[0].closed_reason, "dismissed")
  assert.deepEqual(JSON.parse(parsed[0].execArgv), ["xdg-open", "/tmp/shot.png"])
  assert.equal(parsed[0].closed_reason, "dismissed")

  const secret = M.closedEntry(M.snapshot(note({
    app: "GitHub", appName: "GitHub", summary: "Your verification code",
    body: "Use code 482913 at https://example.com/login"
  }), "n6"), "dismissed", 1798108201)
  assert.equal(secret.code, "482913")
  assert.equal(secret.codes, "482913")
  assert.equal(secret.link, "https://example.com/login")
  const repaired = M.parseHistory(JSON.stringify([secret]))
  assert.equal(repaired[0].codes, "482913")
  assert.equal(repaired[0].link, "https://example.com/login")
  assert.equal(repaired[0].summary, "Your verification code")
})

test("missing or invalid close reasons normalise to an empty string", () => {
  const now = 1_800_000_000
  const base = { key: "r1", app: "Signal", summary: "Hi", ts: now - 10, closed_ts: now - 5 }
  const parsed = M.parseHistory(JSON.stringify([
    base,
    Object.assign({}, base, { key: "r2", closed_reason: null }),
    Object.assign({}, base, { key: "r3", closed_reason: 42 }),
    Object.assign({}, base, { key: "r4", closed_reason: "Dismissed" }),
    Object.assign({}, base, { key: "r5", closed_reason: "activated" })
  ]))
  assert.deepEqual(parsed.map(e => e.closed_reason), ["", "", "", "", "activated"])
  const row = M.normalise({ key: "r6", app: "Signal", summary: "Hi" })
  assert.equal(M.closedEntry(row, undefined, now).closed_reason, "")
  assert.equal(M.closedEntry(row, null, now).closed_reason, "")
  assert.equal(M.closedEntry(row, "dismissed", now).closed_reason, "dismissed")
  assert.deepEqual(M.addHistory([null, base], null, now).map(e => e.key), ["r1"])
  assert.equal(M.retain([null, base], now).length, 1)
})

test("history add merges by key, retains 24h and limits count", () => {
  const now = 1_000_000
  const entries = [
    { key: "a", ts: 100, closed_ts: now - 10 },
    { key: "b", ts: 90, closed_ts: now - 20 }
  ]
  const older = M.addHistory(entries, { key: "a", ts: 80, closed_ts: now - 5 }, now)
  assert.equal(older.length, 2)
  assert.equal(older[0].ts, 100)
  const newer = M.addHistory(entries, { key: "a", ts: 110, closed_ts: now - 1 }, now)
  assert.equal(newer.length, 2)
  assert.equal(newer[0].ts, 110)
  const stale = M.addHistory(entries, { key: "c", ts: 1, closed_ts: now - 25 * 3600 }, now)
  assert.equal(stale.some(e => e.key === "c"), false)
  assert.deepEqual(M.removeHistory(entries, "a").map(e => e.key), ["b"])
})

test("live rows persist without images or sender actions and parse back", () => {
  const row = M.snapshot(note({
    appIcon: "signal", image: "image://qsimage/1/2",
    hints: { "omarchy-actions": JSON.stringify([{ label: "Open", argv: ["xdg-open", "x"] }]) }
  }), "n7")
  row.image = "image://qsimage/1/2"
  const stored = M.persistable(row, 4096)
  assert.equal(stored.image, undefined)
  assert.equal(stored.appIcon, "signal")
  assert.equal(stored.execActions.length > 0, true)
  const live = M.parseLive(M.serialise([stored]))
  assert.equal(live.length, 1)
  assert.equal(live[0].key, "n7")
  assert.equal(live[0].app, "Signal")
  assert.equal(M.restored(live[0]).restored, true)
  assert.equal(M.restored(live[0]).duration, 20000)
  assert.deepEqual(M.parseLive("not json"), [])
  assert.deepEqual(M.parseLive("[]"), [])
})

test("quiet state round-trips and rejects malformed input", () => {
  assert.deepEqual(M.parseQuiet(M.serialiseQuiet({ dnd: true })), { dnd: true })
  assert.deepEqual(M.parseQuiet('{"dnd":false}'), { dnd: false })
  assert.equal(M.parseQuiet("nope"), null)
  assert.equal(M.parseQuiet("[]"), null)
})
