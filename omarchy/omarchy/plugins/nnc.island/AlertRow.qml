import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  required property var island
  height: island.alertRowHeight

  Glyph {
    id: alertGlyph
    anchors.left: parent.left
    anchors.verticalCenter: alertText.verticalCenter
    width: Style.space(18)
    text: island.alert.glyph
    color: island.alert.alerting ? island.alertColor : island.dimColor
    font.pixelSize: Style.font.subtitle
  }

  Column {
    id: alertText
    anchors.left: alertGlyph.right
    anchors.leftMargin: Style.space(8)
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    spacing: Style.space(1)

    IText {
      width: parent.width
      font.bold: island.alert.alerting
      font.features: { "tnum": 1 }
      color: island.alert.alerting ? island.alertColor : (island.alert.known ? island.inkColor : island.dimColor)
      text: {
        if (!island.alert.known) return island.strings.t("alert.unknown")
        if (!island.alert.alerting) return island.strings.t("alert.calm")
        var name = island.alert.level === "red" ? island.strings.t("alert.red") : (island.alert.level === "yellow" ? island.strings.t("alert.yellow") : island.strings.t("alert.active"))
        if (island.alert.sinceText === "") return name
        return island.strings.t("alert.since").arg(name).arg(island.alert.sinceText).arg(island.alert.durationText)
      }
    }

    IText {
      width: parent.width
      color: island.dimColor
      font.pixelSize: Style.font.caption
      text: island.alert.alerting && !island.alert.whole && island.alert.districts > 0
        ? island.strings.tn("alert.districtsOf", island.alert.districts).arg(Commons.I18n.formatNumber(island.alert.districts)).arg(island.alert.region)
        : island.alert.region
    }
  }
}
