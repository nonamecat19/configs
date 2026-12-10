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

if (typeof module !== "undefined") {
  module.exports = { sameDay: sameDay, shiftMonth: shiftMonth, weekdayOrder: weekdayOrder, monthGrid: monthGrid }
}
