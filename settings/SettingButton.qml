pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Omarchy's shared controls always animate when desktop motion is enabled.
// Use the same theme tokens with immediate state changes inside QuickSwitch.
T.Button {
  id: button
  property bool selected: false
  property bool bordered: false
  property string description: ""
  property color foreground: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color ink: selected ? Style.selectedStateColor(foreground, accent) : foreground

  hoverEnabled: true
  focusPolicy: Qt.StrongFocus
  horizontalPadding: Style.spacing.controlPaddingX
  verticalPadding: Style.spacing.controlPaddingY
  implicitWidth: implicitContentWidth + leftPadding + rightPadding
  implicitHeight: Math.max(checkable && text ? Style.space(54) : Style.spacing.controlHeight,
                           implicitContentHeight + topPadding + bottomPadding)
  Keys.onReturnPressed: click()
  Keys.onEnterPressed: click()
  HoverHandler { cursorShape: Qt.PointingHandCursor }

  background: BorderSurface {
    radius: Style.cornerRadius
    color: button.down ? Style.pressedFillFor(button.foreground, button.accent)
         : button.selected && !button.hovered && !button.activeFocus ? Style.selectedFillFor(button.foreground, button.accent)
         : Style.controlFill(button.activeFocus, button.hovered, button.foreground, button.accent)
    borderSpec: Border.controlSpec(button.activeFocus ? "focus" : button.hovered ? "hover-cursor"
                : button.selected ? "selected" : "normal", button.foreground, button.accent)
    visible: button.bordered || button.selected || button.activeFocus || button.hovered || button.down
  }

  contentItem: RowLayout {
    spacing: Style.spacing.controlGap
    ColumnLayout {
      visible: !!button.text
      Layout.fillWidth: true
      spacing: Style.spacing.xs
      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: button.text
        color: button.ink
        font.family: Style.font.family
        font.pixelSize: button.checkable ? Style.font.subtitle : Style.font.body
        font.bold: button.selected || button.checkable
        elide: Text.ElideRight
      }
      Text {
        Layout.fillWidth: true
        visible: !!button.description
        textFormat: Text.PlainText
        text: button.description
        color: button.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        wrapMode: Text.Wrap
      }
    }

    BorderSurface {
      id: track
      visible: button.checkable
      implicitHeight: Math.max(22, Math.round(Style.spacing.controlHeight * 0.55))
      implicitWidth: Math.round(implicitHeight * 1.9)
      radius: Style.cornerRadius ? height / 2 : 0
      color: button.checked ? Style.selectedFillFor(button.foreground, button.accent) : "transparent"
      borderSpec: Border.controlSpec(button.checked ? "selected" : "normal", button.foreground, button.accent)
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(track.height * 0.72)
        width: height
        radius: track.radius
        x: button.checked !== button.mirrored ? track.width - width - y : y
        color: button.checked ? button.accent : button.foreground
      }
    }
  }
}
