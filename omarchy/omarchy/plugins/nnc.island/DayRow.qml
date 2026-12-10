import QtQuick
import qs.Commons
import "OutageModel.js" as OutageModel

Column {
  id: dayRow
  required property var island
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
      color: island.dimColor
      font.pixelSize: Style.font.caption
    }

    IText {
      anchors.left: dayLabel.right
      anchors.leftMargin: Style.space(8)
      anchors.right: parent.right
      horizontalAlignment: Text.AlignRight
      text: dayRow.slots.indexOf("1") >= 0 ? OutageModel.intervalsText(dayRow.slots) : island.strings.t("outage.noOutages")
      color: island.dimColor
      font.pixelSize: Style.font.caption
      font.features: { "tnum": 1 }
    }
  }

  DayStrip {
    island: dayRow.island
    width: parent.width
    height: Style.space(8)
    slots: dayRow.slots
    marker: dayRow.marker
  }
}
