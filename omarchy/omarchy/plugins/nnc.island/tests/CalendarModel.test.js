const test = require("node:test")
const assert = require("node:assert/strict")
const M = require("../CalendarModel.js")

test("December 2026 grid starts on Monday 30 November", () => {
  const cells = M.monthGrid(2026, 11, 1, new Date(2026, 11, 10))
  assert.equal(cells.length, 42)
  assert.deepEqual(cells.slice(0, 3).map(c => [c.day, c.inMonth]), [[30, false], [1, true], [2, true]])
  const today = cells.filter(c => c.today)
  assert.equal(today.length, 1)
  assert.equal(today[0].day, 10)
  assert.equal(cells[5].weekend, true)
  assert.equal(cells[6].weekend, true)
  assert.equal(cells[7].weekend, false)
})

test("a Sunday-first week shifts the leading days", () => {
  const cells = M.monthGrid(2026, 11, 0, null)
  assert.deepEqual(cells.slice(0, 3).map(c => c.day), [29, 30, 1])
  assert.equal(cells.some(c => c.today), false)
})

test("a month starting on the first weekday has no leading days", () => {
  const cells = M.monthGrid(2026, 5, 1, null)
  assert.equal(cells[0].day, 1)
  assert.equal(cells[0].inMonth, true)
  assert.equal(cells[41].inMonth, false)
})

test("shifting months wraps years", () => {
  assert.deepEqual(M.shiftMonth(2026, 11, 1), { year: 2027, month: 0 })
  assert.deepEqual(M.shiftMonth(2026, 0, -1), { year: 2025, month: 11 })
  assert.deepEqual(M.shiftMonth(2026, 5, -14), { year: 2025, month: 3 })
})

test("weekday order follows the locale's first day and rejects junk", () => {
  assert.deepEqual(M.weekdayOrder(1), [1, 2, 3, 4, 5, 6, 0])
  assert.deepEqual(M.weekdayOrder(0), [0, 1, 2, 3, 4, 5, 6])
  assert.deepEqual(M.weekdayOrder("x"), [1, 2, 3, 4, 5, 6, 0])
})

test("weeks are a continuous sequence across months", () => {
  const dec = M.monthFirstWeek(2026, 11, 1)
  const jan = M.monthFirstWeek(2027, 0, 1)
  assert.equal(jan - dec, 4)
  assert.deepEqual(M.weekDays(dec, 1).map(d => d.day), [30, 1, 2, 3, 4, 5, 6])
  assert.equal(M.weekDays(dec, 1)[0].month, 10)
  assert.deepEqual(M.weekDays(dec + 1, 1).map(d => d.day), [7, 8, 9, 10, 11, 12, 13])
  assert.deepEqual(M.weekDays(jan, 1).map(d => d.day), [28, 29, 30, 31, 1, 2, 3])
  assert.equal(M.weekDays(jan, 1)[4].year, 2027)
})

test("week days carry weekends and follow the first weekday", () => {
  const w = M.weekIndexOf(2026, 11, 10, 1)
  const days = M.weekDays(w, 1)
  assert.equal(days.filter(d => d.weekend).length, 2)
  assert.equal(days[5].weekend, true)
  assert.equal(days[6].weekend, true)
  const sunday = M.weekDays(M.weekIndexOf(2026, 11, 10, 0), 0)
  assert.deepEqual(sunday.map(d => d.day), [6, 7, 8, 9, 10, 11, 12])
  assert.equal(sunday[0].weekend, true)
})

test("the month grid's first week matches the continuous weeks", () => {
  const cells = M.monthGrid(2026, 11, 1, null)
  const week = M.weekDays(M.monthFirstWeek(2026, 11, 1), 1)
  assert.deepEqual(cells.slice(0, 7).map(c => c.day), week.map(d => d.day))
  assert.deepEqual(M.weekRange(10, 2, 3), [8, 9, 10, 11, 12, 13])
})

test("the highlighted month follows the scroll position", () => {
  const dec = M.monthFirstWeek(2026, 11, 1)
  const jan = M.monthFirstWeek(2027, 0, 1)
  const at = w => M.monthPosition(w, 1)
  assert.equal(at(dec), 2026 * 12 + 11)
  assert.equal(at(jan), 2027 * 12)
  const mid = at((dec + jan) / 2)
  assert.ok(Math.abs(mid - (2026 * 12 + 11.5)) < 1e-9)
  assert.equal(M.monthWeight(2026, 11, at(dec)), 1)
  assert.equal(M.monthWeight(2027, 0, at(dec)), 0)
  assert.ok(Math.abs(M.monthWeight(2027, 0, mid) - 0.5) < 1e-9)
  assert.ok(at(dec + 1) > at(dec) && at(dec + 1) < at(jan))
})
