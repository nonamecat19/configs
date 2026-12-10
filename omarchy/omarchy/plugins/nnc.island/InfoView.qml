import QtQuick
import qs.Commons

Reveal {
  id: infoView
  mode: "info"
  readonly property real outageBlockHeight: outageBlock.fullHeight
  x: island.viewX(island.calWidth + island.infoWidth, island.calWidth + Style.space(16))
  y: island.cardPad
  width: Math.max(0, island.infoWidth - Style.space(16) - (island.cardPad + Style.space(4)))
  height: island.infoHeight - island.cardPad * 2

  Column {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top

    StatusRow {
      island: infoView.island
      width: parent.width
      visible: island.recording
      kind: "recording"
    }
    StatusRow {
      island: infoView.island
      width: parent.width
      visible: island.micInUse
      kind: "mic"
    }

    OutageBlock {
      island: infoView.island
      id: outageBlock
      width: parent.width
      visible: island.outage.active
    }

    AlertRow {
      island: infoView.island
      width: parent.width
      visible: island.alert.active
    }
  }
}
