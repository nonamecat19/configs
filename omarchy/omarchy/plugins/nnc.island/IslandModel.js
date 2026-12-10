var MAX_TEXT = 300

function hasTrack(player) {
  return !!(player && (player.trackTitle || player.trackArtist || player.trackArtUrl))
}

function pickPlayer(players) {
  if (!players || !players.length) return null
  var fallback = null
  for (var i = 0; i < players.length; i++) {
    var p = players[i]
    if (!p || !hasTrack(p)) continue
    if (p.isPlaying) return p
    if (!fallback) fallback = p
  }
  return fallback
}

function plain(value) {
  var s = String(value || "").slice(0, MAX_TEXT * 4)
  s = s.replace(/<[^>]*>/g, "")
  s = s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&amp;/g, "&")
  s = s.replace(/\s+/g, " ").trim()
  return s.slice(0, MAX_TEXT)
}

function parseRows(text) {
  try {
    var rows = JSON.parse(String(text || "[]"))
    return Array.isArray(rows) ? rows.slice(-50) : []
  } catch (e) {
    return []
  }
}

function keysOf(rows) {
  var keys = {}
  for (var i = 0; i < rows.length; i++) {
    var row = rows[i]
    if (row && row.key) keys[String(row.key)] = true
  }
  return keys
}

function newestUnseen(rows, seen) {
  for (var i = rows.length - 1; i >= 0; i--) {
    var row = rows[i]
    if (row && row.key && !seen[String(row.key)]) return row
  }
  return null
}

function clock(seconds) {
  var s = Math.max(0, Math.floor(Number(seconds) || 0))
  var h = Math.floor(s / 3600)
  var m = Math.floor((s % 3600) / 60)
  var sec = s % 60
  var mm = h > 0 && m < 10 ? "0" + m : String(m)
  var ss = sec < 10 ? "0" + sec : String(sec)
  return (h > 0 ? h + ":" : "") + mm + ":" + ss
}

function safeIconName(name) {
  var s = String(name || "")
  return /^[a-zA-Z0-9_.-]{1,256}$/.test(s) ? s : ""
}

function localImage(path) {
  var s = String(path || "")
  if (s.indexOf("file://") === 0) s = s.slice(7)
  return s.charAt(0) === "/" && s.indexOf("..") === -1 ? "file://" + s : ""
}

if (typeof module !== "undefined") {
  module.exports = { hasTrack: hasTrack, pickPlayer: pickPlayer, plain: plain, parseRows: parseRows, keysOf: keysOf,
                     newestUnseen: newestUnseen, clock: clock, safeIconName: safeIconName, localImage: localImage }
}
