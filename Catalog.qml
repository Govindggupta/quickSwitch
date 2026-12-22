import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons as Commons

Item {
  id: catalog
  required property var library
  required property var options
  required property bool opened
  property var counts: ({})
  property var entries: []
  property var clients: Hyprland.toplevels.values
  property var originalNames: ({})
  property var recent: []

  function refresh() {
    entries = library ? library.sortedEntries("").map(row => row.entry) : []
    if (options?.showOriginal) names.running = true
  }
  onLibraryChanged: refresh()
  Component.onCompleted: { refresh(); recordFocus() }
  Connections {
    target: catalog.library
    function onAppsChanged() { catalog.refresh() }
  }

  readonly property bool wantNames: !!options?.showOriginal
  onWantNamesChanged: if (wantNames) names.running = true
  Process {
    id: names
    command: ["bash", decodeURIComponent(Qt.resolvedUrl("original-names.sh").toString().replace(/^file:\/\//, ""))]
    stdout: StdioCollector {
      onStreamFinished: {
        const lookup = Object.create(null)
        for (const line of this.text.split("\n")) {
          const split = line.indexOf("\t")
          if (split > 0) lookup[line.slice(0, split)] = line.slice(split + 1)
        }
        catalog.originalNames = lookup
      }
    }
  }

  readonly property var applications: {
    const rows = []
    const aliases = Object.create(null)
    const lookup = Object.create(null)
    for (const entry of entries) {
      if (!entry || !entry.id) continue
      const name = library.entryName(entry)
      const program = String((entry.command || [])[0] || "").split("/").pop()
      const original = options.showOriginal && originalNames[entry.id]
      let label = name
      if (original && original !== name) label += " [" + original + "]"
      if (options.showExecutable && program) label += " (" + program + ")"
      const item = {
        type: "application", id: "app:" + entry.id, appId: entry.id, name, label,
        icon: entry.icon, launches: Number(counts[entry.id]) || 0
      }
      rows.push(item)
      lookup[entry.id] = item
      if (entry.startupClass) aliases[entry.startupClass] = item
      if (entry.runInTerminal && program) aliases["org.omarchy." + program] = item
      const flag = /(?:^|\s)--app-id=([^\s]+)/.exec(entry.execString || "")
      if (flag) aliases[flag[1]] = item
    }
    rows.sort((a, b) => b.launches - a.launches)
    return { rows, lookup, aliases }
  }

  function recordFocus() {
    const active = Hyprland.activeToplevel
    if (!active) return
    const id = active.address
    recent = [id].concat(recent.filter(x => x !== id)).slice(0, 512)
  }
  Connections {
    target: Hyprland
    function onActiveToplevelChanged() { catalog.recordFocus() }
    function onRawEvent(event) {
      if (event.name === "closewindow")
        catalog.recent = catalog.recent.filter(id => id.replace(/^0x/, "") !== event.data)
    }
  }

  readonly property var windows: {
    if (!opened) return []
    const current = Hyprland.focusedMonitor?.activeWorkspace
    const rows = []
    for (const top of clients) {
      if (!top.wayland || !top.workspace) continue
      const minimized = top.workspace.name === "special:minimized"
      if ((top.workspace.id < 1 || top.wayland.parent) && !minimized) continue
      const key = top.wayland.appId || top.lastIpcObject?.class || ""
      const entry = DesktopEntries.heuristicLookup(key)
      const app = applications.lookup[entry?.id || key] || applications.lookup[key] || applications.aliases[key]
      // Omarchy assigns each monitor a block of ten Hyprland workspace IDs.
      const workspace = options.workspaceNumbers && !minimized
        ? Commons.I18n.formatNumber((top.workspace.id - 1) % 10 + 1) : ""
      const name = app?.label || entry?.name || key
      const title = String(top.title || "").replace(/[\r\n\t]/g, " ").slice(0, 512)
      const order = recent.indexOf(top.address)
      const history = top.lastIpcObject?.focusHistoryID
      rows.push({
        type: "window", id: "window:" + top.address, address: top.address,
        current: current && current.id === top.workspace.id, minimized,
        appId: app?.appId || entry?.id || key, icon: app?.icon || entry?.icon || key,
        workspace, keywords: workspace,
        label: name && title ? name + " → " + title : title || name,
        rank: top.activated ? -1 : order >= 0 ? order : recent.length + (history >= 0 ? history : 9999)
      })
    }
    return rows.sort((a, b) => a.rank - b.rank)
  }

  function focusWindow(row, bring) {
    if (!/^([0-9a-f]+|0x[0-9a-f]+)$/i.test(row.address)) return
    if (!Hyprland.toplevels.values.some(top => top.address === row.address)) return
    const target = 'window = "address:0x' + row.address.replace(/^0x/, "") + '"'
    if (bring || row.minimized) {
      const workspace = Hyprland.focusedMonitor?.activeWorkspace?.id
      if (!(workspace > 0)) return
      Hyprland.dispatch('hl.dsp.window.move({ workspace = "' + workspace + '", ' + target + ' })')
    }
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
    Hyprland.dispatch('hl.dsp.window.alter_zorder({ mode = "top", ' + target + ' })')
  }
}
