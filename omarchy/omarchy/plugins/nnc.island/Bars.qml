import QtQuick
import qs.Commons
import qs.Commons as Commons

Row {
  id: bars
  property bool live: false
  property real barHeight: Style.space(12)
  property var levels: [0.4, 0.8, 0.55, 0.9]
  spacing: Style.space(2)
  height: barHeight

  Timer {
    interval: 160
    repeat: true
    running: bars.live && bars.visible
    onTriggered: bars.levels = [0.25 + Math.random() * 0.75, 0.25 + Math.random() * 0.75,
                                0.25 + Math.random() * 0.75, 0.25 + Math.random() * 0.75]
  }

  Repeater {
    model: 4
    Rectangle {
      required property int index
      width: Style.space(3)
      radius: width / 2
      anchors.bottom: parent.bottom
      height: Math.max(width, bars.barHeight * (bars.live ? bars.levels[index] : 0.3))
      color: Commons.Color.accent
      Behavior on height { NumberAnimation { duration: 170; easing.type: Easing.InOutSine } }
    }
  }
}
