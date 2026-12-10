var EASE_SMOOTH = [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]
var EASE_EXIT = [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
var OPEN_MS = 400
var SWITCH_MS = 440
var RESIZE_MS = 380
var CLOSE_MS = 480

if (typeof module !== "undefined") {
  module.exports = { EASE_SMOOTH: EASE_SMOOTH, EASE_EXIT: EASE_EXIT, OPEN_MS: OPEN_MS, SWITCH_MS: SWITCH_MS,
                     RESIZE_MS: RESIZE_MS, CLOSE_MS: CLOSE_MS }
}
