import QtQuick
import qs.Commons

Reveal {
  id: levelOsd
  mode: "level"
  x: island.viewX(island.stripWidth, island.stripPad)
  y: island.compactHeight
  width: island.stripWidth - island.stripPad * 2
  height: island.levelRowHeight

  LevelMeter {
    anchors.fill: parent
    island: levelOsd.island
    barHeight: Style.space(5)
    glyphSize: Style.font.body + Style.space(2)
  }
}
