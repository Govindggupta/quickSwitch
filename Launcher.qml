pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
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
  readonly property color accent: Commons.Color.accent
  readonly property color selection: Commons.Util.alpha(accent, 0.6)
  readonly property color divider: Commons.Util.alpha(colors.text, 0.26)
  readonly property int pad: Math.max(6, Math.round(prefs.fontSize * 0.4))
  readonly property int rowHeight: Math.ceil(Math.max(prefs.iconSize, metrics.height) + 2.5 * pad)
  readonly property int keyWidth: Math.max(2 * prefs.fontSize, Math.ceil(metrics.advanceWidth("F12")))
  readonly property int spacing: Commons.Style.space(2)
  readonly property int total: controller.visibleRows.length
  property bool mapped: false

  visible: mapped
  anchors { top: true; right: true; bottom: true; left: true }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  // Omarchy skips the compositor fade for keyboard panels.
  WlrLayershell.namespace: "omarchy-keyboard-panel"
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
  }
  Connections {
    target: panel.controller
    function onOpenedChanged() {
      if (!panel.controller.opened) {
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

  Rectangle {
    id: card
    readonly property bool focused: Window.active
    onFocusedChanged: if (!focused && panel.mapped) panel.controller.checkSession()
    width: Math.round(panel.width * panel.prefs.widthPercent / 100)
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.min(Commons.Style.space(100), Math.round(panel.height * 0.12))
    height: results.y + results.height + panel.spacing
    color: panel.colors.background
    radius: Math.max(panel.pad, Commons.Style.cornerRadius)
    border.color: Commons.Util.alpha(panel.accent,0.6)
    border.width: 2
    LayoutMirroring.enabled: Commons.I18n.rightToLeft
    LayoutMirroring.childrenInherit: true

    MouseArea { anchors.fill: parent }
    Rectangle {
      id: field
      x: panel.pad + panel.spacing
      y: x
      width: parent.width - 2 * x
      height: metrics.height + 2 * panel.pad
      color: panel.colors.selectedBackground
      radius: height / 2
      border.color: panel.accent
      border.width: panel.spacing

      TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: panel.pad * 1.5
        anchors.rightMargin: panel.pad * 1.5
        Accessible.name: panel.translations.t("search")
        verticalAlignment: TextInput.AlignVCenter
        color: panel.colors.text
        selectionColor: panel.accent
        selectedTextColor: panel.colors.text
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
        visible: panel.configError && !input.text && !input.inputMethodComposing
        text: panel.translations.t("configurationError")
        color: Commons.Color.urgent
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
        readonly property bool omarchy: modelData.type === "omarchy"
        readonly property color ink: panel.colors.text
        width: results.width
        height: panel.rowHeight
        bottomLeftRadius: index === panel.total - 1 ? card.radius - panel.spacing : 0
        bottomRightRadius: bottomLeftRadius
        color: selected ? panel.selection :
               pointer.containsMouse ? Commons.Util.alpha(panel.colors.text, 0.2) : "transparent"
        Rectangle {
          width: parent.width
          height: 1
          color: panel.divider
        }
        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: panel.pad
          anchors.rightMargin: panel.pad * 2
          spacing: panel.pad * 1.5
          Image {
            visible: panel.prefs.iconSize > 0
            Layout.preferredWidth: panel.prefs.iconSize
            Layout.preferredHeight: panel.prefs.iconSize
            asynchronous: true
            sourceSize.width: panel.prefs.iconSize
            sourceSize.height: panel.prefs.iconSize
            readonly property bool systemIcon: result.modelData.type === "system"
            source: panel.library && visible && !systemIcon && !result.omarchy
              ? panel.library.iconSource(result.modelData.icon) : ""

            Loader {
              anchors.fill: parent
              active: parent.visible && result.omarchy
              sourceComponent: OpticalGlyph {
                text: result.modelData.icon
                fontFamily: input.font.family
                fontSize: panel.prefs.iconSize
                paintedSize: panel.prefs.iconSize
                color: result.ink
              }
            }

            Loader {
              anchors.fill: parent
              active: parent.visible && parent.systemIcon
              sourceComponent: Shape {
                ShapePath {
                  strokeColor: result.ink
                  strokeWidth: 2
                  fillColor: "transparent"
                  capStyle: ShapePath.RoundCap
                  joinStyle: ShapePath.RoundJoin
                  scale: Qt.size(panel.prefs.iconSize / 24, panel.prefs.iconSize / 24)
                  PathSvg {
                    path: ({
                      "preferences-system": "M3 7H13 M19 7H21 M3 17H5 M11 17H21 M13 7a3 3 0 1 0 6 0a3 3 0 1 0 -6 0 M5 17a3 3 0 1 0 6 0a3 3 0 1 0 -6 0",
                      "system-lock-screen": "M7 10V7a5 5 0 0 1 10 0V10 M6 10H18Q20 10 20 12V19Q20 21 18 21H6Q4 21 4 19V12Q4 10 6 10Z M12 15V17",
                      "system-suspend": "M20.5 14A9 9 0 0 1 10 3.5A9 9 0 1 0 20.5 14Z M15 4H20L15 9H20",
                      "system-hibernate": "M12 2V22 M9 4L12 7L15 4 M9 20L12 17L15 20 M3 7L21 17 M3 17L21 7 M3 10L7 9L6 5 M18 19L17 15L21 14 M3 14L7 15L6 19 M18 5L17 9L21 10",
                      "system-log-out": "M10 3H5Q3 3 3 5V19Q3 21 5 21H10 M9 12H21 M16 7L21 12L16 17",
                      "system-reboot": "M20 4V10H14 M20 10A8.5 8.5 0 1 0 20 15",
                      "system-shutdown": "M12 3V11 M7 5.5A8.5 8.5 0 1 0 17 5.5"
                    })[result.modelData.icon] || ""
                  }
                }
              }
            }
          }
          Text {
            visible: panel.prefs.directKeys !== "off"
            Layout.preferredWidth: panel.keyWidth
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: panel.shortcut(result.index)
            color: result.ink
            font: input.font
          }
          Row {
            id: label
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            clip: true
            readonly property string text: metrics.elidedText(result.modelData.label, Qt.ElideRight, width)
            Repeater {
              model: Search.spans(label.text, panel.controller.query, panel.prefs.fuzzy)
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
          Text {
            visible: result.omarchy
            Layout.maximumWidth: result.width * 0.25
            textFormat: Text.PlainText
            text: panel.translations.t("omarchy")
            font.family: input.font.family
            font.pixelSize: Math.round(panel.prefs.fontSize * 0.8)
            color: result.ink
            opacity: 0.8
            elide: Text.ElideRight
          }
          Text {
            textFormat: Text.PlainText
            text: result.modelData.workspace || ""
            visible: !!text
            Layout.preferredWidth: Math.ceil(metrics.advanceWidth("10"))
            horizontalAlignment: Text.AlignRight
            color: result.ink
            font: input.font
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
