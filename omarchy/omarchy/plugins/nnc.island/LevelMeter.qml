import QtQuick
import qs.Commons

Item {
  id: meter
  required property var island
  property real barHeight: Style.space(6)
  property real glyphSize: Style.font.title + Style.space(2)
  property real readoutWidth: Style.space(island.levelMuted ? 96 : 44)

  Glyph {
    id: levelGlyph
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: meter.glyphSize + Style.space(4)
    text: meter.island.levelGlyph
    color: meter.island.levelMuted ? meter.island.dimColor : meter.island.inkColor
    font.pixelSize: meter.glyphSize
    Behavior on color { ColorAnimation { duration: Style.duration(200) } }
  }

  IText {
    id: readout
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: meter.readoutWidth
    horizontalAlignment: Text.AlignRight
    text: meter.island.levelMuted ? meter.island.strings.t("osd.muted") : I18n.formatNumber(meter.island.levelPercent) + "%"
    color: meter.island.levelMuted ? meter.island.dimColor : meter.island.inkColor
    font.bold: true
    font.features: { "tnum": 1 }
  }

  Rectangle {
    id: track
    anchors.left: levelGlyph.right
    anchors.leftMargin: Style.space(10)
    anchors.right: readout.left
    anchors.rightMargin: Style.space(10)
    anchors.verticalCenter: parent.verticalCenter
    height: meter.barHeight
    radius: height / 2
    color: meter.island.trackColor

    Rectangle {
      anchors.left: parent.left
      height: parent.height
      radius: height / 2
      width: Math.max(height, parent.width * Math.max(0, Math.min(1, meter.island.levelPercent / 100)))
      color: meter.island.accentColor
      opacity: meter.island.levelMuted ? 0.35 : 1
      Behavior on width { SpringAnimation { spring: 4.5; damping: 0.38; epsilon: 0.2 } }
      Behavior on opacity { NumberAnimation { duration: Style.duration(200) } }
    }
  }
}
