import QtQuick
import qs.Commons
import "OutageModel.js" as OutageModel

Column {
  id: block
  required property var island
  readonly property real gap: Style.space(10)
  readonly property real gridHeight: queueGrid.implicitHeight + gap
  readonly property real fullHeight: topPadding + blockHeader.height
    + (island.queueMenuOpen ? gridHeight : 0)
    + (island.outage.todaySlots !== "" ? todayRow.implicitHeight : 0)
    + (island.outage.tomorrowSlots !== "" ? tomorrowRow.implicitHeight : 0)
    + (island.outage.hasQueue ? footer.implicitHeight : 0)
  topPadding: gap

  OutageHeader {
    island: block.island
    id: blockHeader
    width: parent.width
  }

  Item {
    id: gridReveal
    width: parent.width
    height: island.queueMenuOpen ? block.gridHeight : 0
    readonly property real progress: block.gridHeight > 0 ? Math.max(0, Math.min(1, height / block.gridHeight)) : 0
    visible: height > 0.5
    clip: true
    Behavior on height {
      NumberAnimation { duration: Style.duration(island.resizeMs); easing.type: Easing.Bezier; easing.bezierCurve: island.easeSmooth }
    }

    Grid {
      id: queueGrid
      y: block.gap
      width: parent.width
      columns: 6
      spacing: Style.space(6)
      readonly property real chipWidth: (width - spacing * (columns - 1)) / columns

      Repeater {
        model: OutageModel.QUEUES

        Rectangle {
          id: chip
          required property string modelData
          required property int index
          readonly property bool selected: modelData === island.outage.queue
          readonly property real enter: Math.max(0, Math.min(1, (gridReveal.progress - index * 0.035) / 0.55))
          width: queueGrid.chipWidth
          height: Style.space(26)
          radius: height / 2
          opacity: enter
          scale: 0.6 + 0.4 * enter
          color: selected ? island.accentColor : (chipArea.containsMouse ? Qt.lighter(island.trackColor, 1.3) : island.trackColor)
          Behavior on color { ColorAnimation { duration: Style.duration(220) } }

          IText {
            anchors.centerIn: parent
            text: chip.modelData
            Behavior on color { ColorAnimation { duration: Style.duration(220) } }
            color: chip.selected ? island.islandColor : island.inkColor
            font.bold: chip.selected
            font.features: { "tnum": 1 }
          }

          MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              island.outage.setQueue(chip.modelData)
              island.queueMenuOpen = false
            }
          }
        }
      }
    }
  }

  DayRow {
    island: block.island
    id: todayRow
    width: parent.width
    topPadding: block.gap
    visible: island.outage.todaySlots !== ""
    label: island.strings.t("outage.today")
    slots: island.outage.todaySlots
    marker: true
  }

  DayRow {
    island: block.island
    id: tomorrowRow
    width: parent.width
    topPadding: block.gap
    visible: island.outage.tomorrowSlots !== ""
    label: island.strings.t("outage.tomorrow")
    slots: island.outage.tomorrowSlots
  }

  IText {
    id: footer
    visible: island.outage.hasQueue
    width: parent.width
    topPadding: block.gap
    color: refreshArea.containsMouse ? island.inkColor : island.dimColor
    Behavior on color { ColorAnimation { duration: Style.duration(180) } }
    font.pixelSize: Style.font.caption
    text: {
      var stamp = island.outage.updatedText !== "" ? island.strings.t("outage.updated").arg(island.outage.updatedText) : ""
      var state = island.outage.loading ? island.strings.t("outage.updating") : (island.outage.failed ? island.strings.t("outage.failed") : "")
      return "\u{F0450} " + [stamp, state].filter(function(s) { return s !== "" }).join(" · ")
    }

    MouseArea {
      id: refreshArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: island.outage.refresh()
    }
  }
}
