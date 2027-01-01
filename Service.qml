import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// Service keeping Token Monitor Edge Dock live across all screens and polling
// Token Monitor's loopback Hub via bin/fetch-stats.
Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property string pluginDir: {
    var url = String(Qt.resolvedUrl("."))
    if (url.indexOf("file://") === 0) url = url.slice(7)
    if (url.length > 1 && url[url.length - 1] === "/") url = url.slice(0, -1)
    return decodeURIComponent(url)
  }

  readonly property string fetcherPath: pluginDir + "/bin/fetch-stats"
  readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state"))
    + "/omarchy/token-monitor-dock.json"

  readonly property var defaultConfig: ({
    side: "left",
    mode: "autoHide",
    offset: 0.5,
    scale: 1.0,
    showToday: true,
    showMonth: false,
    showWeekly: true,
    showSessions: true,
    sessionsRunningOnly: false,
    showTokRate: true,
    showRefresh: true,
    showSubscriptions: true,
    runningIndicator: true,
    warnColors: true,
    maskEmails: false,
    accountMode: "active",
    windowFilter: "all",
    hiddenProviders: [],
    itemOrder: ["today", "month", "providers", "sessions", "tokRate"]
  })

  property var dockConfig: ({
    side: "left",
    mode: "autoHide",
    offset: 0.5,
    scale: 1.0,
    showToday: true,
    showMonth: false,
    showWeekly: true,
    showSessions: true,
    sessionsRunningOnly: false,
    showTokRate: true,
    showRefresh: true,
    showSubscriptions: true,
    runningIndicator: true,
    warnColors: true,
    maskEmails: false,
    accountMode: "active",
    windowFilter: "all",
    hiddenProviders: [],
    itemOrder: ["today", "month", "providers", "sessions", "tokRate"]
  })

  property var statsData: ({
    online: false,
    config: dockConfig,
    side: "left",
    mode: "autoHide",
    offset: 0.5,
    today: { tokens: 0, tokensLabel: "0", costUsd: 0, costLabel: "$0" },
    month: { tokens: 0, tokensLabel: "0", costUsd: 0, costLabel: "$0" },
    tokPerSec: 0,
    runningSessions: 0,
    totalSessions: 0,
    sessions: [],
    providers: [],
    subscriptions: []
  })

  property string side: "left"
  property string dockMode: "autoHide"
  property real dockOffset: 0.5
  property real dockScale: 1.0
  property bool pendingSave: false
  property bool pendingRefreshAfterSave: false

  Translations {
    id: stringsCatalog
    directory: Qt.resolvedUrl("i18n")
  }
  readonly property var strings: stringsCatalog

  function cloneObj(obj) {
    return JSON.parse(JSON.stringify(obj || {}))
  }

  function applyConfigLocal(cfg) {
    if (!cfg || typeof cfg !== "object") return
    root.dockConfig = cfg
    if (cfg.side === "left" || cfg.side === "right") root.side = cfg.side
    if (cfg.mode === "autoHide" || cfg.mode === "alwaysVisible") root.dockMode = cfg.mode
    if (typeof cfg.offset === "number" && isFinite(cfg.offset)) {
      root.dockOffset = Math.max(0.15, Math.min(0.85, cfg.offset))
    }
    if (typeof cfg.scale === "number" && isFinite(cfg.scale)) {
      root.dockScale = Math.max(0.8, Math.min(1.25, cfg.scale))
    }
  }

  function refreshNow() {
    if (fetchProc.running) return
    fetchProc.running = true
  }

  function applyStats(rawText) {
    var trimmed = String(rawText || "").trim()
    if (!trimmed) return
    var parsed
    try {
      parsed = JSON.parse(trimmed)
    } catch (e) {
      return
    }
    if (!parsed || typeof parsed !== "object") return
    root.statsData = parsed
    if (!root.pendingSave && parsed.config && typeof parsed.config === "object") {
      applyConfigLocal(parsed.config)
    }
  }

  function persistOverrides() {
    var payload = JSON.stringify(root.dockConfig)
    root.pendingSave = true
    root.pendingRefreshAfterSave = true
    saveProc.command = [
      "python3",
      "-c",
      "import os, sys, tempfile; p=sys.argv[1]; d=os.path.dirname(p); os.makedirs(d, exist_ok=True); fd,t=tempfile.mkstemp(dir=d); f=os.fdopen(fd,'w'); f.write(sys.argv[2]+'\\n'); f.close(); os.replace(t,p)",
      root.statePath,
      payload
    ]
    saveProc.running = false
    saveProc.running = true
  }

  function updateConfig(patch) {
    if (!patch || typeof patch !== "object") return
    var next = cloneObj(root.dockConfig)
    for (var k in patch) {
      if (Object.prototype.hasOwnProperty.call(patch, k)) {
        next[k] = patch[k]
      }
    }
    applyConfigLocal(next)
    persistOverrides()
  }

  function toggleProviderHidden(providerId) {
    var pid = String(providerId || "").trim().toLowerCase()
    if (!pid) return
    var current = Array.isArray(root.dockConfig.hiddenProviders)
      ? root.dockConfig.hiddenProviders.slice()
      : []
    var idx = current.indexOf(pid)
    if (idx >= 0) current.splice(idx, 1)
    else current.push(pid)
    updateConfig({ hiddenProviders: current })
  }

  function resetConfig() {
    applyConfigLocal(cloneObj(root.defaultConfig))
    persistOverrides()
  }

  function toggleMode() {
    updateConfig({ mode: root.dockMode === "autoHide" ? "alwaysVisible" : "autoHide" })
  }

  function toggleSide() {
    updateConfig({ side: root.side === "left" ? "right" : "left" })
  }

  function openTokenMonitor() {
    openProc.command = [
      "bash",
      "-c",
      "if hyprctl clients -j 2>/dev/null | grep -q '\"class\": \"token-monitor\"'; then hyprctl dispatch focuswindow 'class:^token-monitor$' >/dev/null 2>&1 || true; else setsid -f uwsm-app -- /usr/bin/token-monitor >/dev/null 2>&1; fi"
    ]
    openProc.running = false
    openProc.running = true
  }

  function forEachWindow(fn) {
    var instances = dockVariants.instances
    if (!instances) return
    for (var i = 0; i < instances.length; i++) {
      if (instances[i]) fn(instances[i])
    }
  }

  Process {
    id: fetchProc
    command: [root.fetcherPath]
    stdout: StdioCollector {
      onStreamFinished: root.applyStats(text)
    }
  }

  Process {
    id: saveProc
    running: false
    onExited: function() {
      root.pendingSave = false
      if (root.pendingRefreshAfterSave) {
        root.pendingRefreshAfterSave = false
        root.refreshNow()
      }
    }
  }

  Process { id: openProc; running: false }

  Timer {
    id: pollTimer
    interval: 15000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refreshNow()
  }

  ShellIpc {
    target: "yasouh.token-monitor-dock"

    function refresh(): void {
      root.refreshNow()
    }

    function reveal(): void {
      root.forEachWindow(function(w) { w.revealRail() })
    }

    function hide(): void {
      root.forEachWindow(function(w) { w.hideAll() })
    }

    function toggleMode(): void {
      root.toggleMode()
    }

    function toggleSide(): void {
      root.toggleSide()
    }

    function settings(): void {
      root.forEachWindow(function(w) { w.openSettings() })
    }

    function preview(section: string): void {
      root.forEachWindow(function(w) { w.previewSection(section) })
    }
  }

  Variants {
    id: dockVariants
    model: Quickshell.screens

    DockWindow {
      required property var modelData
      screen: modelData
      service: root
    }
  }
}
