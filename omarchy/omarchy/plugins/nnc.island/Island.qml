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
  readonly property real targetWidth: {
    if (expandedMode === "osd") return Style.space(320)
    if (expandedMode === "notification") return Style.space(400)
    if (expandedMode === "media") return Style.space(420)
    if (expandedMode === "info") return Style.space(340)
    return pill.width
  }
  readonly property real targetHeight: {
    if (expandedMode === "osd") return compactHeight + Style.space(14)
    if (expandedMode === "notification") return Style.space(76)
    if (expandedMode === "media") return Style.space(156) + (recording ? Style.space(30) : 0)
    if (expandedMode === "info") return Style.space(84) + infoRows * Style.space(30)
    return pill.height
  }

  property real anchorX: 0
  property real anchorY: 0

  function syncAnchor() {
    var p = pill.mapToItem(null, pill.width / 2, 0)
    anchorX = p.x
    anchorY = p.y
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
      overlayHide.restart()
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
    interval: Style.duration(180) + 40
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
        Behavior on height { NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic } }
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
    property alias source: artImage.source
    color: root.trackColor

    Rectangle {
      id: artMask
      anchors.fill: parent
      radius: art.radius
      visible: false
      layer.enabled: true
      layer.smooth: true
    }

    Image {
      id: artImage
      anchors.fill: parent
      visible: false
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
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
      Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
    }

    Glyph {
      anchors.centerIn: parent
      text: ctrl.glyph
      font.pixelSize: ctrl.size * 0.6
      scale: ctrlArea.pressed ? 0.92 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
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

    Behavior on width { NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
    onWidthChanged: if (root.expandedMode !== "") root.syncAnchor()

    Row {
      id: compactRow
      anchors.centerIn: parent
      spacing: root.slotGap

      Art {
        visible: root.playing
        width: root.compactHeight - Style.space(8)
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        source: visible ? root.artUrl : ""
      }

      RecDot {
        visible: root.recording && !root.playing
        anchors.verticalCenter: parent.verticalCenter
      }

      IText {
        text: root.timeText
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
      }

      Bars {
        visible: root.playing
        live: root.playing
        barHeight: Math.round(root.compactHeight * 0.45)
        anchors.verticalCenter: parent.verticalCenter
      }

      IText {
        visible: root.recording
        text: root.recordingText
        color: root.recColor
        font.features: { "tnum": 1 }
        anchors.verticalCenter: parent.verticalCenter
      }

      Rectangle {
        visible: root.micInUse && !root.recording
        width: Style.space(7)
        height: width
        radius: width / 2
        color: root.micColor
        anchors.verticalCenter: parent.verticalCenter
      }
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
        } else {
          root.syncAnchor()
          root.pinned = !root.pinned
          if (!root.pinned) root.hoverOpen = false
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
    implicitHeight: Math.ceil(root.anchorY + Style.space(240))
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
      width: root.targetWidth
      height: root.targetHeight
      readonly property bool open: root.expandedMode !== ""
      radius: open ? Math.min(height / 2, Style.cornerRadius) : height / 2
      color: root.islandColor
      borderSpec: open ? root.windowBorder : Border.flat(root.borderColor, 1)
      Behavior on radius {
        NumberAnimation { duration: Style.duration(card.open ? 260 : 180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
      clip: true

      Behavior on width {
        NumberAnimation {
          duration: Style.duration(root.expandedMode !== "" ? 260 : 180)
          easing.type: Easing.Bezier
          easing.bezierCurve: Style.easeOut
        }
      }
      Behavior on height {
        NumberAnimation {
          duration: Style.duration(root.expandedMode !== "" ? 260 : 180)
          easing.type: Easing.Bezier
          easing.bezierCurve: Style.easeOut
        }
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
          } else {
            root.pinned = false
            root.hoverOpen = false
            root.flash = ""
          }
        }
      }

      Item {
        id: osdView
        anchors.fill: parent
        anchors.leftMargin: root.cardPad + Style.space(4)
        anchors.rightMargin: root.cardPad + Style.space(4)
        opacity: root.expandedMode === "osd" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(root.expandedMode === "osd" ? 180 : 90) } }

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

      Item {
        id: noteView
        anchors.fill: parent
        anchors.margins: root.cardPad
        anchors.leftMargin: root.cardPad + Style.space(4)
        anchors.rightMargin: root.cardPad + Style.space(8)
        opacity: root.expandedMode === "notification" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(root.expandedMode === "notification" ? 180 : 90) } }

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

      Item {
        id: mediaView
        anchors.fill: parent
        anchors.margins: root.cardPad
        anchors.leftMargin: root.cardPad + Style.space(4)
        anchors.rightMargin: root.cardPad + Style.space(4)
        opacity: root.expandedMode === "media" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(root.expandedMode === "media" ? 200 : 90) } }

        readonly property real length: root.player && root.player.lengthSupported ? root.player.length : 0
        readonly property real position: root.player && root.player.positionSupported ? root.player.position : 0

        Art {
          id: mediaArt
          anchors.left: parent.left
          anchors.top: parent.top
          width: Style.space(56)
          height: width
          radius: Style.space(4)
          source: mediaView.visible ? root.artUrl : ""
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
            text: IslandModel.clock(mediaView.position)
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
            anchors.left: posText.right
            anchors.leftMargin: Style.space(10)
            anchors.right: lenText.left
            anchors.rightMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            height: Style.space(4)
            radius: height / 2
            color: root.trackColor

            Rectangle {
              anchors.left: parent.left
              height: parent.height
              radius: height / 2
              width: parent.width * Math.max(0, Math.min(1, mediaView.length > 0 ? mediaView.position / mediaView.length : 0))
              color: root.accentColor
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
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: controls.bottom
          anchors.topMargin: Style.space(6)
          visible: root.recording
          kind: "recording"
        }
      }

      Item {
        id: infoView
        anchors.fill: parent
        anchors.margins: root.cardPad
        anchors.leftMargin: root.cardPad + Style.space(6)
        anchors.rightMargin: root.cardPad + Style.space(6)
        opacity: root.expandedMode === "info" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(root.expandedMode === "info" ? 200 : 90) } }

        IText {
          id: bigTime
          anchors.left: parent.left
          anchors.top: parent.top
          text: root.formatLocale.toString(root.now, root.timeFormat)
          font.bold: true
          font.pixelSize: Style.font.display
        }

        IText {
          anchors.left: bigTime.right
          anchors.leftMargin: Style.space(14)
          anchors.right: parent.right
          anchors.verticalCenter: bigTime.verticalCenter
          horizontalAlignment: Text.AlignRight
          text: root.dateText
          color: root.dimColor
        }

        Column {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: bigTime.bottom
          anchors.topMargin: Style.space(8)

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
        }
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
