import QtQuick
import Quickshell
import Quickshell.Io
import "AlertModel.js" as AlertModel

Item {
  id: service

  property bool active: true
  property bool leader: false
  property string region: "Житомирська область"
  property date now: new Date()

  readonly property string sourceUrl: "https://vadimklimenko.com/map/statuses.json"
  readonly property string glyph: "\u{F0026}"
  readonly property bool regionValid: AlertModel.validRegion(region)

  property var snapshot: AlertModel.sanitize(null)

  readonly property bool known: active && regionValid && snapshot.known && snapshot.region === region
  readonly property bool alerting: known && snapshot.alerting
  readonly property string level: alerting ? snapshot.level : ""
  readonly property bool whole: alerting && snapshot.whole
  readonly property int districts: alerting ? snapshot.districts : 0
  readonly property string sinceText: alerting ? AlertModel.clockText(snapshot.since) : ""
  readonly property string durationText: alerting ? AlertModel.duration(now.getTime(), snapshot.since) : ""

  function poll() {
    if (!active || !leader || !regionValid || fetcher.running) return
    fetcher.running = true
  }

  function accept(text) {
    var r = AlertModel.parseAlerts(text, region)
    if (!r.ok) return
    var next = AlertModel.sanitize({ known: true, alerting: r.alerting, level: r.level, since: r.since, whole: r.whole,
                                     districts: r.districts, checkedAt: Date.now(), region: region })
    snapshot = next
    stateFile.setText(JSON.stringify(next) + "\n")
  }

  Timer {
    interval: 60 * 1000
    repeat: true
    running: service.active && service.leader && service.regionValid
    triggeredOnStart: true
    onTriggered: service.poll()
  }

  FileView {
    id: stateFile
    path: (Quickshell.env("XDG_RUNTIME_DIR") || Quickshell.env("HOME") + "/.cache") + "/nnc-island-alert.json"
    printErrors: false
    watchChanges: true
    atomicWrites: true
    onFileChanged: reload()
    onLoaded: service.snapshot = AlertModel.parseState(text())
  }

  Process {
    id: fetcher
    command: ["curl", "-fsS", "--proto", "=https", "--max-time", "20", "--max-filesize", "262144", "-A", "Mozilla/5.0", service.sourceUrl]
    stdout: StdioCollector {
      onStreamFinished: service.accept(text)
    }
  }
}
