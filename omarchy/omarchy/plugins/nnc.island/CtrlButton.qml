import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: ctrl
  property string glyph: ""
  property real size: Style.space(32)
  property bool enabledAction: true
  signal clicked()
  width: size
  height: size
  opacity: enabledAction ? 1 : 0.35

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: Commons.Color.bar.text
    opacity: ctrlArea.pressed ? 0.22 : (ctrlArea.containsMouse ? 0.12 : 0)
    scale: ctrlArea.containsMouse ? 1 : 0.8
    Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
  }

  Glyph {
    anchors.centerIn: parent
    text: ctrl.glyph
    font.pixelSize: ctrl.size * 0.6
    scale: ctrlArea.pressed ? 0.86 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(ctrlArea.pressed ? 90 : 320); easing.type: ctrlArea.pressed ? Easing.OutCubic : Easing.OutBack; easing.overshoot: 2.4 } }
  }

  MouseArea {
    id: ctrlArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    enabled: ctrl.enabledAction
    onClicked: ctrl.clicked()
  }
}
