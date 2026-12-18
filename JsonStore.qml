import QtQuick
import Quickshell.Io

FileView {
  id: store
  property var contents: ({})
  property bool invalid: false

  atomicWrites: true
  watchChanges: true
  printErrors: false
  blockLoading: true
  onFileChanged: reload()
  onLoaded: {
    try {
      const raw = text()
      if (raw.length > 524288) throw Error("File too large")
      const parsed = JSON.parse(raw)
      if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) throw Error("Expected object")
      contents = parsed
      invalid = false
    } catch (error) {
      invalid = true
      console.warn("QuickSwitch cannot read", path, error)
    }
  }
  onSaveFailed: {
    invalid = true
    console.warn("QuickSwitch could not save", path)
  }

  function save(next) {
    if (invalid) return false
    contents = next
    setText(JSON.stringify(next, null, 2) + "\n")
    return true
  }
}
