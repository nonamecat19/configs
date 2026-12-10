import QtQuick
import qs.Commons
import "CalendarModel.js" as CalendarModel

Reveal {
  id: calView
  mode: "calendar"
  shown: island.splitMode
  x: island.viewX(island.splitWidth, island.cardPad + Style.space(4))
  y: island.cardPad
  width: island.calWidth - (island.cardPad + Style.space(4)) - Style.space(16)
  height: island.calHeight - island.cardPad * 2

  readonly property var month: CalendarModel.shiftMonth(island.nowYear, island.nowMonth, island.calOffset)
  readonly property real cellWidth: width / 7
  property real wheelDelta: 0

  function capital(text) {
    var t = String(text || "")
    return t.charAt(0).toUpperCase() + t.slice(1)
  }

  function shift(delta) {
    if (delta === 0) return
    island.calOffset += delta
  }

  Rectangle {
    visible: island.hasMedia || island.infoHasRight
    x: island.calWidth - (island.cardPad + Style.space(4)) - 1
    y: Style.space(4)
    width: 1
    height: Math.max(island.calHeight, island.rightHeight) - island.cardPad * 2 - Style.space(8)
    color: island.borderColor
  }

  IText {
    id: calTime
    anchors.left: parent.left
    anchors.top: parent.top
    height: Style.space(56)
    verticalAlignment: Text.AlignVCenter
    text: island.formatLocale.toString(island.now, island.timeFormat)
    font.bold: true
    font.pixelSize: Math.round(Style.font.display * 1.35)
    font.features: { "tnum": 1 }
  }

  IText {
    id: calDate
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: calTime.bottom
    height: Style.space(24)
    verticalAlignment: Text.AlignVCenter
    text: calView.capital(island.dateText)
    color: island.dimColor
    font.pixelSize: Style.font.subtitle
  }

  Item {
    id: calHeader
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: calDate.bottom
    anchors.topMargin: Style.space(14)
    height: Style.space(32)

    IText {
      anchors.left: parent.left
      anchors.right: calNav.left
      anchors.verticalCenter: parent.verticalCenter
      text: calView.capital(island.formatLocale.standaloneMonthName(calView.month.month, Locale.LongFormat))
        + (calView.month.year !== island.nowYear ? " " + calView.month.year : "")
      font.bold: true
      font.pixelSize: Style.font.subtitle
      color: titleArea.containsMouse && island.calOffset !== 0 ? island.accentColor : island.inkColor
      Behavior on color { ColorAnimation { duration: Style.duration(180) } }

      MouseArea {
        id: titleArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: island.calOffset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: calView.shift(-island.calOffset)
      }
    }

    Row {
      id: calNav
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      CtrlButton {
        glyph: "\u{F0141}"
        size: Style.space(28)
        onClicked: calView.shift(-1)
      }
      CtrlButton {
        glyph: "\u{F0142}"
        size: Style.space(28)
        onClicked: calView.shift(1)
      }
    }
  }

  Row {
    id: calWeekdays
    anchors.left: parent.left
    anchors.top: calHeader.bottom
    anchors.topMargin: Style.space(6)
    height: Style.space(20)

    Repeater {
      model: CalendarModel.weekdayOrder(island.weekStart)
      IText {
        required property int modelData
        width: calView.cellWidth
        height: parent.height
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: island.formatLocale.dayName(modelData, Locale.ShortFormat)
        color: modelData === 0 || modelData === 6 ? Util.alpha(island.recColor, 0.75) : island.dimColor
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }
  }

  Item {
    id: calBody
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: calWeekdays.bottom
    height: island.calCell * 6
    clip: true

    WheelHandler {
      acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
      onWheel: function(event) {
        calView.wheelDelta += event.angleDelta.y
        if (Math.abs(calView.wheelDelta) >= 120) {
          calView.shift(calView.wheelDelta > 0 ? -1 : 1)
          calView.wheelDelta = 0
        }
      }
    }

    readonly property int targetWeek: CalendarModel.monthFirstWeek(calView.month.year, calView.month.month, island.weekStart)
    readonly property int slots: 16
    readonly property int base: Math.floor(scrollWeek) - 4
    property real scrollWeek: targetWeek
    readonly property real monthPos: CalendarModel.monthPosition(scrollWeek, island.weekStart)
    Behavior on scrollWeek {
      NumberAnimation { duration: Style.duration(520); easing.type: Easing.Bezier; easing.bezierCurve: island.easeSmooth }
    }

    Repeater {
      model: calBody.slots

      Row {
        id: weekRow
        required property int index
        readonly property int week: calBody.base + (((index - calBody.base) % calBody.slots) + calBody.slots) % calBody.slots
        readonly property var days: CalendarModel.weekDays(week, island.weekStart)
        y: (week - calBody.scrollWeek) * island.calCell
        visible: y > -island.calCell && y < calBody.height

        Repeater {
          model: 7

          Item {
            id: dayCell
            required property int index
            readonly property var info: weekRow.days[index]
            readonly property real weight: CalendarModel.monthWeight(info.year, info.month, calBody.monthPos)
            readonly property bool inMonth: weight > 0.5
            readonly property bool today: info.year === island.nowYear && info.month === island.nowMonth && info.day === island.nowDay
            width: calView.cellWidth
            height: island.calCell

            HoverHandler { id: dayHover }

            Rectangle {
              anchors.centerIn: parent
              width: Math.min(parent.width, parent.height) - Style.space(4)
              height: width
              radius: width / 2
              color: dayCell.today ? island.accentColor
                : (dayHover.hovered && dayCell.inMonth ? island.trackColor : Util.alpha(island.trackColor, 0))
              opacity: dayCell.today ? 0.45 + 0.55 * dayCell.weight : 1
              scale: dayHover.hovered && !dayCell.today ? 1.08 : 1
              Behavior on color { ColorAnimation { duration: Style.duration(200) } }
              Behavior on scale { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
            }

            IText {
              anchors.centerIn: parent
              text: String(dayCell.info.day)
              font.bold: dayCell.today
              font.features: { "tnum": 1 }
              readonly property color full: dayCell.info.weekend ? Util.alpha(island.recColor, 0.85) : island.inkColor
              readonly property color faint: Util.alpha(island.inkColor, 0.22)
              color: dayCell.today ? island.islandColor : Qt.rgba(
                faint.r + (full.r - faint.r) * dayCell.weight,
                faint.g + (full.g - faint.g) * dayCell.weight,
                faint.b + (full.b - faint.b) * dayCell.weight,
                faint.a + (full.a - faint.a) * dayCell.weight)
            }
          }
        }
      }
    }
  }
}
