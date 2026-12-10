import QtQuick
import qs.Commons
import qs.Commons as Commons
import QtQuick.Effects

Rectangle {
  id: art
  property string source: ""
  property string shown: ""
  color: Util.alpha(Commons.Color.bar.text, 0.14)
  onSourceChanged: if (source === "") shown = ""

  Rectangle {
    id: artMask
    anchors.fill: parent
    radius: art.radius
    visible: false
    layer.enabled: true
    layer.smooth: true
  }

  Image {
    id: artLoader
    visible: false
    source: art.source
    asynchronous: true
    cache: true
    sourceSize.width: 128
    sourceSize.height: 128
    onStatusChanged: if (status === Image.Ready) art.shown = String(source)
  }

  Image {
    id: artImage
    anchors.fill: parent
    visible: false
    source: art.shown
    fillMode: Image.PreserveAspectCrop
    asynchronous: false
    cache: true
    sourceSize.width: 128
    sourceSize.height: 128
  }

  MultiEffect {
    anchors.fill: parent
    visible: artImage.status === Image.Ready
    source: artImage
    maskEnabled: true
    maskSource: artMask
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1.0
  }

  Glyph {
    anchors.centerIn: parent
    visible: artImage.status !== Image.Ready
    text: "\u{F0387}"
    color: Util.alpha(Commons.Color.bar.text, 0.6)
    font.pixelSize: Math.max(Style.font.caption, parent.height * 0.5)
  }
}
