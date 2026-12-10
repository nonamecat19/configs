import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "OutageModel.js" as OutageModel

Item {
  id: service

  property bool active: true
  property bool leader: false
  property string fallbackQueue: ""
  property date now: new Date()

  readonly property string sourceUrl: "https://www.ztoe.com.ua/unhooking-search.php"
  readonly property int refreshMs: 6 * 60 * 60 * 1000
  readonly property int retryMs: 15 * 60 * 1000
  readonly property string glyphOn: "\u{F0241}"
  readonly property string glyphOff: "\u{F0243}"

  property string storedQueue: ""
  readonly property string queue: OutageModel.validQueue(storedQueue) ? storedQueue
    : (OutageModel.validQueue(fallbackQueue) ? fallbackQueue : "")
  readonly property bool hasQueue: queue !== ""

  property var schedule: OutageModel.sanitize(null)
  property bool cacheReady: false
  property bool loading: false
  property bool failed: false
  property real lastAttempt: 0
  property var sent: ({})
  property bool seeded: false

  readonly property var current: OutageModel.status(schedule, queue, now)
  readonly property bool known: active && hasQueue && current.known
  readonly property bool off: known && current.off
  readonly property bool showSlot: known && current.hasOutages
  readonly property string countdownText: known && current.nextChange > 0
    ? OutageModel.countdown(current.nextChange - now.getTime()) : ""
  readonly property string glyph: off ? glyphOff : glyphOn
  readonly property string todayKey: OutageModel.dayKey(now)
  readonly property string tomorrowKey: OutageModel.addDays(todayKey, 1)
  readonly property string todaySlots: OutageModel.slotsFor(schedule, queue, todayKey)
  readonly property string tomorrowSlots: OutageModel.slotsFor(schedule, queue, tomorrowKey)
  readonly property string todayText: OutageModel.intervalsText(todaySlots)
  readonly property string tomorrowText: OutageModel.intervalsText(tomorrowSlots)
  readonly property real nowFraction: (now.getHours() * 60 + now.getMinutes()) / (24 * 60)
  readonly property string updatedText: {
    var u = schedule.updated
    return u ? u.slice(11, 16) + " " + u.slice(8, 10) + "." + u.slice(5, 7) : ""
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function setQueue(next) {
    if (!OutageModel.validQueue(next)) return
    storedQueue = next
    queueFile.setText(JSON.stringify({ queue: next }) + "\n")
    if (!OutageModel.hasDays(schedule)) refresh()
  }

  function refresh() {
    if (!active || !hasQueue || fetcher.running) return
    lastAttempt = Date.now()
    loading = true
    fetcher.running = true
  }

  function accept(text) {
    loading = false
    var parsed = OutageModel.parseSchedule(text)
    if (!OutageModel.hasDays(parsed)) {
      failed = true
      return
    }
    parsed.fetchedAt = Date.now()
    schedule = OutageModel.sanitize(OutageModel.prune(parsed, new Date()))
    failed = false
    cacheFile.setText(JSON.stringify(schedule) + "\n")
  }

  function tick() {
    if (!active || !hasQueue || !cacheReady || !leader) return
    var t = now.getTime()
    var stale = t - schedule.fetchedAt >= refreshMs
    if (stale && !loading && t - lastAttempt >= retryMs) refresh()
    notify()
  }

  function notify() {
    var due = OutageModel.dueNotices(OutageModel.events(schedule, queue, now), now.getTime(), sent)
    if (due.length === 0) return
    var next = Object.assign({}, sent)
    for (var i = 0; i < due.length; i++) {
      next[due[i].key] = true
      if (seeded) send(due[i])
    }
    sent = next
  }

  function send(notice) {
    var until = OutageModel.clockText(notice.until)
    var headline = notice.kind === "off"
      ? strings.t("outage.notice.offTitle").arg(OutageModel.clockText(notice.at))
      : strings.t("outage.notice.onTitle")
    var body = notice.kind === "off"
      ? strings.t("outage.notice.offBody").arg(queue).arg(until)
      : strings.t("outage.notice.onBody").arg(queue).arg(until)
    Quickshell.execDetached(["omarchy-notification-send", "-g", notice.kind === "off" ? glyphOff : glyphOn,
                             "-u", "normal", headline, body])
  }

  onNowChanged: tick()
  onLeaderChanged: tick()
  onCacheReadyChanged: {
    notify()
    seeded = true
    tick()
  }
  onQueueChanged: {
    sent = ({})
    seeded = false
    notify()
    seeded = true
    tick()
  }

  FileView {
    id: cacheFile
    path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/omarchy/outage.json"
    printErrors: false
    watchChanges: true
    atomicWrites: true
    onFileChanged: reload()
    onLoaded: {
      service.schedule = OutageModel.parseCache(text())
      service.cacheReady = true
    }
    onLoadFailed: service.cacheReady = true
  }

  FileView {
    id: queueFile
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/outage-queue.json"
    printErrors: false
    watchChanges: true
    atomicWrites: true
    onFileChanged: reload()
    onLoaded: {
      var parsed = {}
      try { parsed = JSON.parse(text()) } catch (e) { parsed = {} }
      var q = parsed && OutageModel.validQueue(parsed.queue) ? String(parsed.queue) : ""
      if (q !== service.storedQueue) service.storedQueue = q
    }
  }

  Process {
    id: fetcher
    command: ["bash", "-c", "set -o pipefail; curl -fsS --proto '=https' --max-time 30 --max-filesize 4194304 -A 'Mozilla/5.0' \"$1\" | iconv -f cp1251 -t utf-8", "outage", service.sourceUrl]
    stdout: StdioCollector {
      onStreamFinished: service.accept(text)
    }
    onExited: service.loading = false
  }
}
