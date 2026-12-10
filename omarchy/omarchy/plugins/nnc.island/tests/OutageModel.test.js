const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const M = require("../OutageModel.js")

const html = fs.readFileSync(path.join(__dirname, "ztoe-2026-12-10.html"), "utf8")
const data = M.parseSchedule(html)

function at(day, hh, mm) {
  const [y, m, d] = day.split("-").map(Number)
  return new Date(y, m - 1, d, hh, mm, 0, 0)
}

test("parses the update stamp and both published days", () => {
  assert.equal(data.updated, "2026-12-10T21:30")
  assert.deepEqual(Object.keys(data.days), ["2026-12-10", "2026-12-11"])
  for (const day of Object.values(data.days)) assert.deepEqual(Object.keys(day), M.QUEUES)
})

test("maps red cells to outages for a subqueue", () => {
  assert.equal(M.intervalsText(data.days["2026-12-10"]["4.2"]), "02:30–03:00, 10:00–13:00, 15:00–18:00")
  assert.equal(M.intervalsText(data.days["2026-12-11"]["4.2"]), "00:00–03:30, 06:00–08:00, 13:00–15:00, 18:00–22:00")
})

test("ignores markup-shaped and oversized garbage", () => {
  assert.deepEqual(M.parseSchedule("<img src=x onerror=alert(1)>").days, {})
  assert.deepEqual(M.parseSchedule(null).days, {})
  assert.equal(M.hasDays(M.parseSchedule("")), false)
})

test("drops a subqueue row that does not have 48 cells", () => {
  const cut = html.replace(/background: #ffffff">\s*<a href="\/unhooking-search\.php\?pidcherga_id=1">/, "")
  const parsed = M.parseSchedule(cut)
  assert.equal(parsed.days["2026-12-10"]["1.1"], undefined)
  assert.equal(parsed.days["2026-12-10"]["1.2"].length, 48)
})

test("status counts down to the next outage", () => {
  const s = M.status(data, "4.2", at("2026-12-10", 8, 20))
  assert.equal(s.known, true)
  assert.equal(s.off, false)
  assert.equal(s.hasOutages, true)
  assert.equal(s.nextChange, at("2026-12-10", 10, 0).getTime())
  assert.equal(M.countdown(s.nextChange - at("2026-12-10", 8, 20).getTime()), "1:40")
})

test("status counts down to power coming back during an outage", () => {
  const s = M.status(data, "4.2", at("2026-12-10", 16, 0))
  assert.equal(s.off, true)
  assert.equal(s.nextChange, at("2026-12-10", 18, 0).getTime())
})

test("next change crosses midnight into tomorrow's schedule", () => {
  const s = M.status(data, "4.2", at("2026-12-10", 23, 0))
  assert.equal(s.off, false)
  assert.equal(s.nextChange, at("2026-12-11", 0, 0).getTime())
})

test("next change is unknown when tomorrow is not published", () => {
  const onlyToday = { updated: "", fetchedAt: 0, days: { "2026-12-11": data.days["2026-12-11"] } }
  const s = M.status(onlyToday, "4.2", at("2026-12-11", 23, 0))
  assert.equal(s.known, true)
  assert.equal(s.off, false)
  assert.equal(s.nextChange, 0)
})

test("status is unknown without a schedule for today or a valid queue", () => {
  assert.equal(M.status(data, "4.2", at("2026-12-12", 10, 0)).known, false)
  assert.equal(M.status(data, "", at("2026-12-10", 10, 0)).known, false)
  assert.equal(M.status(data, "9.9", at("2026-12-10", 10, 0)).known, false)
})

test("a day without outages reports hasOutages false", () => {
  const calm = { updated: "", fetchedAt: 0, days: { "2026-12-10": { "1.1": "0".repeat(48) } } }
  const s = M.status(calm, "1.1", at("2026-12-10", 12, 0))
  assert.equal(s.known, true)
  assert.equal(s.hasOutages, false)
  assert.equal(s.nextChange, 0)
})

test("events include boundaries across midnight", () => {
  const list = M.events(data, "4.2", at("2026-12-10", 12, 0))
  assert.deepEqual(list.slice(0, 2), [
    { kind: "off", at: at("2026-12-10", 2, 30).getTime(), until: at("2026-12-10", 3, 0).getTime() },
    { kind: "on", at: at("2026-12-10", 3, 0).getTime(), until: at("2026-12-10", 10, 0).getTime() }
  ])
  assert.ok(list.some(e => e.kind === "off" && e.at === at("2026-12-11", 0, 0).getTime()))
})

test("notices fire 5 minutes before an outage and right after power returns, once", () => {
  const list = M.events(data, "4.2", at("2026-12-10", 12, 0))
  const early = M.dueNotices(list, at("2026-12-10", 9, 54).getTime(), {})
  assert.deepEqual(early, [])
  const soon = M.dueNotices(list, at("2026-12-10", 9, 56).getTime(), {})
  assert.deepEqual(soon.map(n => n.kind), ["off"])
  const sent = { [soon[0].key]: true }
  assert.deepEqual(M.dueNotices(list, at("2026-12-10", 9, 58).getTime(), sent), [])
  const back = M.dueNotices(list, at("2026-12-10", 13, 1).getTime(), sent)
  assert.deepEqual(back.map(n => n.kind), ["on"])
  assert.deepEqual(M.dueNotices(list, at("2026-12-10", 13, 5).getTime(), sent), [])
})

test("a moved boundary is a new notice", () => {
  const sent = { ["off@" + at("2026-12-10", 10, 0).getTime()]: true }
  const moved = [{ kind: "off", at: at("2026-12-10", 10, 30).getTime() }]
  assert.equal(M.dueNotices(moved, at("2026-12-10", 10, 27).getTime(), sent).length, 1)
})

test("cache round-trips and rejects bad values", () => {
  const cached = M.parseCache(JSON.stringify({ ...data, fetchedAt: 123 }))
  assert.deepEqual(cached.days, data.days)
  assert.equal(cached.fetchedAt, 123)
  const bad = M.parseCache(JSON.stringify({ updated: "<b>", days: { "x": {}, "2026-12-10": { "4.2": "<img>", "1.1": "2".repeat(48) } } }))
  assert.equal(bad.updated, "")
  assert.deepEqual(bad.days, {})
  assert.deepEqual(M.parseCache("not json").days, {})
})

test("prune keeps yesterday onward", () => {
  const pruned = M.prune(data, at("2026-12-12", 9, 0))
  assert.deepEqual(Object.keys(pruned.days), ["2026-12-11"])
})

test("countdown rounds up to whole minutes", () => {
  assert.equal(M.countdown(0), "0:00")
  assert.equal(M.countdown(61 * 1000), "0:02")
  assert.equal(M.countdown(200 * 60 * 1000), "3:20")
})
