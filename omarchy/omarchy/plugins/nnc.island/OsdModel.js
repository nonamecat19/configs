function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value))
}

// The widest glyph `iconFor` can return. The progress OSD sizes its icon
// column to it so the bar keeps its place as the icon changes.
var widestIcon = ""

function iconFor(name, percent) {
  var n = String(name || "").toLowerCase()
  if (n === "volume-muted" || n === "volume-mute" || n === "muted" || n === "mute") return ""
  if (n === "volume-low") return ""
  if (n === "volume-medium") return ""
  if (n === "volume-high" || n === "volume") return ""
  if (n === "microphone-muted" || n === "microphone-off" || n === "mic-muted" || n === "mic-off") return "󰍭"
  if (n === "microphone" || n === "mic") return "󰍬"
  if (n === "keyboard") return "󰌌"
  if (n === "brightness" || n === "display") return "󰍹"
  if (n === "touchpad") return "󰟸"
  if (n === "touch" || n === "touchscreen") return "󰝁"
  if (n === "reboot" || n === "restart") return "󰜉"
  if (n === "shutdown" || n === "power" || n === "poweroff") return "󰐥"
  if (n === "logout" || n === "sign-out" || n === "leave") return "󰍃"
  if (n === "media" || n === "player") return "󰝚"
  if (n === "media-source" || n === "player-source") return "󰝚"
  if (n === "media-play" || n === "player-play") return "󰐊"
  if (n === "media-pause" || n === "player-pause") return "󰏤"
  if (n === "media-next" || n === "player-next") return "󰒭"
  if (n === "media-previous" || n === "player-previous") return "󰒮"
  if (n.length > 0) return name
  if (percent <= 0) return ""
  if (percent <= 33) return ""
  if (percent <= 66) return ""
  return ""
}

// fmt(value) writes the percentage in the display language; QML passes
// I18n.formatNumber, and without it the digits stay as they are.
function stateForShow(iconName, rawMessage, rawValue, rawMax, rawProgressText, rawDuration, fmt) {
  var number = typeof fmt === "function" ? fmt : function(v) { return String(v) }
  var maxValue = Math.max(1, parseInt(rawMax || "100", 10))
  var parsedValue = parseInt(rawValue || "0", 10)
  var hasProgress = rawValue !== "" && !isNaN(parsedValue) && rawMessage === ""
  var value = hasProgress ? clamp(parsedValue, 0, maxValue) : 0
  var percent = hasProgress ? Math.round(value * 100 / maxValue) : -1
  var parsedDuration = parseInt(rawDuration || "1200", 10)

  return {
    iconKey: String(iconName || "").toLowerCase(),
    maxValue: maxValue,
    hasProgress: hasProgress,
    value: value,
    message: String(rawMessage || (hasProgress ? (rawProgressText || number(percent) + "%") : "")),
    icon: iconFor(iconName, percent),
    duration: isNaN(parsedDuration) ? 1200 : Math.max(0, parsedDuration)
  }
}

function classify(iconKey, hasProgress) {
  var k = String(iconKey || "").toLowerCase()
  if (k === "media-next" || k === "player-next") return "next"
  if (k === "media-previous" || k === "player-previous") return "previous"
  if (k === "media-play" || k === "player-play") return "play"
  if (k === "media-pause" || k === "player-pause") return "pause"
  if (hasProgress) return "level"
  return "message"
}

function levelKind(iconKey) {
  var k = String(iconKey || "").toLowerCase()
  if (k.indexOf("volume") === 0 || k === "muted" || k === "mute") return "volume"
  if (k.indexOf("microphone") === 0 || k.indexOf("mic") === 0) return "microphone"
  if (k === "brightness" || k === "display") return "brightness"
  if (k === "keyboard") return "keyboard"
  return "other"
}

function isMuted(iconKey) {
  var k = String(iconKey || "").toLowerCase()
  return k === "volume-muted" || k === "volume-mute" || k === "muted" || k === "mute"
}

function volumeGlyph(percent, muted) {
  if (muted || percent <= 0) return iconFor("volume-muted", 0)
  if (percent <= 33) return iconFor("volume-low", percent)
  if (percent <= 66) return iconFor("volume-medium", percent)
  return iconFor("volume-high", percent)
}

function durationFor(kind, requested) {
  if (kind === "next" || kind === "previous" || kind === "auto") return 2500
  if (kind === "play" || kind === "pause") return 1200
  if (kind === "level") return 1500
  var ms = parseInt(requested, 10)
  return ms > 0 ? Math.max(900, ms) : 1500
}

function volumeChange(previous, sample) {
  if (!sample || !sample.valid) return { show: false, state: previous || null }
  var state = { sinkId: sample.sinkId, percent: Math.round(sample.percent), muted: !!sample.muted }
  if (!previous || previous.sinkId !== state.sinkId) return { show: false, state: state }
  return { show: previous.percent !== state.percent || previous.muted !== state.muted, state: state }
}

function trackKey(title, artist) {
  var t = String(title || "")
  return t === "" ? "" : t + "\u0001" + String(artist || "")
}

function isTrackChange(previousKey, nextKey, samePlayer) {
  return !!samePlayer && previousKey !== "" && nextKey !== "" && previousKey !== nextKey
}

if (typeof module !== "undefined") {
  module.exports = {
    widestIcon: widestIcon,
    iconFor: iconFor,
    stateForShow: stateForShow,
    classify: classify,
    levelKind: levelKind,
    isMuted: isMuted,
    volumeGlyph: volumeGlyph,
    durationFor: durationFor,
    volumeChange: volumeChange,
    trackKey: trackKey,
    isTrackChange: isTrackChange
  }
}
