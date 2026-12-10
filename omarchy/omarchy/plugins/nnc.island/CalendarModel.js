function sameDay(a, b) {
  return !!a && !!b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
}

function normalizeFirstDay(firstDay) {
  var d = parseInt(firstDay, 10)
  return d >= 0 && d <= 6 ? d : 1
}

function shiftMonth(year, month, delta) {
  var d = new Date(year, month + delta, 1)
  return { year: d.getFullYear(), month: d.getMonth() }
}

function weekdayOrder(firstDay) {
  var start = normalizeFirstDay(firstDay)
  var order = []
  for (var i = 0; i < 7; i++) order.push((start + i) % 7)
  return order
}

function monthGrid(year, month, firstDay, today) {
  var start = normalizeFirstDay(firstDay)
  var lead = (new Date(year, month, 1).getDay() - start + 7) % 7
  var cells = []
  for (var i = 0; i < 42; i++) {
    var d = new Date(year, month, 1 - lead + i)
    var weekday = d.getDay()
    cells.push({
      day: d.getDate(),
      inMonth: d.getMonth() === ((month % 12) + 12) % 12,
      today: sameDay(d, today),
      weekend: weekday === 0 || weekday === 6
    })
  }
  return cells
}

var DAY_MS = 86400000

function epochOffset(firstDay) {
  return (4 - normalizeFirstDay(firstDay) + 7) % 7
}

function weekIndexOf(year, month, day, firstDay) {
  var days = Math.floor(Date.UTC(year, month, day) / DAY_MS)
  return Math.floor((days + epochOffset(firstDay)) / 7)
}

function monthFirstWeek(year, month, firstDay) {
  return weekIndexOf(year, month, 1, firstDay)
}

function weekDays(weekIndex, firstDay) {
  var first = weekIndex * 7 - epochOffset(firstDay)
  var days = []
  for (var i = 0; i < 7; i++) {
    var d = new Date((first + i) * DAY_MS)
    var weekday = d.getUTCDay()
    days.push({ year: d.getUTCFullYear(), month: d.getUTCMonth(), day: d.getUTCDate(), weekend: weekday === 0 || weekday === 6 })
  }
  return days
}

function weekRange(centerWeek, before, after) {
  var weeks = []
  for (var w = centerWeek - before; w <= centerWeek + after; w++) weeks.push(w)
  return weeks
}

function monthPosition(scrollWeek, firstDay) {
  var whole = Math.floor(scrollWeek)
  var last = weekDays(whole, firstDay)[6]
  var year = last.year
  var month = last.month
  var start = monthFirstWeek(year, month, firstDay)
  var next = shiftMonth(year, month, 1)
  var end = monthFirstWeek(next.year, next.month, firstDay)
  var frac = end > start ? Math.max(0, Math.min(1, (scrollWeek - start) / (end - start))) : 0
  return year * 12 + month + frac
}

function monthWeight(year, month, position) {
  return Math.max(0, 1 - Math.abs(year * 12 + month - position))
}

if (typeof module !== "undefined") {
  module.exports = { sameDay: sameDay, shiftMonth: shiftMonth, weekdayOrder: weekdayOrder, monthGrid: monthGrid,
                     weekIndexOf: weekIndexOf, monthFirstWeek: monthFirstWeek, weekDays: weekDays, weekRange: weekRange,
                     monthPosition: monthPosition, monthWeight: monthWeight }
}
