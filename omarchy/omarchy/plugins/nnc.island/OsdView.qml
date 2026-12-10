import QtQuick
import qs.Commons

Reveal {
  id: osdView
  mode: "osd"
  x: island.viewX(island.osdWidth, island.cardPad + Style.space(4))
  y: 0
  width: island.osdWidth - (island.cardPad + Style.space(4)) - (island.cardPad + Style.space(4))
  height: island.osdHeight

  Glyph {
    id: osdGlyph
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(24)
    text: island.osdIcon
    font.pixelSize: Style.font.title + Style.space(2)
  }

  IText {
    id: osdReadout
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    visible: island.osdMessage !== ""
    width: island.osdProgress ? Style.space(44) : parent.width - osdGlyph.width - Style.space(12)
    horizontalAlignment: island.osdProgress ? Text.AlignRight : Text.AlignLeft
    text: island.osdMessage
    font.bold: true
    font.features: { "tnum": 1 }
  }

  Rectangle {
    visible: island.osdProgress
    anchors.left: osdGlyph.right
    anchors.leftMargin: Style.space(12)
    anchors.right: osdReadout.left
    anchors.rightMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    height: Style.space(6)
    radius: height / 2
    color: island.trackColor

    Rectangle {
      anchors.left: parent.left
      height: parent.height
      radius: height / 2
      width: parent.width * (island.osdMax > 0 ? island.osdValue / island.osdMax : 0)
      color: island.accentColor
      Behavior on width { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    }
  }
}
