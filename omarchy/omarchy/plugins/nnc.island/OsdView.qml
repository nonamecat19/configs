import QtQuick
import qs.Commons

Reveal {
  id: osdView
  mode: "osd"
  x: island.viewX(island.stripWidth, island.stripPad)
  y: island.compactHeight
  width: island.stripWidth - island.stripPad * 2
  height: island.messageRowHeight

  Glyph {
    id: osdGlyph
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(22)
    text: island.osdIcon
    font.pixelSize: Style.font.body + Style.space(2)
  }

  IText {
    anchors.left: osdGlyph.right
    anchors.leftMargin: Style.space(8)
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    text: island.osdMessage
    font.bold: true
    font.pixelSize: Style.font.bodySmall
  }
}
