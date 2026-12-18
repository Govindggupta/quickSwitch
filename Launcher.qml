pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui
import "logic/Search.js" as Search

PanelWindow {
  id: panel
  required property var controller
  required property var library
  required property var translations
  required property bool configError
  readonly property var prefs: controller.options
  readonly property var colors: Commons.Color.menu
  readonly property int pad: Math.max(6, Math.round(prefs.fontSize * 0.4))
  readonly property int rowHeight: Math.max(prefs.iconSize, metrics.height) + 2 * pad
  readonly property int spacing: Commons.Style.space(2)
  readonly property int total: controller.visibleRows.length
  readonly property int fade: prefs.animations === "off" ? 0 : Commons.Style.duration(85)
  property bool mapped: false

  visible: mapped
  anchors { top: true; right: true; bottom: true; left: true }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.namespace: "quickswitch"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  onClosed: controller.close()

  function begin() {
    const focused = Hyprland.focusedMonitor
    const active = prefs.activeMonitor && focused && Quickshell.screens.find(s => s.name === focused.name)
    screen = active || Quickshell.screens[0] || null
    input.clear()
    mapped = true
    input.forceActiveFocus()
    if (fade) reveal.restart()
  }
  Connections {
    target: panel.controller
    function onOpenedChanged() {
      if (!panel.controller.opened) {
        reveal.stop()
        panel.mapped = false
        input.clear()
      }
    }
    function onPendingActionChanged() { confirm.selectedIndex = 0 }
  }

  function handle(event) {
    const c = controller
    const k = event.key
    const ctrl = event.modifiers & Qt.ControlModifier
    const shift = event.modifiers & Qt.ShiftModifier
    if (c.pendingAction) {
      if (!event.isAutoRepeat) confirm.handleKey(event)
      return true
    }
    if (k === Qt.Key_Escape) c.close()
    else if (ctrl && k === Qt.Key_Comma) c.settings("general")
    else if (ctrl && k === Qt.Key_W) { c.localOnly = !c.localOnly; c.cursor = 0 }
    else if (ctrl && k === Qt.Key_H) {
      if (input.selectedText) input.remove(input.selectionStart, input.selectionEnd)
      else if (input.cursorPosition > 0) input.remove(input.cursorPosition - 1, input.cursorPosition)
    } else if (k === Qt.Key_Up || k === Qt.Key_Backtab || (k === Qt.Key_Tab && shift) ||
               (ctrl && k === Qt.Key_P)) c.step(-1)
    else if (k === Qt.Key_Down || k === Qt.Key_Tab || (ctrl && k === Qt.Key_N)) c.step(1)
    else if (k === Qt.Key_Return || k === Qt.Key_Enter || (ctrl && k === Qt.Key_J)) {
      if (!event.isAutoRepeat && !input.inputMethodComposing)
        c.activate(c.cursor, k === Qt.Key_J ? 0 : event.modifiers)
      else if (input.inputMethodComposing) return false
    } else {
      let index = -1
      if (!event.modifiers && prefs.directKeys === "numbers" && k >= Qt.Key_0 && k <= Qt.Key_9)
        index = k === Qt.Key_0 ? 9 : k - Qt.Key_1
      if (!event.modifiers && prefs.directKeys === "functions" && k >= Qt.Key_F1 && k <= Qt.Key_F12)
        index = k - Qt.Key_F1
      if (index < 0 || index >= total) return false
      c.activate(index, 0)
    }
    return true
  }

  function shortcut(index) {
    const number = Commons.I18n.formatNumber(index + 1)
    if (prefs.directKeys === "functions" && index < 12) return "F" + number
    if (prefs.directKeys === "numbers" && index < 10) return index === 9 ? Commons.I18n.formatNumber(0) : number
    return ""
  }

  FontMetrics { id: metrics; font: input.font }
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    onClicked: panel.controller.close()
  }

  BorderSurface {
    id: card
    width: Math.round(panel.width * panel.prefs.widthPercent / 100)
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.min(Commons.Style.space(100), Math.round(panel.height * 0.12))
    height: results.y + results.height + panel.spacing
    color: panel.colors.background
    radius: Commons.Style.cornerRadius
    borderSpec: Commons.Border.surfaceSpec("menu", "border", panel.colors.border, panel.spacing)
    LayoutMirroring.enabled: Commons.I18n.rightToLeft
    LayoutMirroring.childrenInherit: true

    NumberAnimation {
      id: reveal
      target: card
      property: "opacity"
      from: 0.78
      to: 1
      duration: panel.fade
      easing.type: Easing.OutCubic
      onStopped: card.opacity = 1
    }

    MouseArea { anchors.fill: parent }
    Rectangle {
      id: field
      x: panel.pad + panel.spacing
      y: x
      width: parent.width - 2 * x
      height: metrics.height + panel.pad
      color: panel.colors.selectedBackground
      radius: Math.min(card.radius, height / 2)
      border.color: panel.colors.selectedText
      border.width: 1

      TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: panel.pad
        anchors.rightMargin: panel.pad
        verticalAlignment: TextInput.AlignVCenter
        color: panel.colors.text
        selectionColor: panel.colors.selectedText
        selectedTextColor: panel.colors.background
        font.family: Commons.Style.font.menuFamily
        font.pixelSize: panel.prefs.fontSize
        font.bold: true
        clip: true
        focus: true
        maximumLength: 256
        selectByMouse: true
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: event => event.accepted = panel.handle(event)
        onTextChanged: panel.controller.filter(text)
      }
      Text {
        anchors.fill: input
        textFormat: Text.PlainText
        visible: !input.text && !input.inputMethodComposing
        text: panel.translations.t(panel.configError ? "configurationError" : "search")
        color: panel.configError ? Commons.Color.urgent : Commons.Util.alpha(panel.colors.text, 0.52)
        verticalAlignment: Text.AlignVCenter
        font: input.font
        elide: Text.ElideRight
      }
    }

    ListView {
      id: results
      x: panel.spacing
      y: field.y + field.height + panel.pad
      width: card.width - 2 * x
      height: Math.max(0, Math.min(Math.max(panel.total, 1) * panel.rowHeight,
                                  panel.height - card.y - y - 2 * panel.pad))
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      model: panel.controller.visibleRows
      currentIndex: panel.controller.cursor
      highlightMoveDuration: 0
      highlightResizeDuration: 0
      keyNavigationEnabled: false
      Text {
        anchors.centerIn: parent
        visible: !panel.total
        textFormat: Text.PlainText
        text: panel.translations.t("nothing")
        color: panel.colors.text
        font: input.font
      }
      delegate: Rectangle {
        id: result
        required property var modelData
        required property int index
        readonly property bool selected: panel.controller.cursor === index
        readonly property color ink: selected ? panel.colors.selectedText : panel.colors.text
        width: results.width
        height: panel.rowHeight
        color: selected ? panel.colors.selectedBackground :
               pointer.containsMouse ? Commons.Util.alpha(panel.colors.text, 0.05) : "transparent"
        border.color: selected ? panel.colors.selectedBorder : "transparent"
        Rectangle {
          width: parent.width
          height: 1
          color: Commons.Util.alpha(panel.colors.text, 0.16)
        }
        Row {
          anchors.verticalCenter: parent.verticalCenter
          x: panel.pad
          spacing: panel.pad
          Image {
            visible: panel.prefs.iconSize > 0
            width: panel.prefs.iconSize
            height: width
            anchors.verticalCenter: parent.verticalCenter
            asynchronous: true
            sourceSize.width: width
            sourceSize.height: width
            source: panel.library && visible ? panel.library.iconSource(result.modelData.icon) : ""
          }
          Text {
            textFormat: Text.PlainText
            text: panel.shortcut(result.index)
            visible: !!text
            color: result.ink
            font: input.font
            anchors.verticalCenter: parent.verticalCenter
          }
          Row {
            anchors.verticalCenter: parent.verticalCenter
            Text {
              visible: result.modelData.type === "window" && panel.prefs.workspaceNumbers && !result.modelData.minimized
              textFormat: Text.PlainText
              text: panel.translations.t("workspaceShort") + " "
              color: result.ink
              font: input.font
            }
            Repeater {
              model: Search.spans(result.modelData.label, panel.controller.query, panel.prefs.fuzzy)
              delegate: Text {
                required property var modelData
                textFormat: Text.PlainText
                text: modelData.text
                color: modelData.match ? panel.colors.selectedText : result.ink
                font.family: input.font.family
                font.pixelSize: input.font.pixelSize
                font.bold: true
                font.underline: modelData.match
              }
            }
          }
        }
        MouseArea {
          id: pointer
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: mouse => panel.controller.activate(result.index, mouse.modifiers)
        }
      }
    }
  }

  ConfirmDialog {
    id: confirm
    anchors.fill: parent
    opened: !!panel.controller.pendingAction
    message: opened ? panel.translations.t("confirm").arg(panel.controller.pendingAction.label) : ""
    cancelText: panel.translations.t("cancel")
    confirmText: panel.translations.t("confirmAction")
    onCanceled: panel.controller.pendingAction = null
    onConfirmed: panel.controller.confirm()
  }
}
