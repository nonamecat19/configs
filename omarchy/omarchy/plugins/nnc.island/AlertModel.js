var MAX_TEXT = 256 * 1024
var MAX_REGION = 64

function validRegion(region) {
  var s = String(region || "")
  return s.length > 0 && s.length <= MAX_REGION && /^[Ѐ-ӿA-Za-z0-9 .'’-]+$/.test(s)
}

var MAX_DISTRICTS = 64
var LEVELS = ["yellow", "red"]

function parseStamp(value) {
  var s = String(value || "")
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,6})?(Z|[+-]\d{2}:\d{2})$/.test(s)) return 0
  var t = Date.parse(s)
  return isFinite(t) ? t : 0
}

function levelOf(value) {
  return LEVELS.indexOf(String(value)) >= 0 ? String(value) : ""
}

function higher(a, b) {
  return LEVELS.indexOf(a) >= LEVELS.indexOf(b) ? a : b
}

function parseAlerts(text, region) {
  var fail = { ok: false, alerting: false, level: "", since: 0, whole: false, districts: 0 }
  var raw = String(text || "")
  if (raw.length === 0 || raw.length > MAX_TEXT || !validRegion(region)) return fail
  var data
  try {
    data = JSON.parse(raw)
  } catch (e) {
    return fail
  }
  if (!data || typeof data !== "object" || !data.states || typeof data.states !== "object") return fail
  var state = data.states[region]
  if (!state || typeof state !== "object" || typeof state.enabled !== "boolean") return fail

  var out = { ok: true, alerting: false, level: "", since: 0, whole: state.enabled, districts: 0 }
  function take(entry) {
    out.alerting = true
    out.level = higher(out.level, levelOf(entry.alert_level))
    var at = parseStamp(entry.enabled_at)
    if (at > 0 && (out.since === 0 || at < out.since)) out.since = at
  }
  if (state.enabled) take(state)
  var districts = state.districts && typeof state.districts === "object" ? state.districts : {}
  var names = Object.keys(districts).slice(0, MAX_DISTRICTS)
  for (var i = 0; i < names.length; i++) {
    var d = districts[names[i]]
    if (!d || typeof d !== "object" || d.enabled !== true) continue
    out.districts++
    take(d)
  }
  return out
}

function sanitize(raw) {
  var out = { known: false, alerting: false, level: "", since: 0, whole: false, districts: 0, checkedAt: 0, region: "" }
  if (!raw || typeof raw !== "object") return out
  if (!validRegion(raw.region)) return out
  var since = Number(raw.since)
  var checked = Number(raw.checkedAt)
  var districts = Number(raw.districts)
  out.known = raw.known === true
  out.alerting = out.known && raw.alerting === true
  out.level = out.alerting ? levelOf(raw.level) : ""
  out.since = out.alerting && isFinite(since) && since > 0 ? since : 0
  out.whole = out.alerting && raw.whole === true
  out.districts = out.alerting && isFinite(districts) && districts > 0 ? Math.min(MAX_DISTRICTS, Math.floor(districts)) : 0
  out.checkedAt = isFinite(checked) && checked > 0 ? checked : 0
  out.region = String(raw.region)
  return out
}

function parseState(text) {
  try {
    return sanitize(JSON.parse(String(text || "")))
  } catch (e) {
    return sanitize(null)
  }
}

function duration(nowMs, since) {
  if (!since || nowMs < since) return ""
  var minutes = Math.floor((nowMs - since) / 60000)
  var h = Math.floor(minutes / 60)
  var m = minutes % 60
  return h + ":" + (m < 10 ? "0" + m : m)
}

function clockText(ms) {
  if (!ms) return ""
  var d = new Date(ms)
  var h = d.getHours()
  var m = d.getMinutes()
  return (h < 10 ? "0" + h : h) + ":" + (m < 10 ? "0" + m : m)
}

if (typeof module !== "undefined") {
  module.exports = { validRegion: validRegion, parseStamp: parseStamp, parseAlerts: parseAlerts, sanitize: sanitize,
                     parseState: parseState, duration: duration, clockText: clockText }
}
