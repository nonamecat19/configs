import QtQuick
import qs.Commons
import "Motion.js" as Motion

ParallelAnimation {
  id: morphAnim
  property QtObject target: null
  property int ms: 400
  property int kind: Easing.Bezier
  property real overshoot: 1.0
  property var curve: Motion.EASE_SMOOTH
  property real toWidth: 0
  property real toHeight: 0
  property int heightLag: 0

  NumberAnimation {
    target: morphAnim.target
    property: "cardWidth"
    to: morphAnim.toWidth
    duration: Style.duration(morphAnim.ms)
    easing.type: morphAnim.kind
    easing.overshoot: morphAnim.overshoot
    easing.bezierCurve: morphAnim.curve
  }
  NumberAnimation {
    target: morphAnim.target
    property: "cardHeight"
    to: morphAnim.toHeight
    duration: Style.duration(morphAnim.ms + morphAnim.heightLag)
    easing.type: morphAnim.kind
    easing.overshoot: morphAnim.overshoot * 0.7
    easing.bezierCurve: morphAnim.curve
  }
}
