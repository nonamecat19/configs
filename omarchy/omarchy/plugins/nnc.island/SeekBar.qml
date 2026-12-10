import QtQuick
import qs.Commons
import "IslandModel.js" as IslandModel

Item {
  id: seekBar
  required property var island
  height: Style.space(14)
  visible: length > 0

  readonly property real length: island.player && island.player.lengthSupported ? island.player.length : 0
  readonly property real position: island.player && island.player.positionSupported ? island.player.position : 0
  readonly property bool canSeek: !!island.player && island.player.canSeek && island.player.positionSupported && length > 0
  property real scrubPosition: -1
  readonly property real shownPosition: scrubPosition >= 0 ? scrubPosition : position

  Timer {
    id: seekSettle
    interval: 800
    onTriggered: {
      seekBar.scrubPosition = -1
      if (island.player) island.player.positionChanged()
    }
  }


  IText {
    id: posText
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    text: IslandModel.clock(seekBar.shownPosition)
    color: island.dimColor
    font.pixelSize: Style.font.caption
    font.features: { "tnum": 1 }
  }

  IText {
    id: lenText
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    text: IslandModel.clock(seekBar.length)
    color: island.dimColor
    font.pixelSize: Style.font.caption
    font.features: { "tnum": 1 }
  }

  Rectangle {
    id: seekTrack
    readonly property bool active: seekArea.containsMouse || seekArea.pressed
    readonly property real fraction: Math.max(0, Math.min(1, seekBar.length > 0 ? seekBar.shownPosition / seekBar.length : 0))
    anchors.left: posText.right
    anchors.leftMargin: Style.space(10)
    anchors.right: lenText.left
    anchors.rightMargin: Style.space(10)
    anchors.verticalCenter: parent.verticalCenter
    height: active && seekBar.canSeek ? Style.space(6) : Style.space(4)
    radius: height / 2
    color: island.trackColor
    Behavior on height { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutBack; easing.overshoot: 2.0 } }

    Rectangle {
      id: seekFill
      anchors.left: parent.left
      height: parent.height
      radius: height / 2
      width: parent.width * seekTrack.fraction
      color: island.accentColor
      Behavior on width {
        enabled: island.playing && seekBar.scrubPosition < 0 && !seekArea.pressed
        NumberAnimation { duration: 1000; easing.type: Easing.Linear }
      }
    }

    Rectangle {
      x: seekFill.width - width / 2
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(12)
      height: width
      radius: width / 2
      color: island.inkColor
      opacity: seekTrack.active && seekBar.canSeek ? 1 : 0
      scale: seekTrack.active && seekBar.canSeek ? 1 : 0.6
      Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      Behavior on scale { NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
    }

    MouseArea {
      id: seekArea
      anchors.fill: parent
      anchors.topMargin: -Style.space(8)
      anchors.bottomMargin: -Style.space(8)
      anchors.leftMargin: -Style.space(4)
      anchors.rightMargin: -Style.space(4)
      enabled: seekBar.canSeek
      hoverEnabled: true
      preventStealing: true
      cursorShape: seekBar.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

      function positionAt(mx) {
        var f = Math.max(0, Math.min(1, (mx - Style.space(4)) / seekTrack.width))
        return f * seekBar.length
      }

      onPressed: function(mouse) {
        seekSettle.stop()
        seekBar.scrubPosition = positionAt(mouse.x)
      }
      onPositionChanged: function(mouse) { if (pressed) seekBar.scrubPosition = positionAt(mouse.x) }
      onReleased: function(mouse) {
        var target = positionAt(mouse.x)
        seekBar.scrubPosition = target
        if (island.player && seekBar.canSeek) island.player.position = target
        seekSettle.restart()
      }
      onCanceled: seekBar.scrubPosition = -1
    }
  }
}
