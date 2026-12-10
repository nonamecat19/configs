import QtQuick
import qs.Commons

Reveal {
  id: trackOsd
  mode: "track"
  x: island.viewX(island.stripWidth, island.stripPad)
  y: island.compactHeight
  width: island.stripWidth - island.stripPad * 2
  height: island.trackRowHeight

  readonly property string kind: island.mediaOsdKind
  readonly property bool toggle: kind === "play" || kind === "pause"

  function pulse() {
    textSlide.from = kind === "next" ? Style.space(24) : (kind === "previous" ? -Style.space(24) : 0)
    textIn.restart()
    if (toggle) glyphPop.restart()
  }

  Connections {
    target: trackOsd.island
    function onMediaOsdPulseChanged() { trackOsd.pulse() }
  }

  Art {
    id: trackArt
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(36)
    height: width
    radius: Style.space(8)
    source: island.artUrl
  }

  Item {
    id: textBox
    anchors.left: trackArt.right
    anchors.leftMargin: Style.space(10)
    anchors.right: trackGlyph.visible ? trackGlyph.left : parent.right
    anchors.rightMargin: trackGlyph.visible ? Style.space(10) : 0
    anchors.verticalCenter: parent.verticalCenter
    height: textColumn.implicitHeight
    clip: true

    Column {
      id: textColumn
      width: parent.width
      spacing: Style.space(1)
      transform: Translate { id: textShift }

      IText {
        width: parent.width
        text: island.trackTitle !== "" ? island.trackTitle : island.strings.t("unknownTrack")
        font.bold: true
        font.pixelSize: Style.font.bodySmall
      }
      IText {
        width: parent.width
        visible: text !== ""
        text: island.trackArtist
        color: island.dimColor
        font.pixelSize: Style.font.caption
      }
    }

    ParallelAnimation {
      id: textIn
      NumberAnimation {
        id: textSlide
        target: textShift
        property: "x"
        to: 0
        duration: Style.duration(420)
        easing.type: Easing.Bezier
        easing.bezierCurve: island.easeSmooth
      }
      NumberAnimation {
        target: textColumn
        property: "opacity"
        from: 0
        to: 1
        duration: Style.duration(320)
        easing.type: Easing.OutCubic
      }
    }
  }

  Glyph {
    id: trackGlyph
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(26)
    visible: trackOsd.toggle
    text: trackOsd.kind === "pause" ? "\u{F03E4}" : "\u{F040A}"
    font.pixelSize: Style.font.title + Style.space(2)

    SequentialAnimation {
      id: glyphPop
      ParallelAnimation {
        NumberAnimation { target: trackGlyph; property: "scale"; from: 0.4; to: 1; duration: Style.duration(380); easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        NumberAnimation { target: trackGlyph; property: "rotation"; from: -90; to: 0; duration: Style.duration(380); easing.type: Easing.OutBack; easing.overshoot: 1.2 }
      }
    }
  }
}
