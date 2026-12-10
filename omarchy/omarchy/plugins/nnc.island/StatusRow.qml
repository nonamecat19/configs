import QtQuick
import qs.Commons

Item {
  id: status
  required property var island
  property string kind: "recording"
  height: Style.space(30)

  RecDot {
    id: statusDot
    visible: status.kind === "recording"
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
  }

  Rectangle {
    visible: status.kind === "mic"
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(8)
    height: width
    radius: width / 2
    color: island.micColor
  }

  IText {
    anchors.left: parent.left
    anchors.leftMargin: Style.space(16)
    anchors.right: stopButton.visible ? stopButton.left : parent.right
    anchors.verticalCenter: parent.verticalCenter
    text: status.kind === "recording" ? island.strings.t("recording") + "  " + island.recordingText : island.strings.t("micInUse")
    color: status.kind === "recording" ? island.recColor : island.micColor
    font.features: { "tnum": 1 }
  }

  Rectangle {
    id: stopButton
    visible: status.kind === "recording"
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    height: Style.space(24)
    width: stopLabel.implicitWidth + Style.space(20)
    radius: height / 2
    color: stopArea.containsMouse ? Qt.lighter(island.trackColor, 1.3) : island.trackColor
    Behavior on color { ColorAnimation { duration: Style.duration(180) } }

    IText {
      id: stopLabel
      anchors.centerIn: parent
      text: "\u{F04DB} " + island.strings.t("stop")
      font.pixelSize: Style.font.bodySmall
    }

    MouseArea {
      id: stopArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: if (island.bar) island.bar.run("omarchy-capture-screenrecording --stop-recording")
    }
  }
}
