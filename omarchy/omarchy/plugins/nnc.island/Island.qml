import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "OsdModel.js" as OsdModel
import "IslandModel.js" as IslandModel
import "OutageModel.js" as OutageModel
import "CalendarModel.js" as CalendarModel

BarWidget {
  id: root
  moduleName: "nnc.island"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property color islandColor: Qt.rgba(Commons.Color.bar.background.r, Commons.Color.bar.background.g, Commons.Color.bar.background.b, 1)
  readonly property color borderColor: Util.alpha(Commons.Color.bar.text, 0.10)
  readonly property color inkColor: Commons.Color.bar.text
  readonly property color dimColor: Util.alpha(Commons.Color.bar.text, 0.6)
  readonly property color trackColor: Util.alpha(Commons.Color.bar.text, 0.14)
  readonly property color recColor: Commons.Color.urgent
  readonly property color micColor: Commons.Color.warning
  readonly property color accentColor: Commons.Color.accent
  property int windowBorderSize: 2
  readonly property var windowBorder: Border.hyprlandActiveSpec(Commons.Color.accent, windowBorderSize)

  readonly property int inset: Style.space(2)
  readonly property int compactHeight: Math.max(Style.space(18), barSize - inset * 2)
  readonly property int padX: Style.space(12)
  readonly property int slotGap: Style.space(8)
  readonly property int cardPad: Style.space(16)
  readonly property bool topBar: !vertical && (!bar || bar.position === "top")
  readonly property bool locked: !!bar && !!bar.sessionLocked

  property date now: new Date()
  readonly property string timeFormat: setting("format", "HH:mm")
  readonly property var formatLocale: Qt.locale(Commons.I18n.formatLocale)
  readonly property string timeText: formatLocale.toString(now, timeFormat)
  readonly property string dateText: formatLocale.toString(now, setting("dateFormat", "dddd, d MMMM"))

  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var player: IslandModel.pickPlayer(players)
  readonly property bool hasMedia: !!player
  readonly property bool playing: hasMedia && player.isPlaying
  readonly property string trackTitle: hasMedia ? IslandModel.plain(player.trackTitle) : ""
  readonly property string trackArtist: hasMedia ? IslandModel.plain(player.trackArtist) : ""
  readonly property string artUrl: hasMedia && player.trackArtUrl ? String(player.trackArtUrl) : ""

  property bool recording: false
  property real recordingSince: 0
  readonly property string recordingText: IslandModel.clock((now.getTime() - recordingSince) / 1000)

  readonly property var source: Pipewire.defaultAudioSource
  readonly property bool micMuted: source && source.audio ? source.audio.muted : false
  readonly property var nodes: Pipewire.nodes ? Pipewire.nodes.values : []
  readonly property var nodeNames: {
    var names = []
    for (var i = 0; i < nodes.length; i++)
      if (nodes[i] && nodes[i].name) names.push(String(nodes[i].name))
    return names
  }
  readonly property bool micInUse: {
    if (micMuted) return false
    for (var i = 0; i < nodes.length; i++) {
      var node = nodes[i]
      if (!node || !node.isStream || node.isSink !== false || (node.audio && node.audio.muted)) continue
      if (AudioNodes.isShellLevelMeter(node.name) || AudioNodes.platformHides(node.name, nodeNames)) continue
      return true
    }
    return false
  }

  property string osdIcon: ""
  property string osdMessage: ""
  property int osdValue: 0
  property int osdMax: 100
  property bool osdProgress: false

  property string noteApp: ""
  property string noteSummary: ""
  property string noteBody: ""
  property string noteIcon: ""
  property var seenNotes: ({})
  property bool notesSeeded: false

  property string flash: ""
  property bool hoverOpen: false
  property bool pinned: false

  readonly property string expandedMode: {
    if (locked) return ""
    if (flash !== "") return flash
    if (underFullscreen) return ""
    if (hoverOpen || pinned) return hasMedia ? "media" : "info"
    return ""
  }

  readonly property int infoRows: (recording ? 1 : 0) + (micInUse ? 1 : 0)
  readonly property bool outageLeader: {
    var w = root.QsWindow.window
    var s = w ? w.screen : null
    var all = Quickshell.screens
    return !!s && all.length > 0 && all[0].name === s.name
  }
  property bool queueMenuOpen: false
  readonly property real osdWidth: Style.space(320)
  readonly property real osdHeight: compactHeight + Style.space(14)
  readonly property real noteWidth: Style.space(400)
  readonly property real noteHeight: Style.space(76)
  readonly property real mediaWidth: Style.space(420)
  readonly property real alertRowHeight: Style.space(54)
  readonly property color alertColor: alert.level === "yellow" ? Commons.Color.warning : recColor
  readonly property real mediaHeight: Style.space(156) + (recording ? Style.space(36) : 0)
    + (outage.active ? mediaOutageBlock.fullHeight + Style.space(6) : 0)
    + (alert.active ? alertRowHeight : 0)
  readonly property bool infoHasRight: infoRows > 0 || outage.active || alert.active
  readonly property real infoWidth: infoHasRight ? Style.space(outage.active ? 420 : 340) : Style.space(4)
  readonly property real infoHeight: Style.space(32) + infoRows * Style.space(30)
    + (outage.active ? outageBlock.fullHeight + Style.space(10) : 0)
    + (alert.active ? alertRowHeight : 0)

  readonly property real calWidth: Style.space(316)
  readonly property real calCell: Style.space(36)
  readonly property real calHeight: Style.space(32 + 56 + 24 + 14 + 32 + 26) + calCell * 6
  property int calOffset: 0
  readonly property int nowYear: now.getFullYear()
  readonly property int nowMonth: now.getMonth()
  readonly property int nowDay: now.getDate()
  readonly property bool splitMode: expandedMode === "media" || expandedMode === "info"
  readonly property real rightWidth: hasMedia ? mediaWidth : infoWidth
  readonly property real rightHeight: hasMedia ? mediaHeight : infoHeight
  property real splitWidth: calWidth + rightWidth
  Behavior on splitWidth {
    NumberAnimation { duration: Style.duration(root.resizeMs); easing.type: Easing.Bezier; easing.bezierCurve: root.easeSmooth }
  }

  readonly property real targetWidth: {
    if (expandedMode === "osd") return osdWidth
    if (expandedMode === "notification") return noteWidth
    if (splitMode) return calWidth + rightWidth
    return pill.width
  }
  readonly property real targetHeight: {
    if (expandedMode === "osd") return osdHeight
    if (expandedMode === "notification") return noteHeight
    if (splitMode) return Math.max(calHeight, rightHeight)
    return pill.height
  }

  readonly property var easeSmooth: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]
  readonly property var easeExit: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
  readonly property int openMs: 400
  readonly property int switchMs: 440
  readonly property int resizeMs: 380
  readonly property int closeMs: 480

  property real cardWidth: 0
  property real cardHeight: 0
  property string morphMode: ""
  property string morphKind: ""
  property real closeSpan: 1
  readonly property real morphProgress: {
    var d = cardHeight - pill.height
    if (expandedMode === "") return Math.max(0, Math.min(1, d / closeSpan))
    var span = targetHeight - pill.height
    return span > 1 ? Math.max(0, d / span) : 1
  }
  readonly property real ghostOpacity: morphKind === "open" || morphKind === "close"
    ? Math.max(0, Math.min(1, 1 - morphProgress / 0.3)) : 0
  readonly property real contentFade: expandedMode === "" ? Math.max(0, Math.min(1, (morphProgress - 0.22) / 0.5)) : 1

  onTargetWidthChanged: Qt.callLater(morph)
  onTargetHeightChanged: Qt.callLater(morph)
  Component.onCompleted: morph()

  function morph() {
    var mode = expandedMode
    var from = morphMode
    morphMode = mode
    var anims = [openMorph, switchMorph, resizeMorph, closeMorph]
    for (var i = 0; i < anims.length; i++) anims[i].stop()
    if (mode === "" && !overlay.shown) {
      cardWidth = targetWidth
      cardHeight = targetHeight
      return
    }
    var next = mode === "" ? closeMorph : (from === "" ? openMorph : (from !== mode ? switchMorph : resizeMorph))
    morphKind = next === closeMorph ? "close" : (next === openMorph ? "open" : "other")
    if (next === closeMorph) closeSpan = Math.max(1, cardHeight - pill.height)
    next.toWidth = targetWidth
    next.toHeight = targetHeight
    next.start()
  }

  component Morph: ParallelAnimation {
    id: morphAnim
    property int ms: 400
    property int kind: Easing.Bezier
    property real overshoot: 1.0
    property var curve: root.easeSmooth
    property real toWidth: 0
    property real toHeight: 0
    property int heightLag: 0

    NumberAnimation {
      target: root
      property: "cardWidth"
      to: morphAnim.toWidth
      duration: Style.duration(morphAnim.ms)
      easing.type: morphAnim.kind
      easing.overshoot: morphAnim.overshoot
      easing.bezierCurve: morphAnim.curve
    }
    NumberAnimation {
      target: root
      property: "cardHeight"
      to: morphAnim.toHeight
      duration: Style.duration(morphAnim.ms + morphAnim.heightLag)
      easing.type: morphAnim.kind
      easing.overshoot: morphAnim.overshoot * 0.7
      easing.bezierCurve: morphAnim.curve
    }
  }

  Morph { id: openMorph; ms: root.openMs; kind: Easing.OutBack; overshoot: 1.1; heightLag: 40 }
  Morph { id: switchMorph; ms: root.switchMs; kind: Easing.OutBack; overshoot: 0.8; heightLag: 40 }
  Morph { id: resizeMorph; ms: root.resizeMs }
  Morph { id: closeMorph; ms: root.closeMs; curve: root.easeExit }

  function viewX(viewWidth, leftMargin) {
    return Math.round(anchorX - viewWidth / 2) - card.x + leftMargin
  }

  property real anchorX: 0
  property real anchorY: 0

  function syncAnchor() {
    var p = pill.mapToItem(null, pill.width / 2, 0)
    anchorX = Math.round(p.x)
    anchorY = Math.round(p.y)
  }

  function showTransient(kind, ms) {
    syncAnchor()
    flash = kind
    transientTimer.interval = ms
    transientTimer.restart()
  }

  function showOsd(payloadJson) {
    var p = {}
    try { p = JSON.parse(payloadJson || "{}") } catch (e) { return }
    var next = OsdModel.stateForShow(p.icon || "", p.message || "", p.value === undefined ? "" : String(p.value),
      p.max === undefined ? "100" : String(p.max), p.progressText || "", p.duration === undefined ? "1200" : String(p.duration),
      Commons.I18n.formatNumber)
    osdIcon = next.icon
    osdMessage = IslandModel.plain(next.message)
    osdMax = next.maxValue
    osdValue = next.value
    osdProgress = next.hasProgress
    showTransient("osd", next.duration > 0 ? Math.max(900, next.duration) : 1500)
  }

  function showNotification(row) {
    noteApp = IslandModel.plain(row.app || row.source)
    noteSummary = IslandModel.plain(row.summary)
    noteBody = IslandModel.plain(row.body)
    var image = IslandModel.localImage(row.image)
    var named = IslandModel.safeIconName(row.appIcon)
    noteIcon = image !== "" ? image : (named !== "" ? Quickshell.iconPath(named, true) : "")
    if (noteSummary === "" && noteBody === "") return
    showTransient("notification", 4500)
  }

  function readNotes(text) {
    var rows = IslandModel.parseRows(text)
    var fresh = notesSeeded ? IslandModel.newestUnseen(rows, seenNotes) : null
    var keys = IslandModel.keysOf(rows)
    for (var k in seenNotes) keys[k] = true
    seenNotes = keys
    notesSeeded = true
    if (fresh) showNotification(fresh)
  }

  function togglePlay() {
    if (player && player.canTogglePlaying) player.togglePlaying()
  }

  onRecordingChanged: if (recording) recordingSince = Date.now()
  onExpandedModeChanged: {
    if (expandedMode !== "") {
      syncAnchor()
      overlayHide.stop()
      overlay.shown = true
    } else {
      syncAnchor()
      overlayHide.restart()
      queueMenuOpen = false
      calOffset = 0
    }
  }
  onPlayerChanged: if (!player && expandedMode === "media") pinned = false

  implicitWidth: pill.width
  implicitHeight: barSize

  Timer {
    interval: root.recording || root.expandedMode !== "" ? 1000 : 10000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.now = new Date()
  }

  Outage {
    id: outage
    active: root.setting("outage", true) !== false
    leader: root.outageLeader
    fallbackQueue: String(root.setting("outageQueue", ""))
    now: root.now
  }

  Alert {
    id: alert
    active: root.setting("alerts", true) !== false
    leader: root.outageLeader
    region: String(root.setting("alertRegion", "Житомирська область"))
    now: root.now
  }

  Timer {
    id: transientTimer
    onTriggered: root.flash = ""
  }

  Process {
    running: true
    command: ["hyprctl", "getoption", "general:border_size", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var size = parseInt(JSON.parse(text).int, 10)
          if (size >= 0 && size <= 20) root.windowBorderSize = size
        } catch (e) {}
      }
    }
  }

  Timer {
    id: overlayHide
    interval: Style.duration(root.closeMs + 40) + 40
    onTriggered: if (root.expandedMode === "") overlay.shown = false
  }

  Timer {
    id: hoverLeave
    interval: 260
    onTriggered: if (!pillHover.hovered && !cardHover.hovered) root.hoverOpen = false
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.playing && root.expandedMode === "media"
    onTriggered: if (root.player) root.player.positionChanged()
  }

  Timer {
    interval: 2000
    repeat: true
    running: true
    onTriggered: recPid.reload()
  }

  FileView {
    id: recPid
    path: (Quickshell.env("XDG_RUNTIME_DIR") || Quickshell.env("HOME") + "/.local/state/omarchy") + "/omarchy-screenrecord-pid"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.recording = /^[0-9]+$/.test(String(text()).trim())
    onLoadFailed: root.recording = false
  }

  FileView {
    id: liveNotes
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/notifications/live.json"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.readNotes(text())
    onLoadFailed: root.notesSeeded = true
  }

  ShellIpc {
    target: "osd"
    function show(payloadJson: string): string {
      root.showOsd(payloadJson)
      return "ok"
    }
    function close(): string {
      if (root.flash === "osd") root.flash = ""
      return "ok"
    }
    function state(): string { return root.flash === "osd" ? "open" : "closed" }
    function ping(): string { return "ok" }
  }

  ShellIpc {
    target: "nnc.island"
    function toggle(): string {
      root.pinned = !root.pinned
      return root.pinned ? "open" : "closed"
    }
    function ping(): string { return "ok" }
  }

  component CompactRow: Row {
    height: root.compactHeight
    spacing: 0

    Slot {
      on: root.playing
      lead: false
      Art {
        width: root.compactHeight - Style.space(8)
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        source: root.artUrl
      }
    }

    Slot {
      on: root.recording && !root.playing
      lead: false
      RecDot { anchors.verticalCenter: parent.verticalCenter }
    }

    IText {
      text: root.timeText
      font.bold: true
      anchors.verticalCenter: parent.verticalCenter
    }

    Slot {
      on: root.playing
      Bars {
        live: root.playing
        barHeight: Math.round(root.compactHeight * 0.45)
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Slot {
      on: root.recording
      IText {
        text: root.recordingText
        color: root.recColor
        font.features: { "tnum": 1 }
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Slot {
      on: root.micInUse && !root.recording
      Rectangle {
        width: Style.space(7)
        height: width
        radius: width / 2
        color: root.micColor
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Slot {
      on: outage.showSlot

      Glyph {
        text: outage.glyph
        color: outage.off ? root.recColor : root.inkColor
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter
        Behavior on color { ColorAnimation { duration: Style.duration(300) } }
      }

      IText {
        visible: text !== ""
        text: outage.countdownText
        color: outage.off ? root.recColor : root.inkColor
        font.features: { "tnum": 1 }
        anchors.verticalCenter: parent.verticalCenter
        Behavior on color { ColorAnimation { duration: Style.duration(300) } }
      }
    }

    Slot {
      on: alert.alerting

      Glyph {
        text: alert.glyph
        color: root.alertColor
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter
        Behavior on color { ColorAnimation { duration: Style.duration(300) } }
      }

      IText {
        visible: text !== ""
        text: alert.durationText
        color: root.alertColor
        font.features: { "tnum": 1 }
        anchors.verticalCenter: parent.verticalCenter
        Behavior on color { ColorAnimation { duration: Style.duration(300) } }
      }
    }
  }

  component View: Item {
    id: view
    property string mode: ""
    property bool shown: root.expandedMode === mode
    property real reveal: 0
    opacity: reveal * root.contentFade
    visible: opacity > 0
    scale: 0.96 + 0.04 * root.contentFade
    transformOrigin: Item.Top
    transform: Translate { y: (1 - view.reveal) * -Style.space(6) }

    onShownChanged: {
      revealIn.stop()
      revealOut.stop()
      if (shown) revealIn.start()
      else if (root.expandedMode !== "") revealOut.start()
    }

    Connections {
      target: overlay
      function onShownChanged() {
        if (!overlay.shown) {
          revealIn.stop()
          revealOut.stop()
          view.reveal = 0
        }
      }
    }

    SequentialAnimation {
      id: revealIn
      PauseAnimation { duration: Style.duration(20) }
      NumberAnimation {
        target: view
        property: "reveal"
        to: 1
        duration: Style.duration(250)
        easing.type: Easing.Bezier
        easing.bezierCurve: root.easeSmooth
      }
    }

    NumberAnimation {
      id: revealOut
      target: view
      property: "reveal"
      to: 0
      duration: Style.duration(200)
      easing.type: Easing.OutCubic
    }
  }

  component Slot: Item {
    id: slot
    property bool on: false
    property bool lead: true
    default property alias content: inner.data
    readonly property real fullWidth: inner.implicitWidth + root.slotGap
    width: on ? fullWidth : 0
    height: root.compactHeight
    visible: width > 0.5
    opacity: on ? 1 : 0
    clip: true
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Behavior on width {
      NumberAnimation { duration: Style.duration(360); easing.type: Easing.Bezier; easing.bezierCurve: root.easeSmooth }
    }
    Behavior on opacity {
      NumberAnimation { duration: Style.duration(slot.on ? 320 : 160); easing.type: Easing.OutCubic }
    }

    Row {
      id: inner
      x: slot.lead ? root.slotGap : 0
      height: parent.height
      spacing: Style.space(3)
      scale: slot.on ? 1 : 0.7
      Behavior on scale {
        NumberAnimation { duration: Style.duration(360); easing.type: Easing.OutBack; easing.overshoot: 1.4 }
      }
    }
  }

  component IText: Text {
    textFormat: Text.PlainText
    color: root.inkColor
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
    maximumLineCount: 1
  }

  component Glyph: Text {
    textFormat: Text.PlainText
    color: root.inkColor
    font.family: Style.font.family
    font.pixelSize: Style.font.title
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
  }

  component Bars: Row {
    id: bars
    property bool live: false
    property real barHeight: Style.space(12)
    property var levels: [0.4, 0.8, 0.55, 0.9]
    spacing: Style.space(2)
    height: barHeight

    Timer {
      interval: 160
      repeat: true
      running: bars.live && bars.visible
      onTriggered: bars.levels = [0.25 + Math.random() * 0.75, 0.25 + Math.random() * 0.75,
                                  0.25 + Math.random() * 0.75, 0.25 + Math.random() * 0.75]
    }

    Repeater {
      model: 4
      Rectangle {
        required property int index
        width: Style.space(3)
        radius: width / 2
        anchors.bottom: parent.bottom
        height: Math.max(width, bars.barHeight * (bars.live ? bars.levels[index] : 0.3))
        color: root.accentColor
        Behavior on height { NumberAnimation { duration: 170; easing.type: Easing.InOutSine } }
      }
    }
  }

  component RecDot: Rectangle {
    id: dot
    width: Style.space(8)
    height: width
    radius: width / 2
    color: root.recColor
    SequentialAnimation on opacity {
      running: dot.visible && root.recording
      loops: Animation.Infinite
      NumberAnimation { to: 0.35; duration: Style.duration(700); easing.type: Easing.OutCubic }
      NumberAnimation { to: 1; duration: Style.duration(700); easing.type: Easing.OutCubic }
    }
  }

  component Art: Rectangle {
    id: art
    property string source: ""
    property string shown: ""
    color: root.trackColor
    onSourceChanged: if (source === "") shown = ""

    Rectangle {
      id: artMask
      anchors.fill: parent
      radius: art.radius
      visible: false
      layer.enabled: true
      layer.smooth: true
    }

    Image {
      id: artLoader
      visible: false
      source: art.source
      asynchronous: true
      cache: true
      sourceSize.width: 128
      sourceSize.height: 128
      onStatusChanged: if (status === Image.Ready) art.shown = String(source)
    }

    Image {
      id: artImage
      anchors.fill: parent
      visible: false
      source: art.shown
      fillMode: Image.PreserveAspectCrop
      asynchronous: false
      cache: true
      sourceSize.width: 128
      sourceSize.height: 128
    }

    MultiEffect {
      anchors.fill: parent
      visible: artImage.status === Image.Ready
      source: artImage
      maskEnabled: true
      maskSource: artMask
      maskThresholdMin: 0.5
      maskSpreadAtMin: 1.0
    }

    Glyph {
      anchors.centerIn: parent
      visible: artImage.status !== Image.Ready
      text: "\u{F0387}"
      color: root.dimColor
      font.pixelSize: Math.max(Style.font.caption, parent.height * 0.5)
    }
  }

  component CtrlButton: Item {
    id: ctrl
    property string glyph: ""
    property real size: Style.space(32)
    property bool enabledAction: true
    signal clicked()
    width: size
    height: size
    opacity: enabledAction ? 1 : 0.35

    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: root.inkColor
      opacity: ctrlArea.pressed ? 0.22 : (ctrlArea.containsMouse ? 0.12 : 0)
      scale: ctrlArea.containsMouse ? 1 : 0.8
      Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      Behavior on scale { NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
    }

    Glyph {
      anchors.centerIn: parent
      text: ctrl.glyph
      font.pixelSize: ctrl.size * 0.6
      scale: ctrlArea.pressed ? 0.86 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(ctrlArea.pressed ? 90 : 320); easing.type: ctrlArea.pressed ? Easing.OutCubic : Easing.OutBack; easing.overshoot: 2.4 } }
    }

    MouseArea {
      id: ctrlArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      enabled: ctrl.enabledAction
      onClicked: ctrl.clicked()
    }
  }

  Rectangle {
    id: pill
    anchors.centerIn: parent
    height: root.compactHeight
    width: Math.ceil(compactRow.implicitWidth + root.padX * 2)
    radius: height / 2
    color: root.islandColor
    border.width: 1
    border.color: root.borderColor


    CompactRow {
      id: compactRow
      anchors.centerIn: parent
    }

    HoverHandler {
      id: pillHover
      enabled: !root.locked
      onHoveredChanged: {
        if (hovered) {
          hoverLeave.stop()
          if (!root.underFullscreen) {
            root.syncAnchor()
            root.hoverOpen = true
          }
        } else {
          hoverLeave.restart()
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: function(mouse) {
        if (mouse.button === Qt.MiddleButton) {
          root.togglePlay()
        } else if (mouse.button === Qt.RightButton) {
          IpcRegistry.call("notifications", "showHistory", [])
        } else if (!root.underFullscreen) {
          root.syncAnchor()
          root.hoverOpen = true
        }
      }
    }
  }

  PanelWindow {
    id: overlay

    readonly property var hostWindow: root.QsWindow.window
    readonly property var hostScreen: hostWindow ? hostWindow.screen : null
    property bool shown: false

    screen: hostScreen
    visible: shown && root.topBar && hostScreen !== null
    color: "transparent"
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Math.ceil(root.anchorY + Style.space(480))
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nnc-island"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: card }

    HyprlandFocusGrab {
      active: overlay.visible && root.pinned && root.flash === ""
      windows: overlay.hostWindow ? [overlay, overlay.hostWindow] : [overlay]
      onCleared: {
        root.pinned = false
        root.hoverOpen = false
      }
    }

    BorderSurface {
      id: card
      x: Math.round(root.anchorX - width / 2)
      y: root.anchorY
      width: root.cardWidth
      height: root.cardHeight
      readonly property bool open: root.expandedMode !== "" || root.morphProgress > 0.15
      radius: Math.min(height / 2, Math.max(Style.cornerRadius, root.compactHeight / 2))
      color: root.islandColor
      borderSpec: open ? root.windowBorder : Border.flat(root.borderColor, 1)
      clip: true

      CompactRow {
        x: root.viewX(pill.width, (pill.width - width) / 2)
        y: 0
        opacity: root.ghostOpacity
        visible: opacity > 0
      }

      HoverHandler {
        id: cardHover
        onHoveredChanged: {
          if (hovered) hoverLeave.stop()
          else hoverLeave.restart()
        }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.MiddleButton) {
            root.togglePlay()
          } else if (root.expandedMode === "notification") {
            IpcRegistry.call("notifications", "invokeLast", [])
            root.flash = ""
          }
        }
      }

      View {
        id: osdView
        mode: "osd"
        x: root.viewX(root.osdWidth, root.cardPad + Style.space(4))
        y: 0
        width: root.osdWidth - (root.cardPad + Style.space(4)) - (root.cardPad + Style.space(4))
        height: root.osdHeight - (0) - (0)

        Glyph {
          id: osdGlyph
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(24)
          text: root.osdIcon
          font.pixelSize: Style.font.title + Style.space(2)
        }

        IText {
          id: osdReadout
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          visible: root.osdMessage !== ""
          width: root.osdProgress ? Style.space(44) : parent.width - osdGlyph.width - Style.space(12)
          horizontalAlignment: root.osdProgress ? Text.AlignRight : Text.AlignLeft
          text: root.osdMessage
          font.bold: true
          font.features: { "tnum": 1 }
        }

        Rectangle {
          visible: root.osdProgress
          anchors.left: osdGlyph.right
          anchors.leftMargin: Style.space(12)
          anchors.right: osdReadout.left
          anchors.rightMargin: Style.space(12)
          anchors.verticalCenter: parent.verticalCenter
          height: Style.space(6)
          radius: height / 2
          color: root.trackColor

          Rectangle {
            anchors.left: parent.left
            height: parent.height
            radius: height / 2
            width: parent.width * (root.osdMax > 0 ? root.osdValue / root.osdMax : 0)
            color: root.accentColor
            Behavior on width { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
          }
        }
      }

      View {
        id: noteView
        mode: "notification"
        x: root.viewX(root.noteWidth, root.cardPad + Style.space(4))
        y: root.cardPad
        width: root.noteWidth - (root.cardPad + Style.space(4)) - (root.cardPad + Style.space(8))
        height: root.noteHeight - (root.cardPad) - (root.cardPad)

        Rectangle {
          id: noteIconBox
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(40)
          height: width
          radius: Style.space(10)
          color: root.trackColor
          clip: true

          Image {
            id: noteImage
            anchors.fill: parent
            anchors.margins: root.noteIcon.indexOf("file://") === 0 ? 0 : Style.space(6)
            source: noteView.visible ? root.noteIcon : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 96
            sourceSize.height: 96
          }

          Glyph {
            anchors.centerIn: parent
            visible: noteImage.status !== Image.Ready
            text: "\u{F009A}"
          }
        }

        Column {
          anchors.left: noteIconBox.right
          anchors.leftMargin: Style.space(12)
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(1)

          IText {
            width: parent.width
            visible: text !== ""
            text: root.noteApp
            color: root.dimColor
            font.pixelSize: Style.font.caption
          }
          IText {
            width: parent.width
            visible: text !== ""
            text: root.noteSummary
            font.bold: true
          }
          IText {
            width: parent.width
            visible: text !== ""
            text: root.noteBody
            color: root.dimColor
            font.pixelSize: Style.font.bodySmall
          }
        }
      }

      View {
        id: calView
        mode: "calendar"
        shown: root.splitMode
        x: root.viewX(root.splitWidth, root.cardPad + Style.space(4))
        y: root.cardPad
        width: root.calWidth - (root.cardPad + Style.space(4)) - Style.space(16)
        height: root.calHeight - root.cardPad * 2

        readonly property var month: CalendarModel.shiftMonth(root.nowYear, root.nowMonth, root.calOffset)
        readonly property var cells: CalendarModel.monthGrid(month.year, month.month, root.formatLocale.firstDayOfWeek,
                                                             new Date(root.nowYear, root.nowMonth, root.nowDay))
        readonly property real cellWidth: width / 7
        property int direction: 1
        property real wheelDelta: 0

        function capital(text) {
          var t = String(text || "")
          return t.charAt(0).toUpperCase() + t.slice(1)
        }

        function shift(delta) {
          if (delta === 0) return
          direction = delta > 0 ? 1 : -1
          root.calOffset += delta
          monthSwap.restart()
        }

        Rectangle {
          visible: root.hasMedia || root.infoHasRight
          x: root.calWidth - (root.cardPad + Style.space(4)) - 1
          y: Style.space(4)
          width: 1
          height: Math.max(root.calHeight, root.rightHeight) - root.cardPad * 2 - Style.space(8)
          color: root.borderColor
        }

        IText {
          id: calTime
          anchors.left: parent.left
          anchors.top: parent.top
          height: Style.space(56)
          verticalAlignment: Text.AlignVCenter
          text: root.formatLocale.toString(root.now, root.timeFormat)
          font.bold: true
          font.pixelSize: Math.round(Style.font.display * 1.35)
          font.features: { "tnum": 1 }
        }

        IText {
          id: calDate
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: calTime.bottom
          height: Style.space(24)
          verticalAlignment: Text.AlignVCenter
          text: calView.capital(root.dateText)
          color: root.dimColor
          font.pixelSize: Style.font.subtitle
        }

        Item {
          id: calHeader
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: calDate.bottom
          anchors.topMargin: Style.space(14)
          height: Style.space(32)

          IText {
            anchors.left: parent.left
            anchors.right: calNav.left
            anchors.verticalCenter: parent.verticalCenter
            text: calView.capital(root.formatLocale.standaloneMonthName(calView.month.month, Locale.LongFormat))
              + (calView.month.year !== root.nowYear ? " " + calView.month.year : "")
            font.bold: true
            font.pixelSize: Style.font.subtitle
            color: titleArea.containsMouse && root.calOffset !== 0 ? root.accentColor : root.inkColor
            Behavior on color { ColorAnimation { duration: Style.duration(180) } }

            MouseArea {
              id: titleArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: root.calOffset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: calView.shift(-root.calOffset)
            }
          }

          Row {
            id: calNav
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(2)

            CtrlButton {
              glyph: "\u{F0141}"
              size: Style.space(28)
              onClicked: calView.shift(-1)
            }
            CtrlButton {
              glyph: "\u{F0142}"
              size: Style.space(28)
              onClicked: calView.shift(1)
            }
          }
        }

        Row {
          id: calWeekdays
          anchors.left: parent.left
          anchors.top: calHeader.bottom
          anchors.topMargin: Style.space(6)
          height: Style.space(20)

          Repeater {
            model: CalendarModel.weekdayOrder(root.formatLocale.firstDayOfWeek)
            IText {
              required property int modelData
              width: calView.cellWidth
              height: parent.height
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
              text: root.formatLocale.dayName(modelData, Locale.ShortFormat)
              color: modelData === 0 || modelData === 6 ? Util.alpha(root.recColor, 0.75) : root.dimColor
              font.pixelSize: Style.font.caption
              font.bold: true
            }
          }
        }

        Item {
          id: calBody
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: calWeekdays.bottom
          height: root.calCell * 6

          WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(event) {
              calView.wheelDelta += event.angleDelta.y
              if (Math.abs(calView.wheelDelta) >= 120) {
                calView.shift(calView.wheelDelta > 0 ? -1 : 1)
                calView.wheelDelta = 0
              }
            }
          }

          Grid {
            id: calGrid
            columns: 7
            transform: Translate { id: calSlide }

            Repeater {
              model: calView.cells
              Item {
                id: dayCell
                required property var modelData
                width: calView.cellWidth
                height: root.calCell

                HoverHandler { id: dayHover }

                Rectangle {
                  anchors.centerIn: parent
                  width: Math.min(parent.width, parent.height) - Style.space(4)
                  height: width
                  radius: width / 2
                  color: dayCell.modelData.today ? root.accentColor
                    : (dayHover.hovered && dayCell.modelData.inMonth ? root.trackColor : "transparent")
                  scale: dayHover.hovered && !dayCell.modelData.today ? 1.08 : 1
                  Behavior on color { ColorAnimation { duration: Style.duration(160) } }
                  Behavior on scale { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
                }

                IText {
                  anchors.centerIn: parent
                  text: String(dayCell.modelData.day)
                  font.bold: dayCell.modelData.today
                  font.features: { "tnum": 1 }
                  color: dayCell.modelData.today ? root.islandColor
                    : (!dayCell.modelData.inMonth ? Util.alpha(root.inkColor, 0.25)
                    : (dayCell.modelData.weekend ? Util.alpha(root.recColor, 0.85) : root.inkColor))
                }
              }
            }
          }

          ParallelAnimation {
            id: monthSwap
            NumberAnimation {
              target: calGrid
              property: "opacity"
              from: 0
              to: 1
              duration: Style.duration(260)
              easing.type: Easing.OutCubic
            }
            NumberAnimation {
              target: calSlide
              property: "x"
              from: calView.direction * Style.space(28)
              to: 0
              duration: Style.duration(360)
              easing.type: Easing.Bezier
              easing.bezierCurve: root.easeSmooth
            }
          }
        }
      }

      View {
        id: mediaView
        mode: "media"
        x: root.viewX(root.calWidth + root.mediaWidth, root.calWidth + Style.space(16))
        y: root.cardPad
        width: root.mediaWidth - Style.space(16) - (root.cardPad + Style.space(4))
        height: root.mediaHeight - (root.cardPad) - (root.cardPad)

        readonly property real length: root.player && root.player.lengthSupported ? root.player.length : 0
        readonly property real position: root.player && root.player.positionSupported ? root.player.position : 0
        readonly property bool canSeek: !!root.player && root.player.canSeek && root.player.positionSupported && length > 0
        property real scrubPosition: -1
        readonly property real shownPosition: scrubPosition >= 0 ? scrubPosition : position

        Timer {
          id: seekSettle
          interval: 800
          onTriggered: {
            mediaView.scrubPosition = -1
            if (root.player) root.player.positionChanged()
          }
        }

        Art {
          id: mediaArt
          anchors.left: parent.left
          anchors.top: parent.top
          width: Style.space(56)
          height: width
          radius: Style.space(4)
          source: root.artUrl
        }

        Column {
          anchors.left: mediaArt.right
          anchors.leftMargin: Style.space(14)
          anchors.right: mediaBars.left
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: mediaArt.verticalCenter
          spacing: Style.space(2)

          IText {
            width: parent.width
            text: root.trackTitle !== "" ? root.trackTitle : strings.t("unknownTrack")
            font.bold: true
            font.pixelSize: Style.font.subtitle
          }
          IText {
            width: parent.width
            visible: text !== ""
            text: root.playing ? root.trackArtist : (root.trackArtist !== "" ? root.trackArtist + " · " + strings.t("notPlaying") : strings.t("notPlaying"))
            color: root.dimColor
          }
        }

        Bars {
          id: mediaBars
          anchors.right: parent.right
          anchors.verticalCenter: mediaArt.verticalCenter
          live: root.playing
          barHeight: Style.space(18)
        }

        Item {
          id: progressRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: mediaArt.bottom
          anchors.topMargin: Style.space(12)
          height: Style.space(14)
          visible: mediaView.length > 0

          IText {
            id: posText
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: IslandModel.clock(mediaView.shownPosition)
            color: root.dimColor
            font.pixelSize: Style.font.caption
            font.features: { "tnum": 1 }
          }

          IText {
            id: lenText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: IslandModel.clock(mediaView.length)
            color: root.dimColor
            font.pixelSize: Style.font.caption
            font.features: { "tnum": 1 }
          }

          Rectangle {
            id: seekTrack
            readonly property bool active: seekArea.containsMouse || seekArea.pressed
            readonly property real fraction: Math.max(0, Math.min(1, mediaView.length > 0 ? mediaView.shownPosition / mediaView.length : 0))
            anchors.left: posText.right
            anchors.leftMargin: Style.space(10)
            anchors.right: lenText.left
            anchors.rightMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            height: active && mediaView.canSeek ? Style.space(6) : Style.space(4)
            radius: height / 2
            color: root.trackColor
            Behavior on height { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutBack; easing.overshoot: 2.0 } }

            Rectangle {
              id: seekFill
              anchors.left: parent.left
              height: parent.height
              radius: height / 2
              width: parent.width * seekTrack.fraction
              color: root.accentColor
              Behavior on width {
                enabled: root.playing && mediaView.scrubPosition < 0 && !seekArea.pressed
                NumberAnimation { duration: 1000; easing.type: Easing.Linear }
              }
            }

            Rectangle {
              x: seekFill.width - width / 2
              anchors.verticalCenter: parent.verticalCenter
              width: Style.space(12)
              height: width
              radius: width / 2
              color: root.inkColor
              opacity: seekTrack.active && mediaView.canSeek ? 1 : 0
              scale: seekTrack.active && mediaView.canSeek ? 1 : 0.6
              Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
              Behavior on scale { NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
            }

            MouseArea {
              id: seekArea
              anchors.fill: parent
              anchors.topMargin: -Style.space(8)
              anchors.bottomMargin: -Style.space(8)
              anchors.leftMargin: -Style.space(4)
              anchors.rightMargin: -Style.space(4)
              enabled: mediaView.canSeek
              hoverEnabled: true
              preventStealing: true
              cursorShape: mediaView.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

              function positionAt(mx) {
                var f = Math.max(0, Math.min(1, (mx - Style.space(4)) / seekTrack.width))
                return f * mediaView.length
              }

              onPressed: function(mouse) {
                seekSettle.stop()
                mediaView.scrubPosition = positionAt(mouse.x)
              }
              onPositionChanged: function(mouse) { if (pressed) mediaView.scrubPosition = positionAt(mouse.x) }
              onReleased: function(mouse) {
                var target = positionAt(mouse.x)
                mediaView.scrubPosition = target
                if (root.player && mediaView.canSeek) root.player.position = target
                seekSettle.restart()
              }
              onCanceled: mediaView.scrubPosition = -1
            }
          }
        }

        Row {
          id: controls
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.top: progressRow.visible ? progressRow.bottom : mediaArt.bottom
          anchors.topMargin: Style.space(8)
          spacing: Style.space(24)

          CtrlButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "\u{F04AE}"
            enabledAction: !!root.player && root.player.canGoPrevious
            onClicked: root.player.previous()
          }
          CtrlButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: root.playing ? "\u{F03E4}" : "\u{F040A}"
            size: Style.space(40)
            enabledAction: !!root.player && root.player.canTogglePlaying
            onClicked: root.togglePlay()
          }
          CtrlButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: "\u{F04AD}"
            enabledAction: !!root.player && root.player.canGoNext
            onClicked: root.player.next()
          }
        }

        StatusRow {
          id: mediaRecRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: controls.bottom
          anchors.topMargin: Style.space(6)
          visible: root.recording
          kind: "recording"
        }

        OutageBlock {
          id: mediaOutageBlock
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: root.recording ? mediaRecRow.bottom : controls.bottom
          visible: outage.active
        }

        AlertRow {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: outage.active ? mediaOutageBlock.bottom : (root.recording ? mediaRecRow.bottom : controls.bottom)
          visible: alert.active
        }
      }

      View {
        id: infoView
        mode: "info"
        x: root.viewX(root.calWidth + root.infoWidth, root.calWidth + Style.space(16))
        y: root.cardPad
        width: Math.max(0, root.infoWidth - Style.space(16) - (root.cardPad + Style.space(4)))
        height: root.infoHeight - (root.cardPad) - (root.cardPad)

        Column {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top

          StatusRow {
            width: parent.width
            visible: root.recording
            kind: "recording"
          }
          StatusRow {
            width: parent.width
            visible: root.micInUse
            kind: "mic"
          }

          OutageBlock {
            id: outageBlock
            width: parent.width
            visible: outage.active
          }

          AlertRow {
            width: parent.width
            visible: alert.active
          }
        }
      }
    }
  }

  component DayStrip: Item {
    id: strip
    property string slots: ""
    property bool marker: false
    readonly property real cell: width / 48

    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: root.trackColor
    }

    Repeater {
      model: strip.slots.length === 48 ? 48 : 0
      Rectangle {
        required property int index
        readonly property bool lit: strip.slots.charAt(index) === "1"
        opacity: lit ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
          SequentialAnimation {
            PauseAnimation { duration: Style.duration(index * 8) }
            NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic }
          }
        }
        x: index * strip.cell
        width: Math.ceil(strip.cell)
        height: strip.height
        radius: index === 0 || index === 47 ? height / 2 : 0
        color: root.recColor
      }
    }

    Rectangle {
      visible: strip.marker
      x: Math.round(strip.width * outage.nowFraction) - width / 2
      Behavior on x { NumberAnimation { duration: Style.duration(600); easing.type: Easing.Bezier; easing.bezierCurve: root.easeSmooth } }
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(2)
      height: strip.height + Style.space(6)
      radius: width / 2
      color: root.inkColor
    }
  }

  component DayRow: Column {
    id: dayRow
    property string label: ""
    property string slots: ""
    property bool marker: false
    spacing: Style.space(4)

    Item {
      width: parent.width
      height: dayLabel.implicitHeight

      IText {
        id: dayLabel
        anchors.left: parent.left
        text: dayRow.label
        color: root.dimColor
        font.pixelSize: Style.font.caption
      }

      IText {
        anchors.left: dayLabel.right
        anchors.leftMargin: Style.space(8)
        anchors.right: parent.right
        horizontalAlignment: Text.AlignRight
        text: dayRow.slots.indexOf("1") >= 0 ? OutageModel.intervalsText(dayRow.slots) : strings.t("outage.noOutages")
        color: root.dimColor
        font.pixelSize: Style.font.caption
        font.features: { "tnum": 1 }
      }
    }

    DayStrip {
      width: parent.width
      height: Style.space(8)
      slots: dayRow.slots
      marker: dayRow.marker
    }
  }

  component OutageHeader: Item {
    height: Style.space(26)

    Glyph {
      id: outageGlyph
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(18)
      text: outage.glyph
      color: outage.off ? root.recColor : root.inkColor
      font.pixelSize: Style.font.subtitle
    }

    IText {
      anchors.left: outageGlyph.right
      anchors.leftMargin: Style.space(8)
      anchors.right: queuePicker.left
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      font.bold: outage.known
      color: outage.off ? root.recColor : (outage.known ? root.inkColor : root.dimColor)
      text: {
        if (!outage.hasQueue) return strings.t("outage.pickQueue")
        if (!outage.known) return outage.loading ? strings.t("outage.updating") : strings.t("outage.notPublished")
        if (outage.current.nextChange > 0) {
          var at = OutageModel.clockText(outage.current.nextChange)
          return (outage.off ? strings.t("outage.offUntil") : strings.t("outage.onUntil")).arg(at)
        }
        return outage.off ? strings.t("outage.off") : strings.t("outage.on")
      }
    }

    Rectangle {
      id: queuePicker
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: Style.space(24)
      width: pickerLabel.implicitWidth + Style.space(20)
      radius: height / 2
      color: pickerArea.containsMouse || root.queueMenuOpen ? Qt.lighter(root.trackColor, 1.3) : root.trackColor
      scale: pickerArea.pressed ? 0.94 : 1
      Behavior on color { ColorAnimation { duration: Style.duration(180) } }
      Behavior on width { NumberAnimation { duration: Style.duration(300); easing.type: Easing.Bezier; easing.bezierCurve: root.easeSmooth } }
      Behavior on scale { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutBack; easing.overshoot: 2.0 } }

      IText {
        id: pickerLabel
        anchors.centerIn: parent
        text: (outage.hasQueue ? strings.t("outage.queue").arg(outage.queue) : strings.t("outage.choose"))
          + " " + (root.queueMenuOpen ? "\u{F0360}" : "\u{F035D}")
        font.bold: true
        font.pixelSize: Style.font.bodySmall
        font.features: { "tnum": 1 }
      }

      MouseArea {
        id: pickerArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.queueMenuOpen = !root.queueMenuOpen
      }
    }
  }

  component OutageBlock: Column {
    id: block
    readonly property real gap: Style.space(10)
    readonly property real gridHeight: queueGrid.implicitHeight + gap
    readonly property real fullHeight: topPadding + blockHeader.height
      + (root.queueMenuOpen ? gridHeight : 0)
      + (outage.todaySlots !== "" ? todayRow.implicitHeight : 0)
      + (outage.tomorrowSlots !== "" ? tomorrowRow.implicitHeight : 0)
      + (outage.hasQueue ? footer.implicitHeight : 0)
    topPadding: gap

    OutageHeader {
      id: blockHeader
      width: parent.width
    }

    Item {
      id: gridReveal
      width: parent.width
      height: root.queueMenuOpen ? block.gridHeight : 0
      readonly property real progress: block.gridHeight > 0 ? Math.max(0, Math.min(1, height / block.gridHeight)) : 0
      visible: height > 0.5
      clip: true
      Behavior on height {
        NumberAnimation { duration: Style.duration(root.resizeMs); easing.type: Easing.Bezier; easing.bezierCurve: root.easeSmooth }
      }

      Grid {
        id: queueGrid
        y: block.gap
        width: parent.width
        columns: 6
        spacing: Style.space(6)
        readonly property real chipWidth: (width - spacing * (columns - 1)) / columns

        Repeater {
          model: OutageModel.QUEUES

          Rectangle {
            id: chip
            required property string modelData
            required property int index
            readonly property bool selected: modelData === outage.queue
            readonly property real enter: Math.max(0, Math.min(1, (gridReveal.progress - index * 0.035) / 0.55))
            width: queueGrid.chipWidth
            height: Style.space(26)
            radius: height / 2
            opacity: enter
            scale: 0.6 + 0.4 * enter
            color: selected ? root.accentColor : (chipArea.containsMouse ? Qt.lighter(root.trackColor, 1.3) : root.trackColor)
            Behavior on color { ColorAnimation { duration: Style.duration(220) } }

            IText {
              anchors.centerIn: parent
              text: chip.modelData
              Behavior on color { ColorAnimation { duration: Style.duration(220) } }
              color: chip.selected ? root.islandColor : root.inkColor
              font.bold: chip.selected
              font.features: { "tnum": 1 }
            }

            MouseArea {
              id: chipArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                outage.setQueue(chip.modelData)
                root.queueMenuOpen = false
              }
            }
          }
        }
      }
    }

    DayRow {
      id: todayRow
      width: parent.width
      topPadding: block.gap
      visible: outage.todaySlots !== ""
      label: strings.t("outage.today")
      slots: outage.todaySlots
      marker: true
    }

    DayRow {
      id: tomorrowRow
      width: parent.width
      topPadding: block.gap
      visible: outage.tomorrowSlots !== ""
      label: strings.t("outage.tomorrow")
      slots: outage.tomorrowSlots
    }

    IText {
      id: footer
      visible: outage.hasQueue
      width: parent.width
      topPadding: block.gap
      color: refreshArea.containsMouse ? root.inkColor : root.dimColor
      Behavior on color { ColorAnimation { duration: Style.duration(180) } }
      font.pixelSize: Style.font.caption
      text: {
        var stamp = outage.updatedText !== "" ? strings.t("outage.updated").arg(outage.updatedText) : ""
        var state = outage.loading ? strings.t("outage.updating") : (outage.failed ? strings.t("outage.failed") : "")
        return "\u{F0450} " + [stamp, state].filter(function(s) { return s !== "" }).join(" · ")
      }

      MouseArea {
        id: refreshArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: outage.refresh()
      }
    }
  }

  component AlertRow: Item {
    height: root.alertRowHeight

    Glyph {
      id: alertGlyph
      anchors.left: parent.left
      anchors.verticalCenter: alertText.verticalCenter
      width: Style.space(18)
      text: alert.glyph
      color: alert.alerting ? root.alertColor : root.dimColor
      font.pixelSize: Style.font.subtitle
    }

    Column {
      id: alertText
      anchors.left: alertGlyph.right
      anchors.leftMargin: Style.space(8)
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      spacing: Style.space(1)

      IText {
        width: parent.width
        font.bold: alert.alerting
        font.features: { "tnum": 1 }
        color: alert.alerting ? root.alertColor : (alert.known ? root.inkColor : root.dimColor)
        text: {
          if (!alert.known) return strings.t("alert.unknown")
          if (!alert.alerting) return strings.t("alert.calm")
          var name = alert.level === "red" ? strings.t("alert.red") : (alert.level === "yellow" ? strings.t("alert.yellow") : strings.t("alert.active"))
          if (alert.sinceText === "") return name
          return strings.t("alert.since").arg(name).arg(alert.sinceText).arg(alert.durationText)
        }
      }

      IText {
        width: parent.width
        color: root.dimColor
        font.pixelSize: Style.font.caption
        text: alert.alerting && !alert.whole && alert.districts > 0
          ? strings.tn("alert.districtsOf", alert.districts).arg(Commons.I18n.formatNumber(alert.districts)).arg(alert.region)
          : alert.region
      }
    }
  }

  component StatusRow: Item {
    id: status
    property string kind: "recording"
    height: Style.space(30)

    RecDot {
      id: statusDot
      visible: status.kind === "recording"
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
    }

    Rectangle {
      visible: status.kind === "mic"
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(8)
      height: width
      radius: width / 2
      color: root.micColor
    }

    IText {
      anchors.left: parent.left
      anchors.leftMargin: Style.space(16)
      anchors.right: stopButton.visible ? stopButton.left : parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: status.kind === "recording" ? strings.t("recording") + "  " + root.recordingText : strings.t("micInUse")
      color: status.kind === "recording" ? root.recColor : root.micColor
      font.features: { "tnum": 1 }
    }

    Rectangle {
      id: stopButton
      visible: status.kind === "recording"
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: Style.space(24)
      width: stopLabel.implicitWidth + Style.space(20)
      radius: height / 2
      color: stopArea.containsMouse ? Qt.lighter(root.trackColor, 1.3) : root.trackColor
      Behavior on color { ColorAnimation { duration: Style.duration(180) } }

      IText {
        id: stopLabel
        anchors.centerIn: parent
        text: "\u{F04DB} " + strings.t("stop")
        font.pixelSize: Style.font.bodySmall
      }

      MouseArea {
        id: stopArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.bar) root.bar.run("omarchy-capture-screenrecording --stop-recording")
      }
    }
  }
}
