import QtQuick
import qs.Commons

Rectangle {
  id: notice
  required property var island
  readonly property bool shown: island.noticeShown
  readonly property bool level: island.noticeKind === "level"
  x: island.viewX(width, 0)
  y: shown ? Style.space(8) : -height
  width: level ? Style.space(240) : Math.min(Style.space(360), noticeText.implicitWidth + noticeGlyph.width + Style.space(36))
  height: Style.space(30)
  radius: height / 2
  color: island.islandColor
  border.width: 1
  border.color: Util.alpha(island.inkColor, 0.16)
  opacity: shown ? 1 : 0
  visible: opacity > 0
  Behavior on y { NumberAnimation { duration: Style.duration(notice.shown ? 380 : 240); easing.type: notice.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.4 } }
  Behavior on opacity { NumberAnimation { duration: Style.duration(notice.shown ? 200 : 240) } }

  LevelMeter {
    anchors.fill: parent
    anchors.leftMargin: Style.space(12)
    anchors.rightMargin: Style.space(14)
    visible: notice.level
    island: notice.island
    barHeight: Style.space(4)
    glyphSize: Style.font.body
  }

  Glyph {
    id: noticeGlyph
    visible: !notice.level
    anchors.left: parent.left
    anchors.leftMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(18)
    text: notice.island.osdIcon
    font.pixelSize: Style.font.body
  }

  IText {
    id: noticeText
    visible: !notice.level
    anchors.left: noticeGlyph.right
    anchors.leftMargin: Style.space(6)
    anchors.right: parent.right
    anchors.rightMargin: Style.space(14)
    anchors.verticalCenter: parent.verticalCenter
    text: notice.island.osdMessage
    font.pixelSize: Style.font.bodySmall
  }
}
