import QtQuick

// Vector provider glyphs drawn in Canvas to match Token Monitor's Edge Dock
// without depending on font coverage for brand marks.
Canvas {
  id: root

  property string glyphId: "antigravity"
  property color strokeColor: "#FFFFFF"
  property real strokeRatio: 0.11

  onGlyphIdChanged: requestPaint()
  onStrokeColorChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  Component.onCompleted: requestPaint()

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    var w = width
    var h = height
    if (w <= 0 || h <= 0) return

    var cx = w / 2
    var cy = h / 2
    var s = Math.min(w, h)
    var lw = Math.max(1.3, s * strokeRatio)
    ctx.strokeStyle = strokeColor.toString()
    ctx.fillStyle = strokeColor.toString()
    ctx.lineWidth = lw
    ctx.lineCap = "round"
    ctx.lineJoin = "round"

    var id = String(glyphId || "").toLowerCase()

    if (id === "antigravity") {
      // Smooth curved A-arch matching Token Monitor's Antigravity mark.
      ctx.beginPath()
      ctx.moveTo(cx - s * 0.29, cy + s * 0.30)
      ctx.bezierCurveTo(
        cx - s * 0.19, cy - s * 0.06,
        cx - s * 0.10, cy - s * 0.32,
        cx, cy - s * 0.32
      )
      ctx.bezierCurveTo(
        cx + s * 0.10, cy - s * 0.32,
        cx + s * 0.19, cy - s * 0.06,
        cx + s * 0.29, cy + s * 0.30
      )
      ctx.bezierCurveTo(
        cx + s * 0.16, cy + s * 0.10,
        cx + s * 0.08, cy + s * 0.03,
        cx, cy + s * 0.03
      )
      ctx.bezierCurveTo(
        cx - s * 0.08, cy + s * 0.03,
        cx - s * 0.16, cy + s * 0.10,
        cx - s * 0.29, cy + s * 0.30
      )
      ctx.closePath()
      ctx.fill()
    } else if (id === "claude") {
      // 8-ray starburst
      for (var i = 0; i < 12; i++) {
        var ang = (Math.PI * 2 * i) / 12
        var r0 = s * 0.09
        var r1 = i % 2 === 0 ? s * 0.36 : s * 0.28
        ctx.beginPath()
        ctx.moveTo(cx + Math.cos(ang) * r0, cy + Math.sin(ang) * r0)
        ctx.lineTo(cx + Math.cos(ang) * r1, cy + Math.sin(ang) * r1)
        ctx.stroke()
      }
    } else if (id === "codex" || id === "openai") {
      // Minimal hexagonal knot
      var r = s * 0.21
      var off = s * 0.13
      for (var k = 0; k < 6; k++) {
        var a = (Math.PI * 2 * k) / 6 - Math.PI / 2
        ctx.beginPath()
        ctx.arc(cx + Math.cos(a) * off, cy + Math.sin(a) * off, r * 0.78, a - 0.5, a + 2.1)
        ctx.stroke()
      }
    } else if (id === "cursor") {
      // Faceted cube
      var cr = s * 0.33
      ctx.beginPath()
      for (var p = 0; p < 6; p++) {
        var pa = (Math.PI * 2 * p) / 6 - Math.PI / 2
        var px = cx + Math.cos(pa) * cr
        var py = cy + Math.sin(pa) * cr
        if (p === 0) ctx.moveTo(px, py)
        else ctx.lineTo(px, py)
      }
      ctx.closePath()
      ctx.stroke()
      ctx.beginPath()
      ctx.moveTo(cx, cy - cr)
      ctx.lineTo(cx + cr * 0.866, cy + cr * 0.5)
      ctx.lineTo(cx - cr * 0.866, cy + cr * 0.5)
      ctx.closePath()
      ctx.fill()
    } else if (id === "refresh") {
      var rr = s * 0.29
      ctx.lineWidth = Math.max(1.5, s * 0.105)
      ctx.beginPath()
      ctx.arc(cx, cy, rr, -Math.PI * 0.15, Math.PI * 1.48, false)
      ctx.stroke()
      // Arrowhead near top
      var tipX = cx + Math.cos(-Math.PI * 0.52) * rr
      var tipY = cy + Math.sin(-Math.PI * 0.52) * rr
      ctx.beginPath()
      ctx.moveTo(tipX - s * 0.08, tipY - s * 0.10)
      ctx.lineTo(tipX + s * 0.09, tipY + s * 0.01)
      ctx.lineTo(tipX - s * 0.08, tipY + s * 0.11)
      ctx.stroke()
    } else {
      // Clean diamond ring fallback
      var dr = s * 0.28
      ctx.beginPath()
      ctx.moveTo(cx, cy - dr)
      ctx.lineTo(cx + dr, cy)
      ctx.lineTo(cx, cy + dr)
      ctx.lineTo(cx - dr, cy)
      ctx.closePath()
      ctx.stroke()
      ctx.beginPath()
      ctx.arc(cx, cy, s * 0.07, 0, Math.PI * 2)
      ctx.fill()
    }
  }
}
