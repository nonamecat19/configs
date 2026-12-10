import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: dot
  width: Style.space(8)
  height: width
  radius: width / 2
  color: Commons.Color.urgent
  SequentialAnimation on opacity {
    running: dot.visible
    loops: Animation.Infinite
    NumberAnimation { to: 0.35; duration: Style.duration(700); easing.type: Easing.OutCubic }
    NumberAnimation { to: 1; duration: Style.duration(700); easing.type: Easing.OutCubic }
  }
}
