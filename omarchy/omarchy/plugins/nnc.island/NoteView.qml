import QtQuick
import qs.Commons

Reveal {
  id: noteView
  mode: "notification"
  x: island.viewX(island.noteWidth, island.cardPad + Style.space(4))
  y: island.cardPad
  width: island.noteWidth - (island.cardPad + Style.space(4)) - (island.cardPad + Style.space(8))
  height: island.noteHeight - island.cardPad * 2

  Rectangle {
    id: noteIconBox
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(40)
    height: width
    radius: Style.space(10)
    color: island.trackColor
    clip: true

    Image {
      id: noteImage
      anchors.fill: parent
      anchors.margins: island.noteIcon.indexOf("file://") === 0 ? 0 : Style.space(6)
      source: noteView.visible ? island.noteIcon : ""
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
      text: island.noteApp
      color: island.dimColor
      font.pixelSize: Style.font.caption
    }
    IText {
      width: parent.width
      visible: text !== ""
      text: island.noteSummary
      font.bold: true
    }
    IText {
      width: parent.width
      visible: text !== ""
      text: island.noteBody
      color: island.dimColor
      font.pixelSize: Style.font.bodySmall
    }
  }
}
