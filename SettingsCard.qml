import QtQuick
import qs.Commons

// Frosted-glass in-dock configuration panel for yasouh.token-monitor-dock.
// Every change persists immediately via service.updateConfig(patch).
Rectangle {
  id: panel

  property var service: null
  property var strings: null
  property var providers: []
  property bool panelShown: false
  property real maxCardHeight: 720

  signal closeRequested()

  readonly property var cfg: service ? service.dockConfig : ({})
  readonly property int panelPad: 15
  readonly property int headerH: 30
  readonly property int footerH: 36

  width: 344
  height: Math.min(maxCardHeight, panelPad * 2 + headerH + footerH + 18 + settingsContent.implicitHeight)
  radius: 16
  color: Qt.rgba(15 / 255, 18 / 255, 24 / 255, 0.92)
  border.width: 1
  border.color: Qt.rgba(1, 1, 1, 0.16)

  opacity: panelShown ? 1 : 0
  scale: panelShown ? 1 : 0.97
  visible: opacity > 0.01

  Behavior on opacity {
    NumberAnimation {
      duration: Style.duration(panel.panelShown ? 160 : 110)
      easing.type: Easing.OutCubic
    }
  }
  Behavior on scale {
    NumberAnimation {
      duration: Style.duration(panel.panelShown ? 180 : 110)
      easing.type: Easing.Bezier
      easing.bezierCurve: Style.easeOut
    }
  }

  function t(key) {
    return strings ? strings.t(key) : key
  }

  function patch(obj) {
    if (service) service.updateConfig(obj)
  }

  function isProviderHidden(pid) {
    var hidden = (cfg && cfg.hiddenProviders) ? cfg.hiddenProviders : []
    return hidden.indexOf(String(pid || "").toLowerCase()) >= 0
  }

  // Inline reusable toggle row
  component ToggleRow: Item {
    id: tr
    property string labelText: ""
    property bool checked: false
    property bool indented: false
    signal toggled()

    width: settingsContent.width
    height: 28

    Text {
      anchors.left: parent.left
      anchors.leftMargin: tr.indented ? 14 : 0
      anchors.right: pill.left
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: tr.labelText
      color: tr.indented ? "#B6C0D0" : "#E5E7EB"
      font.family: Style.font.family
      font.pixelSize: tr.indented ? 11 : 12
      elide: Text.ElideRight
    }

    Rectangle {
      id: pill
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: 34
      height: 19
      radius: 9.5
      color: tr.checked ? "#4F8BFF" : Qt.rgba(1, 1, 1, 0.14)
      Behavior on color { ColorAnimation { duration: Style.duration(120) } }

      Rectangle {
        width: 15
        height: 15
        radius: 7.5
        y: 2
        x: tr.checked ? 17 : 2
        color: "#FFFFFF"
        Behavior on x {
          NumberAnimation {
            duration: Style.duration(140)
            easing.type: Easing.OutCubic
          }
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: tr.toggled()
    }
  }

  // Inline reusable segmented selector
  component SegmentedRow: Column {
    id: sr
    property string labelText: ""
    property var options: []   // [{ value, label }]
    property var currentValue: ""
    signal selected(var value)

    width: settingsContent.width
    spacing: 5

    Text {
      textFormat: Text.PlainText
      text: sr.labelText
      color: "#CBD5E1"
      font.family: Style.font.family
      font.pixelSize: 11
    }

    Rectangle {
      width: parent.width
      height: 28
      radius: 8
      color: Qt.rgba(1, 1, 1, 0.06)
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.09)

      Row {
        anchors.fill: parent
        anchors.margins: 2
        spacing: 2

        Repeater {
          model: sr.options

          Rectangle {
            required property var modelData
            readonly property bool active: sr.currentValue === modelData.value
            width: (sr.width - 4 - (sr.options.length - 1) * 2) / Math.max(1, sr.options.length)
            height: parent.height
            radius: 6
            color: active
              ? Qt.rgba(79 / 255, 139 / 255, 255 / 255, 0.28)
              : (segMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
            border.width: active ? 1 : 0
            border.color: active ? Qt.rgba(79 / 255, 139 / 255, 255 / 255, 0.55) : "transparent"

            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: String(modelData.label || "")
              color: parent.active ? "#FFFFFF" : "#B6C0D0"
              font.family: Style.font.family
              font.pixelSize: 11
              font.bold: parent.active
            }

            MouseArea {
              id: segMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: sr.selected(modelData.value)
            }
          }
        }
      }
    }
  }

  component SectionHeader: Text {
    width: settingsContent.width
    textFormat: Text.PlainText
    color: "#8B93A3"
    font.family: Style.font.family
    font.pixelSize: 10
    font.bold: true
    font.letterSpacing: 0.7
    topPadding: 4
  }

  // Header
  Item {
    id: headerItem
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: panel.panelPad
    anchors.leftMargin: panel.panelPad
    anchors.rightMargin: panel.panelPad
    height: panel.headerH

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: panel.t("settings.title")
      color: "#F3F4F6"
      font.family: Style.font.family
      font.pixelSize: 14
      font.bold: true
    }

    Rectangle {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: 24
      height: 24
      radius: 12
      color: closeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "×"
        color: "#E5E7EB"
        font.family: Style.font.family
        font.pixelSize: 15
      }

      MouseArea {
        id: closeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.closeRequested()
      }
    }
  }

  Rectangle {
    id: headerDivider
    anchors.top: headerItem.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: 6
    anchors.leftMargin: panel.panelPad
    anchors.rightMargin: panel.panelPad
    height: 1
    color: Qt.rgba(1, 1, 1, 0.09)
  }

  // Scrollable content body
  Flickable {
    id: scrollArea
    anchors.top: headerDivider.bottom
    anchors.bottom: footerDivider.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: 6
    anchors.bottomMargin: 6
    anchors.leftMargin: panel.panelPad
    anchors.rightMargin: panel.panelPad
    contentWidth: width
    contentHeight: settingsContent.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: settingsContent
      width: scrollArea.width
      spacing: 7

      // ---- Placement ----
      SectionHeader { text: panel.t("settings.section.placement").toUpperCase() }

      SegmentedRow {
        labelText: panel.t("settings.edge")
        currentValue: String(panel.cfg.side || "left")
        options: [
          { value: "left", label: panel.t("settings.edge.left") },
          { value: "right", label: panel.t("settings.edge.right") }
        ]
        onSelected: function(v) { panel.patch({ side: v }) }
      }

      SegmentedRow {
        labelText: panel.t("settings.visibility")
        currentValue: String(panel.cfg.mode || "autoHide")
        options: [
          { value: "autoHide", label: panel.t("settings.visibility.autoHide") },
          { value: "alwaysVisible", label: panel.t("settings.visibility.alwaysVisible") }
        ]
        onSelected: function(v) { panel.patch({ mode: v }) }
      }

      SegmentedRow {
        labelText: panel.t("settings.scale")
        currentValue: Number(panel.cfg.scale || 1.0)
        options: [
          { value: 0.85, label: "0.85×" },
          { value: 1.0, label: "1.0×" },
          { value: 1.15, label: "1.15×" }
        ]
        onSelected: function(v) { panel.patch({ scale: v }) }
      }

      // Vertical position slider + step buttons
      Column {
        width: settingsContent.width
        spacing: 4

        Item {
          width: parent.width
          height: 15

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: panel.t("settings.position")
            color: "#CBD5E1"
            font.family: Style.font.family
            font.pixelSize: 11
          }

          Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: Math.round(Number(panel.cfg.offset || 0.5) * 100) + "%"
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: 11
          }
        }

        Row {
          width: parent.width
          spacing: 6

          Rectangle {
            width: 24
            height: 22
            radius: 6
            color: minusMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "−"
              color: "#E5E7EB"
              font.family: Style.font.family
              font.pixelSize: 13
            }
            MouseArea {
              id: minusMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: panel.patch({ offset: Math.max(0.15, Math.round((Number(panel.cfg.offset || 0.5) - 0.05) * 100) / 100) })
            }
          }

          Item {
            id: posTrack
            width: parent.width - 60
            height: 22

            readonly property real pct: Math.max(0, Math.min(1, (Number(panel.cfg.offset || 0.5) - 0.15) / 0.70))

            Rectangle {
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              height: 5
              radius: 2.5
              color: Qt.rgba(1, 1, 1, 0.12)

              Rectangle {
                height: parent.height
                radius: 2.5
                width: parent.width * posTrack.pct
                color: "#4F8BFF"
              }
            }

            Rectangle {
              width: 13
              height: 13
              radius: 6.5
              anchors.verticalCenter: parent.verticalCenter
              x: Math.max(0, Math.min(parent.width - width, posTrack.pct * parent.width - width / 2))
              color: "#FFFFFF"
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              function applyX(mx) {
                var ratio = Math.max(0, Math.min(1, mx / Math.max(1, posTrack.width)))
                var val = Math.round((0.15 + ratio * 0.70) * 100) / 100
                panel.patch({ offset: val })
              }
              onPressed: function(mouse) { applyX(mouse.x) }
              onPositionChanged: function(mouse) { if (pressed) applyX(mouse.x) }
            }
          }

          Rectangle {
            width: 24
            height: 22
            radius: 6
            color: plusMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "+"
              color: "#E5E7EB"
              font.family: Style.font.family
              font.pixelSize: 13
            }
            MouseArea {
              id: plusMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: panel.patch({ offset: Math.min(0.85, Math.round((Number(panel.cfg.offset || 0.5) + 0.05) * 100) / 100) })
            }
          }
        }
      }

      Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.08) }

      // ---- Rail Items ----
      SectionHeader { text: panel.t("settings.section.items").toUpperCase() }

      ToggleRow {
        labelText: panel.t("settings.showToday")
        checked: panel.cfg.showToday !== false
        onToggled: panel.patch({ showToday: !(panel.cfg.showToday !== false) })
      }

      ToggleRow {
        labelText: panel.t("settings.showMonth")
        checked: panel.cfg.showMonth === true
        onToggled: panel.patch({ showMonth: !(panel.cfg.showMonth === true) })
      }

      ToggleRow {
        labelText: panel.t("settings.showWeekly")
        checked: panel.cfg.showWeekly !== false
        onToggled: panel.patch({ showWeekly: !(panel.cfg.showWeekly !== false) })
      }

      ToggleRow {
        labelText: panel.t("settings.showSessions")
        checked: panel.cfg.showSessions !== false
        onToggled: panel.patch({ showSessions: !(panel.cfg.showSessions !== false) })
      }

      ToggleRow {
        visible: panel.cfg.showSessions !== false
        indented: true
        labelText: panel.t("settings.sessionsRunningOnly")
        checked: panel.cfg.sessionsRunningOnly === true
        onToggled: panel.patch({ sessionsRunningOnly: !(panel.cfg.sessionsRunningOnly === true) })
      }

      ToggleRow {
        labelText: panel.t("settings.showTokRate")
        checked: panel.cfg.showTokRate !== false
        onToggled: panel.patch({ showTokRate: !(panel.cfg.showTokRate !== false) })
      }

      ToggleRow {
        labelText: panel.t("settings.showRefresh")
        checked: panel.cfg.showRefresh !== false
        onToggled: panel.patch({ showRefresh: !(panel.cfg.showRefresh !== false) })
      }

      // Per-provider visibility toggles
      Column {
        visible: panel.providers && panel.providers.length > 0
        width: settingsContent.width
        spacing: 4

        Text {
          textFormat: Text.PlainText
          text: panel.t("settings.providers")
          color: "#9CA3AF"
          font.family: Style.font.family
          font.pixelSize: 10
          topPadding: 2
        }

        Repeater {
          model: panel.providers || []

          ToggleRow {
            required property var modelData
            indented: true
            labelText: String(modelData.name || modelData.id || "")
            checked: !panel.isProviderHidden(modelData.id)
            onToggled: if (panel.service) panel.service.toggleProviderHidden(String(modelData.id || ""))
          }
        }
      }

      Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.08) }

      // ---- Quotas & Display ----
      SectionHeader { text: panel.t("settings.section.display").toUpperCase() }

      SegmentedRow {
        labelText: panel.t("settings.accountMode")
        currentValue: String(panel.cfg.accountMode || "active")
        options: [
          { value: "active", label: panel.t("settings.accountMode.active") },
          { value: "lowest", label: panel.t("settings.accountMode.lowest") },
          { value: "highest", label: panel.t("settings.accountMode.highest") },
          { value: "average", label: panel.t("settings.accountMode.average") }
        ]
        onSelected: function(v) { panel.patch({ accountMode: v }) }
      }

      SegmentedRow {
        labelText: panel.t("settings.windowFilter")
        currentValue: String(panel.cfg.windowFilter || "all")
        options: [
          { value: "all", label: panel.t("settings.windowFilter.all") },
          { value: "gemini", label: panel.t("settings.windowFilter.gemini") },
          { value: "5h", label: panel.t("settings.windowFilter.5h") },
          { value: "weekly", label: panel.t("settings.windowFilter.weekly") }
        ]
        onSelected: function(v) { panel.patch({ windowFilter: v }) }
      }

      ToggleRow {
        labelText: panel.t("settings.runningIndicator")
        checked: panel.cfg.runningIndicator !== false
        onToggled: panel.patch({ runningIndicator: !(panel.cfg.runningIndicator !== false) })
      }

      ToggleRow {
        labelText: panel.t("settings.warnColors")
        checked: panel.cfg.warnColors !== false
        onToggled: panel.patch({ warnColors: !(panel.cfg.warnColors !== false) })
      }

      ToggleRow {
        labelText: panel.t("settings.maskEmails")
        checked: panel.cfg.maskEmails === true
        onToggled: panel.patch({ maskEmails: !(panel.cfg.maskEmails === true) })
      }

      ToggleRow {
        labelText: panel.t("settings.showSubscriptions")
        checked: panel.cfg.showSubscriptions !== false
        onToggled: panel.patch({ showSubscriptions: !(panel.cfg.showSubscriptions !== false) })
      }
    }
  }

  Rectangle {
    id: footerDivider
    anchors.bottom: footerRow.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottomMargin: 8
    anchors.leftMargin: panel.panelPad
    anchors.rightMargin: panel.panelPad
    height: 1
    color: Qt.rgba(1, 1, 1, 0.09)
  }

  // Footer actions
  Item {
    id: footerRow
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottomMargin: panel.panelPad - 2
    anchors.leftMargin: panel.panelPad
    anchors.rightMargin: panel.panelPad
    height: panel.footerH - 8

    Rectangle {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: resetLabel.implicitWidth + 18
      height: 26
      radius: 7
      color: resetMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.10)

      Text {
        id: resetLabel
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: panel.t("settings.reset")
        color: "#CBD5E1"
        font.family: Style.font.family
        font.pixelSize: 11
      }

      MouseArea {
        id: resetMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: if (panel.service) panel.service.resetConfig()
      }
    }

    Rectangle {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: openLabel.implicitWidth + 18
      height: 26
      radius: 7
      color: openMouse.containsMouse
        ? Qt.rgba(79 / 255, 139 / 255, 255 / 255, 0.36)
        : Qt.rgba(79 / 255, 139 / 255, 255 / 255, 0.24)
      border.width: 1
      border.color: Qt.rgba(79 / 255, 139 / 255, 255 / 255, 0.48)

      Text {
        id: openLabel
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: panel.t("settings.openApp")
        color: "#FFFFFF"
        font.family: Style.font.family
        font.pixelSize: 11
        font.bold: true
      }

      MouseArea {
        id: openMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          panel.closeRequested()
          if (panel.service) panel.service.openTokenMonitor()
        }
      }
    }
  }
}
