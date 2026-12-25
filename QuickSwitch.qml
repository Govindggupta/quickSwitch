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

  // Menu plugins do not always receive the shell's live sessionLocked flag.
  Process {
    id: lockCheck
    property var destination: null // Empty string opens the launcher, otherwise a settings page.
    property bool recheck: false
    command: ["timeout", "1", "omarchy-hyprland-session-locked"]
    onExited: (code, status) => {
      // Only a normal exit with code 1 means the compositor is unlocked.
      if (root.locked || status !== 0 || code !== 1) {
        recheck = false
        root.close()
        root.page = ""
        return
      }
      if (recheck) {
        recheck = false
        running = true
        return
      }
      const target = destination
      destination = null
      if (target === null) return
      if (target) root.page = target
      else root.showLauncher()
    }
  }

  function checkSession() {
    instant.stop()
    if (lockCheck.running) lockCheck.recheck = true
    else lockCheck.running = true
  }

  function requestOpen(target) {
    if (locked) return
    lockCheck.destination = target
    checkSession()
  }

  function open(payloadJson) {
    if (!opened) requestOpen("")
  }

  function showLauncher() {
    page = ""
    localOnly = options.currentOnly
    query = ""
    opened = true
    cursor = results.length > 1 && results[1].type === "window" ? 1 : 0
    launcher.begin()
  }
  function close() {
    lockCheck.destination = null
    instant.stop()
    pendingAction = null
    opened = false
    query = ""
    cursor = 0
  }
  function toggle() {
    if (opened || page || lockCheck.destination !== null) {
      close()
      page = ""
    } else open("{}")
  }
  function settings(initial) {
    if (locked) return
    close()
    requestOpen(initial || "general")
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
    function closeSettings(): void {
      if (lockCheck.destination) lockCheck.destination = null
      root.page = ""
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
      onFocusLost: root.checkSession()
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
    return rows
  }

  function destination(id, icon, aliases, argv) {
    const keywords = id.startsWith("setup.") ? "omarchy settings setup" : "omarchy"
    return { type: "omarchy", id, icon, label: strings.t(id), keywords, aliases: aliases.split(" "),
      argv: argv || ["omarchy-menu", "summon", id] }
  }

  function panelCommand(plugin, payload) {
    return ["omarchy-shell", "shell", "summon", "omarchy." + plugin, JSON.stringify(payload || {})]
  }

  readonly property var omarchyRows: [
    destination("apps", "󰀻", "app applications", ["bash", "-c",
      "omarchy-shell omarchy.dock apps || omarchy-shell omadock apps"]),
    destination("appearance", "󰏘", "style theme background"),
    destination("trigger", "󱓞", "actions"),
    destination("setup", "", "settings"),
    destination("install", "󰉉", "packages"),
    destination("remove", "󰭌", "uninstall"),
    destination("update", "", "refresh"),
    destination("learn", "󰧑", "help manual"),
    destination("system", "", "power menu"),

    destination("theme", "󰸌", "themes colors", panelCommand("image-picker", { source: "themes" })),
    destination("background", "", "wallpaper backgrounds", panelCommand("image-picker", { source: "backgrounds" })),
    destination("display", "󰍹", "monitor resolution brightness", panelCommand("monitor")),
    destination("audio", "󰕾", "sound volume", panelCommand("audio")),
    destination("bluetooth", "󰂯", "bt", panelCommand("bluetooth")),
    destination("wifi", "󰖩", "wifi wireless internet", panelCommand("network")),
    destination("clipboard", "󰅇", "clipboard paste", panelCommand("clipboard")),
    destination("keybindings", "", "shortcuts hotkeys", panelCommand("menu", { mode: "keybindings" })),

    destination("setup.default", "", "default defaults"),
    destination("setup.network", "󰛳", "network dns hostname"),
    destination("setup.keyboard", "", "keyboard"),
    destination("setup.region", "󰇧", "region language"),
    destination("setup.plugin", "󰐱", "plugin"),
    destination("setup.security", "", "security"),
    destination("setup.config", "", "config")
  ]

  readonly property var request: opened && options.webEnabled ? Search.webRequest(query, options.providers) : null
  readonly property var results: {
    if (!opened) return []
    const rows = catalog.windows.concat(catalog.applications.rows, systemRows)
    if (options.systemEnabled && query.trim()) rows.push(...omarchyRows)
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
