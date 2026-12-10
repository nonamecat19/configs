import QtQuick
import qs.Commons

Item {
  function open(payloadJson) {
    IpcRegistry.call("osd", "show", [String(payloadJson || "")])
  }

  function close() {
    IpcRegistry.call("osd", "close", [])
  }
}
