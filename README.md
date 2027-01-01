# Token Monitor Edge Dock for Omarchy

A native **Quickshell** Edge Dock plugin for [Omarchy](https://omarchy.org) bringing [Token Monitor](https://github.com/Javis603/token-monitor)'s Windows/macOS Edge Dock experience to Linux/Hyprland — live token usage, multi-account provider quota rings, orbiting working animations, curved-tail detail cards, and a full in-dock settings panel.

## Screenshots

| Provider Quotas | Sessions & Totals | In-Dock Settings |
| :---: | :---: | :---: |
| ![Provider Quotas](screenshots/quotas.png) | ![Sessions & Totals](screenshots/sessions.png) | ![In-Dock Settings](screenshots/settings.png) |

## Features

- **Concave-shouldered frosted glass rail** anchored flush to the left or right screen edge with a crisp hairline border and zero screen-edge stroke.
- **Circular provider quota rings** showing the active account's **5-hour quota** with vector brand marks (Antigravity, Codex, Claude, Cursor, plus fallback monogram), warning/critical coloring, multi-account support, and a toggleable **WEEKLY** quota cell right below the ring with its reset countdown.
- **Live working animation**:
  - Orbiting inner spinner arc inside active provider rings when a session is running.
  - Gentle pulsing amber ring when a session is waiting for input.
  - Orbiting mini-spinner next to the `SESSIONS` count.
  - Subtle pulsing accent strip on the tucked auto-hide peek handle.
- **Curved-tail detail cards**:
  - Hover any provider ring to inspect every account's quota bars and reset countdowns in a compact 2-column grid.
  - Hover **TODAY**, **MONTH**, **SESSIONS**, or **tok/s** for active sessions, **Today** and **This month** summary tiles, and up to **4 saved subscriptions** (amount and next payment date).
- **In-dock Settings panel**:
  - **Placement:** Left/Right edge, Auto-hide / Always on, Scale (`0.85×` / `1.0×` / `1.15×`), and vertical Position slider (`15%`–`85%`).
  - **Rail Items:** Toggle Today, This month, Weekly quota, Sessions (plus Running only), Live rate (`tok/s`), Refresh button, and individual providers.
  - **Quotas & Display:** Quota mode (`Current` / `Lowest` / `Highest` / `Average`), Window filter (`All` / `Gemini` / `5-hour` / `Weekly`), Working animation, Warning colors, Mask emails, and Subscriptions in card.
  - Persists immediately to `~/.local/state/omarchy/token-monitor-dock.json`.
- **Wayland / Hyprland native**: `WlrLayer.Top` with `WlrKeyboardFocus.None` (never steals focus), strict click-through `mask: Region`, and auto-hide under fullscreen windows.

## Requirements

- **Omarchy** (Quickshell)
- **Token Monitor** running with its local loopback Hub enabled:
  - Open Token Monitor → **Settings → Multi-device Sync → Host hub on this device** (defaults to `127.0.0.1:17321`).
  - If Token Monitor is closed, the dock falls back to `~/.config/Token Monitor/collector-anchor.json` for usage totals.

## Installation

```bash
omarchy plugin add https://github.com/Yasouh/omarchy-token-monitor-dock --enable
```

### Optional: Hyprland Frosted-Glass Blur

Add this `layer_rule` to `~/.config/hypr/hyprland.lua` and run `hyprctl reload`:

```lua
-- Frosted glass blur behind Token Monitor Edge Dock.
hl.layer_rule({
  match = { namespace = "^yasouh-token-monitor-dock$" },
  blur = true,
  ignore_alpha = 0.2,
  no_anim = true,
  animation = "none",
})
```

## Controls

- **Hover the edge peek handle** to reveal the dock when auto-hide is enabled.
- **Hover any rail cell** to open its curved-tail detail card.
- **Left-click any cell or detail card** to focus/open Token Monitor.
- **Left-click the circular refresh button** below the rail to poll immediately.
- **Right-click any cell or the refresh button** for the quick menu (**Dock settings…**, Open, Refresh, Keep visible / Auto-hide, Move edge).

### IPC Commands

```bash
omarchy-shell yasouh.token-monitor-dock reveal
omarchy-shell yasouh.token-monitor-dock hide
omarchy-shell yasouh.token-monitor-dock refresh
omarchy-shell yasouh.token-monitor-dock settings
omarchy-shell yasouh.token-monitor-dock toggleMode
omarchy-shell yasouh.token-monitor-dock toggleSide
omarchy-shell yasouh.token-monitor-dock preview antigravity
omarchy-shell yasouh.token-monitor-dock preview usage
```

## Privacy & Credits

- Local-only: `bin/fetch-stats` reads Token Monitor's loopback Hub (`127.0.0.1`) using its local `credentials.hub.hostSecret` (or the local `collector-anchor.json` fallback). No data is sent to any external host.
- All plugin text sinks use `Text.PlainText` to prevent rich-text markup interpretation.
- Silhouette geometry and visual design inspired by [Javis603/token-monitor](https://github.com/Javis603/token-monitor)'s Windows/macOS Edge Dock.

## License

[MIT](LICENSE)
