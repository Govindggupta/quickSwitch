pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Preferences.js" as Preferences

Column {
  id: list
  required property var catalog
  required property var providers
  signal saved(var providers)

  property int editIndex: -1
  readonly property bool editing: editIndex >= 0
  readonly property var draft: ({
    keyword: keyword.text.trim(),
    title: titleField.text.trim(),
    url: address.text.trim(),
    enabled: editIndex < providers.length && editing ? providers[editIndex].enabled : true
  })
  readonly property string error: Preferences.providerError(draft, providers, editIndex)
  spacing: Style.space(10)

  function start(index) {
    var current = providers[index]
    keyword.text = current ? current.keyword : ""
    titleField.text = current ? current.title : ""
    address.text = current ? current.url : ""
    editIndex = index
    keyword.forceActiveFocus()
  }

  function cancel() { editIndex = -1 }

  function save(value) {
    var next = providers.slice()
    if (value) next[editIndex] = value
    else next.splice(editIndex, 1)
    cancel()
    saved(next)
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.Wrap
  }

  Label {
    width: list.width
    text: list.catalog.t("providers.help")
    opacity: 0.8
  }

  Button {
    visible: !list.editing && list.providers.length < Preferences.maxProviders
    text: list.catalog.t("add")
    focusable: true
    bordered: true
    onClicked: list.start(list.providers.length)
  }

  Column {
    width: list.width
    visible: list.editing
    spacing: Style.spacing.lg
    Label { text: list.catalog.t("keyword") }
    TextField { id: keyword; width: parent.width; maximumLength: 24 }
    Label { text: list.catalog.t("name") }
    TextField { id: titleField; width: parent.width; maximumLength: 80 }
    Label { text: list.catalog.t("url") }
    TextField {
      id: address
      width: parent.width
      maximumLength: 2048
      placeholderText: "https://example.com/search?q={q}"
      onAccepted: if (!list.error) list.save(list.draft)
    }
    Label {
      width: parent.width
      visible: list.error !== ""
      text: list.catalog.t(list.error)
      color: Commons.Color.warning
    }
    RowLayout {
      width: parent.width
      Button {
        text: list.catalog.t("save")
        enabled: !list.error
        selected: enabled
        opacity: enabled ? 1 : 0.5
        focusable: true
        onClicked: list.save(list.draft)
      }
      Button {
        text: list.catalog.t("cancel")
        focusable: true
        onClicked: list.cancel()
      }
      Item { Layout.fillWidth: true }
      Button {
        visible: list.editIndex < list.providers.length
        text: list.catalog.t("remove")
        foreground: Commons.Color.urgent
        focusable: true
        onClicked: list.save(null)
      }
    }
  }

  Repeater {
    model: list.editing ? [] : list.providers
    delegate: RowLayout {
      id: row
      required property var modelData
      required property int index
      width: list.width
      spacing: Style.spacing.lg

      Label {
        Layout.preferredWidth: Style.space(75)
        text: row.modelData.keyword
        color: Commons.Color.accent
        font.bold: true
      }
      Label {
        Layout.fillWidth: true
        text: row.modelData.title
      }
      Button {
        text: list.catalog.t("edit")
        focusable: true
        onClicked: list.start(row.index)
      }
      ToggleSwitch {
        checked: row.modelData.enabled
        activeFocusOnTab: true
        hasCursor: activeFocus
        Keys.onSpacePressed: toggled()
        Keys.onReturnPressed: toggled()
        onToggled: {
          var next = list.providers.slice()
          next[row.index] = Object.assign({}, row.modelData, { enabled: !checked })
          list.saved(next)
        }
      }
    }
  }
}
