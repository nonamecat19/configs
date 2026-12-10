import QtQuick
import qs.Commons

Row {
  required property var island
  height: island.compactHeight
  spacing: 0

  Slot {
    on: island.playing
    lead: false
    Art {
      width: island.compactHeight - Style.space(8)
      height: width
      radius: width / 2
      anchors.verticalCenter: parent.verticalCenter
      source: island.artUrl
    }
  }

  Slot {
    on: island.recording && !island.playing
    lead: false
    RecDot { anchors.verticalCenter: parent.verticalCenter }
  }

  IText {
    text: island.timeText
    font.bold: true
    anchors.verticalCenter: parent.verticalCenter
  }

  Slot {
    on: island.playing
    Bars {
      live: island.playing
      barHeight: Math.round(island.compactHeight * 0.45)
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  Slot {
    on: island.recording
    IText {
      text: island.recordingText
      color: island.recColor
      font.features: { "tnum": 1 }
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  Slot {
    on: island.micInUse && !island.recording
    Rectangle {
      width: Style.space(7)
      height: width
      radius: width / 2
      color: island.micColor
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  Slot {
    on: island.outage.showSlot

    Glyph {
      text: island.outage.glyph
      color: island.outage.off ? island.recColor : island.inkColor
      font.pixelSize: Style.font.body
      anchors.verticalCenter: parent.verticalCenter
      Behavior on color { ColorAnimation { duration: Style.duration(300) } }
    }

    IText {
      visible: text !== ""
      text: island.outage.countdownText
      color: island.outage.off ? island.recColor : island.inkColor
      font.features: { "tnum": 1 }
      anchors.verticalCenter: parent.verticalCenter
      Behavior on color { ColorAnimation { duration: Style.duration(300) } }
    }
  }

  Slot {
    on: island.alert.alerting

    Glyph {
      text: island.alert.glyph
      color: island.alertColor
      font.pixelSize: Style.font.body
      anchors.verticalCenter: parent.verticalCenter
      Behavior on color { ColorAnimation { duration: Style.duration(300) } }
    }

    IText {
      visible: text !== ""
      text: island.alert.durationText
      color: island.alertColor
      font.features: { "tnum": 1 }
      anchors.verticalCenter: parent.verticalCenter
      Behavior on color { ColorAnimation { duration: Style.duration(300) } }
    }
  }
}
