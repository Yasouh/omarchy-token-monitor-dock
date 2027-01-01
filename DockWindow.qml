import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// One monitor's Token Monitor Edge Dock: flush concave-shouldered rail,
// auto-hide peek handle, working spinner arcs, refresh button, detail card,
// and in-dock settings panel.
PanelWindow {
  id: win

  property var service: null
  property var statsData: service ? service.statsData : ({})
  property var strings: service ? service.strings : null
  property var cfg: service ? service.dockConfig : ({})

  readonly property string side: service ? service.side : "left"
  readonly property bool isLeft: side === "left"
  readonly property string dockMode: service ? service.dockMode : "autoHide"
  readonly property bool autoHide: dockMode === "autoHide"
  readonly property real dockOffset: service ? service.dockOffset : 0.5
  readonly property real sc: service ? service.dockScale : 1.0

  readonly property bool showToday: cfg.showToday !== false
  readonly property bool showMonth: cfg.showMonth === true
  readonly property bool showWeekly: cfg.showWeekly !== false
  readonly property bool showSessions: cfg.showSessions !== false
  readonly property bool sessionsRunningOnly: cfg.sessionsRunningOnly === true
  readonly property bool showTokRate: cfg.showTokRate !== false
  readonly property bool showRefresh: cfg.showRefresh !== false
  readonly property bool showSubscriptions: cfg.showSubscriptions !== false
  readonly property bool runningIndicator: cfg.runningIndicator !== false
  readonly property bool warnColors: cfg.warnColors !== false
  readonly property var hiddenProviders: Array.isArray(cfg.hiddenProviders) ? cfg.hiddenProviders : []

  readonly property var allProviders: (statsData && statsData.providers) ? statsData.providers : []
  readonly property var providers: {
    var out = []
    for (var i = 0; i < allProviders.length; i++) {
      var p = allProviders[i]
      if (!p) continue
      var pid = String(p.id || "").toLowerCase()
      if (hiddenProviders.indexOf(pid) < 0) out.push(p)
    }
    return out
  }
  readonly property bool hasTokRate: showTokRate && !!(statsData && Number(statsData.tokPerSec || 0) > 0)
  readonly property int runningCount: Number((statsData && statsData.runningSessions) || 0)
  readonly property int displayedSessionCount: sessionsRunningOnly
    ? runningCount
    : Number((statsData && statsData.totalSessions) || 0)

  readonly property var monitor: Hyprland.monitorFor(screen)
  readonly property var workspace: monitor ? monitor.activeWorkspace : null
  readonly property int workspaceId: workspace ? workspace.id : -1
  readonly property int fullscreenMode: currentFullscreenMode()

  function currentFullscreenMode() {
    var modeVal = 0
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var tl = toplevels[i]
      if (!tl.workspace || tl.workspace.id !== workspaceId) continue
      var ipc = tl.lastIpcObject
      modeVal = Math.max(modeVal, ipc && ipc.fullscreen ? ipc.fullscreen : 0)
    }
    return modeVal
  }

  readonly property bool hiddenByFullscreen: fullscreenMode >= 2
  readonly property bool railRevealed: !hiddenByFullscreen && (
    !autoHide || hoveredReveal || forcedOpen || activeCardMode !== "none" || menuOpen || settingsOpen
  )

  property bool hoveredReveal: false
  property bool forcedOpen: false
  property bool menuOpen: false
  property bool settingsOpen: false
  property bool cardHovered: false
  property bool railHovered: false
  property string activeCardMode: "none"       // "none" | "provider" | "usage"
  property int activeProviderIndex: 0
  property real activeCellCenterY: height / 2
  property real refreshAngle: 0

  readonly property var activeProvider: (activeProviderIndex >= 0 && activeProviderIndex < providers.length)
    ? providers[activeProviderIndex]
    : (providers.length > 0 ? providers[0] : null)

  // Scaled rail geometry matching Token Monitor's shapes.js silhouette.
  readonly property real railWidth: Math.round(68 * sc)
  readonly property real shoulderH: Math.round(26 * sc)
  readonly property real railRadius: Math.round(18 * sc)
  readonly property real railPadTop: shoulderH + Math.round(12 * sc)
  readonly property real railPadBottom: shoulderH + Math.round(12 * sc)
  readonly property real ringSize: Math.round(38 * sc)
  readonly property real refreshSize: Math.round(34 * sc)
  readonly property real refreshGap: Math.round(10 * sc)
  readonly property real cardGap: 8

  readonly property real railContentHeight: railColumn.implicitHeight
  readonly property real railHeight: Math.max(Math.round(104 * sc), Math.ceil(railContentHeight + railPadTop + railPadBottom))
  readonly property real totalStackHeight: railHeight + (showRefresh ? (refreshGap + refreshSize) : 0)
  readonly property real railY: {
    var minY = 16
    var maxY = Math.max(minY, height - totalStackHeight - 16)
    var target = (height - totalStackHeight) * dockOffset
    return Math.round(Math.max(minY, Math.min(maxY, target)))
  }

  // Handle geometry (shown tucked when autoHide)
  readonly property real handleWindowW: 16
  readonly property real handleLength: 88
  readonly property bool handleHovered: edgeArea.containsMouse || handleArea.containsMouse
  readonly property real handleThickness: handleHovered ? 8 : 5

  // IPC helpers (called via Service.qml)
  function previewSection(section) {
    forcedOpen = true
    hoveredReveal = true
    menuOpen = false
    settingsOpen = false
    if (section === "usage" || section === "sessions" || section === "today") {
      activeCardMode = "usage"
      var sm = sessionsCell.visible
        ? sessionsCell.mapToItem(win.contentItem, 0, sessionsCell.height / 2)
        : railContainer.mapToItem(win.contentItem, 0, railContainer.height / 2)
      activeCellCenterY = Math.round(sm.y)
    } else if (section === "rail") {
      activeCardMode = "none"
    } else if (providers.length > 0) {
      var idx = 0
      for (var i = 0; i < providers.length; i++) {
        if (String(providers[i].id || "") === String(section || "")) {
          idx = i
          break
        }
      }
      activeProviderIndex = idx
      activeCardMode = "provider"
      var approxY = railY + railPadTop + (showToday ? Math.round(48 * sc) : 0) + (showMonth ? Math.round(48 * sc) : 0) + idx * Math.round(70 * sc) + Math.round(28 * sc)
      activeCellCenterY = Math.round(approxY)
    } else {
      activeCardMode = "usage"
      activeCellCenterY = Math.round(railY + railHeight / 2)
    }
    railCanvas.requestPaint()
    detailCard.requestTailRepaint()
  }

  function revealRail() {
    forcedOpen = true
    hoveredReveal = true
  }

  function openSettings() {
    closeGraceTimer.stop()
    forcedOpen = true
    hoveredReveal = true
    menuOpen = false
    activeCardMode = "none"
    settingsOpen = true
  }

  function closeSettings() {
    settingsOpen = false
    forcedOpen = false
    if (autoHide && !railHovered) hoveredReveal = false
  }

  function hideAll() {
    forcedOpen = false
    hoveredReveal = false
    railHovered = false
    cardHovered = false
    menuOpen = false
    settingsOpen = false
    activeCardMode = "none"
  }

  function t(key) {
    return strings ? strings.t(key) : key
  }

  function openUsageCard(item) {
    if (settingsOpen) return
    closeGraceTimer.stop()
    activeCardMode = "usage"
    var mapped = item.mapToItem(win.contentItem, 0, item.height / 2)
    activeCellCenterY = Math.round(mapped.y)
    hoveredReveal = true
  }

  function openProviderCard(index, item) {
    if (settingsOpen) return
    closeGraceTimer.stop()
    activeProviderIndex = index
    activeCardMode = "provider"
    var mapped = item.mapToItem(win.contentItem, 0, item.height / 2)
    activeCellCenterY = Math.round(mapped.y)
    hoveredReveal = true
  }

  function scheduleClose() {
    if (forcedOpen || settingsOpen) return
    closeGraceTimer.restart()
  }

  function ringColorFor(prov) {
    if (!prov) return "#4F8BFF"
    if (warnColors) {
      var wl = String(prov.warnLevel || "ok")
      if (wl === "crit") return "#EF4444"
      if (wl === "warn") return "#F59E0B"
    }
    return String(prov.color || "#4F8BFF")
  }

  color: "transparent"
  visible: !hiddenByFullscreen
  WlrLayershell.namespace: "yasouh-token-monitor-dock"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Normal
  exclusiveZone: 0

  anchors {
    top: true
    bottom: true
    left: isLeft
    right: !isLeft
  }

  implicitWidth: railWidth + cardGap + 355 + 16
  implicitHeight: 0

  // Strict input mask: transparent pixels outside active controls pass clicks through!
  mask: Region {
    item: win.railRevealed ? railContainer : null
    Region { item: (win.railRevealed && win.showRefresh) ? refreshBtn : null }
    Region { item: (!win.hiddenByFullscreen && win.autoHide && !win.railRevealed) ? edgeStrip : null }
    Region { item: (!win.hiddenByFullscreen && win.autoHide && !win.railRevealed) ? handleContainer : null }
    Region { item: (win.railRevealed && win.activeCardMode !== "none" && !win.settingsOpen && !win.menuOpen) ? detailCard : null }
    Region { item: (win.railRevealed && win.settingsOpen) ? settingsCard : null }
    Region { item: (win.railRevealed && win.menuOpen) ? quickMenu : null }
  }

  Timer {
    id: closeGraceTimer
    interval: 260
    onTriggered: {
      if (!win.railHovered && !win.cardHovered && !win.menuOpen && !win.settingsOpen && !win.forcedOpen) {
        win.activeCardMode = "none"
        if (win.autoHide) win.hoveredReveal = false
      }
    }
  }

  Timer {
    id: edgePeekTimer
    interval: 120
    running: win.autoHide && !win.railRevealed && (edgeArea.containsMouse || handleArea.containsMouse)
    onTriggered: {
      win.hoveredReveal = true
    }
  }

  // ---- Invisible edge trigger strip (when auto-hidden) ----
  Item {
    id: edgeStrip
    width: 4
    height: Math.max(180, win.totalStackHeight)
    y: Math.max(0, win.railY + (win.totalStackHeight - height) / 2)
    x: win.isLeft ? 0 : (win.width - width)

    MouseArea {
      id: edgeArea
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
    }
  }

  // ---- Flush Peek Handle (tucked state, glows gently when working) ----
  Item {
    id: handleContainer
    width: win.handleWindowW
    height: win.handleLength
    y: Math.round(win.railY + (win.railHeight - height) / 2)
    x: win.isLeft ? 0 : (win.width - width)
    opacity: (win.autoHide && !win.railRevealed) ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
      NumberAnimation {
        duration: Style.duration(win.railRevealed ? 110 : 160)
        easing.type: Easing.OutCubic
      }
    }

    onHandleThicknessChanged: handleCanvas.requestPaint()
    property real handleThickness: win.handleThickness

    Connections {
      target: win
      function onRunningCountChanged() { handleCanvas.requestPaint() }
      function onRunningIndicatorChanged() { handleCanvas.requestPaint() }
      function onSideChanged() { handleCanvas.requestPaint() }
    }

    Canvas {
      id: handleCanvas
      anchors.fill: parent
      Component.onCompleted: requestPaint()

      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var w = width
        var h = height
        if (w <= 0 || h <= 0) return

        var ARC = 0.44771525
        var hw = win.handleThickness
        var r = Math.min(hw, 5)
        var xIn = w - hw
        function mx(v) { return win.isLeft ? (w - v) : v }

        ctx.beginPath()
        ctx.moveTo(mx(w), 4)
        ctx.lineTo(mx(xIn + r), 4)
        ctx.bezierCurveTo(mx(xIn + r * ARC), 4, mx(xIn), 4 + r * ARC, mx(xIn), 4 + r)
        ctx.lineTo(mx(xIn), h - 4 - r)
        ctx.bezierCurveTo(mx(xIn), h - 4 - r * ARC, mx(xIn + r * ARC), h - 4, mx(xIn + r), h - 4)
        ctx.lineTo(mx(w), h - 4)
        ctx.closePath()

        var working = win.runningIndicator && win.runningCount > 0
        ctx.fillStyle = win.handleHovered
          ? "rgba(79, 139, 255, 0.78)"
          : (working ? "rgba(79, 139, 255, 0.50)" : "rgba(18, 22, 30, 0.82)")
        ctx.fill()
        ctx.lineWidth = 1
        ctx.strokeStyle = win.handleHovered
          ? "rgba(255, 255, 255, 0.40)"
          : (working ? "rgba(147, 197, 253, 0.65)" : "rgba(255, 255, 255, 0.22)")
        ctx.stroke()
      }
    }

    // Subtle pulsing working strip inside tucked peek handle
    Rectangle {
      id: handleWorkingStrip
      visible: win.autoHide && !win.railRevealed && win.runningIndicator && win.runningCount > 0
      width: 2
      height: 36
      radius: 1
      anchors.verticalCenter: parent.verticalCenter
      x: win.isLeft ? 1 : (parent.width - 3)
      color: "#93C5FD"

      SequentialAnimation on opacity {
        running: handleWorkingStrip.visible && Style.duration(1200) > 0
        loops: Animation.Infinite
        NumberAnimation { from: 0.95; to: 0.30; duration: Style.duration(900); easing.type: Easing.OutCubic }
        NumberAnimation { from: 0.30; to: 0.95; duration: Style.duration(900); easing.type: Easing.OutCubic }
      }
    }

    MouseArea {
      id: handleArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        win.hoveredReveal = true
        win.menuOpen = false
      }
    }
  }

  // ---- Main Concave-Shouldered Rail ----
  Item {
    id: railContainer
    width: win.railWidth
    height: win.railHeight
    y: win.railY
    x: {
      if (win.isLeft) return win.railRevealed ? 0 : -win.railWidth
      return win.railRevealed ? (win.width - win.railWidth) : win.width
    }
    opacity: win.railRevealed ? 1 : 0
    visible: opacity > 0.01

    Behavior on x {
      NumberAnimation {
        duration: Style.duration(win.railRevealed ? 180 : 120)
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }
    }
    Behavior on opacity {
      NumberAnimation {
        duration: Style.duration(win.railRevealed ? 160 : 110)
        easing.type: Easing.OutCubic
      }
    }

    onHeightChanged: railCanvas.requestPaint()
    onWidthChanged: railCanvas.requestPaint()

    HoverHandler {
      onHoveredChanged: {
        win.railHovered = hovered
        if (hovered) closeGraceTimer.stop()
        else win.scheduleClose()
      }
    }

    Canvas {
      id: railCanvas
      anchors.fill: parent
      Component.onCompleted: requestPaint()

      Connections {
        target: win
        function onSideChanged() { railCanvas.requestPaint() }
        function onRailHeightChanged() { railCanvas.requestPaint() }
        function onRailWidthChanged() { railCanvas.requestPaint() }
      }

      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var w = width
        var h = height
        if (w <= 0 || h <= 0) return

        var ARC = 0.44771525
        var s = Math.max(0, Math.min(win.shoulderH, h / 2))
        var spread = Math.min(w * 0.53, w - win.railRadius)
        var r = Math.max(0, Math.min(win.railRadius, (h - 2 * s) / 2, w - spread))
        function mx(v) { return win.isLeft ? (w - v) : v }

        ctx.beginPath()
        ctx.moveTo(mx(w), 0)
        ctx.bezierCurveTo(mx(w), s * 0.76, mx(w - w * 0.25), s, mx(w - spread), s)
        ctx.lineTo(mx(r), s)
        ctx.bezierCurveTo(mx(r * ARC), s, mx(0), s + r * ARC, mx(0), s + r)
        ctx.lineTo(mx(0), h - s - r)
        ctx.bezierCurveTo(mx(0), h - s - r * ARC, mx(r * ARC), h - s, mx(r), h - s)
        ctx.lineTo(mx(w - spread), h - s)
        ctx.bezierCurveTo(mx(w - w * 0.25), h - s, mx(w), h - s * 0.76, mx(w), h)
        ctx.closePath()
        ctx.fillStyle = "rgba(15, 18, 24, 0.78)"
        ctx.fill()

        ctx.beginPath()
        ctx.moveTo(mx(w), 0)
        ctx.bezierCurveTo(mx(w), s * 0.76, mx(w - w * 0.25), s, mx(w - spread), s)
        ctx.lineTo(mx(r), s)
        ctx.bezierCurveTo(mx(r * ARC), s, mx(0), s + r * ARC, mx(0), s + r)
        ctx.lineTo(mx(0), h - s - r)
        ctx.bezierCurveTo(mx(0), h - s - r * ARC, mx(r * ARC), h - s, mx(r), h - s)
        ctx.lineTo(mx(w - spread), h - s)
        ctx.bezierCurveTo(mx(w - w * 0.25), h - s, mx(w), h - s * 0.76, mx(w), h)
        ctx.lineWidth = 1
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        ctx.strokeStyle = "rgba(255, 255, 255, 0.17)"
        ctx.stroke()
      }
    }

    // Rail cells
    Column {
      id: railColumn
      width: parent.width - 8
      x: 4
      y: win.railPadTop
      spacing: Math.round(11 * win.sc)

      // TODAY cell
      Item {
        id: todayCell
        visible: win.showToday
        width: parent.width
        height: todayCol.implicitHeight + Math.round(6 * win.sc)

        Rectangle {
          anchors.fill: parent
          radius: 10
          color: todayMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
          Behavior on color { ColorAnimation { duration: Style.duration(120) } }
        }

        Column {
          id: todayCol
          anchors.centerIn: parent
          spacing: 1

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: win.t("rail.today")
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: Math.max(8, Math.round(9 * win.sc))
            font.bold: true
            font.letterSpacing: 0.6
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: (win.statsData && win.statsData.today) ? String(win.statsData.today.tokensLabel || "0") : "0"
            color: "#F9FAFB"
            font.family: Style.font.family
            font.pixelSize: Math.round(13 * win.sc)
            font.bold: true
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: (win.statsData && win.statsData.today) ? String(win.statsData.today.costLabel || "$0") : "$0"
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: Math.max(9, Math.round(10 * win.sc))
          }
        }

        MouseArea {
          id: todayMouse
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onEntered: win.openUsageCard(todayCell)
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) { win.activeCardMode = "none"; win.menuOpen = !win.menuOpen; return }
            if (win.service) win.service.openTokenMonitor()
          }
        }
      }

      // MONTH cell (optional)
      Item {
        id: monthCell
        visible: win.showMonth
        width: parent.width
        height: monthCol.implicitHeight + Math.round(6 * win.sc)

        Rectangle {
          anchors.fill: parent
          radius: 10
          color: monthMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
          Behavior on color { ColorAnimation { duration: Style.duration(120) } }
        }

        Column {
          id: monthCol
          anchors.centerIn: parent
          spacing: 1

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: win.t("rail.month")
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: Math.max(8, Math.round(9 * win.sc))
            font.bold: true
            font.letterSpacing: 0.6
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: (win.statsData && win.statsData.month) ? String(win.statsData.month.tokensLabel || "0") : "0"
            color: "#F9FAFB"
            font.family: Style.font.family
            font.pixelSize: Math.round(13 * win.sc)
            font.bold: true
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: (win.statsData && win.statsData.month) ? String(win.statsData.month.costLabel || "$0") : "$0"
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: Math.max(9, Math.round(10 * win.sc))
          }
        }

        MouseArea {
          id: monthMouse
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onEntered: win.openUsageCard(monthCell)
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) { win.activeCardMode = "none"; win.menuOpen = !win.menuOpen; return }
            if (win.service) win.service.openTokenMonitor()
          }
        }
      }

      // Provider Quota Rings (5-hour on ring + optional Weekly cell right below!)
      Repeater {
        model: win.providers

        Column {
          id: provBlock
          required property var modelData
          required property int index
          width: railColumn.width
          spacing: Math.round(8 * win.sc)

          readonly property bool hasWeekly: win.showWeekly && Number(modelData.weeklyPercent) >= 0

          Item {
            id: provCell
            width: provBlock.width
            height: win.ringSize + Math.round(22 * win.sc)

            readonly property color accentRing: win.ringColorFor(provBlock.modelData)
            readonly property int pctValue: Math.max(0, Math.min(100, Number(provBlock.modelData.percent < 0 ? 0 : provBlock.modelData.percent)))
            readonly property bool isSelected: win.activeCardMode === "provider" && win.activeProviderIndex === provBlock.index && !win.settingsOpen
            readonly property bool isRunning: provBlock.modelData.running === true
            readonly property bool isWaiting: provBlock.modelData.waiting === true

            Rectangle {
              anchors.fill: parent
              radius: 11
              color: provMouse.containsMouse || provCell.isSelected ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
              Behavior on color { ColorAnimation { duration: Style.duration(120) } }
            }

            Column {
              anchors.centerIn: parent
              spacing: Math.round(4 * win.sc)

              Item {
                width: win.ringSize
                height: win.ringSize
                anchors.horizontalCenter: parent.horizontalCenter

                // Outer quota progress ring (5-hour / session)
                Canvas {
                  id: ringCanvas
                  anchors.fill: parent
                  property int pct: provCell.pctValue
                  property color ringCol: provCell.accentRing
                  property bool hasData: provBlock.modelData.percent >= 0
                  onPctChanged: requestPaint()
                  onRingColChanged: requestPaint()
                  onHasDataChanged: requestPaint()
                  onWidthChanged: requestPaint()
                  Component.onCompleted: requestPaint()

                  onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    var cx = width / 2
                    var cy = height / 2
                    var r = Math.min(width, height) / 2 - 3

                    ctx.beginPath()
                    ctx.arc(cx, cy, r, 0, Math.PI * 2)
                    ctx.lineWidth = Math.max(2.5, 3.5 * win.sc)
                    ctx.strokeStyle = "rgba(255, 255, 255, 0.14)"
                    ctx.stroke()

                    ctx.beginPath()
                    ctx.arc(cx, cy, r - 3.5, 0, Math.PI * 2)
                    ctx.fillStyle = "rgba(255, 255, 255, 0.05)"
                    ctx.fill()

                    if (hasData && pct > 0) {
                      var startA = -Math.PI / 2
                      var endA = startA + (Math.PI * 2 * pct) / 100
                      ctx.beginPath()
                      ctx.arc(cx, cy, r, startA, endA, false)
                      ctx.lineWidth = Math.max(2.5, 3.5 * win.sc)
                      ctx.lineCap = "round"
                      ctx.strokeStyle = ringCol.toString()
                      ctx.stroke()
                    }
                  }
                }

                // Orbiting inner loading arc (matches dock.css .edge-dock-ring-spinner)
                Canvas {
                  id: spinnerCanvas
                  anchors.fill: parent
                  visible: win.runningIndicator && provCell.isRunning && !provCell.isWaiting
                  onVisibleChanged: if (visible) requestPaint()
                  onWidthChanged: requestPaint()
                  Component.onCompleted: requestPaint()

                  onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    var cx = width / 2
                    var cy = height / 2
                    var r = Math.min(width, height) / 2 - Math.max(6.2, 6.8 * win.sc)
                    if (r <= 4) return
                    ctx.beginPath()
                    ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 0.56, false)
                    ctx.lineWidth = 1.6
                    ctx.lineCap = "round"
                    ctx.strokeStyle = "rgba(243, 244, 246, 0.92)"
                    ctx.stroke()
                  }

                  RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: Style.duration(1400) > 0 ? Style.duration(1400) : 1
                    loops: Animation.Infinite
                    running: win.railRevealed && spinnerCanvas.visible && Style.duration(1400) > 0
                  }
                }

                // Waiting pulse ring (matches dock.css .edge-dock-ring-waiting)
                Canvas {
                  id: waitingCanvas
                  anchors.fill: parent
                  visible: win.runningIndicator && provCell.isWaiting
                  onVisibleChanged: if (visible) requestPaint()
                  onWidthChanged: requestPaint()
                  Component.onCompleted: requestPaint()

                  onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    var cx = width / 2
                    var cy = height / 2
                    var r = Math.min(width, height) / 2 - Math.max(6.2, 6.8 * win.sc)
                    if (r <= 4) return
                    ctx.beginPath()
                    ctx.arc(cx, cy, r, 0, Math.PI * 2)
                    ctx.lineWidth = 1.6
                    ctx.strokeStyle = "rgba(245, 158, 11, 0.95)"
                    ctx.stroke()
                  }

                  SequentialAnimation on opacity {
                    running: win.railRevealed && waitingCanvas.visible && Style.duration(1200) > 0
                    loops: Animation.Infinite
                    NumberAnimation { from: 1.0; to: 0.45; duration: Style.duration(1100); easing.type: Easing.OutCubic }
                    NumberAnimation { from: 0.45; to: 1.0; duration: Style.duration(1100); easing.type: Easing.OutCubic }
                  }
                }

                ProviderGlyph {
                  width: Math.round(18 * win.sc)
                  height: Math.round(18 * win.sc)
                  anchors.centerIn: parent
                  glyphId: String(provBlock.modelData.id || "")
                  strokeColor: "#F3F4F6"
                }
              }

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: String(provBlock.modelData.percentLabel || "--")
                color: (win.warnColors && String(provBlock.modelData.warnLevel || "") === "crit") ? "#FCA5A5"
                  : (win.warnColors && String(provBlock.modelData.warnLevel || "") === "warn") ? "#FCD34D"
                  : "#F3F4F6"
                font.family: Style.font.family
                font.pixelSize: Math.max(9, Math.round(11 * win.sc))
                font.bold: true
              }
            }

            MouseArea {
              id: provMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              cursorShape: Qt.PointingHandCursor
              onEntered: win.openProviderCard(provBlock.index, provCell)
              onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) { win.activeCardMode = "none"; win.menuOpen = !win.menuOpen; return }
                if (win.service) win.service.openTokenMonitor()
              }
            }
          }

          // Weekly quota cell right below the 5-hour ring
          Item {
            id: weeklyCell
            visible: provBlock.hasWeekly
            width: provBlock.width
            height: weeklyCol.implicitHeight + Math.round(6 * win.sc)

            Rectangle {
              anchors.fill: parent
              radius: 10
              color: weeklyMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
              Behavior on color { ColorAnimation { duration: Style.duration(120) } }
            }

            Column {
              id: weeklyCol
              anchors.centerIn: parent
              spacing: 1

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: win.t("rail.weekly")
                color: "#9CA3AF"
                font.family: Style.font.family
                font.pixelSize: Math.max(7, Math.round(8 * win.sc))
                font.bold: true
                font.letterSpacing: 0.5
              }

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: String(provBlock.modelData.weeklyPercentLabel || "--")
                color: (win.warnColors && String(provBlock.modelData.weeklyWarnLevel || "") === "crit") ? "#FCA5A5"
                  : (win.warnColors && String(provBlock.modelData.weeklyWarnLevel || "") === "warn") ? "#FCD34D"
                  : "#F9FAFB"
                font.family: Style.font.family
                font.pixelSize: Math.round(13 * win.sc)
                font.bold: true
              }

              Text {
                visible: String(provBlock.modelData.weeklyResetIn || "").length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: String(provBlock.modelData.weeklyResetIn || "")
                color: "#8B93A3"
                font.family: Style.font.family
                font.pixelSize: Math.max(8, Math.round(9 * win.sc))
              }
            }

            MouseArea {
              id: weeklyMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              cursorShape: Qt.PointingHandCursor
              onEntered: win.openProviderCard(provBlock.index, weeklyCell)
              onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) { win.activeCardMode = "none"; win.menuOpen = !win.menuOpen; return }
                if (win.service) win.service.openTokenMonitor()
              }
            }
          }
        }
      }

      // SESSIONS cell (with mini orbiting spinner when working)
      Item {
        id: sessionsCell
        visible: win.showSessions
        width: parent.width
        height: sessionsCol.implicitHeight + Math.round(6 * win.sc)

        Rectangle {
          anchors.fill: parent
          radius: 10
          color: sessMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
          Behavior on color { ColorAnimation { duration: Style.duration(120) } }
        }

        Column {
          id: sessionsCol
          anchors.centerIn: parent
          spacing: 2

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: win.t("rail.sessions")
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: Math.max(7, Math.round(8 * win.sc))
            font.bold: true
            font.letterSpacing: 0.5
          }

          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4

            // Mini orbiting spinner when runningIndicator is on & sessions active
            Canvas {
              id: sessSpinner
              visible: win.runningIndicator && win.runningCount > 0
              width: Math.round(11 * win.sc)
              height: Math.round(11 * win.sc)
              anchors.verticalCenter: parent.verticalCenter
              onVisibleChanged: if (visible) requestPaint()
              Component.onCompleted: requestPaint()

              onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var cx = width / 2
                var cy = height / 2
                var r = Math.min(width, height) / 2 - 1.5
                ctx.beginPath()
                ctx.arc(cx, cy, r, 0, Math.PI * 2)
                ctx.lineWidth = 1.5
                ctx.strokeStyle = "rgba(52, 211, 153, 0.25)"
                ctx.stroke()

                ctx.beginPath()
                ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 0.72, false)
                ctx.lineWidth = 1.6
                ctx.lineCap = "round"
                ctx.strokeStyle = "#34D399"
                ctx.stroke()
              }

              RotationAnimation on rotation {
                from: 0
                to: 360
                duration: Style.duration(1100) > 0 ? Style.duration(1100) : 1
                loops: Animation.Infinite
                running: win.railRevealed && sessSpinner.visible && Style.duration(1100) > 0
              }
            }

            // Static dot when animation is turned off
            Rectangle {
              visible: !win.runningIndicator && win.runningCount > 0
              width: 6
              height: 6
              radius: 3
              color: "#34D399"
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              textFormat: Text.PlainText
              text: String(win.displayedSessionCount)
              color: "#F9FAFB"
              font.family: Style.font.family
              font.pixelSize: Math.round(14 * win.sc)
              font.bold: true
              anchors.verticalCenter: parent.verticalCenter
            }
          }
        }

        MouseArea {
          id: sessMouse
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onEntered: win.openUsageCard(sessionsCell)
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) { win.activeCardMode = "none"; win.menuOpen = !win.menuOpen; return }
            if (win.service) win.service.openTokenMonitor()
          }
        }
      }

      // tok/s cell
      Item {
        id: rateCell
        visible: win.hasTokRate
        width: parent.width
        height: rateCol.implicitHeight + Math.round(4 * win.sc)

        Column {
          id: rateCol
          anchors.centerIn: parent
          spacing: 0

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: win.t("rail.tokPerSec")
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: Math.max(8, Math.round(9 * win.sc))
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: String((win.statsData && win.statsData.tokPerSec) || 0)
            color: "#F9FAFB"
            font.family: Style.font.family
            font.pixelSize: Math.round(13 * win.sc)
            font.bold: true
          }
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onEntered: win.openUsageCard(rateCell)
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) { win.activeCardMode = "none"; win.menuOpen = !win.menuOpen; return }
            if (win.service) win.service.openTokenMonitor()
          }
        }
      }
    }
  }

  // ---- Circular Refresh Button below Rail ----
  Rectangle {
    id: refreshBtn
    width: win.refreshSize
    height: win.refreshSize
    radius: win.refreshSize / 2
    y: win.railY + win.railHeight + win.refreshGap
    x: {
      var target = win.isLeft
        ? (win.railWidth - width) / 2
        : (win.width - win.railWidth + (win.railWidth - width) / 2)
      return (win.railRevealed && win.showRefresh) ? Math.round(target) : (win.isLeft ? -width : win.width)
    }
    color: refreshMouse.containsMouse ? Qt.rgba(32 / 255, 38 / 255, 48 / 255, 0.88) : Qt.rgba(15 / 255, 18 / 255, 24 / 255, 0.78)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.16)
    opacity: (win.railRevealed && win.showRefresh) ? 1 : 0
    visible: opacity > 0.01

    Behavior on x {
      NumberAnimation {
        duration: Style.duration(win.railRevealed ? 180 : 120)
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }
    }
    Behavior on opacity {
      NumberAnimation {
        duration: Style.duration(win.railRevealed ? 160 : 110)
        easing.type: Easing.OutCubic
      }
    }

    ProviderGlyph {
      id: refreshGlyph
      width: Math.round(18 * win.sc)
      height: Math.round(18 * win.sc)
      anchors.centerIn: parent
      glyphId: "refresh"
      strokeColor: "#F3F4F6"
      rotation: win.refreshAngle

      Behavior on rotation {
        NumberAnimation {
          duration: Style.duration(260)
          easing.type: Easing.OutCubic
        }
      }
    }

    MouseArea {
      id: refreshMouse
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onEntered: {
        win.railHovered = true
        closeGraceTimer.stop()
      }
      onExited: {
        win.railHovered = false
        win.scheduleClose()
      }
      onClicked: function(mouse) {
        if (mouse.button === Qt.RightButton) {
          win.activeCardMode = "none"
          win.menuOpen = !win.menuOpen
          return
        }
        win.refreshAngle += 360
        if (win.service) win.service.refreshNow()
      }
    }
  }

  // ---- Detail Card (with curved tail pointing straight at hovered cell) ----
  DetailCard {
    id: detailCard
    side: win.side
    mode: win.activeCardMode
    providerData: win.activeProvider
    statsData: win.statsData
    strings: win.strings
    warnColors: win.warnColors
    showSubscriptions: win.showSubscriptions
    cardShown: win.railRevealed && win.activeCardMode !== "none" && !win.menuOpen && !win.settingsOpen

    x: win.isLeft
      ? (win.railWidth + win.cardGap)
      : (win.width - win.railWidth - win.cardGap - width)

    y: {
      var minY = 44
      var maxY = Math.max(minY, win.height - height - 20)
      var ideal = win.activeCellCenterY - height / 2
      return Math.round(Math.max(minY, Math.min(maxY, ideal)))
    }

    tailCenterY: Math.max(24, Math.min(height - 24, win.activeCellCenterY - y))

    function requestTailRepaint() {
      tailRepaintTimer.restart()
    }

    Timer {
      id: tailRepaintTimer
      interval: 16
      onTriggered: {
        detailCard.tailCenterY = Math.max(24, Math.min(detailCard.height - 24, win.activeCellCenterY - detailCard.y))
      }
    }

    Behavior on y {
      NumberAnimation {
        duration: Style.duration(180)
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }
    }

    onHoverChanged: function(isHovered) {
      win.cardHovered = isHovered
      if (isHovered) closeGraceTimer.stop()
      else win.scheduleClose()
    }

    onOpenRequested: {
      if (win.service) win.service.openTokenMonitor()
    }
  }

  // ---- In-Dock Settings Panel ----
  SettingsCard {
    id: settingsCard
    service: win.service
    strings: win.strings
    providers: win.allProviders
    panelShown: win.railRevealed && win.settingsOpen
    maxCardHeight: Math.max(320, win.height - 64)

    x: win.isLeft
      ? (win.railWidth + win.cardGap)
      : (win.width - win.railWidth - win.cardGap - width)

    y: {
      var minY = 44
      var maxY = Math.max(minY, win.height - height - 20)
      var ideal = win.railY + (win.railHeight - height) / 2
      return Math.round(Math.max(minY, Math.min(maxY, ideal)))
    }

    onCloseRequested: win.closeSettings()
  }

  // ---- Compact Right-Click Quick Menu ----
  Rectangle {
    id: quickMenu
    visible: win.railRevealed && win.menuOpen && !win.settingsOpen
    width: 184
    height: menuCol.implicitHeight + 12
    radius: 12
    color: Qt.rgba(18 / 255, 22 / 255, 30 / 255, 0.94)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.16)
    x: win.isLeft ? (win.railWidth + win.cardGap) : (win.width - win.railWidth - win.cardGap - width)
    y: Math.max(44, Math.min(win.height - height - 20, win.railY + win.totalStackHeight - height))

    HoverHandler {
      onHoveredChanged: {
        if (hovered) closeGraceTimer.stop()
      }
    }

    Column {
      id: menuCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: 6
      spacing: 2

      Repeater {
        model: [
          { action: "settings", label: win.t("menu.settings") },
          { action: "open", label: win.t("menu.open") },
          { action: "refresh", label: win.t("menu.refresh") },
          { action: "mode", label: win.autoHide ? win.t("menu.alwaysVisible") : win.t("menu.autoHide") },
          { action: "side", label: win.isLeft ? win.t("menu.moveRight") : win.t("menu.moveLeft") }
        ]

        Rectangle {
          required property var modelData
          width: menuCol.width
          height: 28
          radius: 7
          color: itemMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: modelData.label
            color: "#F3F4F6"
            font.family: Style.font.family
            font.pixelSize: 12
          }

          MouseArea {
            id: itemMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              win.menuOpen = false
              if (!win.service) return
              if (modelData.action === "settings") win.openSettings()
              else if (modelData.action === "open") win.service.openTokenMonitor()
              else if (modelData.action === "refresh") { win.refreshAngle += 360; win.service.refreshNow() }
              else if (modelData.action === "mode") win.service.toggleMode()
              else if (modelData.action === "side") win.service.toggleSide()
            }
          }
        }
      }
    }
  }
}
