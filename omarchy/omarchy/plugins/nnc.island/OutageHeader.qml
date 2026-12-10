import QtQuick
import qs.Commons
import "OutageModel.js" as OutageModel

Item {
  required property var island
  height: Style.space(26)

  Glyph {
    id: outageGlyph
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(18)
    text: island.outage.glyph
    color: island.outage.off ? island.recColor : island.inkColor
    font.pixelSize: Style.font.subtitle
  }

  IText {
    anchors.left: outageGlyph.right
    anchors.leftMargin: Style.space(8)
    anchors.right: queuePicker.left
    anchors.rightMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    font.bold: island.outage.known
    color: island.outage.off ? island.recColor : (island.outage.known ? island.inkColor : island.dimColor)
    text: {
      if (!island.outage.hasQueue) return island.strings.t("outage.pickQueue")
      if (!island.outage.known) return island.outage.loading ? island.strings.t("outage.updating") : island.strings.t("outage.notPublished")
      if (island.outage.current.nextChange > 0) {
        var at = OutageModel.clockText(island.outage.current.nextChange)
        return (island.outage.off ? island.strings.t("outage.offUntil") : island.strings.t("outage.onUntil")).arg(at)
      }
      return island.outage.off ? island.strings.t("outage.off") : island.strings.t("outage.on")
    }
  }

  Rectangle {
    id: queuePicker
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    height: Style.space(24)
    width: pickerLabel.implicitWidth + Style.space(20)
    radius: height / 2
    color: pickerArea.containsMouse || island.queueMenuOpen ? Qt.lighter(island.trackColor, 1.3) : island.trackColor
    scale: pickerArea.pressed ? 0.94 : 1
    Behavior on color { ColorAnimation { duration: Style.duration(180) } }
    Behavior on width { NumberAnimation { duration: Style.duration(300); easing.type: Easing.Bezier; easing.bezierCurve: island.easeSmooth } }
    Behavior on scale { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutBack; easing.overshoot: 2.0 } }

    IText {
      id: pickerLabel
      anchors.centerIn: parent
      text: (island.outage.hasQueue ? island.strings.t("outage.queue").arg(island.outage.queue) : island.strings.t("outage.choose"))
        + " " + (island.queueMenuOpen ? "\u{F0360}" : "\u{F035D}")
      font.bold: true
      font.pixelSize: Style.font.bodySmall
      font.features: { "tnum": 1 }
    }

    MouseArea {
      id: pickerArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: island.queueMenuOpen = !island.queueMenuOpen
    }
  }
}
