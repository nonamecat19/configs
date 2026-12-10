import QtQuick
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
import "Motion.js" as Motion

BarWidget {
  id: root
  moduleName: "nnc.island"

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  readonly property var strings: tr
  readonly property var outage: outageService
  readonly property var alert: alertService
  readonly property bool overlayShown: overlay.shown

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
  readonly property int hoverMargin: Style.space(14)
  readonly property int cardHoverMargin: Style.space(20)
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

  property string levelKind: "volume"
  property int levelPercent: 0
  property bool levelMuted: false
  property string levelGlyph: ""

  property string mediaOsdKind: "auto"
  property int mediaOsdPulse: 0
  property real lastMediaOsdAt: 0
  property string seenTrackKey: ""
  property var seenPlayer: null
  readonly property string trackKey: OsdModel.trackKey(trackTitle, trackArtist)

  property string noticeKind: "level"
  property bool noticeShown: false

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property real sinkVolume: sink && sink.audio ? sink.audio.volume : -1
  readonly property bool sinkMuted: sink && sink.audio ? sink.audio.muted : false
  property var volumeState: null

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
  readonly property bool stripMode: expandedMode === "osd" || expandedMode === "level" || expandedMode === "track"
  readonly property real stripWidth: Math.max(pill.width, Style.space(280))
  readonly property real stripPad: Style.space(12)
  readonly property real stripGap: Style.space(8)
  readonly property real levelRowHeight: Style.space(26)
  readonly property real trackRowHeight: Style.space(44)
  readonly property real messageRowHeight: Style.space(26)
  readonly property real stripRowHeight: expandedMode === "track" ? trackRowHeight
    : (expandedMode === "level" ? levelRowHeight : messageRowHeight)
  property bool closingStrip: false
  readonly property real noteWidth: Style.space(400)
  readonly property real noteHeight: Style.space(76)
  readonly property real mediaWidth: Style.space(420)
  readonly property real alertRowHeight: Style.space(54)
  readonly property color alertColor: alert.level === "yellow" ? Commons.Color.warning : recColor
  readonly property real mediaHeight: Style.space(156) + (recording ? Style.space(36) : 0)
    + (outage.active ? mediaView.outageBlockHeight + Style.space(6) : 0)
    + (alert.active ? alertRowHeight : 0)
  readonly property bool infoHasRight: infoRows > 0 || outage.active || alert.active
  readonly property real infoWidth: infoHasRight ? Style.space(outage.active ? 420 : 340) : Style.space(4)
  readonly property real infoHeight: Style.space(32) + infoRows * Style.space(30)
    + (outage.active ? infoView.outageBlockHeight + Style.space(10) : 0)
    + (alert.active ? alertRowHeight : 0)

  readonly property real calWidth: Style.space(316)
  readonly property real calCell: Style.space(36)
  readonly property real calHeight: Style.space(32 + 56 + 24 + 14 + 32 + 26) + calCell * 6
  property int calOffset: 0
  readonly property int weekStart: {
    var day = parseInt(setting("weekStart", 1), 10)
    return day >= 0 && day <= 6 ? day : 1
  }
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
    if (stripMode) return stripWidth
    if (expandedMode === "notification") return noteWidth
    if (splitMode) return calWidth + rightWidth
    return pill.width
  }
  readonly property real targetHeight: {
    if (stripMode) return compactHeight + stripRowHeight + stripGap
    if (expandedMode === "notification") return noteHeight
    if (splitMode) return Math.max(calHeight, rightHeight)
    return pill.height
  }

  readonly property var easeSmooth: Motion.EASE_SMOOTH
  readonly property var easeExit: Motion.EASE_EXIT
  readonly property int openMs: Motion.OPEN_MS
  readonly property int switchMs: Motion.SWITCH_MS
  readonly property int resizeMs: Motion.RESIZE_MS
  readonly property int closeMs: Motion.CLOSE_MS

  property real cardWidth: 0
  property real cardHeight: 0
  property real holdWidth: 0
  property real holdHeight: 0
  onCardWidthChanged: holdWidth = expandedMode !== "" ? Math.max(holdWidth, cardWidth) : cardWidth
  onCardHeightChanged: holdHeight = expandedMode !== "" ? Math.max(holdHeight, cardHeight) : cardHeight
  property string morphMode: ""
  property string morphKind: ""
  property real closeSpan: 1
  readonly property real morphProgress: {
    var d = cardHeight - pill.height
    if (expandedMode === "") return Math.max(0, Math.min(1, d / closeSpan))
    var span = targetHeight - pill.height
    return span > 1 ? Math.max(0, d / span) : 1
  }
  readonly property real ghostOpacity: stripMode || (expandedMode === "" && closingStrip) ? 1
    : (morphKind === "open" || morphKind === "close" ? Math.max(0, Math.min(1, 1 - morphProgress / 0.3)) : 0)
  readonly property real contentFade: expandedMode === ""
    ? Math.max(0, Math.min(1, closingStrip ? (morphProgress - 0.55) / 0.35 : (morphProgress - 0.22) / 0.5)) : 1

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
    if (next === closeMorph) closingStrip = from === "osd" || from === "level" || from === "track"
    else closingStrip = false
    next.toWidth = targetWidth
    next.toHeight = targetHeight
    next.start()
  }

  Morph { id: openMorph; target: root; ms: root.openMs; kind: Easing.OutBack; overshoot: 1.1; heightLag: 40 }
  Morph { id: switchMorph; target: root; ms: root.switchMs; kind: Easing.OutBack; overshoot: 0.8; heightLag: 40 }
  Morph { id: resizeMorph; target: root; ms: root.resizeMs }
  Morph { id: closeMorph; target: root; ms: root.closeMs; curve: root.easeExit }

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
    var kind = OsdModel.classify(next.iconKey, next.hasProgress)
    if (kind === "level") {
      var percent = Math.round(next.value * 100 / next.maxValue)
      var levelOf = OsdModel.levelKind(next.iconKey)
      showLevel(levelOf, percent, OsdModel.isMuted(next.iconKey), next.icon)
    } else if (kind === "message") {
      osdIcon = next.icon
      osdMessage = IslandModel.plain(next.message)
      if (cardOpen()) showNotice("message")
      else showTransient("osd", OsdModel.durationFor("message", next.duration))
    } else {
      showMediaOsd(kind)
    }
  }

  function openFromHover() {
    if (underFullscreen || locked) return
    syncAnchor()
    hoverOpen = true
    if (stripMode) {
      transientTimer.stop()
      flash = ""
    }
  }

  function cardOpen() {
    return flash === "" && expandedMode !== ""
  }

  function showNotice(kind) {
    noticeKind = kind
    noticeShown = true
    noticeTimer.restart()
  }

  function showLevel(kind, percent, muted, glyph) {
    levelKind = kind
    levelPercent = Math.max(0, Math.min(100, percent))
    levelMuted = muted
    levelGlyph = kind === "volume" ? OsdModel.volumeGlyph(levelPercent, muted) : glyph
    if (cardOpen()) showNotice("level")
    else showTransient("level", OsdModel.durationFor("level"))
  }

  function showMediaOsd(kind) {
    autoTrack.stop()
    lastMediaOsdAt = Date.now()
    if (!hasMedia || cardOpen()) return
    mediaOsdKind = kind
    showTransient("track", OsdModel.durationFor(kind))
    mediaOsdPulse++
  }

  function readVolume() {
    var r = OsdModel.volumeChange(volumeState, {
      valid: !!sink && !!sink.audio && sinkVolume >= 0,
      sinkId: sink ? sink.id : -1,
      percent: sinkVolume * 100,
      muted: sinkMuted
    })
    volumeState = r.state
    if (r.show) showLevel("volume", r.state.percent, r.state.muted, "")
  }

  function readTrack() {
    var change = OsdModel.isTrackChange(seenTrackKey, trackKey, player === seenPlayer)
    seenTrackKey = trackKey
    seenPlayer = player
    if (change) autoTrack.restart()
  }

  onSinkChanged: Qt.callLater(readVolume)
  onSinkVolumeChanged: Qt.callLater(readVolume)
  onSinkMutedChanged: Qt.callLater(readVolume)
  onTrackKeyChanged: readTrack()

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
      noticeShown = false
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

  PwObjectTracker { objects: root.sink ? [root.sink] : [] }

  Timer {
    id: noticeTimer
    interval: 1500
    onTriggered: root.noticeShown = false
  }

  Timer {
    id: autoTrack
    interval: 450
    onTriggered: {
      if (Date.now() - root.lastMediaOsdAt < 1500 || !root.playing || root.cardOpen()) return
      if (root.flash !== "" && root.flash !== "track") return
      root.mediaOsdKind = "auto"
      root.showTransient("track", OsdModel.durationFor("auto"))
      root.mediaOsdPulse++
    }
  }

  Outage {
    id: outageService
    active: root.setting("outage", true) !== false
    leader: root.outageLeader
    fallbackQueue: String(root.setting("outageQueue", ""))
    now: root.now
  }

  Alert {
    id: alertService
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
    onTriggered: if (!pillHover.hovered && !cardHover.hovered && !cardInnerHover.hovered && !cardPoint.active && !cardInnerPoint.active) root.hoverOpen = false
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
      if (root.flash === "osd" || root.flash === "level" || root.flash === "track") root.flash = ""
      return "ok"
    }
    function state(): string { return root.flash === "osd" || root.flash === "level" || root.flash === "track" ? "open" : "closed" }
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
      island: root
      anchors.centerIn: parent
    }

    Item {
      anchors.fill: parent
      anchors.margins: -root.hoverMargin

      HoverHandler {
        id: pillHover
        enabled: !root.locked
        onHoveredChanged: {
          if (hovered) {
            hoverLeave.stop()
            root.openFromHover()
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
    mask: Region { item: hitArea }

    HyprlandFocusGrab {
      active: overlay.visible && root.pinned && root.flash === ""
      windows: overlay.hostWindow ? [overlay, overlay.hostWindow] : [overlay]
      onCleared: {
        root.pinned = false
        root.hoverOpen = false
      }
    }

    Item {
      id: hitArea
      x: Math.round(root.anchorX - width / 2)
      y: Math.max(0, card.y - root.cardHoverMargin)
      width: Math.max(card.width, root.holdWidth) + root.cardHoverMargin * 2
      height: card.y + Math.max(card.height, root.holdHeight) + root.cardHoverMargin - y

      PointHandler {
        id: cardPoint
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onActiveChanged: if (!active && !cardHover.hovered && !cardInnerHover.hovered) hoverLeave.restart()
      }

      HoverHandler {
        id: cardHover
        onHoveredChanged: {
          if (hovered) {
            hoverLeave.stop()
            if (root.stripMode) root.openFromHover()
          } else {
            hoverLeave.restart()
          }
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
    }

    BorderSurface {
      id: card
      x: Math.round(root.anchorX - width / 2)
      y: root.anchorY
      width: root.cardWidth
      height: root.cardHeight
      readonly property bool open: !root.stripMode && !root.closingStrip && (root.expandedMode !== "" || root.morphProgress > 0.15)
      radius: Math.min(height / 2, Math.max(Style.cornerRadius, root.compactHeight / 2))
      color: root.islandColor
      borderSpec: open ? root.windowBorder : Border.flat(root.borderColor, 1)
      clip: true

      HoverHandler {
        id: cardInnerHover
        onHoveredChanged: {
          if (hovered) {
            hoverLeave.stop()
            if (root.stripMode) root.openFromHover()
          } else if (!cardHover.hovered) {
            hoverLeave.restart()
          }
        }
      }

      PointHandler {
        id: cardInnerPoint
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onActiveChanged: if (!active && !cardInnerHover.hovered && !cardHover.hovered) hoverLeave.restart()
      }

      CompactRow {
        island: root
        x: root.viewX(pill.width, (pill.width - width) / 2)
        y: 0
        opacity: root.ghostOpacity
        visible: opacity > 0
        Behavior on opacity {
          enabled: root.morphKind === "other"
          NumberAnimation { duration: Style.duration(160) }
        }
      }

      OsdView { island: root }
      LevelOsd { island: root }
      TrackOsd { island: root }
      NoteView { island: root }
      CalendarView { island: root }
      MediaView { id: mediaView; island: root }
      InfoView { id: infoView; island: root }
      CardNotice { island: root }
    }
  }
}
