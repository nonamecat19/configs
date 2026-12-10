const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const M = require("../AlertModel.js")

const json = fs.readFileSync(path.join(__dirname, "statuses-2026-12-10.json"), "utf8")
const region = "Житомирська область"

function payload(state) {
  return JSON.stringify({ version: 10, states: { [region]: state } })
}

test("district alerts make the oblast alerting with their highest level and earliest start", () => {
  const r = M.parseAlerts(json, region)
  assert.equal(r.ok, true)
  assert.equal(r.alerting, true)
  assert.equal(r.whole, false)
  assert.equal(r.districts, 4)
  assert.equal(r.level, "yellow")
  assert.equal(r.since, Date.parse("2026-12-10T16:55:46.401Z"))
})

test("a whole-oblast red alert", () => {
  const r = M.parseAlerts(json, "Луганська область")
  assert.equal(r.alerting, true)
  assert.equal(r.whole, true)
  assert.equal(r.level, "red")
})

test("a calm oblast", () => {
  const r = M.parseAlerts(json, "Вінницька область")
  assert.deepEqual(r, { ok: true, alerting: false, level: "", since: 0, whole: false, districts: 0 })
})

test("red outranks yellow across the oblast and its districts", () => {
  const r = M.parseAlerts(payload({
    enabled: true, alert_level: "yellow", enabled_at: "2026-12-10T18:00:00Z",
    districts: { "A": { enabled: true, alert_level: "red", enabled_at: "2026-12-10T18:30:00Z" } }
  }), region)
  assert.equal(r.level, "red")
  assert.equal(r.since, Date.parse("2026-12-10T18:00:00Z"))
})

test("unknown levels and bad stamps are dropped but the alert stays", () => {
  const r = M.parseAlerts(payload({ enabled: true, alert_level: "<b>purple</b>", enabled_at: "yesterday", districts: {} }), region)
  assert.equal(r.alerting, true)
  assert.equal(r.level, "")
  assert.equal(r.since, 0)
})

test("unknown regions and broken payloads fail", () => {
  assert.equal(M.parseAlerts(json, "Атлантида").ok, false)
  assert.equal(M.parseAlerts("not json", region).ok, false)
  assert.equal(M.parseAlerts("", region).ok, false)
  assert.equal(M.parseAlerts(payload({ enabled: "yes" }), region).ok, false)
  assert.equal(M.parseAlerts(json, "<img src=x>").ok, false)
  assert.equal(M.parseAlerts("x".repeat(300 * 1024), region).ok, false)
})

test("duration counts whole minutes", () => {
  const since = new Date(2026, 11, 10, 20, 1, 30).getTime()
  assert.equal(M.duration(since + 59 * 1000, since), "0:00")
  assert.equal(M.duration(since + 129 * 60 * 1000 + 5000, since), "2:09")
  assert.equal(M.duration(since - 1000, since), "")
  assert.equal(M.duration(since, 0), "")
})

test("state file round-trips and rejects bad values", () => {
  const good = { known: true, alerting: true, level: "red", since: 1000, whole: false, districts: 3, checkedAt: 2000, region }
  assert.deepEqual(M.parseState(JSON.stringify(good)), good)
  assert.equal(M.parseState(JSON.stringify({ ...good, level: "<b>" })).level, "")
  assert.equal(M.parseState(JSON.stringify({ ...good, region: "<b>" })).known, false)
  assert.equal(M.parseState(JSON.stringify({ ...good, known: false })).alerting, false)
  assert.equal(M.parseState("nope").known, false)
})

test("clock text is local HH:MM", () => {
  assert.equal(M.clockText(new Date(2026, 11, 10, 20, 1, 30).getTime()), "20:01")
  assert.equal(M.clockText(0), "")
})
