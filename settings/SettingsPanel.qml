pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Preferences.js" as Preferences

OverlayWindow {
  id: panel

  property var options: Preferences.normalize({})
  property string initialPage: "general"
  signal edited(string key, var value)
  signal dismissed()
  signal focusLost()

  shown: true
  WlrLayershell.namespace: "omarchy-keyboard-panel"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var pages: [
    { id: "general", glyph: "󰒓", keys: ["currentOnly", "activeMonitor", "systemEnabled", "limit"] },
    { id: "appearance", glyph: "󰏘", keys: ["widthPercent", "fontSize", "iconSize", "workspaceNumbers", "showOriginal", "showExecutable"] },
    { id: "behavior", glyph: "󰍉", keys: ["fuzzy", "relevance", "instant", "delayMs", "directKeys"] },
    { id: "web", glyph: "󰖟", keys: ["webEnabled", "providers"] },
    { id: "shortcuts", glyph: "󰌌", keys: ["bindings"] }
  ]

  readonly property var shortcuts: [
    ["Super+Space", "toggle"], ["Super+Z", "menu"],
    ["↑ / ↓", "navigate"], ["Tab / Shift+Tab", "cycle"],
    ["Ctrl+N / Ctrl+P", "cycle"], ["Enter / Ctrl+J", "activate"], ["Ctrl+Enter", "launch"],
    ["Shift+Enter", "bring"], ["Ctrl+W", "workspace"], ["Ctrl+,", "settings"], ["Esc", "cancel"]
  ]

  property string page: "general"
  readonly property string query: search.text.trim().toLowerCase()
  readonly property var results: {
    var rows = []
    for (const section of pages) {
      if (!query && section.id !== page) continue
      for (const key of section.keys) {
        const terms = [key, strings.t(section.id), strings.t(key), strings.t(key + ".help", "")]
        if (key === "bindings") {
          for (const item of shortcuts) terms.push(item[0], strings.t("key." + item[1]))
        }
        if (key === "providers" && query) {
          for (const provider of options.providers) terms.push(provider.keyword, provider.title)
        }
        if (!query || terms.join(" ").toLowerCase().includes(query)) rows.push(key)
      }
    }
    return rows
  }

  function navigate(id) {
    if (id === "search") id = "behavior"
    page = pages.some(p => p.id === id) ? id : "general"
    search.clear()
    scroll.contentY = 0
  }

  onInitialPageChanged: if (completed) navigate(initialPage)
  property bool completed: false
  Component.onCompleted: {
    completed = true
    navigate(initialPage)
    search.forceActiveFocus()
  }

  Shortcut { sequence: "Ctrl+F"; onActivated: { search.forceActiveFocus(); search.selectAll() } }
  Shortcut {
    sequence: "Esc"
    onActivated: {
      if (providers.editing) providers.cancel()
      else if (search.text) search.clear()
      else panel.dismissed()
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.Wrap
  }

  Rectangle {
    anchors.fill: parent
    readonly property bool focused: Window.active
    onFocusedChanged: if (!focused && panel.shown && !panel.remapping) panel.focusLost()
    color: Commons.Color.menu.scrim
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onClicked: panel.dismissed()
    }
  }

  Rectangle {
    anchors.centerIn: parent
    width: Math.max(0, Math.min(Style.space(820), parent.width - Style.space(32)))
    height: Math.max(0, Math.min(Style.space(580), parent.height - Style.space(32)))
    color: Commons.Color.background
    border.color: Commons.Color.accent
    border.width: Math.max(1, Style.normalBorderWidth)
    radius: Style.cornerRadius
    clip: true
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    RowLayout {
      anchors.fill: parent
      anchors.margins: Style.space(20)
      spacing: Style.space(20)

      ColumnLayout {
        Layout.preferredWidth: Style.space(210)
        Layout.maximumWidth: Style.space(210)
        Layout.fillWidth: false
        Layout.fillHeight: true
        spacing: Style.spacing.lg

        Label {
          text: "QuickSwitch"
          font.bold: true
          font.pixelSize: Style.font.title
          color: Commons.Color.accent
          Layout.preferredHeight: Style.spacing.controlHeight
          verticalAlignment: Text.AlignVCenter
        }

        TextField {
          id: search
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          placeholderText: strings.t("filter")
          maximumLength: 100
          onTextChanged: scroll.contentY = 0
        }

        Repeater {
          model: panel.pages
          delegate: SettingButton {
            required property var modelData
            Layout.fillWidth: true
            selected: !panel.query && panel.page === modelData.id
            text: modelData.glyph + "  " + strings.t(modelData.id)
            onClicked: panel.navigate(modelData.id)
          }
        }

        Item { Layout.fillHeight: true }

        Label {
          Layout.fillWidth: true
          opacity: 0.72
          font.pixelSize: Style.font.bodySmall
          text: strings.t("autosave")
        }
      }

      Rectangle {
        Layout.fillHeight: true
        implicitWidth: 1
        color: Util.alpha(Commons.Color.foreground, 0.18)
      }

      ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Style.space(12)

        RowLayout {
          Layout.fillWidth: true
          Label {
            Layout.fillWidth: true
            text: strings.t(panel.query ? "results" : panel.page)
            font.pixelSize: Style.font.title
            font.bold: true
          }
          SettingButton {
            text: strings.t("close")
            onClicked: panel.dismissed()
          }
        }

        Flickable {
          id: scroll
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          contentWidth: width
          contentHeight: content.implicitHeight
          Controls.ScrollBar.vertical: Controls.ScrollBar {
            policy: size < 1 ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AlwaysOff
          }

          Connections {
            target: content.Window.window
            function onActiveFocusItemChanged() {
              var item = content.Window.window.activeFocusItem
              var parentItem = item
              while (parentItem && parentItem !== content) parentItem = parentItem.parent
              if (!parentItem) return
              var y = item.mapToItem(content, 0, 0).y
              if (y < scroll.contentY) scroll.contentY = Math.max(0, y)
              else if (y + item.height > scroll.contentY + scroll.height)
                scroll.contentY = y + item.height - scroll.height
            }
          }

          Column {
            id: content
            width: Math.max(0, scroll.width - Style.space(14))
            spacing: Style.space(12)

            Label {
              visible: panel.results.length === 0
              text: strings.t("empty")
              width: parent.width
            }

            Repeater {
              model: panel.results.filter(key => key !== "providers" && key !== "bindings")
              delegate: Loader {
                id: row
                required property string modelData
                readonly property string key: modelData
                width: content.width
                focus: true
                sourceComponent: Preferences.flags[key] !== undefined ? flag : field

                Component {
                  id: flag
                  SettingButton {
                    checkable: true
                    bordered: true
                    text: strings.t(row.key)
                    description: strings.t(row.key + ".help", "")
                    checked: panel.options[row.key]
                    onClicked: panel.edited(row.key, checked)
                  }
                }

                Component {
                  id: field
                  RowLayout {
                    spacing: Style.space(10)
                    Label {
                      Layout.fillWidth: true
                      text: strings.t(row.key)
                    }
                    Loader {
                      focus: true
                      sourceComponent: Preferences.numbers[row.key] ? numeric : choice
                      Component {
                        id: numeric
                        NumberField {
                          readonly property var range: Preferences.numbers[row.key]
                          from: range.min
                          to: range.max
                          stepSize: range.step || 1
                          value: panel.options[row.key]
                          onModified: n => panel.edited(row.key, n)
                        }
                      }
                      Component {
                        id: choice
                        Row {
                          spacing: Style.spacing.md
                          Repeater {
                            id: buttons
                            model: Preferences.choices[row.key]
                            delegate: SettingButton {
                              required property string modelData
                              required property int index
                              text: strings.t(modelData)
                              selected: panel.options[row.key] === modelData
                              bordered: true
                              activeFocusOnTab: selected
                              onClicked: panel.edited(row.key, modelData)
                              Keys.onPressed: event => {
                                const key = Util.readingKey(event, true)
                                if (key !== Qt.Key_Left && key !== Qt.Key_Right) return
                                const next = index + (key === Qt.Key_Left ? -1 : 1)
                                buttons.itemAt(next)?.forceActiveFocus()
                                event.accepted = true
                              }
                            }
                          }
                        }
                      }
                    }
                  }
                }
              }
            }

            ProviderList {
              id: providers
              width: content.width
              visible: panel.results.includes("providers")
              catalog: strings
              providers: panel.options.providers
              onSaved: list => panel.edited("providers", list)
              onEditingChanged: scroll.contentY = 0
              onVisibleChanged: if (!visible && editing) cancel()
            }

            Repeater {
              model: panel.results.includes("bindings") ? panel.shortcuts : []
              delegate: RowLayout {
                id: shortcut
                required property var modelData
                width: content.width
                spacing: Style.space(16)
                Label {
                  Layout.preferredWidth: Style.space(150)
                  text: shortcut.modelData[0]
                  color: Commons.Color.accent
                  font.bold: true
                }
                Label {
                  Layout.fillWidth: true
                  text: strings.t("key." + shortcut.modelData[1])
                }
              }
            }
          }
        }
      }
    }
  }
}
