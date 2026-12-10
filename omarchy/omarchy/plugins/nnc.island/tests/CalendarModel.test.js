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
