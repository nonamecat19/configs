import QtQuick
import qs.Commons

Item {
  id: strip
  required property var island
  property string slots: ""
  property bool marker: false
  readonly property real cell: width / 48

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: island.trackColor
  }

  Repeater {
    model: strip.slots.length === 48 ? 48 : 0
    Rectangle {
      required property int index
      readonly property bool lit: strip.slots.charAt(index) === "1"
      opacity: lit ? 1 : 0
      visible: opacity > 0
      Behavior on opacity {
        SequentialAnimation {
          PauseAnimation { duration: Style.duration(index * 8) }
          NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic }
        }
      }
      x: index * strip.cell
      width: Math.ceil(strip.cell)
      height: strip.height
      radius: index === 0 || index === 47 ? height / 2 : 0
      color: island.recColor
    }
  }

  Rectangle {
    visible: strip.marker
    x: Math.round(strip.width * island.outage.nowFraction) - width / 2
    Behavior on x { NumberAnimation { duration: Style.duration(600); easing.type: Easing.Bezier; easing.bezierCurve: island.easeSmooth } }
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(2)
    height: strip.height + Style.space(6)
    radius: width / 2
    color: island.inkColor
  }
}
