import QtQuick
import qs.Commons

Reveal {
  id: mediaView
  mode: "media"
  readonly property real outageBlockHeight: mediaOutageBlock.fullHeight
  x: island.viewX(island.calWidth + island.mediaWidth, island.calWidth + Style.space(16))
  y: island.cardPad
  width: island.mediaWidth - Style.space(16) - (island.cardPad + Style.space(4))
  height: island.mediaHeight - island.cardPad * 2

  Art {
    id: mediaArt
    anchors.left: parent.left
    anchors.top: parent.top
    width: Style.space(56)
    height: width
    radius: Style.space(4)
    source: island.artUrl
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
      text: island.trackTitle !== "" ? island.trackTitle : island.strings.t("unknownTrack")
      font.bold: true
      font.pixelSize: Style.font.subtitle
    }
    IText {
      width: parent.width
      visible: text !== ""
      text: island.playing ? island.trackArtist : (island.trackArtist !== "" ? island.trackArtist + " · " + island.strings.t("notPlaying") : island.strings.t("notPlaying"))
      color: island.dimColor
    }
  }

  Bars {
    id: mediaBars
    anchors.right: parent.right
    anchors.verticalCenter: mediaArt.verticalCenter
    live: island.playing
    barHeight: Style.space(18)
  }

  SeekBar {
    id: progressRow
    island: mediaView.island
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: mediaArt.bottom
    anchors.topMargin: Style.space(12)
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
      enabledAction: !!island.player && island.player.canGoPrevious
      onClicked: island.player.previous()
    }
    CtrlButton {
      anchors.verticalCenter: parent.verticalCenter
      glyph: island.playing ? "\u{F03E4}" : "\u{F040A}"
      size: Style.space(40)
      enabledAction: !!island.player && island.player.canTogglePlaying
      onClicked: island.togglePlay()
    }
    CtrlButton {
      anchors.verticalCenter: parent.verticalCenter
      glyph: "\u{F04AD}"
      enabledAction: !!island.player && island.player.canGoNext
      onClicked: island.player.next()
    }
  }

  StatusRow {
    island: mediaView.island
    id: mediaRecRow
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: controls.bottom
    anchors.topMargin: Style.space(6)
    visible: island.recording
    kind: "recording"
  }

  OutageBlock {
    island: mediaView.island
    id: mediaOutageBlock
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: island.recording ? mediaRecRow.bottom : controls.bottom
    visible: island.outage.active
  }

  AlertRow {
    island: mediaView.island
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: island.outage.active ? mediaOutageBlock.bottom : (island.recording ? mediaRecRow.bottom : controls.bottom)
    visible: island.alert.active
  }
}
