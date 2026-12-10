var QUEUES = ["1.1", "1.2", "2.1", "2.2", "3.1", "3.2", "4.1", "4.2", "5.1", "5.2", "6.1", "6.2"]
var SLOTS = 48
var SLOT_MS = 30 * 60 * 1000
var MAX_HTML = 4 * 1024 * 1024
var MAX_DAYS = 4
var NOTICE_BEFORE_MS = 5 * 60 * 1000
var NOTICE_AFTER_MS = 2 * 60 * 1000

function pad(n) {
  return n < 10 ? "0" + n : String(n)
}

function dayKey(date) {
  return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
}

function validDayKey(key) {
  return /^\d{4}-\d{2}-\d{2}$/.test(String(key))
}

function dayStart(key) {
  var p = String(key).split("-")
  return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]), 0, 0, 0, 0)
}

function addDays(key, delta) {
  var d = dayStart(key)
  d.setDate(d.getDate() + delta)
  return dayKey(d)
}

function slotTime(key, index) {
  var d = dayStart(key)
  d.setHours(Math.floor(index / 2), (index % 2) * 30, 0, 0)
  return d.getTime()
}

function validQueue(queue) {
  return QUEUES.indexOf(String(queue)) >= 0
}

function parseSchedule(html) {
  var text = String(html || "")
  if (text.length > MAX_HTML) text = text.slice(0, MAX_HTML)
  var result = { updated: "", days: {} }

  var stamp = /Дата оновлення інформації\s*-\s*(\d{1,2}):(\d{2})\s+(\d{2})\.(\d{2})\.(\d{4})/.exec(text)
  if (stamp) result.updated = stamp[5] + "-" + stamp[4] + "-" + stamp[3] + "T" + pad(Number(stamp[1])) + ":" + stamp[2]

  var headerRe = /colspan="48"[^>]*>\s*<b[^>]*>\s*(\d{2})\.(\d{2})\.(\d{4})\s*<\/b>/g
  var headers = []
  var m
  while ((m = headerRe.exec(text)) !== null && headers.length < MAX_DAYS) {
    headers.push({ key: m[3] + "-" + m[2] + "-" + m[1], start: headerRe.lastIndex })
  }

  for (var h = 0; h < headers.length; h++) {
    var section = text.slice(headers[h].start, h + 1 < headers.length ? headers[h + 1].start : text.length)
    var cells = {}
    var cellRe = /background:\s*(#[0-9a-fA-F]{6})[^>]*>\s*<a [^>]*pidcherga_id=(\d{1,2})"/g
    var c
    while ((c = cellRe.exec(section)) !== null) {
      var id = Number(c[2])
      if (id < 1 || id > QUEUES.length) continue
      var bucket = cells[id] || (cells[id] = [])
      if (bucket.length <= SLOTS) bucket.push(c[1].toLowerCase() === "#ffffff" ? "0" : "1")
    }
    var day = {}
    var complete = 0
    for (var q = 1; q <= QUEUES.length; q++) {
      if (cells[q] && cells[q].length === SLOTS) {
        day[QUEUES[q - 1]] = cells[q].join("")
        complete++
      }
    }
    if (complete > 0 && !result.days[headers[h].key]) result.days[headers[h].key] = day
  }
  return result
}

function hasDays(data) {
  return !!data && !!data.days && Object.keys(data.days).length > 0
}

function sanitize(raw) {
  var out = { updated: "", fetchedAt: 0, days: {} }
  if (!raw || typeof raw !== "object") return out
  if (/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(String(raw.updated || ""))) out.updated = String(raw.updated)
  var fetched = Number(raw.fetchedAt)
  if (isFinite(fetched) && fetched > 0) out.fetchedAt = fetched
  var days = raw.days && typeof raw.days === "object" ? raw.days : {}
  var keys = Object.keys(days).filter(validDayKey).sort().slice(-MAX_DAYS)
  for (var i = 0; i < keys.length; i++) {
    var src = days[keys[i]]
    if (!src || typeof src !== "object") continue
    var day = {}
    for (var q = 0; q < QUEUES.length; q++) {
      var slots = src[QUEUES[q]]
      if (typeof slots === "string" && /^[01]{48}$/.test(slots)) day[QUEUES[q]] = slots
    }
    if (Object.keys(day).length > 0) out.days[keys[i]] = day
  }
  return out
}

function parseCache(text) {
  try {
    return sanitize(JSON.parse(String(text || "")))
  } catch (e) {
    return sanitize(null)
  }
}

function prune(data, now) {
  var today = dayKey(now)
  var yesterday = addDays(today, -1)
  var out = { updated: data.updated, fetchedAt: data.fetchedAt, days: {} }
  for (var key in data.days)
    if (key >= yesterday) out.days[key] = data.days[key]
  return out
}

function slotsFor(data, queue, key) {
  if (!data || !data.days || !data.days[key]) return ""
  var slots = data.days[key][queue]
  return typeof slots === "string" ? slots : ""
}

function intervals(slots) {
  var out = []
  if (!slots) return out
  var start = -1
  for (var i = 0; i <= slots.length; i++) {
    var off = i < slots.length && slots.charAt(i) === "1"
    if (off && start < 0) start = i
    if (!off && start >= 0) {
      out.push([start, i])
      start = -1
    }
  }
  return out
}

function slotLabel(index) {
  return pad(Math.floor(index / 2)) + ":" + (index % 2 ? "30" : "00")
}

function intervalsText(slots) {
  return intervals(slots).map(function(r) { return slotLabel(r[0]) + "–" + slotLabel(r[1]) }).join(", ")
}

function timeline(data, queue, now) {
  var today = dayKey(now)
  var keys = [addDays(today, -1), today, addDays(today, 1)]
  var runs = []
  for (var i = 0; i < keys.length; i++) {
    var slots = slotsFor(data, queue, keys[i])
    if (!slots) continue
    var base = slotTime(keys[i], 0)
    for (var s = 0; s < SLOTS; s++) {
      var at = base + s * SLOT_MS
      var off = slots.charAt(s) === "1"
      var last = runs.length ? runs[runs.length - 1] : null
      if (last && last.off === off && last.end === at) last.end = at + SLOT_MS
      else runs.push({ off: off, start: at, end: at + SLOT_MS })
    }
  }
  return runs
}

function status(data, queue, now) {
  var empty = { known: false, off: false, hasOutages: false, nextChange: 0 }
  if (!validQueue(queue)) return empty
  var today = slotsFor(data, queue, dayKey(now))
  if (!today) return empty
  var t = now.getTime()
  var runs = timeline(data, queue, now)
  for (var i = 0; i < runs.length; i++) {
    if (t >= runs[i].start && t < runs[i].end) {
      var next = i + 1 < runs.length && runs[i + 1].start === runs[i].end ? runs[i].end : 0
      return { known: true, off: runs[i].off, hasOutages: today.indexOf("1") >= 0, nextChange: next }
    }
  }
  return empty
}

function events(data, queue, now) {
  var runs = timeline(data, queue, now)
  var out = []
  for (var i = 1; i < runs.length; i++) {
    if (runs[i].start !== runs[i - 1].end) continue
    out.push({ kind: runs[i].off ? "off" : "on", at: runs[i].start, until: runs[i].end })
  }
  return out
}

function dueNotices(list, nowMs, sent) {
  var out = []
  for (var i = 0; i < list.length; i++) {
    var e = list[i]
    var key = e.kind + "@" + e.at
    if (sent && sent[key]) continue
    var before = e.at - nowMs
    if (e.kind === "off" && before > 0 && before <= NOTICE_BEFORE_MS) out.push({ key: key, kind: e.kind, at: e.at, until: e.until })
    else if (e.kind === "on" && before <= 0 && -before <= NOTICE_AFTER_MS) out.push({ key: key, kind: e.kind, at: e.at, until: e.until })
  }
  return out
}

function countdown(ms) {
  var minutes = Math.max(0, Math.ceil(Number(ms || 0) / 60000))
  var h = Math.floor(minutes / 60)
  var m = minutes % 60
  return h + ":" + pad(m)
}

function clockText(ms) {
  var d = new Date(ms)
  return pad(d.getHours()) + ":" + pad(d.getMinutes())
}

if (typeof module !== "undefined") {
  module.exports = { QUEUES: QUEUES, dayKey: dayKey, addDays: addDays, validQueue: validQueue,
                     parseSchedule: parseSchedule, hasDays: hasDays, sanitize: sanitize, parseCache: parseCache, prune: prune,
                     slotsFor: slotsFor, intervals: intervals, intervalsText: intervalsText, timeline: timeline, status: status,
                     events: events, dueNotices: dueNotices, countdown: countdown, clockText: clockText }
}
