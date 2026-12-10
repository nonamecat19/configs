import QtQuick
import qs.Commons

Item {
  id: view
  required property var island
  property string mode: ""
  property bool shown: island.expandedMode === mode
  property real reveal: 0
  opacity: reveal * island.contentFade
  visible: opacity > 0
  scale: 0.96 + 0.04 * island.contentFade
  transformOrigin: Item.Top
  transform: Translate { y: (1 - view.reveal) * -Style.space(6) }

  onShownChanged: {
    revealIn.stop()
    revealOut.stop()
    if (shown) revealIn.start()
    else if (island.expandedMode !== "") revealOut.start()
  }

  Connections {
    target: view.island
    function onOverlayShownChanged() {
      if (!view.island.overlayShown) {
        revealIn.stop()
        revealOut.stop()
        view.reveal = 0
      }
    }
  }

  SequentialAnimation {
    id: revealIn
    PauseAnimation { duration: Style.duration(20) }
    NumberAnimation {
      target: view
      property: "reveal"
      to: 1
      duration: Style.duration(250)
      easing.type: Easing.Bezier
      easing.bezierCurve: island.easeSmooth
    }
  }

  NumberAnimation {
    id: revealOut
    target: view
    property: "reveal"
    to: 0
    duration: Style.duration(200)
    easing.type: Easing.OutCubic
  }
}
