import QtQuick
import qs.Commons
import "Motion.js" as Motion

Item {
  id: slot
  property bool on: false
  property bool lead: true
  property real gap: Style.space(8)
  default property alias content: inner.data
  readonly property real fullWidth: inner.implicitWidth + slot.gap
  width: on ? fullWidth : 0
  height: parent ? parent.height : 0
  visible: width > 0.5
  opacity: on ? 1 : 0
  clip: true
  anchors.verticalCenter: parent ? parent.verticalCenter : undefined

  Behavior on width {
    NumberAnimation { duration: Style.duration(360); easing.type: Easing.Bezier; easing.bezierCurve: Motion.EASE_SMOOTH }
  }
  Behavior on opacity {
    NumberAnimation { duration: Style.duration(slot.on ? 320 : 160); easing.type: Easing.OutCubic }
  }

  Row {
    id: inner
    x: slot.lead ? slot.gap : 0
    height: parent.height
    spacing: Style.space(3)
    scale: slot.on ? 1 : 0.7
    Behavior on scale {
      NumberAnimation { duration: Style.duration(360); easing.type: Easing.OutBack; easing.overshoot: 1.4 }
    }
  }
}
