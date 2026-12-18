pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons as Commons
import "settings" as Settings
import "settings/Preferences.js" as Preferences
import "logic/Search.js" as Search

Item {
  id: root
  property var shell: null
  property var manifest: null
  property bool opened: false
  property string page: ""
  property string query: ""
  property int cursor: 0
  property bool localOnly: false
  property var pendingAction: null
  readonly property bool locked: !!shell && shell.sessionLocked === true
  readonly property var options: Preferences.normalize(config.contents)
  readonly property string home: Quickshell.env("HOME")
  onLockedChanged: if (locked) { close(); page = "" }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  JsonStore { id: config; path: root.home + "/.config/omarchy/quickswitch.json" }
  JsonStore { id: stats; path: root.home + "/.local/state/omarchy/quickswitch-stats.json" }
  Catalog {
    id: catalog
    objectName: "catalog"
    library: root.shell ? root.shell.appLibrary : null
    options: root.options
    opened: root.opened
    counts: stats.contents
  }

  function setOption(key, value) {
    const next = Object.assign({}, options)
    next[key] = value
    return config.save(Preferences.normalize(next))
  }

  function open(payloadJson) {
    if (locked || opened) return
    page = ""
    localOnly = options.currentOnly
    query = ""
    opened = true
    cursor = results.length > 1 && results[1].type === "window" ? 1 : 0
    launcher.begin()
  }
  function close() {
    instant.stop()
    pendingAction = null
    opened = false
    query = ""
    cursor = 0
  }
  function toggle() {
    if (page) page = ""
    else if (opened) close()
    else open("{}")
  }
  function settings(initial) {
    if (locked) return
    close()
    page = initial || "general"
  }

  GlobalShortcut {
    appid: "quickswitch"
    name: "toggle"
    description: "QuickSwitch"
    onPressed: root.toggle()
  }
  Commons.ShellIpc {
    target: "quickswitch"
    function toggle(): void { root.toggle() }
    function openSettings(): void { root.settings("general") }
    function openSettingsPage(page: string): void { root.settings(page) }
    function closeSettings(): void { root.page = "" }
    function setAnimations(mode: string): bool {
      return (mode === "minimal" || mode === "off") && root.setOption("animations", mode)
    }
    function setFuzzy(value: string): bool {
      return (value === "true" || value === "false") && root.setOption("fuzzy", value === "true")
    }
  }

  LazyLoader {
    active: root.page !== ""
    Settings.SettingsPanel {
      options: root.options
      initialPage: root.page
      onEdited: (key, value) => root.setOption(key, value)
      onDismissed: root.page = ""
    }
  }

  function action(id, icon, argv, keywords, confirm) {
    return { type: "system", id, icon, argv, keywords: keywords || "",
      confirm: !!confirm, label: strings.t(id) }
  }
  readonly property var systemRows: {
    const rows = [action("preferences", "preferences-system", [])]
    if (!options.systemEnabled) return rows
    rows.push(
      action("lock", "system-lock-screen", ["omarchy-system-lock"]),
      action("suspend", "system-suspend", ["bash", "-c",
        "! omarchy-toggle-enabled suspend-off && ! omarchy-sleep-disabled && systemctl suspend"], "suspend"),
      action("hibernate", "system-hibernate", ["bash", "-c",
        "omarchy-hibernation-available && ! omarchy-sleep-disabled && systemctl hibernate"]),
      action("logout", "system-log-out", ["omarchy-system", "logout"], "logout sign out", true),
      action("reboot", "system-reboot", ["omarchy-system", "reboot"], "reboot", true),
      action("shutdown", "system-shutdown", ["omarchy-system", "shutdown"], "shutdown power off", true)
    )
    for (const route of ["setup", "setup.default", "setup.network", "setup.keyboard",
                         "setup.region", "setup.plugin", "setup.security", "setup.config"])
      rows.push(action(route, "preferences-system", ["omarchy-menu", "summon", route], "settings setup"))
    return rows
  }

  readonly property var request: opened && options.webEnabled ? Search.webRequest(query, options.providers) : null
  readonly property var results: {
    if (!opened) return []
    const rows = catalog.windows.concat(catalog.applications.rows, systemRows)
    if (request) rows.push({ type: "web", id: "web:" + request.provider.keyword, icon: "web-browser",
      label: strings.t("web").arg(request.provider.title).arg(request.query), url: request.url })
    // The extra result prevents a one-row display limit from triggering instant activation.
    return Search.search(rows, query, { fuzzy: options.fuzzy, relevance: options.relevance,
      currentOnly: localOnly, limit: Math.max(options.limit, 2) })
  }
  readonly property var visibleRows: results.slice(0, options.limit)
  onVisibleRowsChanged: {
    cursor = Math.min(cursor, Math.max(0, visibleRows.length - 1))
    instant.stop()
  }

  function filter(text) {
    if (!opened) return
    query = text
    cursor = 0
    if (options.instant && !request && query.trim() && results.length === 1 &&
        ["window", "application"].includes(results[0].type)) {
      instant.resultId = results[0].id
      instant.restart()
    }
  }
  Timer {
    id: instant
    property string resultId
    interval: root.options.delayMs
    onTriggered: {
      if (root.opened && !root.pendingAction && root.results.length === 1 &&
          root.results[0].id === resultId) root.activate(0, 0)
    }
  }
  function step(delta) {
    instant.stop()
    const n = visibleRows.length
    cursor = n ? (cursor + n + delta) % n : 0
  }
  function activate(index, modifiers) {
    instant.stop()
    const row = visibleRows[index]
    if (!row || !opened || locked || pendingAction) return
    const extra = !!(modifiers & Qt.ControlModifier)
    if (row.type === "window" || row.type === "application") {
      const app = catalog.applications.lookup[row.appId]
      if (row.type === "window" && (!extra || !app)) {
        close()
        catalog.focusWindow(row, !!(modifiers & Qt.ShiftModifier))
      } else if (app && catalog.library && DesktopEntries.byId(app.appId)) {
        if (!extra) close()
        catalog.library.launch(app.appId, app.name)
        const counts = Object.assign({}, stats.contents)
        counts[app.appId] = Math.min(1000000000, app.launches + 1)
        stats.save(counts)
      }
    } else if (row.type === "web") {
      close()
      Qt.openUrlExternally(row.url)
    } else if (row.id === "preferences") {
      settings("general")
    } else if (row.confirm) {
      pendingAction = row
    } else {
      close()
      Commons.Util.execArgv(row.argv)
    }
  }
  function confirm() {
    const action = pendingAction
    close()
    if (!locked && action && action.confirm) Commons.Util.execArgv(action.argv)
  }

  Launcher {
    id: launcher
    controller: root
    library: catalog.library
    translations: strings
    configError: config.invalid
  }
}
